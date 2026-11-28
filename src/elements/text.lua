
local Text = {}
Text.__index = Text

function Text.new(properties)
    local self = setmetatable({}, Text)

    self.type = "text"
    self.visible = true

    self.text = properties.text or "Novo texto"
    self.x = properties.x or 0
    self.y = properties.y or 0
    self.width = properties.width or 400

    self.fontSize = properties.fontSize or 32
    self.color = properties.color or {0.1, 0.1, 0.1}

    self.font = love.graphics.newFont(self.fontSize)

    return self
end

function Text:getBounds()
    local _, lines = self.font:getWrap(self.text, self.width)
    return {
        x = self.x,
        y = self.y,
        width = math.max(self.width, 10),
        height = math.max(#lines, 1) * self.font:getHeight()
    }
end

function Text:contains(x, y)
    local bounds = self:getBounds()

    return
        x >= bounds.x - 8 and
        x <= bounds.x + bounds.width + 8 and
        y >= bounds.y - 8 and
        y <= bounds.y + bounds.height + 8
end

function Text:draw()
    love.graphics.setFont(self.font)
    love.graphics.setColor(self.color)

    love.graphics.printf(
        self.text,
        self.x,
        self.y,
        self.width,
        "left"
    )
end

return Text
