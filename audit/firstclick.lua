-- End-to-end regression test for the first click after a tank change.
-- Loads the real Translations, Localization, Roles, UnitMenu, Targeting, Threat
-- and Core modules together with Blizzard's secure FrameXML (group headers,
-- secure handlers, action buttons) and Camelot NameUtil, then compares the
-- enemy name shown on the card with the unit actually selected by one click.
-- Run from the repository root with Lua 5.1:
--   lua audit/firstclick.lua "path/to/Interface/AddOns"
-- Engine APIs, restricted handles and hardware input are fixtures. A role marked
-- secretRole is readable only by SecureGroupHeaders.lua, as in a restricted
-- instance. A concealed role may display "checking" before the secure click.
-- The 0.7.0 failures are documented in AUDIT-0.7.0.md.
local source = assert(arg[1], "Blizzard Interface/AddOns path expected")
local function noop() end
local function no() return false end
local function identity(v) return v end

-- Secret sentinel: only Blizzard's secure header code may read the real value.
local SECRET = setmetatable({}, { __tostring = function() return "<secret>" end })
local function callerIsSecure()
    for level = 3, 6 do
        local info = debug.getinfo(level, "S")
        if not info then break end
        if info.source:find("SecureGroupHeaders.lua", 1, true) then return true end
    end
    return false
end
function issecretvalue(v) return rawequal(v, SECRET) end
function canaccessvalue(v) return not rawequal(v, SECRET) end
function canaccesstable() return true end

local mode, roster, inCombat = "solo", {}, false
local player = { name = "Moi", surname = "Joueur", role = "DAMAGER" }
local function resolve(unit)
    if unit == "target" then return player.target end
    local owner = unit:match("^(.+)target$")
    if owner then
        local m = resolve(owner)
        return m and m.target
    end
    if unit == "player" then return player end
    local group, index = unit:match("^(%a+)(%d+)$")
    if group == mode then return roster[tonumber(index)] end
end
local function rosterIndex(member)
    for i, e in ipairs(roster) do if e == member then return i end end
end
local function roleOf(member)
    if member.secretRole and not callerIsSecure() then return SECRET end
    return member.role
end

function IsInRaid() return mode == "raid" end
function IsInGroup() return mode ~= "solo" end
function GetNumGroupMembers() return #roster + (mode == "party" and 1 or 0) end
function GetNumSubgroupMembers() return mode == "party" and #roster or 0 end
function InCombatLockdown() return inCombat end
function UnitExists(unit) return resolve(unit) ~= nil end
function UnitIsConnected() return true end
function UnitIsPlayer(unit) local m = resolve(unit); return m ~= nil and not m.hostile end
function UnitInParty(unit) return mode == "party" and (unit == "player" or rosterIndex(resolve(unit)) ~= nil) end
function UnitInRaid(unit) if mode == "raid" then return rosterIndex(resolve(unit)) end end
function UnitName(unit)
    local m = resolve(unit)
    if not m then return nil end
    return m.name, m.surname
end
UnitNameUnmodified = UnitName
function UnitClass() return "Warrior", "WARRIOR" end
function UnitGroupRolesAssigned(unit) local m = resolve(unit); return m and roleOf(m) or "NONE" end
function GetRaidRosterInfo(index)
    local m = roster[index]
    local name = m.raidName or (m.surname and (m.name .. " " .. m.surname)) or m.name
    return name, 0, 1, 60, "Warrior", "WARRIOR", nil, true, false, nil, false, roleOf(m)
end
function UnitCanAttack(_, unit) local m = resolve(unit); return m and m.hostile or false end
function UnitCanAssist(_, unit) return UnitExists(unit) and not UnitCanAttack("player", unit) end
function UnitHealthPercent() return 50 end
function UnitThreatSituation() return 0 end
function UnitDetailedThreatSituation() return false, 0, 10 end
CurveConstants = { ScaleTo100 = {} }
GetPartyAssignment, UnitHasVehicleUI = no, no
Constants = { CharacterNameSeparatorConsts = { CHARACTERNAME_SURNAME_SEPARATOR = " " } }
UNKNOWN, UNKNOWNOBJECT = "Unknown", "Unknown object"
C_NameUtil = { ReplaceSurnameSeparatorWithLinkSeparator = function(n) return (n:gsub(" ", "_")) end }
strmatch = string.match
function GetLocale() return "frFR" end
function CopyTable(t, seen)
    seen = seen or {}
    if seen[t] then return seen[t] end
    local r = {}
    seen[t] = r
    for k, v in pairs(t) do r[k] = type(v) == "table" and CopyTable(v, seen) or v end
    return r
