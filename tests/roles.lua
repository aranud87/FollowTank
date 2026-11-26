-- Run at the repository root with Lua 5.1 and the Forever client's exported Interface/AddOns:
-- lua tests/roles.lua "path/to/BlizzardInterfaceCode/Interface/AddOns"
-- Use Blizzard's Camelot name helpers unchanged. The roster and combat state are fixtures.
local source = assert(arg[1], "Expected the path to the Forever UI's exported Interface/AddOns")
Constants = { CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " " } }
strmatch = string.match
dofile(source .. "/Blizzard_FrameXMLUtil/Camelot/NameUtil.lua")

local player = { first = "Tess", last = "Moon", role = "DAMAGER" }
local oaks = { first = "Alex", last = "Oaks", role = "TANK" }
local reed = { first = "Alex", last = "Reed", role = "DAMAGER" }
local lake = { first = "Mara", last = "Lake", role = "HEALER" }
local pine = { first = "Noa", last = "Pine", role = "HEALER" }
local guest = { first = "Iris", last = "Fern", role = "TANK" }
local pet = { first = "Cat", last = "Pet", role = "NONE", pet = true }
local mode, roster, inCombat = "party", { oaks, reed, lake }, false
local aliases = { target = reed, nameplate1 = oaks, focus = guest, pet = pet }
local secret = {}
local restrictedIndex = {}

local function resolve(unit)
    assert(unit ~= secret, "restricted unit token reached a unit query")
    if unit == "player" then return player end
    if aliases[unit] then return aliases[unit] end
    local kind, i = unit:match("^(%a+)(%d+)$")
    if kind == mode then return roster[tonumber(i)] end
end

local function rosterIndex(member)
    for i, entry in ipairs(roster) do
        if entry == member then return i end
    end
end

function IsInGroup() return mode ~= "solo" end
function IsInRaid() return mode == "raid" end
function InCombatLockdown() return inCombat end
function canaccessvalue(value) return value ~= secret end
function UnitIsPlayer(unit)
    local member = resolve(unit)
    return member ~= nil and not member.pet
end
function UnitInParty(unit)
    return mode == "party" and (unit == "player" or rosterIndex(resolve(unit)) ~= nil)
end
function UnitInRaid(unit)
    if restrictedIndex[unit] then return secret end
    if mode == "raid" then return rosterIndex(resolve(unit)) end
end
function UnitNameUnmodified(unit)
    local member = assert(resolve(unit))
    return member.first, member.last
end
UnitName = UnitNameUnmodified
function UnitExists(unit) return resolve(unit) ~= nil end
function GetNumGroupMembers() return #roster + (mode == "party" and 1 or 0) end
function GetNumSubgroupMembers() return mode == "party" and #roster or 0 end
function GetRaidRosterInfo(index)
    local member = assert(roster[index])
    return member.first, 0, 1, 60, "Warrior", "WARRIOR", nil, true, false, member.raidRole,
        false, member.assigned
end
function UnitGroupRolesAssigned(unit) return assert(resolve(unit)).role end
function CopyTable(values)
    local result = {}
    for k, v in pairs(values) do result[k] = type(v) == "table" and CopyTable(v) or v end
    return result
end

