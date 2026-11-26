local _, ns = ...
-- Blizzard splits each nameList into Lua varargs on every roster/name event.
-- Bound each parse while retaining off-roster identities for arrivals in combat.
local NAMES_PER_HEADER = 128

-- Executed by Blizzard when a group header assigns OR clears a child's
-- unit. The headers use the same party/raid slot tokens. The selector never
-- needs to read protected names or infer roles in a restricted snippet.
local selectTank = [[
    local excluded = newtable()
    for scope = 1, 2 do
        local kind = scope == 1 and "excluded" or "raidExcluded"
        for segment = 1, self:GetAttribute(kind .. "Count") or 0 do
            local roster = self:GetFrameRef(kind .. segment)
            for i = 1, 40 do
                local child = roster:GetFrameRef("child" .. i)
                local unit = child and child:GetAttribute("unit")
                if not unit then break end
                excluded[unit] = true
            end
        end
    end
    local tank
    for priority = 0, self:GetAttribute("raidAlternatesCount") or 0 do
        local candidates = self:GetFrameRef(priority == 0 and "candidates" or "raidAlternates" .. priority)
        for i = 1, 40 do
            local child = candidates:GetFrameRef("child" .. i)
            local unit = child and child:GetAttribute("unit")
            if not unit then break end
            if not excluded[unit] then
                tank = unit
                break
            end
        end
        if tank then break end
    end
    if self:GetAttribute("unit") ~= tank then
        self:SetAttribute("unit", tank)
        if tank then
            local enemy = tank == "player" and "target" or tank .. "target"
            self:SetAttribute("macrotext", "/target [@" .. enemy .. ",harm] " .. enemy)
        else
            self:SetAttribute("macrotext", nil)
        end
    end
]]

-- The native header listens for roster/name updates. A role-only notification
-- can arrive between those. Ask the native header to re-evaluate on real mouse
-- entry and immediately before its one secure target action.
local refreshRoles = [[
    if not PlayerInGroup() then
        if self:GetAttribute("unit") then
            self:SetAttribute("unit", nil)
            self:SetAttribute("macrotext", nil)
        end
        return
    end
    local candidates = self:GetFrameRef("candidates")
    if candidates:GetAttribute("roleFilter") then
        local sequence = (self:GetAttribute("roleRefreshSequence") or 0) + 1
        candidates:SetAttribute("roleRefresh", sequence)
        self:SetAttribute("roleRefreshSequence", sequence)
    end
]]

local function createRoster(parent, button, raidOnly)
    local header = CreateFrame("Frame", nil, parent, "SecureGroupHeaderTemplate")
    header:SetPoint("TOPLEFT")
    header:SetAttribute("showParty", not raidOnly)
    header:SetAttribute("showPlayer", not raidOnly)
    header:SetAttribute("showRaid", true)
    header:SetAttribute("sortMethod", raidOnly and "NAMELIST" or "INDEX")
    -- Plain, empty, mouse-disabled frames supply roster slots, including newly
    -- created slots during lockdown. They have no visible regions.
    header:SetAttribute("templateType", "Frame")
    header:SetAttribute("template", "SecureHandlerAttributeTemplate")
    header:SetAttribute("_initialAttributeNames", "_onattributechanged")
    header:SetAttribute("_initialAttribute-_onattributechanged", [[
        if name == "unit" then
            self:GetParent():GetFrameRef("button"):RunAttribute("selectTank")
        end
    ]])
    SecureHandlerSetFrameRef(header, "button", button)
    return header
end

