local Rectangle = {}
Rectangle.__index = Rectangle

function Rectangle.new(properties)
    local self = setmetatable({}, Rectangle)
    self.type = "rectangle"
    self.visible = true
    self.x = properties.x or 0
    self.y = properties.y or 0
    self.width = properties.width or 260
    self.height = properties.height or 150
    self.color = properties.color or {0.25, 0.55, 0.85}
    return self
end

function Rectangle:getBounds()
    return {
        x = self.x,
        y = self.y,
        width = self.width,
        height = self.height
    }
end

function Rectangle:contains(x, y)
    return x >= self.x and x <= self.x + self.width
        and y >= self.y and y <= self.y + self.height
end

function Rectangle:draw()
    love.graphics.setColor(self.color)
    love.graphics.rectangle("fill", self.x, self.y, self.width, self.height)
end

return Rectangle
