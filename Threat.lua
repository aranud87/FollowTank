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
    local r, g, b = 0.72, 0.75, 0.78
    if type(percent) == "number" then
        if canaccessvalue(percent) then
            r, g, b = threatColor(percent)
            -- Show 70% only once the red threshold is reached.
            percent = math.floor(percent)
        else
            -- The client can expose the native warning state while protecting the percentage.
            local state = UnitThreatSituation("player", unit)
            if canaccessvalue(state) and (state == 1 or state == 2 or state == 3) then
                r, g, b = 0.98, 0.24, 0.27
            end
        end
        label:SetFormattedText(T("THREAT_PERCENT"), percent)
    else
        label:SetText(T("THREAT_UNAVAILABLE"))
    end
    label:SetTextColor(r, g, b)
end
