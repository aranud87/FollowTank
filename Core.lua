local _, ns = ...
local T = ns.T
ns.RegisterPartyTankEvents()

local WHITE = "Interface\\Buttons\\WHITE8X8"
local REFRESH_INTERVAL = 0.2
local TARGET_MATCH = CreateColor(0.22, 0.84, 0.48)
local TARGET_MISMATCH = CreateColor(0.98, 0.24, 0.27)

local function updateTargetBorder(border, enemy)
    local sameTarget
    if enemy then
        sameTarget = UnitExists("target") and UnitIsUnit("target", enemy)
    end
    if type(sameTarget) == "boolean" then
        -- The renderer can use a protected comparison result directly.
        border:SetVertexColorFromBoolean(sameTarget, TARGET_MATCH, TARGET_MISMATCH)
    else
        -- No tank enemy, or the client withheld the comparison.
        border:SetVertexColor(0.43, 0.46, 0.50)
    end
end

local function singleLine(parent, font, align)
    local label = parent:CreateFontString(nil, "OVERLAY", font)
    label:SetJustifyH(align)
    label:SetWordWrap(false)
    return label
end

local function createDisplay(frame)
    local display = {}
    display.border = frame:CreateTexture(nil, "BORDER")
    display.border:SetAllPoints(frame)
    display.border:SetTexture(WHITE)
    updateTargetBorder(display.border)
    local panel = CreateFrame("Frame", nil, frame)
    panel:SetPoint("TOPLEFT", 2, -2)
    panel:SetPoint("BOTTOMRIGHT", -2, 2)
    panel:SetFrameLevel(frame:GetFrameLevel() + 3)
    panel:EnableMouse(false)

    local background = panel:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.045, 0.073, 0.095, 1)

    local title = singleLine(panel, "GameFontNormalSmall", "LEFT")
    title:SetPoint("TOPLEFT", 4, -1)
    title:SetTextColor(0.83, 0.79, 0.63)
    title:SetText(T("TITLE"))
    display.title = title

    display.tank = singleLine(panel, "GameFontHighlightSmall", "RIGHT")
    display.tank:SetTextColor(0.72, 0.82, 0.86)

    display.enemy = singleLine(panel, "GameFontNormalLarge", "LEFT")
    display.enemy:SetPoint("TOPLEFT", 4, -18)
    display.enemy:SetPoint("BOTTOMRIGHT", -4, 15)
    display.enemy:SetTextColor(1, 1, 1)

    local health = CreateFrame("StatusBar", nil, panel)
    health:SetPoint("BOTTOMLEFT", 4, 0)
    health:SetHeight(15)
    health:EnableMouse(false)
    health:SetStatusBarTexture(WHITE)
    health:SetStatusBarColor(0.13, 0.43, 0.45)
    health:SetMinMaxValues(0, 100)
    local track = health:CreateTexture(nil, "BACKGROUND")
    track:SetAllPoints()
    track:SetColorTexture(0.10, 0.16, 0.19, 1)
    display.health = health
    display.healthText = singleLine(health, "GameFontHighlightSmall", "CENTER")
    display.healthText:SetAllPoints()

    display.threat = singleLine(panel, "GameFontHighlightSmall", "RIGHT")
    display.threat:SetPoint("BOTTOMLEFT", health, "BOTTOMRIGHT", 4, 0)
    display.threat:SetPoint("TOPRIGHT", panel, "BOTTOMRIGHT", -4, 15)

    local function arrange(_, width, height)
        display.compact = width < 220
        title:SetShown(not display.compact)
        display.tank:ClearAllPoints()
        if display.compact then
            display.tank:SetPoint("TOPLEFT", panel, "TOPLEFT", 4, -1)
            display.tank:SetJustifyH("LEFT")
        else
            display.tank:SetPoint("TOPLEFT", title, "TOPRIGHT", 5, 0)
            display.tank:SetJustifyH("RIGHT")
        end
        -- Reserve the top-right corner for the options and shield buttons.
        display.tank:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -42, -1)
        display.enemy:SetFontObject(height < 68 and "GameFontHighlight" or "GameFontHighlightLarge")
        health:SetWidth(math.floor(width * (display.compact and 0.33 or 0.48)))
    end
    frame:SetScript("OnSizeChanged", arrange)
    arrange(frame, frame:GetSize())
    return display
end

