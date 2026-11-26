local _, ns = ...
local T = ns.T

local function createLayer(owner, minimum, maximum, level, r, g, b)
    local bar = CreateFrame("StatusBar", nil, owner)
    bar:EnableMouse(false)
    bar:SetAllPoints(owner)
    bar:SetFrameLevel(owner:GetFrameLevel() + level)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetStatusBarColor(r, g, b)
    bar:SetMinMaxValues(minimum, maximum)
    bar:SetValue(minimum)
    return bar
end

function ns.CreateThreatBorder(owner)
    local base = owner:CreateTexture(nil, "BORDER")
    base:SetAllPoints(owner)
    base:SetColorTexture(0.43, 0.46, 0.50, 1)

    -- Native threat states are integers. Each bar is either empty or full at
    -- these bounds. The client can render even a secret state without Lua
    -- inspecting it, doing arithmetic on it, or reading back the bar value.
    return {
        base = base,
        warning = createLayer(owner, 0, 1, 1, 1.00, 0.59, 0.13),
        aggro = createLayer(owner, 1, 2, 2, 0.98, 0.24, 0.27),
    }
end

function ns.UpdateThreat(border, label, unit)
    local status, percent
    if unit then
        -- The client may restrict the status and detailed values separately.
        status = UnitThreatSituation("player", unit)
        local _, detailedStatus, scaledPercent = UnitDetailedThreatSituation("player", unit)
        if type(status) ~= "number" then
            status = detailedStatus
        end
        percent = scaledPercent
    end

    if type(status) == "number" then
        border.base:SetColorTexture(0.22, 0.84, 0.48, 1)
    else
        border.base:SetColorTexture(0.43, 0.46, 0.50, 1)
        status = 0
    end
    border.warning:SetValue(status)
    border.aggro:SetValue(status)

    if type(percent) == "number" then
        label:SetFormattedText(T("THREAT_PERCENT"), percent)
    else
        label:SetText(T("THREAT_UNAVAILABLE"))
    end
end
