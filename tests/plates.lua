-- From the repository root: lua tests/plates.lua (Lua 5.1).
local frames, plates, members, deferred = {}, {}, {}, {}
local grouped, reads, resizes, scans = true, 0, 0, 0
local Widget = {}
Widget.__index = Widget

-- Any widget operation on a forbidden plate or its descendants fails the test.
local function writable(widget)
    assert(not (widget.ownerPlate and widget.ownerPlate.forbidden), "access to a forbidden plate")
end
function CreateFrame(_, _, parent)
    if parent then writable(parent) end
    local frame = setmetatable({ events = {}, layers = {}, shown = true, ownerPlate = parent }, Widget)
    frames[#frames + 1] = frame
    if parent then
        assert(not parent.marker, "two markers created on the same plate")
        parent.marker = frame
    end
    return frame
end
function Widget:CreateTexture(_, layer)
    writable(self)
    local texture = setmetatable({ ownerPlate = self.ownerPlate }, Widget)
    self.layers[layer] = texture
    return texture
end
function Widget:SetSize(w, h) writable(self); self.w, self.h = w, h; resizes = resizes + 1 end
function Widget:SetScript(name, fn) writable(self); self[name] = fn end
function Widget:RegisterEvent(event) writable(self); self.events[event] = true end
function Widget:RegisterUnitEvent(event, unit) writable(self); self.events[event] = unit end
function Widget:UnregisterAllEvents() writable(self); self.events = {} end
function Widget:EnableMouse(on) writable(self); self.mouse = on end
function Widget:SetShown(on) writable(self); self.shown = on end
function Widget:Hide() self:SetShown(false) end
function Widget:Show() self:SetShown(true) end
function Widget:SetAtlas(atlas) writable(self); self.atlas = atlas end
function Widget:SetRadialProgressBarPercent(value) writable(self); self.fraction = value end
Widget.SetTexture, Widget.SetVertexColor, Widget.SetPoint = writable, writable, writable

local function newPlate()
    local plate = { IsForbidden = function(self) return self.forbidden end,
        GetUnit = function(self) writable(self); return self.unit end }
    plate.ownerPlate = plate
    plates[#plates + 1] = plate
    return plate
end
local function assign(plate, unit, role)
    plate.unit = unit
    members[unit] = { role = role, plate = plate, friendly = true, hp = 0.8, mana = 0.6 }
end
local function fire(event, unit)
    for i = 1, #frames do
        local f = frames[i]
        if f.events[event] == true or (unit and f.events[event] == unit) then
            f:OnEvent(event, unit)
        end
    end
end
C_NamePlate = {
    GetNamePlates = function() scans = scans + 1; return plates end,
    GetNamePlateForUnit = function(unit, includeForbidden)
        assert(not includeForbidden)
        local plate = members[unit] and members[unit].plate
        if plate and not plate.forbidden and plate.unit == unit then return plate end
    end,
}
function IsInGroup() return grouped end
function canaccessvalue() return true end
function UnitIsFriend(_, unit) return members[unit].friendly end
Enum = { PowerType = { Mana = 0 } }
local function resource(unit)
    assert(C_NamePlate.GetNamePlateForUnit(unit), "resource queried for a restricted or recycled unit")
    reads = reads + 1
    return members[unit]
end
function UnitHealthPercent(unit) return resource(unit).hp end
function UnitHasPowerType(unit, power) assert(power == 0); return resource(unit).mana ~= nil end
function UnitPowerPercent(unit, power) assert(power == 0); return resource(unit).mana end
C_Timer = { After = function(_, fn) deferred[#deferred + 1] = fn end }

FollowTankCharacterDB = { markerSize = "large" }
local ns = {
    GetDisplayRole = function(unit) return members[unit].role end,
    IsGroupPlayer = function(unit) return grouped and members[unit] and not members[unit].left end,
    OnRolesChanged = function() end,
}
assert(loadfile("Settings.lua"))("FollowTank", ns)
assert(loadfile("Plates.lua"))("FollowTank", ns)
-- tests/card.lua exercises the dropdown. Here drive its real listener through
-- the saved setting, including the restored value at PLAYER_LOGIN.
local function restore(choice)
    local previousReads = reads
    FollowTankCharacterDB.markerSize = choice
    ns.InitializeMarkerSize()
    assert(reads == previousReads, "size change queried unit resources")
end
local function checkMarker(plate, diameter, atlas, fraction)
    local marker = assert(plate.marker)
    assert(marker.shown and marker.mouse == false and marker.w == diameter and marker.h == diameter)
    for layer, original in pairs({ BACKGROUND = 32, BORDER = 32, ARTWORK = 25, OVERLAY = 19 }) do
        local region = marker.layers[layer]
        assert(region.w == diameter * original / 32 and region.w == region.h, "wrong size for " .. layer)
    end
    assert(marker.layers.OVERLAY.atlas == "UI-LFG-RoleIcon-" .. atlas)
    assert(marker.layers.BORDER.shown and marker.layers.BORDER.fraction == fraction)
end
local tank, healer, hidden, enemy = newPlate(), newPlate(), newPlate(), newPlate()
assign(tank, "nameplate1", "TANK")
assign(healer, "nameplate2", "HEALER")
assign(hidden, "nameplate3", "TANK")
assign(enemy, "nameplate4", "TANK")
hidden.forbidden, members.nameplate4.friendly = true, false
for i = 1, 4 do fire("NAME_PLATE_UNIT_ADDED", "nameplate" .. i) end
checkMarker(tank, 32, "Tank", 0.8) -- NAME_PLATE_UNIT_ADDED before PLAYER_LOGIN
checkMarker(healer, 32, "Healer", 0.6)
assert(not hidden.marker and not enemy.marker)
restore("large")
checkMarker(tank, 44, "Tank", 0.8)
checkMarker(healer, 44, "Healer", 0.6)

local later = newPlate()
assign(later, "nameplate5", "TANK")
fire("NAME_PLATE_UNIT_ADDED", "nameplate5")
checkMarker(later, 44, "Tank", 0.8)
later.unit = nil
fire("NAME_PLATE_UNIT_REMOVED", "nameplate5")
assert(not later.marker.shown and not next(later.marker.events))
restore("small")
checkMarker(tank, 24, "Tank", 0.8)
checkMarker(healer, 24, "Healer", 0.6)
assert(later.marker.w == 44, "inactive plate resized")
assign(later, "nameplate6", "HEALER")
fire("NAME_PLATE_UNIT_ADDED", "nameplate6")
checkMarker(later, 24, "Healer", 0.6)
assert(not later.marker.events.UNIT_HEALTH and later.marker.events.UNIT_POWER_UPDATE == "nameplate6")
members.nameplate1.hp, members.nameplate2.mana = 0.45, nil
fire("UNIT_HEALTH", "nameplate1")
fire("UNIT_DISPLAYPOWER", "nameplate2")
checkMarker(tank, 24, "Tank", 0.45)
assert(not healer.marker.layers.BACKGROUND.shown and not healer.marker.layers.BORDER.shown)
members.nameplate2.mana = 0.3
fire("UNIT_POWER_UPDATE", "nameplate2")
checkMarker(healer, 24, "Healer", 0.3)

fire("ADDON_RESTRICTION_STATE_CHANGED") -- lookup changes after this event
tank.forbidden = true
local before = reads
fire("UNIT_HEALTH", "nameplate1")
assert(reads == before)
restore("medium")
assert(tank.marker.w == 24, "resized a formerly accessible plate")
assert(table.remove(deferred, 1))()
assert(not hidden.marker)
checkMarker(healer, 32, "Healer", 0.3)
grouped, tank.forbidden = false, false
fire("GROUP_ROSTER_UPDATE")
assert(not tank.marker.shown and not healer.marker.shown and not later.marker.shown)
assert(not next(tank.marker.events), "retained subscriptions after a restricted plate returned in solo")
before = resizes
restore("large")
assert(resizes == before, "no active markers in solo mode")

grouped = true
assign(tank, "nameplate7", "HEALER")
fire("GROUP_ROSTER_UPDATE")
checkMarker(tank, 44, "Healer", 0.6)
assert(not tank.marker.events.UNIT_HEALTH)
tank.forbidden = true
fire("GROUP_ROSTER_UPDATE")
tank.forbidden = false
assign(tank, "nameplate8", "DAMAGER")
fire("NAME_PLATE_UNIT_ADDED", "nameplate8")
assert(not tank.marker.shown and not next(tank.marker.events), "DPS inherited a restricted marker")

local raid = {}
for i = 1, 40 do
    local unit = "nameplate" .. (i + 8)
    raid[i] = newPlate()
    assign(raid[i], unit, "DAMAGER")
    fire("NAME_PLATE_UNIT_ADDED", unit)
    members[unit].role = i == 1 and "TANK" or "HEALER"
end
before = scans
fire("UNIT_NAME_UPDATE", "target") -- not in the roster
assert(#deferred == 0)
for _, plate in ipairs(raid) do fire("UNIT_NAME_UPDATE", plate.unit) end
fire("ADDON_RESTRICTION_STATE_CHANGED")
assert(scans == before and #deferred == 1, "name burst must schedule only one roster scan")

-- Recycle one plate and restrict another before the deferred scan executes.
fire("NAME_PLATE_UNIT_REMOVED", raid[3].unit)
assign(raid[3], "nameplate49", "DAMAGER")
fire("NAME_PLATE_UNIT_ADDED", "nameplate49")
raid[4].forbidden = true
table.remove(deferred, 1)()
assert(scans == before + 1 and #deferred == 0)
checkMarker(raid[1], 44, "Tank", 0.8)
checkMarker(raid[2], 44, "Healer", 0.6)
assert(not raid[3].marker and not raid[4].marker, "scan used an obsolete plate assignment")
for i = 5, 40 do checkMarker(raid[i], 44, "Healer", 0.6) end

-- With manual exclusions, Roles returns no display role while a member's
-- name is incomplete. A name notification must also clear that older marker.
local unit = raid[2].unit
members[unit].role = nil
fire("UNIT_NAME_UPDATE", unit)
assert(table.remove(deferred, 1))()
assert(not raid[2].marker.shown and not next(raid[2].marker.events))
members[unit].role = "HEALER"
fire("UNIT_NAME_UPDATE", unit)
assert(table.remove(deferred, 1))()
checkMarker(raid[2], 44, "Healer", 0.6)
members[unit].left, members[unit].role = true, nil
fire("UNIT_NAME_UPDATE", unit)
assert(table.remove(deferred, 1))()
assert(not raid[2].marker.shown, "lost membership retained a marker")

fire("UNIT_NAME_UPDATE", raid[1].unit)
grouped = false
fire("GROUP_ROSTER_UPDATE")
before = scans
assert(table.remove(deferred, 1))()
assert(scans == before and not raid[1].marker.shown, "queued name work restored a solo marker")

-- Reload in combat. Some public plates are already present at PLAYER_LOGIN;
-- another is added afterwards. The secure card must wait for combat to end.
frames, plates, members, grouped = {}, {}, {}, true
function InCombatLockdown() return true end
function IsInRaid() return true end
function UnitIsPlayer(unit) return members[unit] ~= nil end
function UnitInRaid(unit) return members[unit] and 1 end
function UnitNameUnmodified(unit) return members[unit].first, "Pine" end
function UnitGroupRolesAssigned(unit) return members[unit].role end
NameUtil = {
    SplitPlayerNameIntoParts = function(key) return key:match("^(%S+) (%S+)$") end,
    GetFullNameWithoutRealm = function(first, last) return first .. " " .. last end,
}
function GetLocale() return "enUS" end
function issecretvalue() return false end
local reload = { LoadLayout = function() error("protected card initialized during combat") end }
for _, file in ipairs({ "Translations.lua", "Localization.lua", "Roles.lua", "Settings.lua", "Core.lua", "Plates.lua" }) do
    assert(loadfile(file))("FollowTank", reload)
end
FollowTankCharacterDB = { markerSize = "large", roles = {
    tanks = {}, healers = { "Lea Pine" }, dps = { ["Alex Pine"] = true },
} }
local excluded, forced = newPlate(), newPlate()
assign(excluded, "nameplate1", "TANK")
assign(forced, "nameplate2", "DAMAGER")
members.nameplate1.first, members.nameplate2.first = "Alex", "Lea"
fire("NAME_PLATE_UNIT_ADDED", "nameplate1")
assert(not excluded.marker, "displayed a native tank before reading saved roles")
fire("PLAYER_LOGIN")
assert(not excluded.marker, "saved DPS exclusion ignored after combat reload")
checkMarker(forced, 44, "Healer", 0.6)
local newcomer = newPlate()
assign(newcomer, "nameplate3", "TANK")
members.nameplate3.first = "Jo"
fire("NAME_PLATE_UNIT_ADDED", "nameplate3")
checkMarker(newcomer, 44, "Tank", 0.8)

print("OK: combat reload, marker sizes, live resources, recycled/forbidden plates and 40 name updates in one scan")
