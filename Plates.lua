local _, ns = ...
local markersByPlate = {}
local markersByUnit = {}
local circleTexture = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

local function circle(parent, layer, r, g, b)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetTexture(circleTexture)
    texture:SetPoint("CENTER")
    texture:SetVertexColor(r, g, b)
    return texture
end

local function resizeMarker(marker, diameter)
    if marker.diameter == diameter then return end
    local center = diameter * 25 / 32
    local icon = diameter * 19 / 32
    marker:SetSize(diameter, diameter)
    marker.track:SetSize(diameter, diameter)
    marker.fill:SetSize(diameter, diameter)
    marker.center:SetSize(center, center)
    marker.icon:SetSize(icon, icon)
    marker.diameter = diameter
end

local function hasAccessiblePlate(marker)
    return marker.unit and markersByUnit[marker.unit] == marker and not marker.plate:IsForbidden()
        and C_NamePlate.GetNamePlateForUnit(marker.unit) == marker.plate
end

local function updateRing(marker)
    if not hasAccessiblePlate(marker) then return end
    -- The native radial renderer accepts the client's opaque fraction directly.
    local fraction
    if marker.role == "TANK" then
        fraction = UnitHealthPercent(marker.unit, false)
    elseif UnitHasPowerType(marker.unit, Enum.PowerType.Mana) then
        fraction = UnitPowerPercent(marker.unit, Enum.PowerType.Mana)
    end
    local available = type(fraction) == "number"
    marker.track:SetShown(available)
    marker.fill:SetShown(available)
    if available then
        marker.fill:SetRadialProgressBarPercent(fraction)
    end
end

local function createMarker(plate)
    local marker = CreateFrame("Frame", nil, plate)
    marker.plate = plate
    marker:SetPoint("BOTTOM", plate, "TOP", 0, 8)
    marker:EnableMouse(false)

    marker.track = circle(marker, "BACKGROUND", 0.18, 0.21, 0.24)
    marker.fill = circle(marker, "BORDER", 1, 1, 1)
    marker.center = circle(marker, "ARTWORK", 0.035, 0.055, 0.075)
    marker.icon = marker:CreateTexture(nil, "OVERLAY")
    marker.icon:SetPoint("CENTER")
    marker:SetScript("OnEvent", updateRing)
    markersByPlate[plate] = marker
    return marker
end

local function clearMarker(marker)
    if not marker or not marker.unit then return end
    if markersByUnit[marker.unit] == marker then
        markersByUnit[marker.unit] = nil
    end
    -- A formerly accessible plate may already be restricted. A later public
    -- assignment will clear its previous subscriptions before reusing it.
    if marker.plate:IsForbidden() then return end
    marker:UnregisterAllEvents()
    marker:Hide()
    marker.unit = nil
    marker.role = nil
end

local function refreshUnit(unit)
    clearMarker(markersByUnit[unit])
    -- The default lookup excludes Blizzard's forbidden nameplate pool.
    local plate = C_NamePlate.GetNamePlateForUnit(unit)
    if not plate or plate:IsForbidden() then
        return
    end
    local marker = markersByPlate[plate]
    clearMarker(marker)
    if not IsInGroup() or not UnitIsFriend("player", unit) then
        return
    end
    local role = ns.GetDisplayRole(unit)
    if not canaccessvalue(role) or (role ~= "TANK" and role ~= "HEALER") then
        return
    end
    marker = marker or createMarker(plate)
    resizeMarker(marker, ns.GetMarkerSize())
    marker.unit = unit
    marker.role = role
    markersByUnit[unit] = marker
    if role == "TANK" then
        marker.icon:SetAtlas("UI-LFG-RoleIcon-Tank")
        marker.fill:SetVertexColor(0.28, 0.94, 0.67)
        marker:RegisterUnitEvent("UNIT_HEALTH", unit)
        marker:RegisterUnitEvent("UNIT_MAXHEALTH", unit)
    else
        marker.icon:SetAtlas("UI-LFG-RoleIcon-Healer")
        marker.fill:SetVertexColor(0.27, 0.68, 1)
        marker:RegisterUnitEvent("UNIT_POWER_UPDATE", unit)
        marker:RegisterUnitEvent("UNIT_MAXPOWER", unit)
        marker:RegisterUnitEvent("UNIT_DISPLAYPOWER", unit)
    end
    updateRing(marker)
    marker:Show()
end

local function refreshVisible()
    -- Include cached markers whose public unit disappeared while their plate
    -- was forbidden. Retire them as soon as it is accessible, even in solo.
    for _, marker in pairs(markersByPlate) do
        clearMarker(marker)
    end
    if not IsInGroup() then
        return
    end
    for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
        if not plate:IsForbidden() and plate.GetUnit then
            local unit = plate:GetUnit()
            if canaccessvalue(unit) and unit then
                refreshUnit(unit)
            end
        end
    end
end

local refreshQueued = false
local function refreshNextFrame()
    if refreshQueued then return end
    refreshQueued = true
    C_Timer.After(0, function()
        refreshQueued = false
        -- Roster slots, plate ownership and restrictions may have changed.
        refreshVisible()
    end)
end

ns.OnRolesChanged(refreshVisible)
ns.OnMarkerSizeChanged(function()
    local diameter = ns.GetMarkerSize()
    for _, marker in pairs(markersByUnit) do
        if hasAccessiblePlate(marker) then resizeMarker(marker, diameter) end
    end
end)

local events = CreateFrame("Frame")
events:RegisterEvent("NAME_PLATE_UNIT_ADDED")
events:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("UNIT_NAME_UPDATE")
events:RegisterEvent("PLAYER_ROLES_ASSIGNED")
events:RegisterEvent("ROLE_CHANGED_INFORM")
events:RegisterEvent("UNIT_FACTION")
events:RegisterEvent("ADDON_RESTRICTION_STATE_CHANGED")
events:SetScript("OnEvent", function(_, event, unit)
    if event == "NAME_PLATE_UNIT_ADDED" then
        refreshUnit(unit)
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        clearMarker(markersByUnit[unit])
    elseif event == "UNIT_FACTION" then
        if canaccessvalue(unit) and unit and unit:match("^nameplate%d+$") then
            refreshUnit(unit)
        end
    elseif event == "UNIT_NAME_UPDATE" then
        -- A member can lose its readable name as well as acquire it. Retire
        -- an existing marker even if its roster membership is now unreadable.
        if not refreshQueued and canaccessvalue(unit) and unit
            and (markersByUnit[unit] or ns.IsGroupPlayer(unit)) then
            refreshNextFrame()
        end
    elseif event == "ADDON_RESTRICTION_STATE_CHANGED" or event == "ROLE_CHANGED_INFORM"
        or event == "PLAYER_ROLES_ASSIGNED" then
        -- Role data and plate restrictions can change after the event returns.
        refreshNextFrame()
    else
        refreshVisible()
    end
end)
