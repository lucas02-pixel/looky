local Properties = {}

local colors = {
    white = {0.94, 0.95, 0.97},
    muted = {0.58, 0.61, 0.66},
    field = {0.10, 0.11, 0.13},
    accent = {0.35, 0.62, 0.96},
    border = {0.25, 0.27, 0.30}
}

local palette = {
    {0.12, 0.13, 0.16},
    {0.94, 0.95, 0.97},
    {0.91, 0.30, 0.29},
    {0.98, 0.69, 0.25},
    {0.25, 0.70, 0.48},
    {0.25, 0.55, 0.85},
    {0.61, 0.40, 0.86}
}

local fields = {}
local swatches = {}
local activeField
local inputValue = ""
local replaceOnInput = false
local font
local smallFont
local onChange

local function commit()
    if activeField and Properties.dirty and onChange then
        onChange(activeField == "text" and "Texto editado" or "Propriedades editadas")
    end
    Properties.dirty = false
end

function Properties.setOnChange(callback)
    onChange = callback
end

function Properties.reset()
    commit()
    activeField = nil
    inputValue = ""
    replaceOnInput = false
end

function Properties.focus(name)
    commit()
    activeField = name
    inputValue = ""
    replaceOnInput = false
    Properties.dirty = false
end

local function valueFor(element, name)
    if name == "text" then
        return element.text
    end
    return tostring(math.floor(element[name] + 0.5))
end

local function drawField(element, name, label, x, y, width, height)
    love.graphics.setFont(smallFont)
    love.graphics.setColor(colors.muted)
    love.graphics.print(label, x, y)

    local box = {x = x, y = y + 17, width = width, height = height}
    fields[name] = box
    love.graphics.setColor(activeField == name and colors.accent or colors.border)
    love.graphics.rectangle("line", box.x, box.y, box.width, box.height, 5, 5)
    love.graphics.setColor(colors.field)
    love.graphics.rectangle("fill", box.x + 1, box.y + 1, box.width - 2, box.height - 2, 4, 4)
    love.graphics.setColor(colors.white)
    love.graphics.setFont(font)
    local value = activeField == name and inputValue or valueFor(element, name)
    love.graphics.printf(value, box.x + 8, box.y + 8, box.width - 16, "left")
    if activeField == name then
        local cursorX = box.x + 8 + font:getWidth(value)
        love.graphics.rectangle("fill", cursorX, box.y + 7, 1, 17)
    end
end

function Properties.draw(element, x, y, width, height)
    font = font or love.graphics.newFont(13)
    smallFont = smallFont or love.graphics.newFont(11)
    fields = {}
    swatches = {}
    love.graphics.setFont(font)
    love.graphics.setColor(colors.white)
    love.graphics.print("Propriedades", x, y)

    if not element then
        love.graphics.setFont(smallFont)
        love.graphics.setColor(colors.muted)
        love.graphics.printf(
            "Selecione um objeto no slide para editar suas propriedades.",
            x,
            y + 38,
            width,
            "left"
        )
        return
    end

    love.graphics.setFont(smallFont)
    local typeName = {
        text = "TEXTO",
        rectangle = "RETÂNGULO",
        image = "IMAGEM",
        freehand = "DESENHO"
    }
    love.graphics.setColor(colors.accent)
    love.graphics.print(typeName[element.type] or "OBJETO", x, y + 30)

    local gap = 8
    local columnWidth = (width - gap) / 2
    local rowY = y + 56
    drawField(element, "x", "Posição X", x, rowY, columnWidth, 34)
    drawField(element, "y", "Posição Y", x + columnWidth + gap, rowY, columnWidth, 34)

    rowY = rowY + 64
    if element.type == "text" then
        drawField(element, "width", "Largura", x, rowY, columnWidth, 34)
        drawField(element, "fontSize", "Tamanho da fonte", x + columnWidth + gap, rowY, columnWidth, 34)
        rowY = rowY + 64
        drawField(element, "text", "Conteúdo", x, rowY, width, 54)
    elseif element.type == "freehand" then
        drawField(element, "strokeWidth", "Espessura", x, rowY, columnWidth, 34)
        rowY = rowY + 64
    elseif element.type == "image" then
        drawField(element, "width", "Largura", x, rowY, columnWidth, 34)
        drawField(element, "height", "Altura", x + columnWidth + gap, rowY, columnWidth, 34)
        rowY = rowY + 64
    else
        drawField(element, "width", "Largura", x, rowY, columnWidth, 34)
        drawField(element, "height", "Altura", x + columnWidth + gap, rowY, columnWidth, 34)
    end

    rowY = rowY + (element.type == "text" and 80 or 0)
    if element.color then
        love.graphics.setFont(smallFont)
        love.graphics.setColor(colors.muted)
        love.graphics.print("Cor", x, rowY)
        for i, color in ipairs(palette) do
            local box = {x = x + (i - 1) * 25, y = rowY + 19, width = 19, height = 19}
            swatches[i] = {box = box, color = color}
            love.graphics.setColor(color)
            love.graphics.rectangle("fill", box.x, box.y, box.width, box.height, 4, 4)
            if math.abs(element.color[1] - color[1]) < 0.02
                and math.abs(element.color[2] - color[2]) < 0.02
                and math.abs(element.color[3] - color[3]) < 0.02 then
                love.graphics.setColor(colors.accent)
                love.graphics.rectangle("line", box.x - 2, box.y - 2, box.width + 4, box.height + 4, 5, 5)
            end
        end
    end
