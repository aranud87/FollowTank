-- Run from the repository root with Lua 5.1 and the client's exported Interface/AddOns:
-- lua tests/targeting.lua "path/to/BlizzardInterfaceCode/Interface/AddOns"
-- The three Blizzard files execute unchanged. The C APIs, UI widgets, macro condition
-- and roster below are fixtures. Hardware input and combat lockdown require WoW.
local source = assert(arg[1], "Expected the path to the Forever UI's exported Interface/AddOns")
local function noop() end
local function no() return false end
local function identity(value) return value end

local mode, roster, inCombat = "solo", {}, false
local player = { name = "Player", role = "DAMAGER" }
local function resolve(unit)
    if unit == "target" then return player.target end
    local owner = unit:match("^(.+)target$")
    if owner then
        local member = resolve(owner)
        return member and member.target
    end
    if unit == "player" then return player end
    local group, index = unit:match("^(%a+)(%d+)$")
    if group == mode then return roster[tonumber(index)] end
end

function IsInRaid() return mode == "raid" end
function IsInGroup() return mode ~= "solo" end
function GetNumGroupMembers() return #roster + (mode == "party" and 1 or 0) end
function GetNumSubgroupMembers() return mode == "party" and #roster or 0 end
function InCombatLockdown() return inCombat end
function UnitExists(unit) return resolve(unit) ~= nil end
function UnitName(unit)
    local member = resolve(unit)
    return member.name, member.surname
end
function UnitClass() return "Warrior", "WARRIOR" end
function UnitGroupRolesAssigned(unit) return resolve(unit).role end
function GetRaidRosterInfo(index)
    local member = roster[index]
    local name = member.raidName or member.name
    return name, 0, 1, 60, "Warrior", "WARRIOR", nil, true, false, nil, false, member.role
end
function UnitCanAttack(_, unit)
    local member = resolve(unit)
    return member and member.hostile or false
end
function UnitCanAssist(_, unit) return UnitExists(unit) and not UnitCanAttack("player", unit) end
GetPartyAssignment, UnitHasVehicleUI = no, no
issecretvalue = no
Constants = { CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " " } }
UNKNOWN, UNKNOWNOBJECT = "Unknown", "Unknown object"
C_NameUtil = { ReplaceSurnameSeparatorWithLinkSeparator = function(fullName)
    return (fullName:gsub(" ", "_"))
end }