function ns.CreateTankHeader(frame, width, height)
    local header = CreateFrame("Frame", "FollowTankHeader", frame, "SecureFrameTemplate")
    header:SetPoint("TOPLEFT")
    header:SetFrameLevel(frame:GetFrameLevel() + 7)
    header:SetSize(width, height)
    local button = CreateFrame("Button", nil, header, "SecureActionButtonTemplate")
    button:SetAllPoints(header)
    button:SetAttribute("*type1", "macro")
    button:SetAttribute("useOnKeyDown", false)
    button:SetAttribute("selectTank", selectTank)
    header.button = button
    header.filters = { excluded = {}, raidExcluded = {}, raidAlternates = {} }
    header.candidates = createRoster(header, button)
    SecureHandlerSetFrameRef(button, "candidates", header.candidates)
    header.candidates:SetAttribute("roleFilter", "TANK")
    header.candidates:Show()
    SecureHandlerWrapScript(button, "OnEnter", button, refreshRoles)
    SecureHandlerWrapScript(button, "PreClick", button, refreshRoles)
    RegisterStateDriver(button, "visibility", "[group] show; hide")
    return header
end

function ns.GetTankUnit(header)
    return header.button:GetAttribute("unit")
end

function ns.GetExcludedTankSlots(header)
    local result = {}
    for _, kind in ipairs({ "excluded", "raidExcluded" }) do
        for i = 1, header.button:GetAttribute(kind .. "Count") or 0 do
            local roster = header.filters[kind][i]
            for slot = 1, 40 do
                local child = roster:GetAttribute("child" .. slot)
                local unit = child and child:GetAttribute("unit")
                if not unit then break end
                result[unit] = true
            end
        end
    end
    return result
end

