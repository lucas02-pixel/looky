local Slide = require("src.slide")
local Text = require("src.elements.text")
local Rectangle = require("src.elements.rectangle")
local Image = require("src.elements.image")
local Freehand = require("src.elements.freehand")
local Properties = require("src.ui.properties")
local Layers = require("src.ui.layers")
local Icons = require("src.ui.icons")
local Home = require("src.ui.home")
local LookyExport = require("src.export.looky")
local PptxExport = require("src.export.pptx")

local App = {}

local colors = {
    background = {0.09, 0.095, 0.11},
    sidebar = {0.12, 0.13, 0.15},
    panel = {0.15, 0.16, 0.18},
    field = {0.10, 0.11, 0.13},
    canvas = {0.96, 0.96, 0.95},
    white = {0.94, 0.95, 0.97},
    muted = {0.58, 0.61, 0.66},
    accent = {0.35, 0.62, 0.96},
    border = {0.25, 0.27, 0.30},
    history = {0.15, 0.16, 0.18},
    historyText = {0.94, 0.95, 0.97},
    historyLine = {0.25, 0.27, 0.30}
}

local function setColor(color)
    love.graphics.setColor(color)
end

local function inside(x, y, box)
    return box and x >= box.x and x <= box.x + box.width
        and y >= box.y and y <= box.y + box.height
end

local function drawIconButton(box, icon, active)
    setColor(active and colors.accent or colors.panel)
    love.graphics.rectangle("fill", box.x, box.y, box.width, box.height, 8, 8)
    local iconSize = math.min(24, box.width - 6, box.height - 6)
    Icons.draw(icon, box.x + (box.width - iconSize) / 2, box.y + (box.height - iconSize) / 2, iconSize)
end

function App.load()
    App.font = love.graphics.newFont(13)
    App.titleFont = love.graphics.newFont(18)
    App.smallFont = love.graphics.newFont(11)
    App.slides = {Slide.new()}
    App.currentSlideIndex = 1
    App.selectedElement = nil
    App.tool = "select"
    App.rightTab = "properties"
    App.dragging = false
    App.resizing = false
    App.drawing = false
    App.pendingImagePosition = nil
    App.history = {"Apresentação criada"}
    App.buttons = {}
    App.toolBoxes = {}
    App.slideRows = {}
    App.layerRows = {}
    App.slideScroll = 0
    App.layerScroll = 0
    App.canvas = {}
    App.screen = "home"
    App.hasPresentation = false
    App.isDirty = false
    App.presentationName = "Minha apresentação"
    App.exportOpen = false
    App.exportFilename = "minha_apresentacao"
    App.exportStatus = nil
    App.exportFocus = false
    App.exportReplaceOnInput = false
    App.importConfirmOpen = false
    App.pendingImport = nil
    Properties.reset()
end

local function currentSlide()
    return App.slides[App.currentSlideIndex]
end

local function startPresentation()
    App.slides = {Slide.new()}
    App.currentSlideIndex = 1
    App.selectedElement = nil
    App.tool = "select"
    App.rightTab = "properties"
    App.history = {"Apresentação criada"}
    App.presentationName = "Minha apresentação"
    App.slideScroll = 0
    App.layerScroll = 0
    App.hasPresentation = true
    App.isDirty = false
    App.screen = "editor"
    App.notice = nil
    Properties.reset()
end

local function addHistory(message)
    App.isDirty = true
    table.insert(App.history, 1, message)
    while #App.history > 5 do
        table.remove(App.history)
    end
end

Properties.setOnChange(addHistory)

