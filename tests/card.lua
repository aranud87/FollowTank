-- Run from the repository root with Lua 5.1: lua tests/card.lua
-- Exercise the real login, card and settings callbacks. The secure roster and
-- target macro are tested with the client's FrameXML in tests/targeting.lua.
local frames, grouped, combat = {}, false, false
local function noop() end
local Widget = {}
Widget.__index = Widget
function CreateFrame(kind, name, parent, template)
    local frame = setmetatable({ kind = kind, parent = parent, template = template,
        events = {}, scripts = {}, shown = true, mouse = kind == "Button",
        level = parent and parent.level + 1 or 0 }, Widget)
    frames[#frames + 1] = frame
    if name then _G[name] = frame end
    return frame
end
function Widget:CreateFontString() return CreateFrame("FontString", nil, self) end
function Widget:CreateTexture() return CreateFrame("Texture", nil, self) end
function Widget:SetText(s) self.text = s end
function Widget:SetFormattedText(fmt, ...) self.text = fmt:format(...) end
function Widget:SetScript(name, fn) self.scripts[name] = fn end
function Widget:HookScript(name, fn)
    local previous = self.scripts[name]
    self.scripts[name] = function(...)
        if previous then previous(...) end
        fn(...)
    end
end
function Widget:RegisterEvent(name) self.events[name] = true end
function Widget:UnregisterEvent(name) self.events[name] = nil end
function Widget:UnregisterAllEvents() self.events = {} end
function Widget:SetPoint(anchor) self.anchor = anchor end
function Widget:SetSize(w, h) self.width, self.height = w, h end
function Widget:GetSize() return self.width, self.height end
function Widget:GetFrameLevel() return self.level end
function Widget:SetFrameLevel(n) self.level = n end
function Widget:EnableMouse(on) self.mouse = on end
function Widget:SetPropagateMouseClicks(on) self.propagate = on end
function Widget:RegisterForClicks(...)
    self.clicks = {}
    for _, when in ipairs({ ... }) do self.clicks[when] = true end
end
function Widget:Show() self.shown = true end
function Widget:Hide() self.shown = false end
function Widget:SetShown(on) self.shown = on end
function Widget:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function Widget:SetupMenu(build) self.buildMenu = build end
function Widget:GenerateMenu()
    self.options = {}
    self.buildMenu(self, { CreateRadio = function(_, label, selected, choose, value)
        self.options[value] = { label = label, checked = function() return selected(value) end,
            click = function() choose(value) end }
    end })
end
for _, method in ipairs({ "SetAllPoints", "SetColorTexture", "SetTexture", "SetAtlas",
    "SetTextColor", "SetJustifyH", "SetWordWrap", "SetFrameStrata", "ClearAllPoints",
    "SetMinMaxValues", "SetValue", "SetStatusBarTexture", "SetStatusBarColor", "SetWidth",
    "SetHeight", "SetEnabled", "SetNormalTexture", "SetHighlightTexture" }) do
    Widget[method] = noop
end
UIParent = CreateFrame("Frame")
function RegisterStateDriver(frame, state, condition)
    assert(state == "visibility")
    if condition == "[group] show; hide" and not grouped then frame:Hide() end
end
local function fire(event)
    -- Frames created by a login handler do not receive that same login event.
    for i = 1, #frames do
        local f = frames[i]
        if f.events[event] then f.scripts.OnEvent(f, event) end
    end
end
local function hasText(text)
    for _, frame in ipairs(frames) do
        if frame:IsVisible() and frame.text == text then return true end
    end
    return false
end

local opaqueName = setmetatable({}, { __tostring = error, __concat = error })
local enemyNames = { party1target = { "Test enemy" }, party2target = { "Preview enemy" } }
function GetLocale() return "enUS" end
function issecretvalue(value) return rawequal(value, opaqueName) end
function canaccessvalue(value) return not issecretvalue(value) end
function InCombatLockdown() return combat end
function IsInGroup() return grouped end
function UnitExists(unit) return grouped and enemyNames[unit] ~= nil end
function UnitCanAttack(_, unit) return UnitExists(unit) end
function UnitName(unit)
    local enemy = enemyNames[unit]
    if enemy then return enemy[1], enemy[2] end
    return unit == "party2" and "Preview tank" or "Test tank"
end
NameUtil = { GetFullNameWithoutRealm = function(first, last)
    assert(canaccessvalue(first) and canaccessvalue(last))
    return last ~= "" and (first .. " " .. last) or first
end }
function UnitHealthPercent() return 73 end
function UnitThreatSituation() return 0 end
function UnitDetailedThreatSituation() return false, 0, 12 end
CurveConstants = { ScaleTo100 = {} }
GameTooltip = {
    SetOwner = function(self, owner) self.owner = owner end,
    IsOwned = function(self, owner) return self.owner == owner end,
    SetText = function(self, text) self.lines = { text } end,
    AddLine = function(self, text) table.insert(self.lines, text) end,
    Show = noop,
    Hide = function(self) self.owner = nil end,
}
local opens, categoryID = 0, 128
local category = { GetID = function() return categoryID end }
Settings = {
    RegisterCanvasLayoutCategory = function(_, name) assert(name == "FollowTank"); return category end,
    RegisterAddOnCategory = function(registered) assert(registered == category) end,
    OpenToCategory = function(id)
        assert(not combat and id == categoryID, "incorrect settings call")
        opens = opens + 1
    end,
}

local header, tank, targets = nil, nil, 0
local pin, previewUnit, checking, previewCalls = "Test tank", nil, nil, 0
local excluded = { party4 = true }
local ns = {
    InitializeRoles = noop, GetPinnedTank = function() return pin end,
    GetExcludedTankSlots = function(source) assert(source == header); return excluded end,
    GetNativeTankForDisplay = function(slots)
        assert(slots == excluded)
        previewCalls = previewCalls + 1
        return previewUnit, checking
    end,
    GetTankExclusions = noop, GetTankChoices = noop, ApplyTankSelection = noop,
    OnRolesChanged = noop, ApplyPendingRoles = noop, RegisterUnitMenus = noop,
    ClampLayout = noop,
    LoadLayout = function() return { width = 288, height = 88, x = 0, y = 0, locked = true } end,
    CreateEditor = function() return noop, noop end,
    CreateTankHeader = function(frame)
        header = CreateFrame("Frame", nil, frame)
        header:SetFrameLevel(frame:GetFrameLevel() + 7)
        header.button = CreateFrame("Button", nil, header, "SecureActionButtonTemplate")
        function header.button:GetAttribute(key)
            assert(key == "roleRefreshSequence")
            return self.verifiedSequence
        end
        header.button:SetScript("OnClick", function() targets = targets + 1 end)
        return header
    end,
    GetTankUnit = function() return tank end,
    GetMemberKey = UnitName,
}
for _, file in ipairs({ "Translations.lua", "Localization.lua", "Threat.lua", "Settings.lua", "Core.lua" }) do
    assert(loadfile(file))("FollowTank", ns)
end
FollowTankCharacterDB = { language = "auto" } -- a character saved before marker sizes existed
fire("PLAYER_LOGIN")
local card, gear = assert(FollowTankFrame), assert(FollowTankOptionsButton)
local function pulse()
    if card.scripts.OnUpdate then card.scripts.OnUpdate(card, 1) end
end
local function solo()
    assert(card:IsVisible() and gear:IsVisible(), "solo card or settings button hidden")
    assert(hasText(ns.T("STANDBY_SOLO")), "solo status replaced by missing pinned member")
    assert(not hasText(ns.T("HEALTH_PERCENT"):format(73)) and not hasText(ns.T("THREAT_UNAVAILABLE")),
        "group readouts visible in solo mode")
    assert(not card.scripts.OnUpdate, "polling in solo mode")
end
solo() -- before any subsequent world event or animation tick

assert(gear.kind == "Button" and gear.template ~= "SecureActionButtonTemplate")
assert(gear.parent == card and gear.anchor == "TOPRIGHT" and gear.mouse)
assert(gear.level > header.button.level and gear.clicks.LeftButtonUp and gear.clicks.RightButtonUp)
assert(gear.width > 0 and gear.width < card.width and gear.height > 0 and gear.height < card.height)
local function click(insideGear, button)
    button = button or "LeftButton"
    -- The top mouse-enabled button consumes the hit unless explicitly set to propagate.
    if insideGear and gear:IsVisible() then
        assert(gear.clicks[button .. "Up"], "gear did not register this mouse button")
        gear.scripts.OnClick(gear, button)
        if not gear.propagate then return end
    end
    if tank then header.button.scripts.OnClick(header.button, button) end
end
grouped = true
fire("GROUP_ROSTER_UPDATE")
assert(card.scripts.OnUpdate and hasText(ns.T("WAITING_FOR_TANK"):format("Test tank")))
tank = "party1"
fire("UNIT_TARGET")
pulse()
assert(hasText("Test enemy") and hasText(ns.T("HEALTH_PERCENT"):format(73)))
assert(hasText(ns.T("THREAT_PERCENT"):format(12)))
local function enemyDisplay(first, surname, expected)
    enemyNames.party1target = { first, surname }
    fire("UNIT_TARGET")
    pulse()
    assert(hasText(expected), "wrong or stale enemy name")
end
enemyDisplay("Alex", "Oaks", "Alex Oaks")
enemyDisplay("Alex", "Reed", "Alex Reed")
enemyDisplay("Alex", opaqueName, "Alex")
enemyDisplay(opaqueName, "Reed", opaqueName) -- opaque first name goes unchanged to SetText
enemyDisplay(opaqueName, opaqueName, opaqueName)
enemyDisplay(nil, "Reed", ns.T("ENEMY"))
enemyDisplay("Test enemy", nil, "Test enemy") -- a single-name NPC
click(false)
click(true)
assert(targets == 1 and opens == 1, "gear did not open settings independently of targeting")
combat = true
click(true)
click(true)
assert(targets == 1 and opens == 1, "combat clicks triggered an immediate action")
combat = false
fire("PLAYER_REGEN_ENABLED")
fire("PLAYER_REGEN_ENABLED")
assert(opens == 2, "expected exactly one deferred opening")

-- Drive the real gear click handler and menu generator. The native responder
-- receives its data as the first argument; an ordinary button closes the menu.
do
    local menu
    local Description = {}
    Description.__index = Description
    local function node(text, callback, data)
        return setmetatable({ text = text, callback = callback, data = data, entries = {} }, Description)
    end
    function Description:CreateButton(text, callback, data)
        local entry = node(text, callback, data)
        table.insert(self.entries, entry)
        return entry
    end
    function Description:CreateTitle(text) return self:CreateButton(text) end
    function Description:SetEnabled(enabled) self.enabled = enabled end
    function Description:SetScrollMode(height) assert(height > 0) end
    Description.CreateDivider, Description.QueueDivider = noop, noop
    MenuResponse = { Open = 1, Refresh = 2, Close = 3, CloseAll = 4 }
    MenuUtil = { CreateContextMenu = function(owner, generate, ...)
        assert(owner == gear)
        menu = node()
        generate(owner, menu, ...)
        return menu
    end }
    local function findEntry(parent, fragment)
        for index, entry in ipairs(parent.entries) do
            if entry.text:find(fragment, 1, true) then return entry, index end
        end
    end
    local function pick(entry)
        assert(entry.callback and entry.enabled ~= false, "expected a clickable option")
        local response = entry.callback(entry.data, {}, menu)
        if response ~= MenuResponse.Open then
            assert(response == nil or response == MenuResponse.Close or response == MenuResponse.CloseAll)
            menu = nil
        end
    end

    local present, others, resets = {}, {}, {}
    ns.GetSavedRoleEntries = function() return present, others end
    ns.SetRoleChoice = function(key, choice)
        assert(choice == "AUTO")
        table.insert(resets, key)
        return true
    end
    gear.scripts.OnEnter(gear)
    assert(table.concat(GameTooltip.lines, "\n"):find(ns.T("RESET_ROLE_HINT"), 1, true))
    gear.scripts.OnLeave(gear)

    combat = true
    click(true, "RightButton")
    local empty = assert(findEntry(menu, ns.T("NO_SAVED_ROLES")))
    assert(empty.enabled == false and #resets == 0)
    local first = string.rep("A", 24)
    local longName = first .. " " .. string.rep("B", 24)
    local homonym = first .. " " .. string.rep("C", 24)
    assert(#longName == 49)
    present[1] = { name = longName, role = "HEALER" }
    present[2] = { name = homonym, role = "TANK" }
    for i = 1, 25 do
        others[i] = { name = ("Alix Person%02d"):format(i), role = "DAMAGER" }
    end
    click(true, "RightButton")
    local person, presentIndex = findEntry(menu, longName)
    local old, oldIndex = findEntry(menu, others[1].name)
    assert(person and old and presentIndex < oldIndex, "group members must appear first")
    assert(person.text:find(ns.T("ROLE_HEALER"), 1, true) and old.text:find(ns.T("ROLE_DAMAGER"), 1, true))
    assert(findEntry(menu, homonym).text:find(ns.T("ROLE_TANK"), 1, true))
    pick(person)
    assert(not menu and #resets == 1 and resets[1] == longName)

    click(true, "RightButton")
    local navigator
    for _, entry in ipairs(menu.entries) do
        if #entry.entries > 0 then navigator = entry end
    end
    assert(navigator and navigator.text:find(ns.T("SAVED_OTHERS"), 1, true))
    assert(findEntry(menu, others[20].name) and not findEntry(menu, others[21].name))
    pick(assert(findEntry(navigator, others[21].name)))
    assert(menu and not findEntry(menu, others[1].name), "page selection closed the menu or kept page one")
    pick(assert(findEntry(menu, others[25].name)))
    assert(not menu and #resets == 2 and resets[2] == others[25].name)
    assert(opens == 2 and targets == 1)
    combat = false
    fire("PLAYER_REGEN_ENABLED")
    assert(opens == 2 and targets == 1, "right click queued the settings or targeted an enemy")
end

-- A role-only change can precede the secure roster's refresh. Preview the new
-- member, or show a neutral label if the native data is restricted.
combat, previewUnit = true, "party2"
local function eventShows(event, text)
    fire(event)
    pulse()
    assert(hasText(text), "unexpected display after " .. event)
end
eventShows("ROLE_CHANGED_INFORM", "Test enemy")
assert(previewCalls == 0, "a manual pin must ignore automatic previews")
pin = nil
fire("ROLE_CHANGED_INFORM")
assert(previewCalls == 1 and hasText("Preview enemy") and hasText("Preview tank"))
previewUnit = "party1" -- the roster changes after the notification
pulse()
assert(hasText("Test enemy") and not hasText("Preview enemy"))
previewUnit, checking = nil, true
eventShows("PLAYER_ROLES_ASSIGNED", ns.T("CHECKING_TANK"))
assert(not hasText("Preview enemy") and hasText(ns.T("HEALTH_UNAVAILABLE")))
-- A secure hover/click validation increments this attribute, even if its
-- verified slot is the same as before. The next refresh uses the verified unit.
header.button.verifiedSequence = 1
header.button.scripts.PostClick(header.button, "LeftButton", false)
assert(hasText("Test enemy") and not hasText(ns.T("CHECKING_TANK")))
checking = nil
eventShows("ROLE_CHANGED_INFORM", ns.T("NO_TANK"))
assert(not hasText(ns.T("CHECKING_TANK")))
previewUnit = "party2"
for _, event in ipairs({ "GROUP_ROSTER_UPDATE", "UNIT_NAME_UPDATE" }) do
    eventShows("PLAYER_ROLES_ASSIGNED", "Preview enemy")
    eventShows(event, "Preview enemy")
end
previewUnit = "party1"
header.button.scripts.OnEnter(header.button, true)
assert(hasText("Test enemy"))
previewUnit = "party2"
eventShows("ROLE_CHANGED_INFORM", "Preview enemy")
combat = false
previewUnit = tank
eventShows("PLAYER_REGEN_ENABLED", "Test enemy")
previewUnit = "party2"
pulse()
assert(hasText("Preview enemy"), "a silent role change out of combat left the previous tank on screen")

grouped, tank = false, nil
fire("GROUP_ROSTER_UPDATE")
solo()
click(true)
assert(opens == 3 and targets == 1, "solo gear is inactive")

local sizeMenu, languageMenu
for _, widget in ipairs(frames) do
    if widget.buildMenu then
        widget:GenerateMenu()
        if widget.options.medium then sizeMenu = widget end
        if widget.options.auto then languageMenu = widget end
    end
end
assert(sizeMenu and languageMenu and sizeMenu ~= languageMenu)
assert(sizeMenu.options.medium.checked() and ns.GetMarkerSize() == 32 and FollowTankCharacterDB.markerSize == "medium")
local seen = {}
ns.OnMarkerSizeChanged(function(diameter)
    assert(ns.GetMarkerSize() == diameter)
    seen[#seen + 1] = diameter
end)
local diameters = { small = 24, medium = 32, large = 44 }
for i, preset in ipairs({ "small", "medium", "large" }) do
    sizeMenu.options[preset].click()
    assert(#seen == i and seen[i] == diameters[preset] and FollowTankCharacterDB.markerSize == preset)
    for name in pairs(diameters) do assert(sizeMenu.options[name].checked() == (name == preset)) end
    assert(languageMenu.options.auto.checked() and FollowTankCharacterDB.language == "auto")
end
languageMenu.options.frFR.click()
assert(languageMenu.options.frFR.checked() and sizeMenu.options.large.label == "Grand")
assert(sizeMenu.options.large.checked() and ns.GetMarkerSize() == 44 and #seen == 3)

-- On reload or character switch, the module starts fresh and reads that character's save.
local function restore(character)
    FollowTankCharacterDB = character
    local fresh = {}
    assert(loadfile("Settings.lua"))("FollowTank", fresh)
    fresh.InitializeMarkerSize()
    return fresh.GetMarkerSize()
end
local first = FollowTankCharacterDB
local second = { language = "deDE", markerSize = "retired-size" }
assert(restore(second) == 32 and second.markerSize == "medium" and second.language == "deDE")
assert(restore(first) == 44 and first.markerSize == "large" and first.language == "frFR")
print("OK: card, PvP names, combat clicks, gear role reset, name pagination, options and marker sizes")
