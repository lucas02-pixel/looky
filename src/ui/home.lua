local Home = {}

local colors = {
    background = {0.09, 0.095, 0.11},
    panel = {0.15, 0.16, 0.18},
    field = {0.10, 0.11, 0.13},
    white = {0.94, 0.95, 0.97},
    muted = {0.58, 0.61, 0.66},
    accent = {0.35, 0.62, 0.96},
    canvas = {0.96, 0.96, 0.95},
    blue = {0.42, 0.66, 0.96},
    yellow = {0.98, 0.78, 0.35},
    coral = {0.94, 0.42, 0.38}
}

local titleFont
local headingFont
local bodyFont
local smallFont
local buttonBox
local mouseX
local mouseY

local function setColor(color)
    love.graphics.setColor(color)
end

local function inside(x, y, box)
    return x and y and box and x >= box.x and x <= box.x + box.width
        and y >= box.y and y <= box.y + box.height
end

function Home.draw(hasPresentation, notice)
    titleFont = titleFont or love.graphics.newFont(20)
    headingFont = headingFont or love.graphics.newFont(36)
    bodyFont = bodyFont or love.graphics.newFont(15)
    smallFont = smallFont or love.graphics.newFont(11)

    local width, height = love.graphics.getDimensions()
    local cardWidth = math.min(940, width - 48)
    local cardHeight = math.min(500, height - 48)
    local x = (width - cardWidth) / 2
    local y = (height - cardHeight) / 2
    local hovered = inside(mouseX, mouseY, buttonBox)

    setColor(colors.background)
    love.graphics.rectangle("fill", 0, 0, width, height)

    setColor(colors.white)
    love.graphics.setFont(titleFont)
    love.graphics.print("Looky", 34, 28)
    setColor(colors.muted)
    love.graphics.setFont(smallFont)
    love.graphics.print("EDITOR DE APRESENTAÇÕES", 34, 56)

    setColor({0.055, 0.06, 0.07})
    love.graphics.rectangle("fill", x + 7, y + 9, cardWidth, cardHeight, 16, 16)
    setColor(colors.panel)
    love.graphics.rectangle("fill", x, y, cardWidth, cardHeight, 16, 16)

    local textX = x + 56
    local textWidth = math.min(460, cardWidth * 0.53)
    setColor(colors.accent)
    love.graphics.setFont(smallFont)
    love.graphics.print("SUA IDEIA, SEU SLIDE", textX, y + 76)

    setColor(colors.white)
    love.graphics.setFont(headingFont)
    love.graphics.printf("Apresentações\ndo seu jeito.", textX, y + 112, textWidth, "left")

    setColor(colors.muted)
    love.graphics.setFont(bodyFont)
    love.graphics.printf(
        "Crie slides, organize suas ideias e personalize cada detalhe.",
        textX,
        y + 222,
        textWidth - 16,
        "left"
    )

    buttonBox = {
        x = textX,
        y = y + cardHeight - 114,
        width = 228,
        height = 52
    }
    setColor(hovered and {0.42, 0.69, 1} or colors.accent)
    love.graphics.rectangle("fill", buttonBox.x, buttonBox.y, buttonBox.width, buttonBox.height, 9, 9)
    setColor(colors.white)
    love.graphics.setFont(bodyFont)
    love.graphics.printf(
        hasPresentation and "Continuar editando" or "Criar apresentação",
        buttonBox.x,
        buttonBox.y + 16,
        buttonBox.width,
        "center"
    )

    love.graphics.setFont(smallFont)
    if notice then
        setColor(colors.coral)
        love.graphics.printf(notice, textX, buttonBox.y + buttonBox.height + 13, textWidth, "left")
    else
        setColor(colors.muted)
        love.graphics.printf(
            hasPresentation and "Seu trabalho atual está pronto para continuar." or "Um espaço em branco, pronto para começar.",
            textX,
            buttonBox.y + buttonBox.height + 13,
            textWidth,
            "left"
        )
    end

    local artX = x + cardWidth - 336
    local artY = y + 100
    love.graphics.push()
    love.graphics.translate(artX, artY)
    love.graphics.rotate(0.06)
    setColor(colors.field)
    love.graphics.rectangle("fill", 48, 34, 238, 166, 9, 9)
    setColor(colors.canvas)
    love.graphics.rectangle("fill", 32, 18, 238, 166, 9, 9)
    setColor(colors.blue)
    love.graphics.rectangle("fill", 56, 44, 58, 8, 4, 4)
    setColor({0.15, 0.17, 0.2})
    love.graphics.rectangle("fill", 56, 68, 128, 12, 4, 4)
    love.graphics.rectangle("fill", 56, 88, 98, 7, 4, 4)
    setColor(colors.yellow)
    love.graphics.rectangle("fill", 192, 91, 56, 56, 8, 8)
    setColor(colors.coral)
    love.graphics.circle("fill", 218, 112, 12)
    love.graphics.pop()

    setColor(colors.muted)
    love.graphics.setFont(smallFont)
    love.graphics.printf("Looky  ·  Feito para criar", 0, height - 28, width, "center")
end

function Home.mousemoved(x, y)
    mouseX, mouseY = x, y
end

function Home.mousepressed(x, y, button)
    return button == 1 and inside(x, y, buttonBox)
end

function Home.keypressed(key)
    return key == "return" or key == "kpenter"
end

return Home