local function enemyName(unit)
    local name, surname = UnitName(unit)
    if not canaccessvalue(name) then return name end
    if not name then return T("ENEMY") end
    if canaccessvalue(surname) and surname then
        return NameUtil.GetFullNameWithoutRealm(name, surname)
    end
    return name
end

local function refresh(display, tank, checking, automatic)
    local key = tank and ns.GetMemberKey(tank)
    if key and not ns.MatchesTankChoice(key, automatic) then
        -- Never advertise the enemy of a replacement who fails our filters.
        -- The secure button rechecks the current occupants before acting.
        tank, checking = nil, true
    end
    display.tankUnit = tank
    local enemy, message
    if tank then
        display.tank:SetText(key or UnitName(tank))
        local unit = tank == "player" and "target" or tank .. "target"
        if not UnitExists(unit) then
            message = UnitIsConnected(tank) and T("NO_TARGET") or T("TANK_OFFLINE")
        elseif not UnitCanAttack("player", unit) then
            message = T("NO_ENEMY")
        else
            enemy = unit
            message = enemyName(unit)
        end
    else
        display.tank:SetText(display.compact and T("TITLE") or "")
        local pin = ns.GetPinnedTank()
        if checking then
            message = T("CHECKING_TANK")
        else
            message = pin and string.format(T("WAITING_FOR_TANK"), pin) or T("NO_TANK")
        end
    end
    display.enemy:SetText(message)

    local percent
    if enemy then
        percent = UnitHealthPercent(enemy, false, CurveConstants.ScaleTo100)
    end
    if type(percent) == "number" then
        display.health:SetValue(percent)
        display.healthText:SetFormattedText(T(display.compact and "PERCENT_ONLY" or "HEALTH_PERCENT"), percent)
    else
        display.health:SetValue(0)
        display.healthText:SetText(display.compact and "—" or T("HEALTH_UNAVAILABLE"))
    end
    updateTargetBorder(display.border, enemy)
    ns.UpdateThreat(display.threat, enemy)
end

