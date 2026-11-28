local Icons = {}

local function line(x1, y1, x2, y2)
    love.graphics.line(x1, y1, x2, y2)
end

function Icons.draw(name, x, y, size, color)
    love.graphics.setColor(color or {0.92, 0.94, 0.97})
    love.graphics.setLineWidth(math.max(1.5, size * 0.055))

    local left = x + size * 0.2
    local top = y + size * 0.2
    local right = x + size * 0.8
    local bottom = y + size * 0.8
    local cx = x + size / 2
    local cy = y + size / 2

    if name == "select" then
        love.graphics.polygon("line",
            x + size * 0.25, y + size * 0.16,
            x + size * 0.25, y + size * 0.75,
            x + size * 0.42, y + size * 0.58,
            x + size * 0.55, y + size * 0.84,
            x + size * 0.68, y + size * 0.78,
            x + size * 0.55, y + size * 0.52,
            x + size * 0.78, y + size * 0.52,
            x + size * 0.25, y + size * 0.16
        )
    elseif name == "draw" or name == "freehand" then
        line(x + size * 0.25, y + size * 0.72, x + size * 0.68, y + size * 0.29)
        line(x + size * 0.22, y + size * 0.79, x + size * 0.34, y + size * 0.75)
        line(x + size * 0.66, y + size * 0.25, x + size * 0.75, y + size * 0.34)
    elseif name == "rectangle" then
        love.graphics.rectangle("line", x + size * 0.22, y + size * 0.25, size * 0.56, size * 0.5, 2, 2)
    elseif name == "text" then
        love.graphics.setLineWidth(math.max(2, size * 0.09))
        line(cx, top, cx, bottom)
        line(x + size * 0.28, top, x + size * 0.72, top)
    elseif name == "image" then
        love.graphics.rectangle("line", x + size * 0.19, y + size * 0.24, size * 0.62, size * 0.52, 3, 3)
        love.graphics.circle("line", x + size * 0.63, y + size * 0.39, size * 0.07)
        line(x + size * 0.24, y + size * 0.68, x + size * 0.43, y + size * 0.49)
        line(x + size * 0.43, y + size * 0.49, x + size * 0.57, y + size * 0.61)
        line(x + size * 0.57, y + size * 0.61, x + size * 0.68, y + size * 0.52)
    elseif name == "layers" then
        for i = 0, 2 do
            local offset = i * size * 0.15
            line(x + size * 0.2, cy + offset, cx, y + size * 0.25 + offset)
            line(cx, y + size * 0.25 + offset, x + size * 0.8, cy + offset)
            line(x + size * 0.8, cy + offset, cx, y + size * 0.75 + offset)
            line(cx, y + size * 0.75 + offset, x + size * 0.2, cy + offset)
        end
    elseif name == "properties" then
        for i = 0, 2 do
            local yy = y + size * (0.32 + i * 0.18)
            line(x + size * 0.22, yy, x + size * 0.78, yy)
            local knobX = x + size * ({0.43, 0.66, 0.52})[i + 1]
            love.graphics.circle("fill", knobX, yy, size * 0.07)
        end
    elseif name == "previous" then
        line(x + size * 0.62, y + size * 0.2, x + size * 0.38, cy)
        line(x + size * 0.38, cy, x + size * 0.62, y + size * 0.8)
    elseif name == "next" then
        line(x + size * 0.38, y + size * 0.2, x + size * 0.62, cy)
        line(x + size * 0.62, cy, x + size * 0.38, y + size * 0.8)
    elseif name == "add" then
        line(cx, top, cx, bottom)
        line(left, cy, right, cy)
    elseif name == "export" then
        line(cx, top, cx, cy + size * 0.08)
        line(x + size * 0.34, cy - size * 0.08, cx, cy + size * 0.12)
        line(cx, cy + size * 0.12, x + size * 0.66, cy - size * 0.08)
        line(x + size * 0.25, y + size * 0.62, x + size * 0.25, bottom)
        line(x + size * 0.25, bottom, x + size * 0.75, bottom)
        line(x + size * 0.75, bottom, x + size * 0.75, y + size * 0.62)
    elseif name == "duplicate" then
        love.graphics.rectangle("line", x + size * 0.28, y + size * 0.2, size * 0.46, size * 0.5, 2, 2)
        love.graphics.rectangle("line", x + size * 0.18, y + size * 0.3, size * 0.46, size * 0.5, 2, 2)
    elseif name == "delete" then
        love.graphics.rectangle("line", x + size * 0.27, y + size * 0.32, size * 0.46, size * 0.48, 2, 2)
        line(x + size * 0.2, y + size * 0.28, x + size * 0.8, y + size * 0.28)
        line(x + size * 0.4, y + size * 0.2, x + size * 0.6, y + size * 0.2)
    elseif name == "eye" then
        love.graphics.ellipse("line", cx, cy, size * 0.3, size * 0.2)
        love.graphics.circle("fill", cx, cy, size * 0.07)
    elseif name == "up" then
        line(x + size * 0.25, y + size * 0.62, cx, y + size * 0.36)
        line(cx, y + size * 0.36, x + size * 0.75, y + size * 0.62)
    elseif name == "down" then
        line(x + size * 0.25, y + size * 0.38, cx, y + size * 0.64)
        line(cx, y + size * 0.64, x + size * 0.75, y + size * 0.38)
    end
end

return Icons
