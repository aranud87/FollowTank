local _, ns = ...
local markersByPlate = {}
local markersByUnit = {}
-- Public nameplate tokens, tracked from the documented nameplate events.
local plateUnits = {}
local plateUnitsSeeded = false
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

local function updateRing(marker, event, _, powerType)
    -- Other resources (energy, holy power...) do not move the mana ring.
    if event == "UNIT_POWER_UPDATE" and canaccessvalue(powerType) and powerType
        and powerType ~= "MANA" then
        return
    end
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
    if not plateUnitsSeeded then
        -- Plates shown before this file listened (a reload) sent no ADDED.
        plateUnitsSeeded = true
        for i = 1, 150 do
            local unit = "nameplate" .. i
            if C_NamePlate.GetNamePlateForUnit(unit) then plateUnits[unit] = true end
        end
    end
    -- refreshUnit checks each token against its current public plate.
    for unit in pairs(plateUnits) do
        refreshUnit(unit)
    end
    -- Plate frames may not offer GetUnit. When they do, also catch plates
    -- added before these events were tracked.
    for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
        if not plate:IsForbidden() and plate.GetUnit then
            local unit = plate:GetUnit()
            if canaccessvalue(unit) and unit and not plateUnits[unit] then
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
events:SetScript("OnEvent", function(_, event, unit, state)
    if event == "NAME_PLATE_UNIT_ADDED" then
        if canaccessvalue(unit) and unit then plateUnits[unit] = true end
        refreshUnit(unit)
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        if canaccessvalue(unit) and unit then plateUnits[unit] = nil end
        clearMarker(markersByUnit[unit])
    elseif event == "UNIT_FACTION" then
        if not canaccessvalue(unit) or type(unit) ~= "string" then return end
        if unit:match("^nameplate%d+$") then
            if C_NamePlate.GetNamePlateForUnit(unit) then plateUnits[unit] = true end
            refreshUnit(unit)
        elseif IsInGroup() and (unit == "player" or unit:match("^party[1-4]$") or unit:match("^raid%d+$")) then
            -- The same player can be reported by roster slot, without a
            -- separate event for their plate. The player's faction affects all.
            refreshNextFrame()
        end
    elseif event == "UNIT_NAME_UPDATE" then
        -- A member can lose its readable name as well as acquire it. Retire
        -- an existing marker even if its roster membership is now unreadable.
        if not refreshQueued and canaccessvalue(unit) and unit
            and (markersByUnit[unit] or ns.IsGroupPlayer(unit)) then
            refreshNextFrame()
        end
    elseif event == "ADDON_RESTRICTION_STATE_CHANGED" then
        -- The payload is (type, state). Plates stay accessible while an
        -- activating restriction is dispatched but may become forbidden
        -- afterwards: retire the markers now. Skip combat and chat so that
        -- every pull does not blink them.
        local restriction = unit
        if restriction ~= Enum.AddOnRestrictionType.Combat
            and restriction ~= Enum.AddOnRestrictionType.Chat then
            if state == Enum.AddOnRestrictionState.Activating then
                for _, marker in pairs(markersByPlate) do
                    clearMarker(marker)
                end
            elseif state == Enum.AddOnRestrictionState.Inactive then
                -- A reload can miss ADDED for a plate that was forbidden
                -- during the initial scan and has no GetUnit method.
                plateUnitsSeeded = false
            end
        end
        -- Plate restrictions can change after the event returns.
        refreshNextFrame()
    elseif event == "ROLE_CHANGED_INFORM" or event == "PLAYER_ROLES_ASSIGNED" then
        -- Role data can change after the event returns.
        refreshNextFrame()
    elseif IsInGroup() then
        -- Coalesce roster and zoning bursts into one rebuild per frame.
        refreshNextFrame()
    else
        -- Leaving the group retires the markers at once.
        refreshVisible()
    end
end)