end
gsub, scrub = string.gsub, identity
function strsplit(sep, value)
    local parts = {}
    for w in value:gmatch("[^" .. sep .. "]+") do parts[#parts + 1] = w end
    return unpack(parts)
end
function string.trim(v) return v:match("^%s*(.-)%s*$") end
strtrim = string.trim
function table.wipe(t) for k in pairs(t) do t[k] = nil end return t end

-- Widgets ------------------------------------------------------------------
local registry = {}            -- event -> ordered frames
local Frame = {}
local Instance = { __index = function(_, k)
    local v = rawget(Frame, k)
    if v ~= nil then return v end
    if type(k) == "string" and k:match("^[A-Z]") then return noop end
end }
local function fireScript(frame, script, ...)
    local fn = frame.scripts[script]
    if fn then fn(frame, ...) end
end
local function visible(f) return f.shown and (not f.parent or visible(f.parent)) end
local function showTree(f)
    if not visible(f) then return end
    fireScript(f, "OnShow")
    for _, c in ipairs(f.children) do if c.shown then showTree(c) end end
end
function Frame:IsShown() return self.shown end
function Frame:IsVisible() return visible(self) end
function Frame:Show()
    if self.shown then return end
    self.shown = true
    showTree(self)
end
function Frame:Hide() self.shown = false end
function Frame:SetShown(on) if on then self:Show() else self:Hide() end end
function Frame:IsProtected() return self.protected, self.protected end
function Frame:HasScript(s) return s == "PreClick" or s == "OnEnter" or s == "OnClick" or s == "PostClick" end
function Frame:GetScript(s) return self.scripts[s] end
function Frame:SetScript(s, fn) self.scripts[s] = fn end
function Frame:HookScript(s, fn)
    local previous = self.scripts[s]
    self.scripts[s] = function(...) if previous then previous(...) end fn(...) end
end
function Frame:GetName() return self.name end
function Frame:GetParent() return self.parent end
function Frame:SetAllPoints(rel) self.fill = rel or self.parent end
function Frame:GetWidth() return self.fill and self.fill:GetWidth() or self.width end
function Frame:GetHeight() return self.fill and self.fill:GetHeight() or self.height end
function Frame:SetWidth(v) self.width = v end
function Frame:SetHeight(v) self.height = v end
function Frame:SetSize(w, h) self.width, self.height = w, h end
function Frame:GetSize() return self:GetWidth(), self:GetHeight() end
function Frame:GetFrameLevel() return self.level or 1 end
function Frame:SetFrameLevel(v) self.level = v end
function Frame:RegisterEvent(e)
    registry[e] = registry[e] or {}
    for _, f in ipairs(registry[e]) do if f == self then return end end
    table.insert(registry[e], self)
end
function Frame:GetAttribute(prefix, name, suffix)
    if not name then return self.attributes[prefix] end
    for _, key in ipairs({ prefix .. name .. suffix, "*" .. name .. suffix, prefix .. name .. "*", name }) do
        if self.attributes[key] ~= nil then return self.attributes[key] end
    end
end
function Frame:SetAttribute(name, value)
    if self.attributes[name] == value then return end
    self.attributes[name] = value
    fireScript(self, "OnAttributeChanged", name, value)
end
function Frame:SetText(t) self.text = t end
function Frame:SetFormattedText(f, ...) self.text = f:format(...) end
function Frame:GetFrameRef(name) return self:GetAttribute("frameref-" .. name) end
function Frame:RunAttribute(name)
    return CallRestrictedClosure(self, "self", nil, self, assert(self:GetAttribute(name)), self)
end
local fonts = {}
function Frame:CreateFontString(_, _, font)
    local fs = CreateFrame("FontString", nil, self)
    fs.font = font
    fonts[#fonts + 1] = fs
    return fs
end
function Frame:CreateTexture() return CreateFrame("Texture", nil, self) end
HasAccessConstraints, HasAnyForbiddenAspects = no, no
Frame.HasAccessConstraints, Frame.HasAnyForbiddenAspects = no, no

local secureHeaders, actionButton = {}, nil
function CreateFrame(kind, name, parent, template)
    local f = setmetatable({ kind = kind, name = name, parent = parent, template = template, children = {},
        shown = true, attributes = {}, scripts = {}, width = 2, height = 2,
        protected = template ~= nil and template:find("Secure") ~= nil }, Instance)
    if parent then table.insert(parent.children, f) end
    if name then _G[name] = f end
    if template == "SecureGroupHeaderTemplate" then
        f.shown = false
        f.scripts.OnEvent = SecureGroupHeader_OnEvent
        f.scripts.OnShow = SecureGroupHeader_Update
        f.scripts.OnAttributeChanged = SecureGroupHeader_OnAttributeChanged
        secureHeaders[#secureHeaders + 1] = f
        SecureGroupHeader_OnLoad(f)
    elseif template == "SecureHandlerAttributeTemplate" then
        f.scripts.OnAttributeChanged = SecureHandler_AttributeOnAttributeChanged
    elseif template == "SecureActionButtonTemplate" then
        actionButton = f
        f.scripts.OnClick = SecureActionButton_OnClick
    end
    return f
end
function GetFrameMetatable() return { __index = Frame } end
UIParent = CreateFrame("Frame", "UIParent")
local stateDriven
function RegisterStateDriver(frame) stateDriven = frame end
local function applyStateDriver()
    if stateDriven then stateDriven:SetShown(IsInGroup()) end
end
GetFrameHandle, GetManagedEnvironment = identity, noop
local function restrict(frame)
    if not frame then return end
    local m = {}
    for _, method in ipairs({ "GetAttribute", "SetAttribute", "Show", "Hide", "RunAttribute" }) do
        m[method] = function(_, ...) return Frame[method](frame, ...) end
    end
    m.GetParent = function() return restrict(frame.parent) end
    m.GetFrameRef = function(_, n) return restrict(frame:GetFrameRef(n)) end
    return m
end
function CallRestrictedClosure(_, signature, _, _, snippet, self, ...)
    local factory = assert(loadstring("return function(" .. signature .. ") " .. snippet .. " end"))
    setfenv(factory, { newtable = function() return {} end,
        PlayerInGroup = function() return IsInGroup() and mode end })
    return factory()(restrict(self), ...)
end
C_Widget = { IsFrameWidget = function(f) return getmetatable(f) == Instance end }
function securecall(fn, ...) return fn(...) end
function issecure() return true end
IsShiftKeyDown, IsControlKeyDown, IsAltKeyDown = no, no, no
SpellCanTargetItem, SpellCanTargetItemID = no, no
function GetCVarBool(n) return n == "ActionButtonUseKeyDown" end
C_Macro = {}
function C_Macro.RunMacroText(text)
    local unit = text:match("^/target %[@(%w+),harm%] %w+$")
    assert(unit, text)
    if UnitCanAttack("player", unit) then player.target = resolve(unit) end
end
Menu = { ModifyMenu = noop }
function print() end

dofile(source .. "/Blizzard_RestrictedAddOnEnvironment/SecureGroupHeaders.lua")
dofile(source .. "/Blizzard_RestrictedAddOnEnvironment/SecureHandlers.lua")
dofile(source .. "/Blizzard_FrameXML/SecureTemplates.lua")
dofile(source .. "/Blizzard_FrameXMLUtil/Camelot/NameUtil.lua")

local ns = {}
for _, file in ipairs({ "Translations.lua", "Localization.lua", "Roles.lua", "UnitMenu.lua",
    "Targeting.lua", "Threat.lua", "Core.lua" }) do
    assert(loadfile(file))("FollowTank", ns)
end
ns.InitializeMarkerSize = noop
ns.LoadLayout = function() return { width = 288, height = 88, x = 0, y = -150, locked = true } end
ns.ClampLayout = identity
ns.CreateEditor = function() return noop, noop end
ns.RegisterOptions = noop
ns.CreateOptionsButton = noop
FollowTankDB, FollowTankCharacterDB = nil, { language = "frFR" }

local function fire(event, ...)
    applyStateDriver()
    for _, f in ipairs(registry[event] or {}) do fireScript(f, "OnEvent", event, ...) end
end
fire("PLAYER_LOGIN")
local card = assert(FollowTankFrame)
local enemyLabel, tankLabel
for _, fs in ipairs(fonts) do
    if fs.font == "GameFontNormalLarge" then enemyLabel = fs end
    if fs.font == "GameFontHighlightSmall" and not tankLabel then tankLabel = fs end
end
local function tick(seconds) card.scripts.OnUpdate(card, seconds or 0.25) end
local function hover() actionButton.scripts.OnEnter(actionButton, true) end
local function click()
    fireScript(actionButton, "PreClick", "LeftButton", false)
    fireScript(actionButton, "OnClick", "LeftButton", false)
    fireScript(actionButton, "PostClick", "LeftButton", false)
    return player.target
end

local mobA = { name = "Ogre", surname = nil, hostile = true }
local mobB = { name = "Troll", hostile = true }
local scenarios, failures = 0, 0
local function checkClick(label, expectedTank, checking)
    local expectedEnemy = expectedTank.target
    local fullName = expectedTank.name .. " " .. expectedTank.surname
    local expectedTankName = checking and "" or fullName
    local expectedText = checking and "Vérification du tank…" or expectedEnemy.name
    -- Capture both labels before PreClick has any opportunity to update them.
    local shownTank, shownEnemy = tankLabel.text, enemyLabel.text
    local selected = click()
    local confirmed = not checking or (tankLabel.text == fullName and enemyLabel.text == expectedEnemy.name)
    local ok = shownTank == expectedTankName and shownEnemy == expectedText and selected == expectedEnemy and confirmed
    scenarios = scenarios + 1
    io.write(string.format("%s  %s\n", ok and "OK" or "ÉCHEC", label))
    if not ok then
        failures = failures + 1
        io.write(string.format("  tank=%q (attendu %q), case=%q (attendu %q), cible=%q (attendue %q)\n",
            tostring(shownTank), expectedTankName, tostring(shownEnemy), expectedText,
            selected and selected.name or "(aucune)", expectedEnemy.name))
        if not confirmed then
            io.write(string.format("  après le clic, tank=%q (attendu %q), case=%q (attendu %q)\n",
                tostring(tankLabel.text), fullName, tostring(enemyLabel.text), expectedEnemy.name))
        end
    end
end

local A = { name = "Alix", surname = "Chêne", role = "TANK", target = mobA }
local B = { name = "Bran", surname = "Frêne", role = "DAMAGER", target = mobB }
local H = { name = "Cora", surname = "Saule", role = "HEALER" }

local function reset(newMode, newRoster)
    inCombat = false
    player.target = nil
    A.role, B.role, A.secretRole, B.secretRole = "TANK", "DAMAGER", nil, nil
    mode, roster = newMode, newRoster
    fire("GROUP_ROSTER_UPDATE")
    tick()
end

-- S1: mouse already resting on the card, role swap, data readable at the event.
reset("raid", { A, B, H })
hover()                     -- the mouse entered before the swap and stays still
inCombat = true
A.role, B.role = "DAMAGER", "TANK"
fire("ROLE_CHANGED_INFORM")
tick()
checkClick("S1 rôle lisible à l'événement, souris immobile", B)

-- Same swap, alternate native event, with no OnUpdate or hover before clicking.
reset("raid", { A, B, H })
hover()
inCombat = true
A.role, B.role = "DAMAGER", "TANK"
fire("PLAYER_ROLES_ASSIGNED")
checkClick("S1b clic immédiat après la notification lisible", B)

-- S2: the event precedes the client's role update; no roster/name event follows.
reset("raid", { A, B, H })
hover()
inCombat = true
fire("ROLE_CHANGED_INFORM")  -- data still says A
A.role, B.role = "DAMAGER", "TANK"
tick(); tick(); tick()        -- 0.75 s of polling
checkClick("S2 rôle mis à jour après l'événement, souris immobile", B)

-- S3: same as S2, but the player moves onto the card and clicks within 0.2 s.
reset("raid", { A, B, H })
inCombat = true
fire("ROLE_CHANGED_INFORM")
A.role, B.role = "DAMAGER", "TANK"
tick()
hover()                       -- no tick between entry and click
checkClick("S3 survol puis clic en moins de 0,2 s", B)

-- S4: roles hidden from insecure code (preview shows "checking").
reset("raid", { A, B, H })
hover()
inCombat = true
A.role, B.role, A.secretRole, B.secretRole = "DAMAGER", "TANK", true, true
fire("ROLE_CHANGED_INFORM")
tick()
checkClick("S4 rôles masqués à l'aperçu", B, true)

-- After that click, a different native tank becomes readable without an event.
A.secretRole, B.secretRole = nil, nil
A.role, B.role = "TANK", "DAMAGER"
tick()
checkClick("S4b rôles redevenus lisibles après un clic en vérification", A)

-- S5: party, no tank, then B becomes tank in combat; mouse resting.
reset("party", { B, H })
hover()
inCombat = true
B.role = "TANK"
fire("ROLE_CHANGED_INFORM")
tick()
checkClick("S5 groupe, aucun tank puis un tank", B)

-- S6: composition change in combat (B joins as tank ahead of A).
reset("raid", { A, H })
inCombat = true
B.role = "TANK"
roster = { B, A, H }
fire("GROUP_ROSTER_UPDATE")
tick()
checkClick("S6 arrivée d'un tank en combat", B)

-- S7: tank switches target in combat.
reset("raid", { A, B, H })
inCombat = true
A.target = mobB
fire("UNIT_TARGET", "raid1")
tick()
checkClick("S7 changement de cible du tank", A)
A.target = mobA

-- Keep the cursor on the card and click before the next polling tick.
reset("raid", { A, B, H })
hover()
assert(enemyLabel.text == "Ogre")
inCombat = true
A.target = mobB
fire("UNIT_TARGET", "raid1")
checkClick("S7b changement de cible du tank, clic immédiat", A)
A.target = mobA

-- In a party the local tank targets its own current enemy via @target.
player.role = "TANK"
reset("party", { B, H })
player.target = mobA
hover()
tick()
assert(enemyLabel.text == "Ogre")
inCombat = true
player.target = mobB
fire("PLAYER_TARGET_CHANGED")
checkClick("S7c changement de cible du joueur tank, clic immédiat", player)
player.role = "DAMAGER"

-- S3b: preview recomputed at a poll, roles change just after, then hover + click with no poll.
reset("raid", { A, B, H })
inCombat = true
fire("ROLE_CHANGED_INFORM")
tick()
A.role, B.role = "DAMAGER", "TANK"
hover()
checkClick("S3b rôle changé juste avant le survol, clic immédiat", B)

-- S9: role swap with no notification at all, mouse resting on the card.
reset("raid", { A, B, H })
hover()
inCombat = true
A.role, B.role = "DAMAGER", "TANK"
tick(); tick()
checkClick("S9 changement de rôle sans aucun événement", B)

-- The native-role mirror must respect a manual pin, including while a new
-- choice is queued in combat. Check both sides of PLAYER_REGEN_ENABLED.
reset("raid", { A, B, H })
ns.SetRoleChoice("Bran Frêne", "TANK")
inCombat = true
ns.SetRoleChoice("Alix Chêne", "TANK")
fire("ROLE_CHANGED_INFORM")
tick()
checkClick("S10 choix manuel conservé pendant le combat", B)
inCombat = false
fire("PLAYER_REGEN_ENABLED")
tick()
checkClick("S11 nouveau choix manuel appliqué à la fin du combat", A)

io.write(string.format("%d scénario(s), %d échec(s)\n", scenarios, failures))
assert(failures == 0, "Désaccord entre le scénario, les textes annoncés et le clic sécurisé")
