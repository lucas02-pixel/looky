local Freehand = {}
Freehand.__index = Freehand

function Freehand.new(x, y, color)
    return setmetatable({
        type = "freehand",
        x = x,
        y = y,
        points = {{x = x, y = y}},
        color = color or {0.12, 0.13, 0.16},
        strokeWidth = 6,
        visible = true
    }, Freehand)
end

function Freehand:addPoint(x, y)
    self.points[#self.points + 1] = {x = x, y = y}
end

function Freehand:moveBy(dx, dy)
    self.x = self.x + dx
    self.y = self.y + dy
    for _, point in ipairs(self.points) do
        point.x = point.x + dx
        point.y = point.y + dy
    end
end

function Freehand:getBounds()
    local minX, minY = math.huge, math.huge
    local maxX, maxY = -math.huge, -math.huge
    for _, point in ipairs(self.points) do
        minX = math.min(minX, point.x)
        minY = math.min(minY, point.y)
        maxX = math.max(maxX, point.x)
        maxY = math.max(maxY, point.y)
    end
    return {
        x = minX,
        y = minY,
        width = math.max(maxX - minX, self.strokeWidth),
        height = math.max(maxY - minY, self.strokeWidth)
    }
end

function Freehand:contains(x, y)
    local bounds = self:getBounds()
    local padding = self.strokeWidth + 8
    return x >= bounds.x - padding and x <= bounds.x + bounds.width + padding
        and y >= bounds.y - padding and y <= bounds.y + bounds.height + padding
end

function Freehand:draw()
    love.graphics.setColor(self.color)
    love.graphics.setLineWidth(self.strokeWidth)
    if #self.points == 1 then
        local point = self.points[1]
        love.graphics.circle("fill", point.x, point.y, self.strokeWidth / 2)
        return
    end
    local vertices = {}
    for _, point in ipairs(self.points) do
        vertices[#vertices + 1] = point.x
        vertices[#vertices + 1] = point.y
    end
    love.graphics.line(vertices)
end

return Freehand
