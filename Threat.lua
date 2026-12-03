local _, ns = ...
local T = ns.T

local function threatColor(percent)
    if percent >= 70 then
        return 0.98, 0.24, 0.27
    end
    -- Blend from green at 45% to yellow at 50%, then hold yellow until 70%.
    local blend = math.max(0, math.min(1, (percent - 45) / 5))
    return 0.22 + 0.78 * blend, 0.88, 0.23
end

function ns.UpdateThreat(label, unit)
    local percent
    if unit then
        percent = select(3, UnitDetailedThreatSituation("player", unit))
    end
    if type(percent) == "number" and canaccessvalue(percent) then
        label:SetTextColor(threatColor(percent))
        -- Show 70% only once the red threshold is reached.
        label:SetFormattedText(T("THREAT_PERCENT"), math.floor(percent))
        return
    end

    label:SetTextColor(0.72, 0.75, 0.78)
    if type(percent) == "number" then
        -- The native label can still display a percentage restricted by the game.
        label:SetFormattedText(T("THREAT_PERCENT"), percent)
    else
        label:SetText(T("THREAT_UNAVAILABLE"))
    end
end