-- Lua extensions and frame methods used by the Forever FrameXML sources.
gsub, scrub = string.gsub, identity
local largestSplit = 0
function strsplit(separator, value)
    local parts = {}
    for word in value:gmatch("[^" .. separator .. "]+") do parts[#parts + 1] = word end
    largestSplit = math.max(largestSplit, #parts)
    return unpack(parts)
end
function string.trim(value) return value:match("^%s*(.-)%s*$") end
function table.wipe(t) for key in pairs(t) do t[key] = nil end return t end
local Frame = {}
Frame.__index = Frame
function Frame:IsShown() return self.shown end
function Frame:IsProtected() return self.template ~= nil, self.template ~= nil end
function Frame:HasScript(script) return script == "PreClick" or script == "OnEnter" end
function Frame:GetScript(script) return self.scripts[script] end
function Frame:GetName() return self.name end
function Frame:GetParent() return self.parent end
function Frame:SetAllPoints(relative) self.fill = relative or self.parent end
function Frame:GetWidth() return self.fill and self.fill:GetWidth() or self.width end
function Frame:GetHeight() return self.fill and self.fill:GetHeight() or self.height end
function Frame:SetWidth(value) self.width = value end
function Frame:SetHeight(value) self.height = value end
function Frame:SetSize(w, h) self.width, self.height = w, h end
function Frame:GetFrameLevel() return self.level or 1 end
function Frame:SetFrameLevel(value) self.level = value end
function Frame:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Frame:Hide() self.shown = false end
function Frame:Show()
    local wasShown = self.shown
    self.shown = true
    if self.header and not wasShown then SecureGroupHeader_Update(self) end
end
function Frame:GetAttribute(prefix, name, suffix)
    if not name then return self.attributes[prefix] end
    local keys = { prefix .. name .. suffix, "*" .. name .. suffix, prefix .. name .. "*", name }
    for _, key in ipairs(keys) do
        if self.attributes[key] ~= nil then return self.attributes[key] end
    end
end
function Frame:SetScript(script, callback) self.scripts[script] = callback end
function Frame:SetAttribute(name, value)
    if self.attributes[name] == value then return end
    self.attributes[name] = value
    if self.header then SecureGroupHeader_OnAttributeChanged(self, name, value) end
    if self.scripts.OnAttributeChanged then self.scripts.OnAttributeChanged(self, name, value) end
end
Frame.SetPoint, Frame.ClearAllPoints, Frame.RegisterEvent = noop, noop, noop
Frame.HasAccessConstraints, Frame.HasAnyForbiddenAspects = no, no
local actionButtons = 0
local secureHeaders = {}
function CreateFrame(kind, name, parent, template)
    local header = template == "SecureGroupHeaderTemplate"
    local frame = setmetatable({ name = name, parent = parent, template = template, header = header,
        shown = not header, attributes = {}, scripts = {}, width = 2, height = 2 }, Frame)
    if header then
        secureHeaders[#secureHeaders + 1] = frame
        SecureGroupHeader_OnLoad(frame)
    end
    if template == "SecureHandlerAttributeTemplate" then
        assert(kind == "Frame", "Roster entries must not be buttons")
        frame.scripts.OnAttributeChanged = SecureHandler_AttributeOnAttributeChanged
    elseif template == "SecureActionButtonTemplate" then
        actionButtons = actionButtons + 1
    end
    return frame
end
function GetFrameMetatable() return Frame end
local groupedButton
local function refreshVisibility()
    if IsInGroup() then groupedButton:Show() else groupedButton:Hide() end
end
function RegisterStateDriver(frame, state, expression)
    assert(state == "visibility" and expression == "[group] show; hide")
    groupedButton = frame
    refreshVisibility()
end
GetFrameHandle, GetManagedEnvironment, CopyTable = identity, noop, identity
function Frame:GetFrameRef(name) return self:GetAttribute("frameref-" .. name) end
function Frame:RunAttribute(name)
    return CallRestrictedClosure(self, "self", nil, self, assert(self:GetAttribute(name)), self)
end
local function restrict(frame)
    if not frame then return end
    local methods = {}
    for _, method in ipairs({ "GetAttribute", "SetAttribute", "Show", "Hide", "RunAttribute" }) do
        methods[method] = function(_, ...) return Frame[method](frame, ...) end
    end
    methods.GetParent = function() return restrict(frame.parent) end
    methods.GetFrameRef = function(_, name) return restrict(frame:GetFrameRef(name)) end
    return methods
end
function CallRestrictedClosure(_, signature, _, _, snippet, self, ...)
    local factory = assert(loadstring("return function(" .. signature .. ") " .. snippet .. " end"))
    setfenv(factory, {
        newtable = function() return {} end,
        PlayerInGroup = function() return IsInGroup() and mode end,
    })
    return factory()(restrict(self), ...)
end
C_Widget = { IsFrameWidget = function(frame) return getmetatable(frame) == Frame end }
function securecall(fn, ...) return fn(...) end
function issecure() return true end -- fixture for the native wrapper installer
IsShiftKeyDown, IsControlKeyDown, IsAltKeyDown = no, no, no
SpellCanTargetItem, SpellCanTargetItemID = no, no
-- Simulate the player's enabled action-on-key-down CVar to exercise click-up.
function GetCVarBool(name) return name == "ActionButtonUseKeyDown" end
local targets = 0
C_Macro = {}
function C_Macro.RunMacroText(text)
    local unit, argument = text:match("^/target %[@(%w+),harm%] (%w+)$")
    assert(unit and argument == unit, "Only a single /target action is expected: " .. text)
    if UnitCanAttack("player", unit) then
        player.target = resolve(unit)
        targets = targets + 1
    end
end

dofile(source .. "/Blizzard_RestrictedAddOnEnvironment/SecureGroupHeaders.lua")
dofile(source .. "/Blizzard_RestrictedAddOnEnvironment/SecureHandlers.lua")
dofile(source .. "/Blizzard_FrameXML/SecureTemplates.lua")
local ns = {}
assert(loadfile("Targeting.lua"))("FollowTank", ns)
local frame = CreateFrame("Frame", "FollowTankFrame")
local width, height = 288, 88
local header = ns.CreateTankHeader(frame, width, height)
local button = assert(header.button)
assert(button.template == "SecureActionButtonTemplate")
local function checkSize()
    assert(button:GetWidth() == width and button:GetHeight() == height, "Incorrect hit area")
    assert(header:GetWidth() == width and header:GetHeight() == height, "Incorrect header size")
end
local function resize(w, h)
    assert(not InCombatLockdown())
    width, height = w, h
    ns.ResizeTankHeader(header, w, h)
    checkSize()
end

local function dispatch(event, reverseOrder)
    refreshVisibility()
    for i = 1, #secureHeaders do
        local index = reverseOrder and #secureHeaders - i + 1 or i
        SecureGroupHeader_OnEvent(secureHeaders[index], event)
    end
end
local function refresh(expectedUnit, reverseOrder)
    dispatch("GROUP_ROSTER_UPDATE", reverseOrder)
    assert(actionButtons == 1)
    assert(ns.GetTankUnit(header) == expectedUnit)
    assert(button:IsVisible() == IsInGroup())
    assert((button:GetAttribute("macrotext") ~= nil) == (expectedUnit ~= nil))
    checkSize()
end
local function click(expectedTarget, shouldTarget)
    local before = targets
    if button:IsVisible() then
        button:GetScript("PreClick")(button, "LeftButton", false)
        SecureActionButton_OnClick(button, "LeftButton", false)
    end
    assert(targets == before + (shouldTarget and 1 or 0))
    assert(player.target == expectedTarget)
end

local mobA, mobB = { hostile = true }, { hostile = true }
local healer = { name = "Healer", role = "HEALER" }
local tankA = { name = "Tank A", role = "TANK" }
local tankB = { name = "Tank B", role = "TANK", target = mobB }
refresh(nil)                                      -- solo
inCombat, mode, roster = true, "party", { healer }
refresh(nil)                                      -- joins a group with no tank
roster[2] = tankA
refresh("party2")
click(nil, false)                                 -- no target
tankA.target = mobA
click(mobA, true)
tankA.target = healer
click(mobA, false)                                -- a friendly target preserves selection
tankA.target = mobB
click(mobB, true)                                 -- same roster, different enemy
inCombat = false
resize(384, 108)                                  -- visible card and its click surface
inCombat = true
player.role = "TANK"
refresh("player")                                 -- player is first in party order
click(mobB, true)
mode, roster = "raid", { healer, tankB, player, tankA }
refresh("raid2")                                  -- only the first of three tanks is bound
click(mobB, true)
roster = { healer, tankA, player }
tankA.target = mobA
refresh("raid2")                                  -- same slot, new character and enemy
click(mobA, true)
tankA.role = "DAMAGER"
refresh("raid3")                                  -- role change with different slot
click(mobA, true)
player.role = "HEALER"
refresh(nil)
click(mobA, false)
mode, roster = "solo", {}
refresh(nil)
inCombat = false
resize(272, 84)                                   -- resize before the next tank exists
mode, roster = "party", { healer, tankB }
refresh("party2")
click(mobB, true)

-- The two characters share a first name. The manually selected member has no
-- native tank role. A new occupant of their slot must never receive their binding.
local oak = { name = "Éloi", surname = "Chêne", raidName = "Éloi Chêne", role = "TANK", target = mobB }
local ash = { name = "Éloi", surname = "Frêne", raidName = "Éloi Frêne", role = "NONE", target = mobA }
local elm = { name = "Lise", surname = "Orme", raidName = "Lise Orme", role = "TANK", target = mobB }
roster = { oak, ash, elm }
assert(ns.ApplyTankSelection(header, "Éloi Frêne"))
assert(button:GetAttribute("unit") == "party2")    -- changes immediately without a roster event
click(mobA, true)
inCombat = true
assert(not ns.ApplyTankSelection(header, "Lise Orme"))
roster = { ash, oak }
refresh("party1")
click(mobA, true)
roster = { oak, elm }
refresh(nil)
click(mobA, false)
mode, roster = "raid", { oak, elm, ash }
refresh("raid3")
for _, spelling in ipairs({ "Éloi-Frêne", "Éloi_Frêne", "Éloi Frêne" }) do
    ash.raidName = spelling
    refresh("raid3")
    click(mobA, true)
end
ash.raidName = "Éloi"                             -- incomplete roster identity
refresh(nil)
click(mobA, false)
ash.raidName = "Éloi Frêne"
inCombat = false
assert(ns.ApplyTankSelection(header, nil, { ["Éloi Chêne"] = true }))
refresh("raid2")                                  -- forced healer oak is excluded
click(mobB, true)
roster = { oak, ash }
refresh(nil)
inCombat = true
ash.role = "TANK"                                 -- newly assigned tank during combat
refresh("raid2")
click(mobA, true)
ash.role = "HEALER"
refresh(nil)                                      -- a healer must not remain a candidate
roster = { oak, elm, ash }
refresh("raid2")                                  -- a tank arriving during combat
roster = { elm, ash, oak }
refresh("raid1", true)                            -- exclusions follow the character too
roster = { oak, ash }
refresh(nil)
inCombat = false
assert(ns.ApplyTankSelection(header, "Éloi"))
refresh(nil)                                      -- a first name alone is ambiguous
assert(ns.ApplyTankSelection(header, "Éloi Frêne,Lise Orme"))
refresh(nil)                                      -- saved data cannot expand the allowlist
assert(ns.ApplyTankSelection(header, nil))
refresh("raid1")                                  -- restore automatic native roles
click(mobB, true)

-- In a raid the most recently selected available manual tank wins. In a
-- party the primary's absence leaves the card empty even if an alternate
-- or a native tank is present. Conversion can happen under lockdown.
local manualOrder = { "Éloi Chêne", "Lise Orme", "Éloi Frêne" }
assert(ns.ApplyTankSelection(header, "Éloi Chêne", nil, manualOrder))
roster = { ash, elm, oak }
refresh("raid3")
inCombat = true
roster = { ash, elm }
refresh("raid2", true)                            -- priority beats the lower raid slot
click(mobB, true)
mode = "party"
refresh(nil)
click(mobB, false)
roster = { ash, oak }
refresh("party2")
mode = "raid"
refresh("raid2", true)
roster = { ash, healer }
refresh("raid1")
click(mobA, true)
roster = { tankB, healer }
refresh(nil)                                      -- native tank is not a manual fallback
click(mobA, false)
inCombat = false
roster = { oak, elm, ash }
assert(ns.ApplyTankSelection(header, "Éloi Frêne", nil, { "Éloi Chêne", "Lise Orme" }))
refresh("raid3")                                  -- new primary; fourth argument may omit it
assert(ns.ApplyTankSelection(header, nil, { ["Éloi Chêne"] = true, ["Lise Orme"] = true }))
refresh(nil)                                      -- both forced heal and forced DPS excluded
ash.role = "TANK"
refresh("raid3")

-- Elm is always a manual healer/DPS. Oak is a secondary manual raid healer:
-- in a party its native tank role becomes eligible again without insecure writes.
roster = { elm, oak, ash }
assert(ns.ApplyTankSelection(header, nil, { ["Lise Orme"] = true }, nil, { ["Éloi Chêne"] = true }))
refresh("raid3")
inCombat, mode = true, "party"
refresh("party2", true)
click(mobB, true)
mode = "raid"
refresh("raid3")
click(mobA, true)
inCombat = false

local excluded = {}
roster = {}
for i = 1, 40 do
    local surname = "Sur" .. i
    local fullName = "Jade " .. surname
    roster[i] = { name = "Jade", surname = surname, raidName = fullName, role = "TANK", target = mobA }
    if i < 40 then excluded[fullName] = true end
end
assert(ns.ApplyTankSelection(header, nil, excluded))
refresh("raid40", true)                           -- works at the end of a full raid
click(mobA, true)
inCombat, roster = true, {}
refresh(nil, true)                                -- all headers shrink to zero
assert(not button:GetAttribute("macrotext"))
click(mobA, false)

-- Only exclusion feeds can match a partial name. A complete homonym remains
-- eligible; a placeholder cannot displace a known tank pending a name update.
inCombat = false
ash.role, oak.role, elm.role = "TANK", "TANK", "TANK"
roster = { oak, ash, elm }
ns.ApplyTankSelection(header, nil, { ["Éloi Chêne"] = true })
refresh("raid2")
inCombat = true
for _, partial in ipairs({ "Éloi", UNKNOWN, UNKNOWNOBJECT }) do
    oak.raidName = partial
    dispatch("UNIT_NAME_UPDATE")
    assert(ns.GetExcludedTankSlots(header).raid1 and ns.GetTankUnit(header) == "raid2")
    click(mobA, true)
end
oak.raidName = "Éloi Chêne"
mode, oak.surname, ash.surname = "party", nil, nil
refresh("party3")
ash.surname = "Frêne"
dispatch("UNIT_NAME_UPDATE")
assert(ns.GetTankUnit(header) == "party2")
oak.surname = "Chêne"

-- The native group header ignores a role-only event. A hardware click (even
-- with no previous tank) and physical mouse entry refresh it before use.
inCombat, mode, roster = false, "raid", { oak, elm }
ns.ApplyTankSelection(header, nil)
oak.role, elm.role = "DAMAGER", "HEALER"
refresh(nil)
inCombat, elm.role = true, "TANK"
dispatch("ROLE_CHANGED_INFORM")
assert(ns.GetTankUnit(header) == nil and button:IsVisible())
local sequence = button:GetAttribute("roleRefreshSequence") or 0
click(mobB, true)
assert(ns.GetTankUnit(header) == "raid2" and button:GetAttribute("roleRefreshSequence") > sequence)
oak.role, elm.role = "TANK", "HEALER"
dispatch("PLAYER_ROLES_ASSIGNED")
button:GetScript("OnEnter")(button, true)
assert(ns.GetTankUnit(header) == "raid1")
oak.role = "HEALER"
dispatch("ROLE_CHANGED_INFORM")
click(mobB, false)
assert(not button:GetAttribute("macrotext") and not ns.GetTankUnit(header))

-- Every historical name remains usable for arrivals during combat, including
-- names well beyond one native strsplit and alternates in different segments.
local history, manyDps = {}, {}
for i = 1, 3000 do
    local name = "Lise Mémoire" .. i
    history[i], manyDps[name] = name, true
end
local function historical(i, target)
    return { name = "Lise", surname = "Mémoire" .. i, raidName = history[i], role = "TANK", target = target }
end
inCombat, roster, oak.role = false, {}, "TANK"
ns.ApplyTankSelection(header, nil, manyDps)
inCombat, roster = true, { historical(3000, mobA), historical(27, mobA), oak }
refresh("raid3", true)
local excludedSlots = ns.GetExcludedTankSlots(header)
assert(excludedSlots.raid1 and excludedSlots.raid2 and not excludedSlots.raid3)
click(mobB, true)
inCombat = false
ns.ApplyTankSelection(header, "Absent Tank", nil, history)
refresh("raid2") -- #27 outranks #3000, irrespective of their raid positions
inCombat, roster = true, { historical(3000, mobA), oak }
refresh("raid1")
click(mobA, true)
mode = "party"
refresh(nil)
click(mobA, false)
inCombat, mode = false, "raid"
ns.ApplyTankSelection(header, nil, { ["Éloi Chêne"] = true })
refresh("raid1") -- retired segments and previous alternate priorities are ignored
assert(largestSplit <= 128, "unbounded native nameList")
print("OK: secure target, partial-name exclusions, role-only mouse refresh, 3000 historical roles and raid priority")