local output, notices = print, {}
function print(message) notices[#notices + 1] = message end

local function login(saved)
    FollowTankCharacterDB = saved
    local ns = { T = function(key) assert(key == "ROLE_AFTER_COMBAT"); return key end }
    assert(loadfile("Roles.lua"))("FollowTank", ns)
    ns.InitializeRoles()
    return ns
end

local ns = login({})
local oaksKey, reedKey, lakeKey = "Alex Oaks", "Alex Reed", "Mara Lake"
assert(ns.GetMemberKey("player") == "Tess Moon")
assert(ns.GetMemberKey("party1") == oaksKey and ns.GetMemberKey("target") == reedKey)
assert(ns.GetMemberKey("nameplate1") == oaksKey)
assert(ns.GetMemberKey("focus") == nil and ns.GetDisplayRole("pet") == nil)
assert(ns.GetMemberKey(secret) == nil and ns.GetDisplayRole(secret) == nil)
assert(ns.GetPinnedTank() == nil and ns.GetRoleChoice(oaksKey) == "AUTO")
assert(ns.GetDisplayRole("party1") == "TANK" and ns.GetDisplayRole("party3") == "HEALER")

-- Partial or restricted names cannot match a same-first-name manual preference.
ns.SetRoleChoice(reedKey, "TANK")
for _, invalid in ipairs({ false, "", secret }) do
    reed.last = invalid or nil
    assert(ns.GetMemberKey("target") == nil)
    assert(ns.GetDisplayRole("target") == "DAMAGER")
end
reed.first, reed.last = secret, "Reed"
assert(ns.GetMemberKey("target") == nil)
reed.first, reed.role = "Alex", secret
assert(ns.GetDisplayRole("target") == "TANK")
ns.SetRoleChoice(reedKey, "AUTO")
assert(ns.GetDisplayRole("target") == nil)
reed.role = "DAMAGER"
for _, invalid in ipairs({ "Alex", "Alex ", "Alex Oaks,Alex Reed", "|Hplayer:Alex Oaks" }) do
    ns.SetRoleChoice(invalid, "TANK")
    assert(ns.GetPinnedTank() == nil)
end

local playerKey, pineKey = "Tess Moon", "Noa Pine"

local function checkOrder(actual, ...)
    local expected = { ... }
    assert(#actual == #expected, "unexpected number of ranked players")
    for i, key in ipairs(expected) do assert(actual[i] == key, "unexpected priority for " .. key) end
end

local function checkExclusions(always, raidOnly)
    local base, extra = ns.GetTankExclusions()
    for name in pairs(base) do assert(always[name], "unexpected general exclusion: " .. name) end
    for name in pairs(always) do assert(base[name], "missing general exclusion: " .. name) end
    for name in pairs(extra) do assert(raidOnly[name], "unexpected raid exclusion: " .. name) end
    for name in pairs(raidOnly) do assert(extra[name], "missing raid exclusion: " .. name) end
end

-- The five-player frame and markers use one effective tank and healer each.
-- Duplicate native roles resolve to the player first, then party1..party4.
roster = { oaks, reed, lake, pine }
player.role, reed.role = "TANK", "TANK"
assert(ns.GetDisplayRole("player") == "TANK" and ns.GetDisplayRole("nameplate1") ~= "TANK")
assert(ns.GetDisplayRole("target") ~= "TANK")
assert(ns.GetDisplayRole("party3") == "HEALER" and ns.GetDisplayRole("party4") ~= "HEALER")
ns.SetRoleChoice(playerKey, "DAMAGER")
assert(ns.GetRoleChoice(playerKey) == "DAMAGER" and ns.GetDisplayRole("player") == "DAMAGER")
assert(ns.GetDisplayRole("nameplate1") == "TANK" and ns.GetDisplayRole("target") ~= "TANK")
ns.SetRoleChoice(oaksKey, "HEALER")
assert(ns.GetDisplayRole("party1") == "HEALER" and ns.GetDisplayRole("party3") ~= "HEALER")
assert(ns.GetDisplayRole("party2") == "TANK" and oaks.role == "TANK")
checkExclusions({ [playerKey] = true, [oaksKey] = true }, {})
ns.SetRoleChoice(lakeKey, "HEALER")
assert(ns.GetRoleChoice(oaksKey) == "AUTO" and ns.GetDisplayRole("party1") == "TANK")
ns.SetRoleChoice(oaksKey, "TANK")
ns.SetRoleChoice(reedKey, "TANK")
assert(ns.GetPinnedTank() == reedKey and ns.GetRoleChoice(oaksKey) == "AUTO")
assert(ns.GetDisplayRole("party1") ~= "TANK" and ns.GetDisplayRole("target") == "TANK")

-- Each missing primary reserves its role, even in the presence of native alternatives.
roster = { oaks, pine }
assert(ns.GetPinnedTank() == reedKey and ns.GetRoleChoice(lakeKey) == "HEALER")
assert(ns.GetDisplayRole("target") == nil)
assert(ns.GetDisplayRole("party1") ~= "TANK" and ns.GetDisplayRole("party2") ~= "HEALER")
mode = "solo"
assert(ns.GetMemberKey("player") == nil and ns.GetDisplayRole("player") == nil)
assert(ns.GetDisplayRole("nameplate1") == nil and ns.GetPinnedTank() == reedKey)

mode, roster = "raid", { player, reed, lake, oaks, pine }
player.role, reed.role = "DAMAGER", "DAMAGER"
ns = login({})
restrictedIndex.nameplate1 = true
assert(ns.GetMemberKey("nameplate1") == nil and ns.GetDisplayRole("nameplate1") == nil)
restrictedIndex.nameplate1 = nil
ns.SetRoleChoice(oaksKey, "TANK")
ns.SetRoleChoice(reedKey, "TANK")
checkOrder(ns.GetTankChoices(), reedKey, oaksKey)
assert(ns.GetPinnedTank() == reedKey and ns.GetDisplayRole("raid4") == "TANK")
ns.SetRoleChoice(oaksKey, "TANK") -- clicking a checked secondary promotes it
checkOrder(ns.GetTankChoices(), oaksKey, reedKey)
assert(ns.GetPinnedTank() == oaksKey and ns.GetDisplayRole("target") == "TANK")
ns.SetRoleChoice(lakeKey, "HEALER")
ns.SetRoleChoice(pineKey, "HEALER")
checkExclusions({ [pineKey] = true }, { [lakeKey] = true })
assert(ns.GetDisplayRole("raid3") == "HEALER" and ns.GetDisplayRole("raid5") == "HEALER")
roster = { player, reed, lake, pine }
assert(ns.GetPinnedTank() == oaksKey and ns.GetDisplayRole("raid2") == "TANK")
checkOrder(ns.GetTankChoices(), oaksKey, reedKey)

-- Converting to a party temporarily deactivates secondary manual assignments.
-- Choosing Auto or DPS there must also remove the assignment from the raid list.
mode, roster = "party", { oaks, reed, lake, pine }
assert(ns.GetRoleChoice(reedKey) == "AUTO" and ns.GetRoleChoice(lakeKey) == "AUTO")
assert(ns.GetDisplayRole("target") ~= "TANK" and ns.GetDisplayRole("party3") ~= "HEALER")
assert(ns.GetDisplayRole("party1") == "TANK" and ns.GetDisplayRole("party4") == "HEALER")
ns.SetRoleChoice(reedKey, "AUTO")
ns.SetRoleChoice(lakeKey, "DAMAGER")
mode, roster = "raid", { player, reed, lake, oaks, pine }
checkOrder(ns.GetTankChoices(), oaksKey)
checkExclusions({ [pineKey] = true, [lakeKey] = true }, {})
assert(ns.GetRoleChoice(reedKey) == "AUTO" and ns.GetDisplayRole("raid3") == "DAMAGER")
ns.SetRoleChoice(lakeKey, "AUTO")
assert(ns.GetRoleChoice(lakeKey) == "AUTO")
checkExclusions({ [pineKey] = true }, {})

-- A new party assignment replaces the whole ranked list for that role.
ns.SetRoleChoice(reedKey, "TANK")
ns.SetRoleChoice(lakeKey, "HEALER")
mode, roster = "party", { oaks, reed, lake, pine }
ns.SetRoleChoice(playerKey, "TANK")
ns.SetRoleChoice(reedKey, "HEALER")
mode, roster = "raid", { player, reed, lake, oaks, pine }
checkOrder(ns.GetTankChoices(), playerKey)
checkExclusions({ [reedKey] = true }, {})
assert(ns.GetRoleChoice(oaksKey) == "AUTO" and ns.GetRoleChoice(lakeKey) == "AUTO")

local firstCharacter = { language = "frFR" }
ns = login(firstCharacter)
ns.SetRoleChoice(oaksKey, "TANK")
ns.SetRoleChoice(reedKey, "TANK")
ns.SetRoleChoice(lakeKey, "HEALER")
ns.SetRoleChoice(pineKey, "HEALER")
local updates, priorNotices = 0, #notices
ns.OnRolesChanged(function()
    assert(not inCombat, "applied roles changed during combat")
    updates = updates + 1
end)
inCombat = true
ns.SetRoleChoice(oaksKey, "DAMAGER")
ns.SetRoleChoice(reedKey, "HEALER")
ns.SetRoleChoice(lakeKey, "TANK")
ns.SetRoleChoice(pineKey, "TANK")
ns.SetRoleChoice(lakeKey, "TANK")
assert(ns.GetRoleChoice(oaksKey) == "DAMAGER" and ns.GetRoleChoice(reedKey) == "HEALER")
assert(#notices > priorNotices)
ns.ApplyPendingRoles()
checkOrder(ns.GetTankChoices(), reedKey, oaksKey)
checkExclusions({ [pineKey] = true }, { [lakeKey] = true })
assert(ns.GetPinnedTank() == reedKey and ns.GetDisplayRole("raid2") == "TANK")
assert(ns.GetDisplayRole("raid4") == "TANK" and ns.GetDisplayRole("raid3") == "HEALER" and updates == 0)
inCombat = false
ns.ApplyPendingRoles() -- Core's PLAYER_REGEN_ENABLED handler
checkOrder(ns.GetTankChoices(), lakeKey, pineKey)
checkExclusions({ [oaksKey] = true, [reedKey] = true }, {})
assert(ns.GetPinnedTank() == lakeKey and ns.GetDisplayRole("raid3") == "TANK")
assert(ns.GetDisplayRole("raid2") == "HEALER" and ns.GetDisplayRole("raid4") == "DAMAGER")
ns.ApplyPendingRoles()
assert(updates == 1)

-- Character saves are independent; a reload preserves the raid priority as well as DPS.
ns = login(firstCharacter)
assert(firstCharacter.language == "frFR" and ns.GetPinnedTank() == lakeKey)
checkOrder(ns.GetTankChoices(), lakeKey, pineKey)
assert(ns.GetRoleChoice(oaksKey) == "DAMAGER")
local secondCharacter = { language = "enUS" }
ns = login(secondCharacter)
assert(ns.GetPinnedTank() == nil and ns.GetDisplayRole("raid4") == "TANK")
ns.SetRoleChoice(reedKey, "TANK")
ns = login(firstCharacter)
assert(secondCharacter.roles.tanks[1] == reedKey and ns.GetPinnedTank() == lakeKey)

-- /ft auto clears every manual tank even if both have left. Other roles survive.
roster = { player, reed, oaks }
inCombat = true
ns.ClearTankChoice()
assert(ns.GetPinnedTank() == lakeKey)
assert(ns.GetRoleChoice(lakeKey) == "AUTO" and ns.GetRoleChoice(pineKey) == "AUTO")
inCombat = false
ns.ApplyPendingRoles()
checkOrder(ns.GetTankChoices())
assert(ns.GetPinnedTank() == nil)
ns.ClearTankChoice()
checkExclusions({ [oaksKey] = true, [reedKey] = true }, {})

-- v0.3 -> v0.4: the visible healer stays usable; absent names receive stable priorities.
local legacy = { language = "frFR", roles = { tank = oaksKey, healers = {
    [oaksKey] = true, [playerKey] = true, [reedKey] = true, [pineKey] = true, [lakeKey] = true,
    ["Alex"] = true, ["Unknown Hero"] = "yes",
} } }
ns = login(legacy)
checkOrder(legacy.roles.tanks, oaksKey)
checkOrder(legacy.roles.healers, reedKey, playerKey, lakeKey, pineKey)
assert(type(legacy.roles.dps) == "table" and next(legacy.roles.dps) == nil)
checkExclusions({ [reedKey] = true }, { [playerKey] = true, [lakeKey] = true, [pineKey] = true })
ns = login(legacy)
checkOrder(legacy.roles.healers, reedKey, playerKey, lakeKey, pineKey)

-- The read-only preview uses the same slot order and role columns as the
-- native header. An unreadable earlier slot can change which tank comes first.
local function preview(excluded, expected, checking)
    local unit, pending = ns.GetNativeTankForDisplay(excluded)
    assert(unit == expected and (not not pending) == checking, "wrong native tank or certainty")
end
mode, roster = "party", { oaks, reed, lake, pine }
player.role, oaks.role, reed.role, lake.role, pine.role = "TANK", "TANK", "HEALER", "DAMAGER", "TANK"
preview({}, "player", false)
preview({ player = true }, "party1", false)
preview({ player = true, party1 = true }, "party4", false)
preview({ player = true, party1 = true, party4 = true }, nil, false)
player.role = secret
preview({}, nil, true)
preview({ player = true }, "party1", false)
player.role, oaks.first = "DAMAGER", secret
preview({}, nil, true)
oaks.first = "Alex"

-- Realistic MAINTANK is not the TANK filter. Test an exact TANK in the 10th
-- column independently of the combat assignment in the 12th; party roles differ.
mode, roster = "raid", { oaks, reed, lake }
oaks.raidRole, oaks.assigned = "MAINTANK", "DAMAGER"
reed.raidRole, reed.assigned = "TANK", "HEALER"
lake.raidRole, lake.assigned = "MAINASSIST", "TANK"
preview({}, "raid2", false)
preview({ raid2 = true }, "raid3", false)
preview({ raid2 = true, raid3 = true }, nil, false)
oaks.raidRole = secret
preview({}, nil, true)
preview({ raid1 = true }, "raid2", false)
oaks.raidRole, oaks.assigned = nil, secret
preview({}, nil, true)
oaks.assigned, oaks.first = "DAMAGER", secret
preview({}, nil, true)

-- Exercise the registered chat command while all the saved people are absent.
-- Only the editor widgets are fixtures; parsing, saved preferences and the
-- combat queue run through the same methods as the portrait menu.
mode, roster, inCombat = "solo", {}, false
local accentedDps, accentedHealer = "Éloïse Chêne", "Éloïse Frêne"
local offline = { roles = {
    tanks = { lakeKey, pineKey },
    healers = { reedKey, accentedHealer },
    dps = { [accentedDps] = true, [oaksKey] = true },
} }
ns = login(offline)
assert(loadfile("Translations.lua"))("FollowTank", ns)
function ns.T(key) return assert(ns.translations.frFR[key]) end
for locale, pack in pairs(ns.translations) do
    assert(pack.COMMAND_HELP:match("/ft auto <[^>]+>"), locale .. ": missing named reset help")
end
local function noop() end
local widget = setmetatable({}, { __index = function() return noop end })
function widget:CreateFontString() return self end
function widget:GetFontString() return self end
function widget:GetUnboundedStringWidth() return 40 end
function CreateFrame() return widget end
GameTooltip = { IsOwned = function() return false end }
function strtrim(text) return text:match("^%s*(.-)%s*$") end
ns.OnLanguageChanged = noop
SlashCmdList = {}
assert(loadfile("Editor.lua"))("FollowTank", ns)
ns.CreateEditor({ locked = true }, noop)
local command = assert(SlashCmdList.FOLLOWTANK)
local original = offline.roles
for _, text in ipairs({ "auto Éloïse", "auto éloïse chêne", "auto Éloïse Chêne,Alex Oaks" }) do
    command(text)
    assert(offline.roles == original and notices[#notices]:find(ns.T("COMMAND_HELP"), 1, true))
end
command("  AUTO   " .. accentedHealer .. "  ")
checkOrder(offline.roles.healers, reedKey)
assert(offline.roles.dps[accentedDps] and offline.roles.dps[oaksKey])
command("auto " .. pineKey)
checkOrder(offline.roles.tanks, lakeKey)
inCombat = true
command("auto " .. accentedDps)
assert(not offline.roles.dps[accentedDps] and ns.GetTankExclusions()[accentedDps])
assert(offline.roles.dps[oaksKey] and offline.roles.healers[1] == reedKey)
inCombat = false
ns.ApplyPendingRoles()
assert(not ns.GetTankExclusions()[accentedDps])
command("auto")
checkOrder(offline.roles.tanks)
checkOrder(offline.roles.healers, reedKey)
assert(offline.roles.dps[oaksKey])

-- The mouse menu groups complete saved identities without inspecting the
-- applied secure state or changing the manually ranked lists.
local function checkEntries(entries, ...)
    local labels = {}
    for i, entry in ipairs(entries) do labels[i] = entry.role .. " " .. entry.name end
    checkOrder(labels, ...)
end
local longFirst, longLast = string.rep("A", 24), string.rep("B", 23)
local longMember = { first = longFirst, last = longLast .. "C", role = "NONE" }
local longName, similar = longFirst .. " " .. longLast .. "C", longFirst .. " " .. longLast .. "D"
assert(#longName == 49 and #similar == 49)
oaks.first = "Alex"
mode, roster = "party", { longMember, oaks, reed }
ns = login({ roles = {
    tanks = { similar, longName }, healers = { playerKey, reedKey },
    dps = { [oaksKey] = true, [pineKey] = true, ["Aria Vale"] = true },
} })
local group, others = ns.GetSavedRoleEntries()
checkEntries(group, "TANK " .. longName, "HEALER " .. playerKey, "HEALER " .. reedKey, "DAMAGER " .. oaksKey)
checkEntries(others, "TANK " .. similar, "DAMAGER Aria Vale", "DAMAGER " .. pineKey)
inCombat = true
assert(ns.SetRoleChoice(similar, "AUTO"))
assert(ns.GetPinnedTank() == similar)
mode, roster = "raid", { longMember, player }
group, others = ns.GetSavedRoleEntries()
checkEntries(group, "TANK " .. longName, "HEALER " .. playerKey)
checkEntries(others, "DAMAGER " .. oaksKey, "HEALER " .. reedKey, "DAMAGER Aria Vale", "DAMAGER " .. pineKey)
longMember.last = secret
group, others = ns.GetSavedRoleEntries()
checkEntries(group, "HEALER " .. playerKey)
assert(others[1].name == longName and others[1].role == "TANK")
mode, roster, inCombat = "solo", {}, false
ns.ApplyPendingRoles()
assert(ns.GetPinnedTank() == longName)
group, others = ns.GetSavedRoleEntries()
assert(#group == 0 and #others == 6)
ns = login({})
group, others = ns.GetSavedRoleEntries()
assert(#group == 0 and #others == 0)

print = output
print("Role tests passed (party/raid priority, native previews, DPS, migration, combat queue and character saves)")