local function safeFilename(name)
    local parts = {}
    name = tostring(name or "")
    for i = 1, #name do
        local character = name:sub(i, i)
        local byte = name:byte(i)
        if byte >= 128 or character:match("[%w%s%._%-]") then
            parts[#parts + 1] = character
        end
    end
    local result = table.concat(parts):gsub("%s+", "_"):gsub("^_+", ""):gsub("_+$", "")
    result = result:gsub("%.[%w]+$", ""):gsub("[%. ]+$", "")
    if result == "" then
        result = "minha_apresentacao"
    end
    return result:sub(1, 64)
end

local function exportPresentation(format)
    local baseName = safeFilename(App.exportFilename)
    App.exportFilename = baseName
    local ok, data
    if format == "looky" then
        ok, data = pcall(LookyExport.encode, App.slides, App.presentationName)
    else
        ok, data = pcall(PptxExport.encode, App.slides, App.presentationName)
    end
    if not ok then
        App.exportStatus = "Falha na exportação: " .. tostring(data)
        return
    end

    local filename = baseName .. "." .. format
    local saved, result = love.filesystem.write(filename, data)
    if not saved then
        App.exportStatus = "Não foi possível salvar: " .. tostring(result)
        return
    end
    App.exportStatus = "Exportado para: " .. love.filesystem.getSaveDirectory() .. "/" .. filename
    App.isDirty = false
end

local function buildLookySlides(document)
    local slides = {}
    for _, sourceSlide in ipairs(document.slides) do
        local slide = Slide.new()
        slide.width = sourceSlide.width
        slide.height = sourceSlide.height
        for _, source in ipairs(sourceSlide.elements) do
            local element
            if source.type == "text" then
                element = Text.new({
                    text = source.text,
                    x = source.x,
                    y = source.y,
                    width = source.width,
                    fontSize = source.fontSize,
                    color = source.color
                })
            elseif source.type == "rectangle" then
                element = Rectangle.new({
                    x = source.x,
                    y = source.y,
                    width = source.width,
                    height = source.height,
                    color = source.color
                })
            elseif source.type == "freehand" then
                element = Freehand.new(source.x, source.y, source.color)
                element.points = source.points
                element.strokeWidth = source.strokeWidth
            elseif source.type == "image" then
                local fileData = love.filesystem.newFileData(source.data, "embedded.png")
                local imageData = love.image.newImageData(fileData)
                element = Image.new(imageData, source.x, source.y, source.data)
                element.width = source.width
                element.height = source.height
            end
            element.visible = source.visible
            slide.elements[#slide.elements + 1] = element
        end
        slides[#slides + 1] = slide
    end
    return slides
end

local function applyLookyDocument(document, slides)
    App.slides = slides
    App.currentSlideIndex = 1
    App.selectedElement = nil
    App.tool = "select"
    App.rightTab = "properties"
    App.presentationName = document.title
    App.history = {"Arquivo .looky aberto"}
    App.slideScroll = 0
    App.layerScroll = 0
    App.hasPresentation = true
    App.isDirty = false
    App.screen = "editor"
    App.notice = nil
    App.importConfirmOpen = false
    App.pendingImport = nil
    Properties.reset()
end

function App.openLooky(contents)
    local decoded, document = pcall(LookyExport.decode, contents)
    if not decoded then
        App.notice = "Arquivo .looky inválido: " .. tostring(document)
        return false
    end

    local built, slides = pcall(buildLookySlides, document)
    if not built then
        App.notice = "Não foi possível abrir o arquivo: " .. tostring(slides)
        return false
    end

    Properties.reset()
    if App.isDirty then
        App.pendingImport = {document = document, slides = slides}
        App.importConfirmOpen = true
        return true
    end

    applyLookyDocument(document, slides)
    return true
end

local function confirmImport()
    if App.pendingImport then
        applyLookyDocument(App.pendingImport.document, App.pendingImport.slides)
    end
end

local function getLayout()
    local width, height = love.graphics.getDimensions()
    local leftWidth = 108
    local inspectorWidth = 220
    local topHeight = 54
    local historyHeight = 112
    local canvasArea = {
        x = leftWidth + 16,
        y = topHeight + 16,
        width = width - leftWidth - inspectorWidth - 48,
        height = height - topHeight - historyHeight - 36
    }

    canvasArea.width = math.max(canvasArea.width, 220)
    canvasArea.height = math.max(canvasArea.height, 150)

    local scale = math.min(
        canvasArea.width / 1280,
        canvasArea.height / 720
    )
    local canvasWidth = 1280 * scale
    local canvasHeight = 720 * scale

    return {
        width = width,
        height = height,
        leftWidth = leftWidth,
        inspectorWidth = inspectorWidth,
        topHeight = topHeight,
        historyHeight = historyHeight,
        canvas = {
            x = canvasArea.x + (canvasArea.width - canvasWidth) / 2,
            y = canvasArea.y + (canvasArea.height - canvasHeight) / 2,
            width = canvasWidth,
            height = canvasHeight,
            scale = scale
        },
        inspector = {
            x = width - inspectorWidth,
            y = topHeight,
            width = inspectorWidth,
            height = height - topHeight - historyHeight
        },
        history = {
            x = leftWidth,
            y = height - historyHeight,
            width = width - leftWidth,
            height = historyHeight
        }
    }
end

local function drawExportDialog()
    local width, height = love.graphics.getDimensions()
    local cardWidth = math.min(560, width - 32)
    local cardHeight = math.min(410, height - 32)
    local x = (width - cardWidth) / 2
    local y = (height - cardHeight) / 2
    local field = {x = x + 32, y = y + 124, width = cardWidth - 64, height = 40}
    local buttonWidth = (cardWidth - 76) / 2
    App.exportNameBox = field
    App.exportButtons = {}

    love.graphics.setColor(0, 0, 0, 0.68)
    love.graphics.rectangle("fill", 0, 0, width, height)
    setColor(colors.panel)
    love.graphics.rectangle("fill", x, y, cardWidth, cardHeight, 14, 14)

    setColor(colors.white)
    love.graphics.setFont(App.titleFont)
    love.graphics.print("Exportar apresentação", x + 32, y + 27)
    setColor(colors.muted)
    love.graphics.setFont(App.smallFont)
    love.graphics.print("Escolha um formato e dê um nome ao arquivo.", x + 32, y + 62)
    love.graphics.print("Nome do arquivo", x + 32, y + 96)

    setColor(App.exportFocus and colors.accent or colors.border)
    love.graphics.rectangle("line", field.x, field.y, field.width, field.height, 6, 6)
    setColor(colors.field)
    love.graphics.rectangle("fill", field.x + 1, field.y + 1, field.width - 2, field.height - 2, 5, 5)
    setColor(colors.white)
    love.graphics.setFont(App.font)
    love.graphics.print(App.exportFilename, field.x + 10, field.y + 12)

    local lookyButton = {x = x + 32, y = y + 184, width = buttonWidth, height = 46}
    local pptxButton = {x = x + 44 + buttonWidth, y = y + 184, width = buttonWidth, height = 46}
    local folderButton = {x = x + 32, y = y + cardHeight - 52, width = 156, height = 32}
    local closeButton = {x = x + cardWidth - 44, y = y + 18, width = 28, height = 28}
    local buttons = {
        {action = "exportLooky", label = "Exportar .looky", box = lookyButton, active = true},
        {action = "exportPptx", label = "Exportar .pptx", box = pptxButton},
        {action = "openExportFolder", label = "Abrir pasta", box = folderButton},
        {action = "closeExport", label = "×", box = closeButton}
    }

    for _, button in ipairs(buttons) do
        App.exportButtons[#App.exportButtons + 1] = button
        setColor(button.active and colors.accent or colors.field)
        love.graphics.rectangle("fill", button.box.x, button.box.y, button.box.width, button.box.height, 7, 7)
        setColor(colors.white)
        love.graphics.setFont(button.action == "closeExport" and App.titleFont or App.font)
        love.graphics.printf(button.label, button.box.x, button.box.y + (button.box.height - 16) / 2, button.box.width, "center")
    end

    if App.exportStatus then
        setColor(App.exportStatus:match("^Exportado") and colors.accent or colors.muted)
        love.graphics.setFont(App.smallFont)
        love.graphics.printf(App.exportStatus, x + 32, y + 244, cardWidth - 64, "left")
    else
        setColor(colors.muted)
        love.graphics.setFont(App.smallFont)
        love.graphics.printf(
            "Os arquivos serão salvos na pasta de dados do Looky.",
            x + 32,
            y + 244,
            cardWidth - 64,
            "left"
        )
    end
end

local function drawImportConfirm()
    local width, height = love.graphics.getDimensions()
    local cardWidth = math.min(480, width - 32)
    local cardHeight = 220
    local x = (width - cardWidth) / 2
    local y = (height - cardHeight) / 2
    local cancelBox = {x = x + 32, y = y + 148, width = 190, height = 42}
    local replaceBox = {x = x + cardWidth - 222, y = y + 148, width = 190, height = 42}
    App.importButtons = {
        {action = "cancelImport", box = cancelBox},
        {action = "confirmImport", box = replaceBox}
    }

    love.graphics.setColor(0, 0, 0, 0.72)
    love.graphics.rectangle("fill", 0, 0, width, height)
    setColor(colors.panel)
    love.graphics.rectangle("fill", x, y, cardWidth, cardHeight, 14, 14)
    setColor(colors.white)
    love.graphics.setFont(App.titleFont)
    love.graphics.print("Substituir apresentação?", x + 32, y + 30)
    setColor(colors.muted)
    love.graphics.setFont(App.font)
    love.graphics.printf(
        "Há alterações não exportadas. Quer substituí-las pelo arquivo .looky?",
        x + 32,
        y + 78,
        cardWidth - 64,
        "left"
    )

    setColor(colors.field)
    love.graphics.rectangle("fill", cancelBox.x, cancelBox.y, cancelBox.width, cancelBox.height, 7, 7)
    setColor(colors.white)
    love.graphics.setFont(App.font)
    love.graphics.printf("Cancelar", cancelBox.x, cancelBox.y + 13, cancelBox.width, "center")
    setColor(colors.accent)
    love.graphics.rectangle("fill", replaceBox.x, replaceBox.y, replaceBox.width, replaceBox.height, 7, 7)
    setColor(colors.white)
    love.graphics.printf("Abrir arquivo", replaceBox.x, replaceBox.y + 13, replaceBox.width, "center")
end

function App.update()
end

function App.draw()
    if App.screen == "home" then
        Home.draw(App.hasPresentation, App.notice)
        if App.importConfirmOpen then
            drawImportConfirm()
        end
        return
    end

    local layout = getLayout()
    App.layout = layout
    App.canvas = layout.canvas
    App.buttons = {}
    App.slideRows = {}
    App.layerRows = {}
    App.toolBoxes = {}

    setColor(colors.background)
    love.graphics.rectangle("fill", 0, 0, layout.width, layout.height)

    setColor(colors.sidebar)
    love.graphics.rectangle("fill", 0, 0, layout.leftWidth, layout.height)
    setColor(colors.panel)
    love.graphics.rectangle("fill", layout.leftWidth, 0, layout.width - layout.leftWidth, layout.topHeight)

    setColor(colors.white)
    love.graphics.setFont(App.titleFont)
    love.graphics.print("Looky", 14, 17)
    App.buttons[#App.buttons + 1] = {
        action = "home",
        box = {x = 8, y = 0, width = 90, height = layout.topHeight}
    }
    love.graphics.setFont(App.font)
    setColor(colors.muted)
    love.graphics.print(App.presentationName, layout.leftWidth + 18, 20)
    local exportBox = {x = layout.leftWidth + 208, y = 11, width = 32, height = 32}
    App.buttons[#App.buttons + 1] = {action = "openExport", box = exportBox}
    drawIconButton(exportBox, "export", false)

    local navStart = layout.width - layout.inspectorWidth - 180
    local previousBox = {x = navStart, y = 11, width = 30, height = 32}
    local nextBox = {x = navStart + 36, y = 11, width = 30, height = 32}
    local addBox = {x = navStart + 138, y = 11, width = 30, height = 32}
    App.buttons[#App.buttons + 1] = {action = "previousSlide", box = previousBox}
    App.buttons[#App.buttons + 1] = {action = "nextSlide", box = nextBox}
    App.buttons[#App.buttons + 1] = {action = "addSlide", box = addBox}
    drawIconButton(previousBox, "previous", false)
    drawIconButton(nextBox, "next", false)
    drawIconButton(addBox, "add", false)
    love.graphics.setColor(colors.muted)
    love.graphics.setFont(App.font)
    love.graphics.printf(
        App.currentSlideIndex .. " / " .. #App.slides,
        navStart + 70,
        20,
        62,
        "center"
    )
    if App.notice then
        love.graphics.setColor(colors.muted)
        love.graphics.setFont(App.smallFont)
        love.graphics.print(App.notice, layout.leftWidth + 210, 22)
    elseif App.tool == "image" then
        love.graphics.setColor(colors.accent)
        love.graphics.setFont(App.smallFont)
        love.graphics.print("Arraste uma imagem para a tela", layout.leftWidth + 210, 22)
    end

    local toolButtons = {
        {id = "select", label = "Selecionar"},
        {id = "draw", label = "Desenhar"},
        {id = "rectangle", label = "Retângulo"},
        {id = "text", label = "Texto"},
        {id = "image", label = "Imagem"}
    }
    for i, tool in ipairs(toolButtons) do
        local box = {x = 28, y = 64 + (i - 1) * 58, width = 52, height = 52}
        App.toolBoxes[#App.toolBoxes + 1] = {box = box, label = tool.label}
        App.buttons[#App.buttons + 1] = {action = "tool", value = tool.id, box = box}
        drawIconButton(box, tool.id, App.tool == tool.id)
    end

    love.graphics.setFont(App.smallFont)
    setColor(colors.muted)
    love.graphics.print("SLIDES", 13, 365)
    local addSlideBox = {x = 48, y = 357, width = 18, height = 25}
    App.buttons[#App.buttons + 1] = {action = "addSlide", box = addSlideBox}
    drawIconButton(addSlideBox, "add", false)
    local duplicateSlideBox = {x = 68, y = 357, width = 18, height = 25}
    App.buttons[#App.buttons + 1] = {action = "duplicateSlide", box = duplicateSlideBox}
    drawIconButton(duplicateSlideBox, "duplicate", false)
    local deleteSlideBox = {x = 88, y = 357, width = 18, height = 25}
    App.buttons[#App.buttons + 1] = {action = "deleteSlide", box = deleteSlideBox}
    drawIconButton(deleteSlideBox, "delete", false)

    App.visibleSlideCount = math.max(1, math.floor((layout.height - 400) / 62))
    App.slideScroll = math.max(0, math.min(App.slideScroll, #App.slides - App.visibleSlideCount))
    love.graphics.setScissor(0, 386, layout.leftWidth, layout.height - 386)
    for i = App.slideScroll + 1, math.min(#App.slides, App.slideScroll + App.visibleSlideCount) do
        local slide = App.slides[i]
        local box = {x = 10, y = 390 + (i - App.slideScroll - 1) * 62, width = 88, height = 50}
        App.slideRows[i] = box
        setColor(i == App.currentSlideIndex and colors.accent or colors.border)
        love.graphics.rectangle("fill", box.x - 2, box.y - 2, box.width + 4, box.height + 4, 6, 6)
        setColor(colors.canvas)
        love.graphics.rectangle("fill", box.x, box.y, box.width, box.height, 4, 4)
        love.graphics.push()
        love.graphics.translate(box.x + 4, box.y + 4)
        love.graphics.scale((box.width - 8) / slide.width, (box.height - 8) / slide.height)
        for _, element in ipairs(slide.elements) do
            if element.visible ~= false then
                element:draw()
            end
        end
        love.graphics.pop()
        setColor(colors.muted)
        love.graphics.setFont(App.smallFont)
        love.graphics.printf(tostring(i), box.x, box.y + box.height + 1, box.width, "center")
    end
    love.graphics.setScissor()

    local canvas = layout.canvas
    setColor(colors.border)
    love.graphics.rectangle("fill", canvas.x - 1, canvas.y - 1, canvas.width + 2, canvas.height + 2)
    setColor(colors.canvas)
    love.graphics.rectangle("fill", canvas.x, canvas.y, canvas.width, canvas.height)

    love.graphics.push()
    love.graphics.translate(canvas.x, canvas.y)
    love.graphics.scale(canvas.scale, canvas.scale)
    for _, element in ipairs(currentSlide().elements) do
        if element.visible ~= false then
            element:draw()
        end
        if element == App.selectedElement and element.visible ~= false then
            local bounds = element:getBounds()
            love.graphics.setColor(colors.accent)
            love.graphics.setLineWidth(2 / canvas.scale)
            love.graphics.rectangle("line", bounds.x - 3, bounds.y - 3, bounds.width + 6, bounds.height + 6)
            if element.type ~= "freehand" then
                love.graphics.rectangle("fill", bounds.x + bounds.width - 6, bounds.y + bounds.height - 6, 12, 12)
            end
        end
    end
    love.graphics.pop()

    setColor(colors.panel)
    love.graphics.rectangle("fill", layout.inspector.x, layout.inspector.y, layout.inspector.width, layout.inspector.height)
    local propertiesTab = {x = layout.inspector.x + 12, y = layout.inspector.y + 10, width = 34, height = 32}
    local layersTab = {x = layout.inspector.x + 52, y = layout.inspector.y + 10, width = 34, height = 32}
    App.buttons[#App.buttons + 1] = {action = "rightTab", value = "properties", box = propertiesTab}
    App.buttons[#App.buttons + 1] = {action = "rightTab", value = "layers", box = layersTab}
    drawIconButton(propertiesTab, "properties", App.rightTab == "properties")
    drawIconButton(layersTab, "layers", App.rightTab == "layers")
    if App.rightTab == "properties" then
        Properties.draw(
            App.selectedElement,
            layout.inspector.x + 12,
            layout.inspector.y + 54,
            layout.inspector.width - 24,
            layout.inspector.height - 68
        )
    else
        love.graphics.setFont(App.font)
        setColor(colors.white)
        love.graphics.print("Camadas", layout.inspector.x + 12, layout.inspector.y + 55)
        App.layerRows, App.layerMaxScroll = Layers.draw(
            currentSlide().elements,
            App.selectedElement,
            layout.inspector.x + 10,
            layout.inspector.y + 84,
            layout.inspector.width - 20,
            layout.inspector.height - 98,
            App.layerScroll
        )
    end

    setColor(colors.history)
    love.graphics.rectangle("fill", layout.history.x, layout.history.y, layout.history.width, layout.history.height)
    setColor(colors.historyLine)
    love.graphics.rectangle("fill", layout.history.x, layout.history.y, layout.history.width, 1)
    setColor(colors.historyText)
    love.graphics.setFont(App.font)
    love.graphics.print("Últimas alterações", layout.history.x + 18, layout.history.y + 13)
    love.graphics.setFont(App.smallFont)
    local historyStep = #App.history > 1
        and (layout.history.width - 160) / (#App.history - 1)
        or 148
    for i, message in ipairs(App.history) do
        local x = layout.history.x + 20 + (i - 1) * historyStep
        setColor(i == 1 and colors.accent or colors.historyLine)
        love.graphics.circle("fill", x + 5, layout.history.y + 51, 4)
        setColor(colors.historyText)
        love.graphics.printf(message, x, layout.history.y + 65, 120, "left")
        if i < #App.history then
            setColor(colors.historyLine)
            love.graphics.rectangle("fill", x + 10, layout.history.y + 49, math.max(10, historyStep - 10), 2)
        end
    end

    if App.hoveredTool and inside(App.hoverX, App.hoverY, App.hoveredTool.box) then
        local tooltip = {
            x = layout.leftWidth + 8,
            y = App.hoveredTool.box.y + 13,
            width = 96,
            height = 26
        }
        setColor(colors.field)
        love.graphics.rectangle("fill", tooltip.x, tooltip.y, tooltip.width, tooltip.height, 5, 5)
        setColor(colors.white)
        love.graphics.setFont(App.smallFont)
        love.graphics.printf(App.hoveredTool.label, tooltip.x + 6, tooltip.y + 7, tooltip.width - 12, "center")
    end
    if App.exportOpen then
        drawExportDialog()
    end
    if App.importConfirmOpen then
        drawImportConfirm()
    end
end

local function screenToSlide(x, y)
    local canvas = App.canvas
    return (x - canvas.x) / canvas.scale, (y - canvas.y) / canvas.scale
end

local function cloneElement(element, offsetX, offsetY)
    local copy
    if element.type == "text" then
        copy = Text.new({
            text = element.text,
            x = element.x + offsetX,
            y = element.y + offsetY,
            width = element.width,
            fontSize = element.fontSize,
            color = {element.color[1], element.color[2], element.color[3]}
        })
    elseif element.type == "image" then
        copy = setmetatable({
            type = "image",
            image = element.image,
            data = element.data,
            x = element.x + offsetX,
            y = element.y + offsetY,
            width = element.width,
            height = element.height,
            visible = element.visible
        }, getmetatable(element))
    elseif element.type == "freehand" then
        copy = Freehand.new(element.x + offsetX, element.y + offsetY, {
            element.color[1],
            element.color[2],
            element.color[3]
        })
        copy.points = {}
        for _, point in ipairs(element.points) do
            copy.points[#copy.points + 1] = {
                x = point.x + offsetX,
                y = point.y + offsetY
            }
        end
        copy.strokeWidth = element.strokeWidth
    else
        copy = Rectangle.new({
            x = element.x + offsetX,
            y = element.y + offsetY,
            width = element.width,
            height = element.height,
            color = {element.color[1], element.color[2], element.color[3]}
        })
    end
    copy.visible = element.visible
    return copy
end

local function duplicateElement(element)
    return cloneElement(element, 24, 24)
end

local function selectSlide(index)
    App.currentSlideIndex = index
    App.selectedElement = nil
    App.dragging = false
    App.drawing = false
    Properties.reset()
    local visibleCount = App.visibleSlideCount or 7
    if index <= App.slideScroll then
        App.slideScroll = index - 1
    elseif index > App.slideScroll + visibleCount then
        App.slideScroll = index - visibleCount
    end
end

local function newSlide()
    App.slides[#App.slides + 1] = Slide.new()
    selectSlide(#App.slides)
    addHistory("Novo slide")
end

local function duplicateSlide()
    local source = currentSlide()
    local copy = Slide.new()
    for _, element in ipairs(source.elements) do
        Slide.addElement(copy, cloneElement(element, 0, 0))
    end
    table.insert(App.slides, App.currentSlideIndex + 1, copy)
    selectSlide(App.currentSlideIndex + 1)
    addHistory("Slide duplicado")
end

local function deleteSlide()
    if #App.slides == 1 then
        App.slides[1] = Slide.new()
        selectSlide(1)
    else
        table.remove(App.slides, App.currentSlideIndex)
        selectSlide(math.min(App.currentSlideIndex, #App.slides))
    end
    addHistory("Slide removido")
end

local function openExportFolder()
    if not love.system or not love.system.openURL then
        App.exportStatus = "Não é possível abrir a pasta neste sistema"
        return
    end
    local path = love.filesystem.getSaveDirectory():gsub("\\", "/")
    if path:match("^%a:/") then
        path = "/" .. path
    end
    local opened, message = love.system.openURL("file://" .. path)
    if not opened then
        App.exportStatus = "Não foi possível abrir a pasta: " .. tostring(message)
    end
end

function App.mousepressed(x, y, button)
    if App.importConfirmOpen then
        if button ~= 1 then
            return
        end
        for _, item in ipairs(App.importButtons or {}) do
            if inside(x, y, item.box) then
                if item.action == "confirmImport" then
                    confirmImport()
                else
                    App.importConfirmOpen = false
                    App.pendingImport = nil
                end
                return
            end
        end
        return
    end

    if App.screen == "home" then
        if Home.mousepressed(x, y, button) then
            if App.hasPresentation then
                App.screen = "editor"
            else
                startPresentation()
            end
        end
        return
    end

    if button ~= 1 then
        return
    end

    if App.exportOpen then
        if inside(x, y, App.exportNameBox) then
            App.exportFocus = true
            App.exportReplaceOnInput = true
            return
        end
        for _, item in ipairs(App.exportButtons or {}) do
            if inside(x, y, item.box) then
                if item.action == "exportLooky" then
                    exportPresentation("looky")
                elseif item.action == "exportPptx" then
                    exportPresentation("pptx")
                elseif item.action == "openExportFolder" then
                    openExportFolder()
                elseif item.action == "closeExport" then
                    App.exportOpen = false
                    App.exportFocus = false
                end
                return
            end
        end
        App.exportFocus = false
        return
    end

    local layout = App.layout or getLayout()
    for _, item in ipairs(App.buttons) do
        if inside(x, y, item.box) then
            Properties.reset()
            if item.action == "tool" then
                App.tool = item.value
                App.notice = nil
                App.pendingImagePosition = nil
            elseif item.action == "addSlide" then
                newSlide()
            elseif item.action == "duplicateSlide" then
                duplicateSlide()
            elseif item.action == "deleteSlide" then
                deleteSlide()
            elseif item.action == "previousSlide" then
                selectSlide(math.max(1, App.currentSlideIndex - 1))
            elseif item.action == "nextSlide" then
                selectSlide(math.min(#App.slides, App.currentSlideIndex + 1))
            elseif item.action == "rightTab" then
                App.rightTab = item.value
            elseif item.action == "openExport" then
                App.exportOpen = true
                App.exportFocus = false
                App.exportStatus = nil
            elseif item.action == "home" then
                App.screen = "home"
            end
            return
        end
    end

    for i, box in pairs(App.slideRows) do
        if inside(x, y, box) then
            selectSlide(i)
            return
        end

    end

    if App.rightTab == "layers" then
        local elements = currentSlide().elements
        for _, item in ipairs(App.layerRows) do
            if inside(x, y, item.eye) then
                item.element.visible = item.element.visible == false
                if item.element.visible == false and App.selectedElement == item.element then
                    App.selectedElement = nil
                end
                addHistory(item.element.visible and "Camada exibida" or "Camada ocultada")
                return
            elseif inside(x, y, item.up) and item.index < #elements then
                elements[item.index], elements[item.index + 1] = elements[item.index + 1], elements[item.index]
                addHistory("Camada movida para frente")
                return
            elseif inside(x, y, item.down) and item.index > 1 then
                elements[item.index], elements[item.index - 1] = elements[item.index - 1], elements[item.index]
                addHistory("Camada movida para trás")
                return
            elseif inside(x, y, item.row) then
                App.selectedElement = item.element
                Properties.reset()
                return
            end
        end
    elseif Properties.mousepressed(x, y, App.selectedElement) then
        return
    end

    local canvas = App.canvas
    if not inside(x, y, canvas) then
        App.selectedElement = nil
        App.dragging = false
        Properties.reset()
        return
    end

    local slideX, slideY = screenToSlide(x, y)
    if App.tool == "image" then
        App.pendingImagePosition = {x = slideX, y = slideY}
        App.notice = "Solte um arquivo de imagem para inserir"
        return
    elseif App.tool == "draw" then
        App.selectedElement = Freehand.new(slideX, slideY)
        Slide.addElement(currentSlide(), App.selectedElement)
        App.drawing = true
        App.currentStroke = App.selectedElement
        Properties.reset()
        return
    elseif App.tool == "text" then
        App.selectedElement = Text.new({
            text = "Novo texto",
            x = slideX,
            y = slideY,
            width = 420,
            fontSize = 48
        })
        Slide.addElement(currentSlide(), App.selectedElement)
        App.tool = "select"
        Properties.reset()
        Properties.focus("text")
        addHistory("Texto adicionado")
        return
    elseif App.tool == "rectangle" then
        App.selectedElement = Rectangle.new({
            x = slideX,
            y = slideY,
            width = 260,
            height = 150
        })
        Slide.addElement(currentSlide(), App.selectedElement)
        App.tool = "select"
        Properties.reset()
        addHistory("Retângulo adicionado")
        return
    end

    local elements = currentSlide().elements
    for i = #elements, 1, -1 do
        local element = elements[i]
        if element.visible ~= false and element:contains(slideX, slideY) then
            App.selectedElement = element
            Properties.reset()
            local bounds = element:getBounds()
            local handleSize = 14 / canvas.scale
            if element.type ~= "freehand"
                and slideX >= bounds.x + bounds.width - handleSize
                and slideY >= bounds.y + bounds.height - handleSize then
                App.resizing = true
                App.resizeStartX = slideX
                App.resizeStartY = slideY
                App.resizeStartWidth = element.width
                App.resizeStartHeight = element.height
            else
                App.dragging = true
                App.dragOffsetX = slideX - element.x
                App.dragOffsetY = slideY - element.y
            end
            return
        end
    end

    App.selectedElement = nil
    Properties.reset()
end

function App.wheelmoved(_, y)
    if App.screen == "home" then
        return
    end
    if y == 0 then
        return
    end
    local mouseX, mouseY = love.mouse.getPosition()
    if mouseX < App.layout.leftWidth and mouseY >= 386 then
        local maxScroll = math.max(0, #App.slides - (App.visibleSlideCount or 1))
        App.slideScroll = math.max(0, math.min(maxScroll, App.slideScroll - y))
    elseif mouseX >= App.layout.inspector.x and App.rightTab == "layers" then
        local maxScroll = App.layerMaxScroll or 0
        App.layerScroll = math.max(0, math.min(maxScroll, App.layerScroll - y))
    end
end

function App.mousemoved(x, y)
    if App.screen == "home" then
        Home.mousemoved(x, y)
        return
    end

    App.hoverX, App.hoverY = x, y
    App.hoveredTool = nil
    for _, tool in ipairs(App.toolBoxes) do
        if inside(x, y, tool.box) then
            App.hoveredTool = tool
            break
        end
    end
    if App.drawing and App.currentStroke then
        local slideX, slideY = screenToSlide(x, y)
        App.currentStroke:addPoint(slideX, slideY)
        return
    end
    if not App.dragging and not App.resizing then
        return
    end
    local slideX, slideY = screenToSlide(x, y)
    local element = App.selectedElement
    if App.dragging then
        local newX = slideX - App.dragOffsetX
        local newY = slideY - App.dragOffsetY
        if element.type == "freehand" then
            element:moveBy(newX - element.x, newY - element.y)
        else
            element.x = newX
            element.y = newY
        end
    elseif App.resizing then
        if element.type == "text" then
            element.width = math.max(40, App.resizeStartWidth + slideX - App.resizeStartX)
        else
            element.width = math.max(20, App.resizeStartWidth + slideX - App.resizeStartX)
            element.height = math.max(20, App.resizeStartHeight + slideY - App.resizeStartY)
        end
    end
end

function App.mousereleased(_, _, button)
    if button == 1 then
        if App.drawing then
            addHistory("Desenho adicionado")
        elseif App.dragging then
            addHistory("Elemento movido")
        elseif App.resizing then
            addHistory("Tamanho ajustado")
        end
        App.dragging = false
        App.resizing = false
        App.drawing = false
        App.currentStroke = nil
    end
end

function App.filedropped(file)
    if App.importConfirmOpen or App.exportOpen then
        return false
    end
    local fileName
    local hasFilename = pcall(function()
        fileName = file:getFilename()
    end)
    if hasFilename and type(fileName) == "string" and fileName:lower():match("%.looky$") then
        local read, contents = pcall(function()
            if file.getString then
                return file:getString()
            end
            return file:read()
        end)
        if not read or type(contents) ~= "string" then
            App.notice = "Não foi possível ler esse arquivo .looky"
            return false
        end
        return App.openLooky(contents)
    end
    if App.screen == "home" then
        return false
    end
    if not App.layout then
        App.layout = getLayout()
        App.canvas = App.layout.canvas
    end
    local slideX, slideY
    if App.pendingImagePosition then
        slideX, slideY = App.pendingImagePosition.x, App.pendingImagePosition.y
    else
        local mouseX, mouseY = love.mouse.getPosition()
        if inside(mouseX, mouseY, App.canvas) then
            slideX, slideY = screenToSlide(mouseX, mouseY)
        else
            slideX, slideY = 640, 360
        end
    end

    local ok, result = pcall(function()
        return Image.new(love.image.newImageData(file), slideX, slideY)
    end)
    if not ok then
        App.notice = "Não foi possível abrir esta imagem"
        print("Looky: falha ao importar imagem: " .. tostring(result))
        return false
    end

    App.selectedElement = result
    Properties.reset()
    Slide.addElement(currentSlide(), result)
    App.pendingImagePosition = nil
    App.notice = nil
    App.tool = "select"
    addHistory("Imagem adicionada")
    return true
end

function App.keypressed(key, scancode, isrepeat)
    if App.importConfirmOpen then
        if key == "escape" then
            App.importConfirmOpen = false
            App.pendingImport = nil
        elseif key == "return" or key == "kpenter" then
            confirmImport()
        end
        return
    end
    if App.exportOpen then
        if key == "escape" then
            if App.exportFocus then
                App.exportFocus = false
            else
                App.exportOpen = false
            end
        elseif key == "backspace" and App.exportFocus then
            if App.exportReplaceOnInput then
                App.exportFilename = ""
                App.exportReplaceOnInput = false
            else
                App.exportFilename = App.exportFilename:sub(1, -2)
            end
        elseif key == "return" or key == "kpenter" then
            exportPresentation("looky")
        end
        return
    end
    if App.screen == "home" then
        if Home.keypressed(key) then
            if App.hasPresentation then
                App.screen = "editor"
            else
                startPresentation()
            end
        end
        return
    end

    if Properties.keypressed(key, App.selectedElement) then
        return
    end
    if isrepeat then
        return
    end
    local ctrl = love.keyboard.isDown("lctrl", "rctrl")
    if key == "escape" then
        App.selectedElement = nil
        Properties.reset()
    elseif key == "delete" or key == "backspace" then
        if App.selectedElement then
            local elements = currentSlide().elements
            for i = #elements, 1, -1 do
                if elements[i] == App.selectedElement then
                    table.remove(elements, i)
                    break
                end
            end
            App.selectedElement = nil
            Properties.reset()
            addHistory("Elemento removido")
        end
    elseif ctrl and key == "d" and App.selectedElement then
        App.selectedElement = duplicateElement(App.selectedElement)
        Slide.addElement(currentSlide(), App.selectedElement)
        addHistory("Elemento duplicado")
    elseif ctrl and key == "n" then
        newSlide()
    elseif ctrl and key == "return" then
        newSlide()
    end
end

function App.textinput(text)
    if App.exportOpen then
        if App.exportFocus then
            if App.exportReplaceOnInput then
                App.exportFilename = ""
                App.exportReplaceOnInput = false
            end
            local accepted = {}
            for i = 1, #text do
                local character = text:sub(i, i)
                local byte = text:byte(i)
                if byte >= 128 or character:match("[%w%s%._%-]") then
                    accepted[#accepted + 1] = character
                end
            end
            App.exportFilename = (App.exportFilename .. table.concat(accepted)):sub(1, 64)
        end
        return
    end
    if App.screen == "home" then
        return
    end
    Properties.textinput(text, App.selectedElement)
end

return App
