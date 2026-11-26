local _, ns = ...

local MIN_WIDTH, MIN_HEIGHT = 160, 54
local DEFAULT_WIDTH, DEFAULT_HEIGHT = 192, 60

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
    layout.width, layout.x = fitAxis(finite(layout.width, DEFAULT_WIDTH), finite(layout.x, 0),
        finite(screenWidth), MIN_WIDTH, 560, 12, 12)
    layout.height, layout.y = fitAxis(finite(layout.height, DEFAULT_HEIGHT), finite(layout.y, -150),
        finite(screenHeight), MIN_HEIGHT, 180, 12, 32)
    if type(layout.locked) ~= "boolean" then
        layout.locked = true
    end
    return layout
end

function ns.LoadLayout()
    local layout = type(FollowTankDB) == "table" and FollowTankDB or {}
    if layout.sizeVersion == nil then
        -- Adopt the new default and minimum once. Leave custom sizes alone,
        -- including a deliberate return to the old dimensions after updating.
        if layout.width == 288 and layout.height == 88 then
            layout.width, layout.height = DEFAULT_WIDTH, DEFAULT_HEIGHT
        elseif layout.width == 250 and layout.height == 80 then
            layout.width, layout.height = MIN_WIDTH, MIN_HEIGHT
        end
        layout.sizeVersion = 1
    end
    FollowTankDB = ns.ClampLayout(layout)
    return FollowTankDB
end
