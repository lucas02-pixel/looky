local Icons = require("src.ui.icons")

local Layers = {}
local font

local colors = {
    panel = {0.15, 0.16, 0.18},
    field = {0.10, 0.11, 0.13},
    white = {0.94, 0.95, 0.97},
    muted = {0.58, 0.61, 0.66},
    accent = {0.35, 0.62, 0.96},
    border = {0.25, 0.27, 0.30}
}

local names = {
    text = "Texto",
    rectangle = "Forma",
    image = "Imagem",
    freehand = "Desenho"
}

function Layers.draw(elements, selected, x, y, width, height, scroll)
    font = font or love.graphics.newFont(12)
    local rowHeight = 48
    local visibleCount = math.max(1, math.floor(height / rowHeight))
    local maxScroll = math.max(0, #elements - visibleCount)
    scroll = math.max(0, math.min(scroll, maxScroll))
    local rows = {}
    love.graphics.setScissor(x, y, width, height)
    for visibleIndex = scroll + 1, math.min(#elements, scroll + visibleCount) do
        local elementIndex = #elements - visibleIndex + 1
        local element = elements[elementIndex]
        local rowY = y + (visibleIndex - scroll - 1) * rowHeight
        local row = {x = x, y = rowY, width = width, height = rowHeight - 4}
        local typeName = names[element.type] or "Objeto"
        local ordinal = 0
        for i = 1, elementIndex do
            if names[elements[i].type] == typeName then
                ordinal = ordinal + 1
            end
        end
        local item = {
            element = element,
            index = elementIndex,
            row = row,
            eye = {x = x + 5, y = rowY + 9, width = 25, height = 25},
            up = {x = x + width - 49, y = rowY + 9, width = 20, height = 25},
            down = {x = x + width - 26, y = rowY + 9, width = 20, height = 25}
        }
        rows[#rows + 1] = item

        love.graphics.setColor(element == selected and colors.accent or colors.panel)
        love.graphics.rectangle("fill", row.x, row.y, row.width, row.height, 5, 5)
        love.graphics.setColor(element.visible == false and colors.muted or colors.white)
        Icons.draw("eye", item.eye.x + 3, item.eye.y + 3, 18)
        Icons.draw(element.type, x + 34, rowY + 12, 21, element.visible == false and colors.muted or colors.white)
        love.graphics.setColor(element.visible == false and colors.muted or colors.white)
        love.graphics.setFont(font)
        love.graphics.print(typeName .. " " .. ordinal, x + 61, rowY + 14)

        love.graphics.setColor(colors.field)
        love.graphics.rectangle("fill", item.up.x, item.up.y, item.up.width, item.up.height, 4, 4)
        love.graphics.rectangle("fill", item.down.x, item.down.y, item.down.width, item.down.height, 4, 4)
        Icons.draw("up", item.up.x + 3, item.up.y + 3, 14, colors.muted)
        Icons.draw("down", item.down.x + 3, item.down.y + 3, 14, colors.muted)
    end
    love.graphics.setScissor()

    return rows, maxScroll
end

return Layers
