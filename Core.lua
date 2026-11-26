local _, ns = ...
local T = ns.T

local WHITE = "Interface\\Buttons\\WHITE8X8"
local REFRESH_INTERVAL = 0.2

local function singleLine(parent, font, align)
    local label = parent:CreateFontString(nil, "OVERLAY", font)
    label:SetJustifyH(align)
    label:SetWordWrap(false)
    return label
end

local function createDisplay(frame)
    local display = { border = ns.CreateThreatBorder(frame) }
    local panel = CreateFrame("Frame", nil, frame)
    panel:SetPoint("TOPLEFT", 3, -3)
    panel:SetPoint("BOTTOMRIGHT", -3, 3)
    panel:SetFrameLevel(frame:GetFrameLevel() + 3)
    panel:EnableMouse(false)

    local background = panel:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.045, 0.073, 0.095, 1)

    local title = singleLine(panel, "GameFontNormalSmall", "LEFT")
    title:SetPoint("TOPLEFT", 10, -8)
    title:SetTextColor(0.83, 0.79, 0.63)
    title:SetText(T("TITLE"))
    display.title = title

    display.tank = singleLine(panel, "GameFontHighlightSmall", "RIGHT")
    display.tank:SetPoint("TOPLEFT", title, "TOPRIGHT", 8, 0)
    display.tank:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -32, -8)
    display.tank:SetTextColor(0.72, 0.82, 0.86)

    display.enemy = singleLine(panel, "GameFontNormalLarge", "LEFT")
    display.enemy:SetPoint("LEFT", 10, 0)
    display.enemy:SetPoint("RIGHT", -10, 0)
    display.enemy:SetTextColor(1, 1, 1)

    local health = CreateFrame("StatusBar", nil, panel)
    health:SetPoint("BOTTOMLEFT", 10, 8)
    health:SetPoint("BOTTOMRIGHT", -116, 8)
    health:SetHeight(17)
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
    display.threat:SetPoint("BOTTOMRIGHT", -10, 10)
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

local function refresh(display, tank, checking)
    if not IsInGroup() then
        display.tank:SetText("")
        display.enemy:SetText(T("STANDBY_SOLO"))
        ns.UpdateThreat(display.border, display.threat, nil)
        return
    end
    local enemy, message
    if tank then
        display.tank:SetText(ns.GetMemberKey(tank) or UnitName(tank))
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
        display.tank:SetText("")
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
        display.healthText:SetFormattedText(T("HEALTH_PERCENT"), percent)
    else
        display.health:SetValue(0)
        display.healthText:SetText(T("HEALTH_UNAVAILABLE"))
    end
    ns.UpdateThreat(display.border, display.threat, enemy)
end

local function initialize()
    ns.InitializeLanguage()
    ns.InitializeMarkerSize()
    ns.InitializeRoles()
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
    local rolePreview
    local function refreshDisplay()
        if rolePreview then
            if rolePreview.sequence == (header.button:GetAttribute("roleRefreshSequence") or 0) then
                refresh(display, rolePreview.unit, rolePreview.checking)
                return
            end
            rolePreview = nil
        end
        refresh(display, ns.GetTankUnit(header))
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
    local function applyRoles()
        rolePreview = nil
        local excluded, raidExcluded = ns.GetTankExclusions()
        ns.ApplyTankSelection(header, ns.GetPinnedTank(), excluded, ns.GetTankChoices(), raidExcluded)
        invalidate()
    end
    applyRoles()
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
    frame:SetScript("OnEvent", function(_, event)
        if event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" then
            rolePreview = nil
            updateGroup()
        elseif event == "UNIT_NAME_UPDATE" then
            rolePreview = nil
        elseif event == "PLAYER_REGEN_ENABLED" then
            rolePreview = nil
            ns.ApplyPendingRoles()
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
            if not InCombatLockdown() then
                header:Hide()
                header:Show()
            elseif IsInGroup() and not ns.GetPinnedTank() then
                local unit, checking = ns.GetNativeTankForDisplay(ns.GetExcludedTankSlots(header))
                rolePreview = { unit = unit, checking = checking,
                    sequence = header.button:GetAttribute("roleRefreshSequence") or 0 }
            end
        end
        invalidate()
    end)
    frame:SetScript("OnShow", invalidate)
    updateGroup()
    ns.OnLanguageChanged(function()
        display.title:SetText(T("TITLE"))
        if frame:IsVisible() then refreshDisplay() end
    end)
    local setLocked, resetLayout = ns.CreateEditor(layout, applyLayout)
    local category = ns.RegisterOptions(layout, setLocked, resetLayout)
    ns.CreateOptionsButton(frame, header.button, category)
end

local startup = CreateFrame("Frame")
startup:RegisterEvent("PLAYER_LOGIN")
startup:SetScript("OnEvent", function(self)
    if InCombatLockdown() then
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        self:UnregisterAllEvents()
        initialize()
    end
end)