local function addHeaderNames(names, fullName, firstNames)
    -- Forever identifies players by a regional first name + surname. Its party
    -- header joins UnitName's two results with "-", while the raid header
    -- compares the name returned by GetRaidRosterInfo verbatim.
    if type(fullName) ~= "string" or issecretvalue(fullName) or fullName:find(",", 1, true) then return end
    local separator = Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR
    local first, last = fullName:find(separator, 1, true)
    if not first or first == 1 or last == #fullName then return end
    local given = fullName:sub(1, first - 1)
    local partyName = given .. "-" .. fullName:sub(last + 1)
    local linkName = C_NameUtil.ReplaceSurnameSeparatorWithLinkSeparator(fullName)
    names[#names + 1] = fullName
    if partyName ~= fullName then names[#names + 1] = partyName end
    if linkName ~= fullName and linkName ~= partyName then names[#names + 1] = linkName end
    -- A partial homonym cannot safely be distinguished until UNIT_NAME_UPDATE.
    -- Only exclusions match bare first names; manual pins always need a surname.
    if firstNames then firstNames[given] = true end
end

local function excludedSpellings(excludedNames)
    local excluded, firstNames = {}, {}
    for name in pairs(excludedNames or {}) do addHeaderNames(excluded, name, firstNames) end
    if #excluded > 0 then
        if UNKNOWN then firstNames[UNKNOWN] = true end
        if UNKNOWNOBJECT then firstNames[UNKNOWNOBJECT] = true end
    end
    for name in pairs(firstNames) do excluded[#excluded + 1] = name end
    table.sort(excluded)
    return excluded
end

local function setNameLists(header, kind, names)
    local rosters = header.filters[kind]
    local count = math.ceil(#names / NAMES_PER_HEADER)
    for i = 1, count do
        local roster = rosters[i]
        if not roster then
            roster = createRoster(header, header.button, kind ~= "excluded")
            rosters[i] = roster
            SecureHandlerSetFrameRef(header.button, kind .. i, roster)
        end
        local first = (i - 1) * NAMES_PER_HEADER + 1
        local value = table.concat(names, ",", first, math.min(#names, i * NAMES_PER_HEADER))
        if roster:GetAttribute("nameList") ~= value then roster:SetAttribute("nameList", value) end
        if not roster:IsShown() then roster:Show() end
    end
    header.button:SetAttribute(kind .. "Count", count)
    for i = count + 1, #rosters do
        if rosters[i]:IsShown() then
            rosters[i]:Hide()
            rosters[i]:SetAttribute("nameList", "")
        end
    end
end

function ns.ApplyTankSelection(header, fullName, excludedNames, orderedTankNames, raidExcludedNames)
    if InCombatLockdown() then return false end
    setNameLists(header, "excluded", excludedSpellings(excludedNames))
    setNameLists(header, "raidExcluded", excludedSpellings(raidExcludedNames))
    -- NAMELIST orders matches by preference, independently of raid slots.
    -- Blizzard clears these alternate candidates on conversion to a party.
    local alternates = {}
    if fullName and orderedTankNames then
        for _, name in ipairs(orderedTankNames) do
            if name ~= fullName then addHeaderNames(alternates, name) end
        end
    end
    setNameLists(header, "raidAlternates", alternates)
    local nameList
    if fullName then
        local names = {}
        addHeaderNames(names, fullName)
        nameList = table.concat(names, ",")
    end
    local candidates = header.candidates
    local roleFilter = not nameList and "TANK" or nil
    if candidates:GetAttribute("nameList") ~= nameList or candidates:GetAttribute("roleFilter") ~= roleFilter then
        -- Blizzard ignores nameList while roleFilter is present. Install the
        -- new filter before removing the old one, so there is always a filter.
        if nameList then
            candidates:SetAttribute("nameList", nameList)
            candidates:SetAttribute("roleFilter", nil)
        else
            candidates:SetAttribute("roleFilter", "TANK")
            candidates:SetAttribute("nameList", nil)
        end
    end
    -- A new or retired segment can change the result with no change to any
    -- individual roster slot. All preference writes are outside lockdown.
    SecureHandlerExecute(header.button, [[self:RunAttribute("selectTank")]])
    return true
end

-- The targeting button stays anchored to the whole card.
function ns.ResizeTankHeader(header, width, height)
    header:SetSize(width, height)
end

function ns.CreateGroupVisibility(card, targetButton)
    -- The shield is a sibling: hiding the card removes its entire hit area
    -- and the gear, while the shield stays anchored at the saved position.
    local shield = CreateFrame("Button", "FollowTankFoldButton", UIParent, "SecureHandlerStateTemplate")
    shield:SetSize(18, 18)
    shield:SetPoint("TOPRIGHT", card, "TOPRIGHT", -3, -2)
    shield:SetFrameStrata(card:GetFrameStrata())
    shield:SetFrameLevel(targetButton:GetFrameLevel() + 1)
    shield:SetNormalAtlas("UI-LFG-RoleIcon-Tank")
    shield:SetHighlightAtlas("UI-LFG-RoleIcon-Tank", "ADD")
    shield:SetPropagateMouseClicks(false)
    shield:RegisterForClicks("LeftButtonUp")
    SecureHandlerSetFrameRef(shield, "card", card)
    shield:SetAttribute("_onstate-group", [[
        local card = self:GetFrameRef("card")
        if newstate == "group" then
            card:Show()
            self:Show()
        else
            card:Hide()
            self:Hide()
        end
    ]])
    SecureHandlerWrapScript(shield, "OnClick", shield, [[
        if button == "LeftButton" and PlayerInGroup() then
            local card = self:GetFrameRef("card")
            if card:IsShown() then card:Hide() else card:Show() end
        end
    ]])

    local function showTooltip()
        GameTooltip:SetOwner(shield, "ANCHOR_LEFT")
        GameTooltip:SetText(ns.T(card:IsShown() and "COLLAPSE_CARD" or "EXPAND_CARD"))
        GameTooltip:Show()
    end
    local function refreshTooltip()
        if GameTooltip:IsOwned(shield) then showTooltip() end
    end
    shield:SetScript("OnEnter", showTooltip)
    shield:SetScript("OnLeave", function() GameTooltip:Hide() end)
    shield:HookScript("OnClick", refreshTooltip)
    ns.OnLanguageChanged(refreshTooltip)
    -- A stable "group" state preserves the fold across party/raid updates.
    -- Blizzard reopens the card on the next solo-to-group transition.
    RegisterStateDriver(shield, "group", "[group] group; solo")
    return shield
end
