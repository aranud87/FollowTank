-- Run from the add-on directory with Lua 5.1.
local hooks, roles = {}, {}
local members = { player = "Me-Home", party1 = "Alex-A", raid2 = "Alex-B" }
local secretContext = {}
function canaccesstable(value) return value ~= secretContext end
function issecretvalue(value) return value == "secret token" end
Menu = { ModifyMenu = function(tag, callback) hooks[tag] = callback end }

local ns = {
    GetMemberKey = function(unit)
        assert(type(unit) == "string" and unit ~= "" and not issecretvalue(unit))
        return members[unit]
    end,
    GetRoleChoice = function(key) return roles[key] or "AUTO" end,
    SetRoleChoice = function(key, role) roles[key] = role end,
}
assert(loadfile("Translations.lua"))("FollowTank", ns)
for locale, labels in pairs(ns.translations) do
    local dps = labels.ROLE_DAMAGER
    assert(type(dps) == "string" and dps ~= "" and dps ~= labels.ROLE_AUTO
        and dps ~= labels.ROLE_TANK and dps ~= labels.ROLE_HEALER, locale)
end
function ns.T(key) return assert(ns.translations.frFR[key]) end
assert(loadfile("UnitMenu.lua"))("FollowTank", ns)
ns.RegisterUnitMenus()

local roleOrder = { "AUTO", "TANK", "HEALER", "DAMAGER" }
local frenchLabels = { AUTO = "Automatique", TANK = "Tank", HEALER = "Heal", DAMAGER = "DPS" }
local function open(menu, context)
    local choices, count = nil, 0
    local function add(_, text, selected, choose, value)
        count = count + 1
        assert(value == roleOrder[count] and text == frenchLabels[value])
        choices[value] = {
            marked = function() return selected(value) end,
            click = function() choose(value) end,
        }
    end
    local root = {
        QueueDivider = function() end,
        CreateButton = function(_, text)
            assert(text == "FollowTank" and not choices)
            choices = {}
            return { CreateRadio = add }
        end,
    }
    hooks["MENU_UNIT_" .. menu](nil, root, context)
    assert(not choices or count == #roleOrder)
    return choices
end

local function checkSelection(choices, role)
    for _, option in ipairs(roleOrder) do
        assert(choices[option].marked() == (option == role), option)
    end
end

members.target, members.focus = members.party1, members.raid2
for menu, token in pairs({
    SELF = "player", PARTY = "party1", RAID = "raid2",
    RAID_PLAYER = "target", PLAYER = "target", FOCUS = "focus",
}) do
    local choices = assert(open(menu, {unit = token}))
    checkSelection(choices, "AUTO")
end
assert(not open("PARTY", nil))
assert(not open("PARTY", {name = "Alex"}))
assert(not open("PARTY", {unit = ""}))
assert(not open("FOCUS", {unit = "secret token"}))
assert(not open("RAID", secretContext))
assert(not open("PLAYER", {unit = "outsider"}))

local choices = assert(open("RAID_PLAYER", {unit = "target"}))
choices.TANK.click()
checkSelection(choices, "TANK")
choices.HEALER.click()
checkSelection(choices, "HEALER")
choices.DAMAGER.click()
checkSelection(choices, "DAMAGER")
checkSelection(assert(open("PARTY", {unit = "party1"})), "DAMAGER")
members.target = members.raid2
choices.AUTO.click()
assert(roles["Alex-A"] == "DAMAGER" and roles["Alex-B"] == nil)
open("PARTY", {unit = "party1"}).HEALER.click()
choices.DAMAGER.click()
assert(roles["Alex-A"] == "HEALER" and roles["Alex-B"] == nil)
members.target = nil
choices.TANK.click()
assert(roles["Alex-A"] == "HEALER")
choices = assert(open("PARTY", {unit = "party1"}))
choices.DAMAGER.click()
choices.AUTO.click()
checkSelection(choices, "AUTO")
members.player = nil
assert(not open("SELF", {unit = "player"}))
print("Unit menu checks passed")
