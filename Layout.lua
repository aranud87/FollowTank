local _, ns = ...

local function finite(value, fallback)
    if type(value) == "number" and value > -math.huge and value < math.huge then
        return value
    end
    return fallback
end

-- Offset is measured from the middle of the viewport. The two margins reserve
-- room for editor controls even when the card is dragged to a screen edge.
local function fitAxis(size, offset, viewport, minimum, maximum, before, after)
    size = math.max(minimum, math.min(maximum, size))
    if viewport and viewport > 0 then
        local available = viewport - before - after
        size = math.max(minimum, math.min(available, size))
        local middle = (before - after) / 2
        local travel = math.max(0, (available - size) / 2)
        offset = math.max(middle - travel, math.min(middle + travel, offset))
    end
    return size, offset
end

function ns.ClampLayout(layout)
    if type(layout) ~= "table" then
        layout = {}
    end
    -- UIParent reports dimensions in the same scaled units used by SetPoint.
    local screenWidth, screenHeight = UIParent:GetSize()
    layout.width, layout.x = fitAxis(finite(layout.width, 288), finite(layout.x, 0),
        finite(screenWidth), 250, 560, 12, 12)
    layout.height, layout.y = fitAxis(finite(layout.height, 88), finite(layout.y, -150),
        finite(screenHeight), 80, 180, 12, 32)
    if type(layout.locked) ~= "boolean" then
        layout.locked = true
    end
    return layout
end

function ns.LoadLayout()
    FollowTankDB = ns.ClampLayout(FollowTankDB)
    return FollowTankDB
end
