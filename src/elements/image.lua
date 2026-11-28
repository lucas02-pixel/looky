local Image = {}
Image.__index = Image

function Image.new(imageData, x, y, encodedData)
    local texture = love.graphics.newImage(imageData)
    local sourceWidth = texture:getWidth()
    local sourceHeight = texture:getHeight()
    local scale = math.min(1, 560 / sourceWidth, 420 / sourceHeight)
    if not encodedData then
        encodedData = imageData:encode("png"):getString()
    end

    return setmetatable({
        type = "image",
        image = texture,
        data = encodedData,
        x = x or 0,
        y = y or 0,
        width = sourceWidth * scale,
        height = sourceHeight * scale,
        visible = true
    }, Image)
end

function Image:getBounds()
    return {
        x = self.x,
        y = self.y,
        width = self.width,
        height = self.height
    }
end

function Image:contains(x, y)
    return x >= self.x and x <= self.x + self.width
        and y >= self.y and y <= self.y + self.height
end

function Image:draw()
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(
        self.image,
        self.x,
        self.y,
        0,
        self.width / self.image:getWidth(),
        self.height / self.image:getHeight()
    )
end

return Image