end

local function assign(element, name, value)
    if name == "text" then
        if element.text ~= value then
            Properties.dirty = true
        end
        element.text = value
        return
    end
    local number = tonumber(value)
    if not number then
        return
    end
    if name == "width" or name == "height" or name == "fontSize" or name == "strokeWidth" then
        number = math.max(name == "fontSize" and 8 or (name == "strokeWidth" and 1 or 20), number)
    end
    if name == "fontSize" then
        if element.fontSize ~= number then
            Properties.dirty = true
        end
        element.fontSize = number
        element.font = love.graphics.newFont(number)
    elseif name == "strokeWidth" then
        if element.strokeWidth ~= number then
            Properties.dirty = true
        end
        element.strokeWidth = number
    elseif element.type == "freehand" and (name == "x" or name == "y") then
        local delta = number - element[name]
        if delta ~= 0 then
            Properties.dirty = true
            if name == "x" then
                element:moveBy(delta, 0)
            else
                element:moveBy(0, delta)
            end
        end
    else
        if element[name] ~= number then
            Properties.dirty = true
        end
        element[name] = number
    end
end

function Properties.mousepressed(x, y, element)
    for name, box in pairs(fields) do
        if x >= box.x and x <= box.x + box.width and y >= box.y and y <= box.y + box.height then
            commit()
            activeField = name
            inputValue = valueFor(element, name)
            replaceOnInput = true
            return true
        end
    end
    for _, swatch in ipairs(swatches) do
        local box = swatch.box
        if x >= box.x and x <= box.x + box.width and y >= box.y and y <= box.y + box.height then
            commit()
            if element and element.color then
                local color = swatch.color
                if element.color[1] ~= color[1] or element.color[2] ~= color[2]
                    or element.color[3] ~= color[3] then
                    element.color = {color[1], color[2], color[3]}
                    if onChange then
                        onChange("Cor alterada")
                    end
                end
            end
            activeField = nil
            return true
        end
    end
    commit()
    activeField = nil
    return false
end

function Properties.textinput(text, element)
    if not activeField then
        return
    end
    if replaceOnInput then
        inputValue = ""
        replaceOnInput = false
    end
    if activeField == "text" then
        inputValue = inputValue .. text
    elseif text:match("^[%d%.%-]+$") then
        inputValue = inputValue .. text
    end
    assign(element, activeField, inputValue)
end

function Properties.keypressed(key, element)
    if not activeField then
        return false
    end
    if key == "backspace" then
        if replaceOnInput then
            inputValue = ""
            replaceOnInput = false
        else
            inputValue = inputValue:sub(1, -2)
        end
        assign(element, activeField, inputValue)
    elseif key == "return" or key == "kpenter" or key == "escape" then
        commit()
        activeField = nil
    end
    return true
end

return Properties