local function initializeCard()
    local layout = ns.LoadLayout()
    local frame = CreateFrame("Frame", "FollowTankFrame", UIParent, "SecureFrameTemplate")
    frame:SetSize(layout.width, layout.height)
    frame:SetPoint("CENTER", UIParent, "CENTER", layout.x, layout.y)
    frame:SetFrameStrata("MEDIUM")
    -- Consume clicks on the empty card; the secure child sits above it.
    frame:EnableMouse(true)
    local display = createDisplay(frame)
    local header = ns.CreateTankHeader(frame, layout.width, layout.height)
    local function applyLayout()
        if InCombatLockdown() then return end
        frame:ClearAllPoints()
        frame:SetPoint("CENTER", UIParent, "CENTER", layout.x, layout.y)
        local width, height = frame:GetSize()
        if width ~= layout.width or height ~= layout.height then
            frame:SetSize(layout.width, layout.height)
            ns.ResizeTankHeader(header, layout.width, layout.height)
        end
    end

    local remaining = 0
    local awaitingRoleSequence
    local function refreshDisplay()
        if not frame:IsVisible() or not IsInGroup() then return end
        local automatic = ns.IsAutomaticTankSelection(header)
        if automatic then
            -- A notification can precede the role data or never arrive. Read
            -- the same roster order as the secure button on every group tick.
            local tank, checking = ns.GetNativeTankForDisplay(ns.GetExcludedTankSlots(header))
            if not checking then return refresh(display, tank, false, true) end
            if awaitingRoleSequence == (header.button:GetAttribute("roleRefreshSequence") or 0) then
                return refresh(display, nil, true)
            end
        end
        -- Manual selection, or the last secure result when roles are restricted.
        local tank = ns.GetTankUnit(header)
        local waitingForGroup = not tank and InCombatLockdown() and not ns.GetPinnedTank() and not automatic
        refresh(display, tank, waitingForGroup, automatic)
    end
    local function invalidate()
        remaining = 0
    end
    local function pollTarget(_, elapsed)
        remaining = remaining - elapsed
        if remaining <= 0 then
            -- A tank's target may change health without a chained unit event.
            remaining = REFRESH_INTERVAL
            refreshDisplay()
        end
    end
    local function updateGroup()
        local grouped = IsInGroup()
        display.health:SetShown(grouped)
        display.threat:SetShown(grouped)
        frame:SetScript("OnUpdate", grouped and pollTarget or nil)
        refreshDisplay()
    end
    local function reevaluateRoles()
        -- Re-read the secure roster, or await a secure check in combat.
        if not InCombatLockdown() then
            header.rosters:Hide()
            header.rosters:Show()
        elseif IsInGroup() and ns.IsAutomaticTankSelection(header) then
            awaitingRoleSequence = header.button:GetAttribute("roleRefreshSequence") or 0
        end
        refreshDisplay()
    end
    local roleRecheckQueued = false
    local function reevaluateRolesNextFrame()
        -- Both role notifications usually arrive together: recheck once.
        if roleRecheckQueued then return end
        roleRecheckQueued = true
        C_Timer.After(0, function()
            roleRecheckQueued = false
            reevaluateRoles()
        end)
    end
    local tankSelectionPending = false
    local function applyRoles()
        awaitingRoleSequence = nil
        tankSelectionPending = InCombatLockdown()
        if not tankSelectionPending then
            local excluded, raidExcluded = ns.GetTankExclusions()
            ns.ApplyTankSelection(header, ns.GetPinnedTank(), excluded, ns.GetTankChoices(), raidExcluded,
                ns.OtherPartyWaitsForTank())
        end
        invalidate()
    end
    applyRoles()
    header.button:HookScript("OnEnter", refreshDisplay)
    header.button:HookScript("PostClick", refreshDisplay)
    ns.OnRolesChanged(applyRoles)
    ns.RegisterUnitMenus()
    frame:RegisterEvent("UNIT_TARGET")
    frame:RegisterEvent("PLAYER_TARGET_CHANGED")
    frame:RegisterEvent("GROUP_ROSTER_UPDATE")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("UNIT_NAME_UPDATE")
    frame:RegisterEvent("PLAYER_ROLES_ASSIGNED")
    frame:RegisterEvent("ROLE_CHANGED_INFORM")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("DISPLAY_SIZE_CHANGED")
    frame:RegisterEvent("UI_SCALE_CHANGED")
    frame:SetScript("OnEvent", function(_, event, unit)
        if event == "UNIT_TARGET" then
            if canaccessvalue(unit) and unit and unit == display.tankUnit then refreshDisplay() end
            return
        elseif event == "PLAYER_TARGET_CHANGED" then
            -- In a raid the player's tank slot can also be a raidN token.
            if IsInGroup() then refreshDisplay() end
            return
        elseif event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
            awaitingRoleSequence = nil
            updateGroup()
        elseif event == "PLAYER_REGEN_ENABLED" then
            awaitingRoleSequence = nil
            ns.ApplyPendingRoles()
            if tankSelectionPending then applyRoles() end
        end
        if event == "DISPLAY_SIZE_CHANGED" or event == "UI_SCALE_CHANGED"
            or event == "PLAYER_REGEN_ENABLED" then
            if not InCombatLockdown() then
                ns.ClampLayout(layout)
                applyLayout()
            end
        end
        if event == "PLAYER_ROLES_ASSIGNED" or event == "ROLE_CHANGED_INFORM"
            or event == "PLAYER_REGEN_ENABLED" then
            reevaluateRoles()
            -- Out of combat the role data can also follow the notification.
            -- In combat the display already polls it and awaits a secure check.
            if event ~= "PLAYER_REGEN_ENABLED" and not InCombatLockdown() then
                reevaluateRolesNextFrame()
            end
        end
        invalidate()
    end)
    frame:SetScript("OnShow", invalidate)
    ns.OnLanguageChanged(function()
        display.title:SetText(T("TITLE"))
        if frame:IsVisible() then refreshDisplay() end
    end)
    local setLocked, resetLayout, preview = ns.CreateEditor(layout, applyLayout, frame)
    local category = ns.RegisterOptions(layout, setLocked, resetLayout)
    ns.CreateOptionsButton(frame, header.button, category, preview)
    local shield = ns.CreateGroupVisibility(frame, header.button)
    ns.CreateGroupMarks(frame)
    -- OnShow on the card itself runs before its secure roster children.
    -- Read their new slots after the shield has finished opening the card.
    shield:HookScript("OnClick", refreshDisplay)
    shield:HookScript("OnShow", refreshDisplay)
    updateGroup()
end

local startup = CreateFrame("Frame")
startup:RegisterEvent("PLAYER_LOGIN")
startup:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_LOGIN" then
        ns.InitializeLanguage()
        ns.InitializeMarkerSize()
        ns.InitializeRoles()
    end
    if InCombatLockdown() then
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        self:UnregisterAllEvents()
        initializeCard()
    end
end)
