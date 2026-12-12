local _, ns = ...
-- Blizzard splits each nameList into Lua varargs on every roster/name event.
-- Bound each parse while retaining off-roster identities for arrivals in combat.
local NAMES_PER_HEADER = 128

-- Executed by Blizzard when a group header assigns OR clears a child's
-- unit. The headers use the same party/raid slot tokens. The selector never
-- needs to read protected names or infer roles in a restricted snippet.
local selectTank = [[
    local group = PlayerInGroup()
    if not group then
        self:SetAttribute("unit", nil)
        self:SetAttribute("macrotext", nil)
        self:SetAttribute("usingPartyFallback", nil)
        return
    end
    local excluded = newtable()
    for scope = 1, group == "raid" and 2 or 1 do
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
    local party = group == "party"
    local alternates = party and 0 or self:GetAttribute("raidAlternatesCount") or 0
    local fallback = party and self:GetAttribute("allowPartyTankFallback")
        and not (self:GetAttribute("otherPartyWaits") and self:GetAttribute("combat"))
    if fallback then
        local partial = self:GetFrameRef("partialTankNames"):GetFrameRef("child1")
        fallback = not (partial and partial:GetAttribute("unit"))
    end
    for priority = 0, alternates + (fallback and 1 or 0) do
        local kind = priority == 0 and "candidates" or (fallback and "partyTanks" or "raidAlternates" .. priority)
        local candidates = self:GetFrameRef(kind)
        for i = 1, 40 do
            local child = candidates:GetFrameRef("child" .. i)
            local unit = child and child:GetAttribute("unit")
            if not unit then break end
            if not excluded[unit] then
                tank = unit
                break
            end
        end
        if tank then
            if priority == 0 then fallback = false end
            break
        end
    end
    self:SetAttribute("usingPartyFallback", fallback or nil)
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

-- Roles, names and slot occupants can change before their notifications.
-- Refresh the native filters on mouse entry and before the secure action.
-- Otherwise an old partyN/raidN token could target a replacement's enemy.
local refreshRoles = [[
    local group = PlayerInGroup()
    if not group then
        self:RunAttribute("selectTank")
        return
    end
    local candidates = self:GetFrameRef("candidates")
    local partyFallback = self:GetAttribute("allowPartyTankFallback") and group == "party"
    candidates:SetAttribute("roleRefresh", (candidates:GetAttribute("roleRefresh") or 0) + 1)
    local first = candidates:GetFrameRef("child1")
    local found = first and first:GetAttribute("unit")
    -- The primary and alternate lists contain manual tanks only. Once one
    -- matches, skip lower-priority segments even with a long saved history.
    local scopes = group == "raid" and (found and 2 or 3) or 1
    for scope = 1, scopes do
        local kind = scope == 1 and "excluded" or (scope == 2 and "raidExcluded" or "raidAlternates")
        for segment = 1, self:GetAttribute(kind .. "Count") or 0 do
            local roster = self:GetFrameRef(kind .. segment)
            roster:SetAttribute("roleRefresh", (roster:GetAttribute("roleRefresh") or 0) + 1)
            if kind == "raidAlternates" then
                local alternate = roster:GetFrameRef("child1")
                if alternate and alternate:GetAttribute("unit") then break end
            end
        end
    end
    if partyFallback then
        if found then
            self:SetAttribute("allowPartyTankFallback", nil)
            self:RunAttribute("selectTank")
            return
        end
        -- Names may change before UNIT_NAME_UPDATE. Check possible namesakes
        -- again before letting a fallback tank receive this click.
        local partial = self:GetFrameRef("partialTankNames")
        partial:SetAttribute("roleRefresh", (partial:GetAttribute("roleRefresh") or 0) + 1)
        candidates = self:GetFrameRef("partyTanks")
        candidates:SetAttribute("roleRefresh", (candidates:GetAttribute("roleRefresh") or 0) + 1)
    end
    if candidates:GetAttribute("roleFilter") then
        local sequence = (self:GetAttribute("roleRefreshSequence") or 0) + 1
        self:SetAttribute("roleRefreshSequence", sequence)
    end
    self:RunAttribute("selectTank")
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
            local roster = self:GetParent()
            local button = roster:GetFrameRef("button")
            -- Latch only a new assignment from the preferred name filter.
            -- Another header can still have old slots while the card opens.
            if value and roster:GetAttribute("primaryTank") and roster:GetAttribute("nameList")
                and PlayerInGroup() == "party" and button:GetAttribute("allowPartyTankFallback") then
                button:SetAttribute("allowPartyTankFallback", nil)
            end
            button:RunAttribute("selectTank")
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
    local button = CreateFrame("Button", "FollowTankTargetButton", header, "SecureActionButtonTemplate")
    button:SetAllPoints(header)
    -- Let the native action handler choose the targeting phase from ActionButtonUseKeyDown.
    button:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
    button:SetAttribute("*type1", "macro")
    button:SetAttribute("selectTank", selectTank)
    header.button = button
    -- These empty Blizzard headers must keep observing party membership even
    -- while the player folds the card during combat.
    header.rosters = CreateFrame("Frame", nil, UIParent, "SecureFrameTemplate")
    header.filters = { excluded = {}, raidExcluded = {}, raidAlternates = {} }
    header.candidates = createRoster(header.rosters, button)
    header.candidates:SetAttribute("primaryTank", true)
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

function ns.IsAutomaticTankSelection(header)
    return header.candidates:GetAttribute("roleFilter") ~= nil
        or (not IsInRaid() and header.button:GetAttribute("usingPartyFallback"))
end

function ns.GetExcludedTankSlots(header)
    local result = {}
    for scope = 1, IsInRaid() and 2 or 1 do
        local kind = scope == 1 and "excluded" or "raidExcluded"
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
    -- A bare first name can block selection, but never selects a manual tank.
    if firstNames then firstNames[given] = true end
    return given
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
            roster = createRoster(header.rosters, header.button, kind ~= "excluded")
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

function ns.ApplyTankSelection(header, fullName, excludedNames, orderedTankNames, raidExcludedNames, otherPartyWaits)
    if InCombatLockdown() then return false end
    local preferred = fullName or (orderedTankNames and orderedTankNames[1])
    local allowFallback = preferred and (not fullName or not IsInGroup())
    if preferred and not header.partyTanks then
        -- Keep both filters available to the secure selector during combat.
        local partyTanks = createRoster(header.rosters, header.button)
        partyTanks:SetAttribute("showRaid", false)
        partyTanks:SetAttribute("roleFilter", "TANK")
        SecureHandlerSetFrameRef(header.button, "partyTanks", partyTanks)
        header.partyTanks = partyTanks
        partyTanks:Show()
    end
    setNameLists(header, "excluded", excludedSpellings(excludedNames))
    setNameLists(header, "raidExcluded", excludedSpellings(raidExcludedNames))
    -- NAMELIST orders matches by preference, independently of raid slots.
    -- Blizzard clears these alternate candidates on conversion to a party.
    local alternates = {}
    if preferred and orderedTankNames then
        for _, name in ipairs(orderedTankNames) do
            if name ~= preferred then addHeaderNames(alternates, name) end
        end
    end
    setNameLists(header, "raidAlternates", alternates)
    local nameList
    if preferred then
        local names = {}
        local partialNames = { addHeaderNames(names, preferred) }
        nameList = table.concat(names, ",")
        if UNKNOWN then partialNames[#partialNames + 1] = UNKNOWN end
        if UNKNOWNOBJECT then partialNames[#partialNames + 1] = UNKNOWNOBJECT end
        local partial = header.partialTankNames
        if not partial then
            partial = createRoster(header.rosters, header.button)
            partial:SetAttribute("showRaid", false)
            SecureHandlerSetFrameRef(header.button, "partialTankNames", partial)
            header.partialTankNames = partial
        end
        partial:SetAttribute("nameList", table.concat(partialNames, ","))
        partial:Show()
    elseif header.partialTankNames then
        header.partialTankNames:Hide()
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
    -- Roster events can reach the role module before the native header has
    -- removed the old party's child. Re-read it before arming the fallback.
    if allowFallback then
        candidates:SetAttribute("roleRefresh", (candidates:GetAttribute("roleRefresh") or 0) + 1)
    end
    header.button:SetAttribute("otherPartyWaits", otherPartyWaits or nil)
    header.button:SetAttribute("allowPartyTankFallback", allowFallback or nil)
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
    SecureHandlerSetFrameRef(shield, "targetButton", targetButton)
    -- A finder party and a premade party can disagree about a manual tank.
    -- WoW's secure roster cannot tell these two five-player groups apart.
    shield:SetAttribute("_onstate-combat", [[
        local button = self:GetFrameRef("targetButton")
        button:SetAttribute("combat", newstate == "combat")
        button:RunAttribute("selectTank")
    ]])
    shield:SetAttribute("_onstate-group", [[
        local card = self:GetFrameRef("card")
        if newstate == "group" then
            card:Show()
            self:Show()
        else
            local button = self:GetFrameRef("targetButton")
            if button:GetFrameRef("candidates"):GetAttribute("nameList") then
                button:SetAttribute("allowPartyTankFallback", true)
            end
            button:RunAttribute("selectTank")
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
    RegisterStateDriver(shield, "combat", "[combat] combat; peace")
    return shield
end
