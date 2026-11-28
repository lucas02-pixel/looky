local Json = require("src.codec.json")
local Base64 = require("src.codec.base64")

local Looky = {}

local function number(value, name, minimum)
    if type(value) ~= "number" or value ~= value
        or value == math.huge or value == -math.huge
        or (minimum and value < minimum) then
        error("Invalid .looky " .. name)
    end
    return value
end

local function color(value)
    if type(value) ~= "table" then
        error("Invalid .looky color")
    end
    local result = Json.array()
    for i = 1, 3 do
        local component = number(value[i], "color component", 0)
        if component > 1 then
            error("Invalid .looky color component")
        end
        result[i] = component
    end
    return result
end

local function encodeElement(element)
    local result = {
        type = element.type,
        visible = element.visible ~= false
    }

    if element.type == "text" then
        result.text = element.text
        result.x = element.x
        result.y = element.y
        result.width = element.width
        result.fontSize = element.fontSize
        result.color = color(element.color)
    elseif element.type == "rectangle" then
        result.x = element.x
        result.y = element.y
        result.width = element.width
        result.height = element.height
        result.color = color(element.color)
    elseif element.type == "image" then
        if type(element.data) ~= "string" then
            error("An image is missing its embedded PNG data")
        end
        result.x = element.x
        result.y = element.y
        result.width = element.width
        result.height = element.height
        result.data = Base64.encode(element.data)
    elseif element.type == "freehand" then
        result.x = element.x
        result.y = element.y
        result.strokeWidth = element.strokeWidth
        result.color = color(element.color)
        result.points = Json.array()
        for _, point in ipairs(element.points) do
            result.points[#result.points + 1] = Json.array({point.x, point.y})
        end
    else
        error("Unsupported .looky element type: " .. tostring(element.type))
    end

    return result
end

function Looky.encode(slides, title)
    local presentation = {
        format = "looky",
        version = 1,
        title = title or "Minha apresentação",
        slides = Json.array()
    }

    for _, slide in ipairs(slides) do
        local savedSlide = {
            width = slide.width,
            height = slide.height,
            elements = Json.array()
        }
        for _, element in ipairs(slide.elements) do
            savedSlide.elements[#savedSlide.elements + 1] = encodeElement(element)
        end
        presentation.slides[#presentation.slides + 1] = savedSlide
    end

    return Json.encode(presentation)
end

local function requiredTable(value, name)
    if type(value) ~= "table" then
        error("Invalid .looky " .. name)
    end
    return value
end

local function decodeColor(value)
    requiredTable(value, "color")
    local result = {}
    for i = 1, 3 do
        result[i] = number(value[i], "color component", 0)
        if result[i] > 1 then
            error("Invalid .looky color component")
        end
    end
    return result
end

local function decodeElement(element)
    requiredTable(element, "element")
    local result = {
        type = element.type,
        visible = element.visible ~= false,
        x = number(element.x, "element x"),
        y = number(element.y, "element y")
    }
    if element.type == "text" then
        if type(element.text) ~= "string" then
            error("Invalid .looky text")
        end
        result.text = element.text
        result.width = number(element.width, "text width", 1)
        result.fontSize = number(element.fontSize, "font size", 1)
        result.color = decodeColor(element.color)
    elseif element.type == "rectangle" then
        result.width = number(element.width, "rectangle width", 1)
        result.height = number(element.height, "rectangle height", 1)
        result.color = decodeColor(element.color)
    elseif element.type == "image" then
        if type(element.data) ~= "string" then
            error("Invalid .looky image data")
        end
        local data, message = Base64.decode(element.data)
        if not data then
            error(message)
        end
        result.width = number(element.width, "image width", 1)
        result.height = number(element.height, "image height", 1)
        result.data = data
    elseif element.type == "freehand" then
        result.strokeWidth = number(element.strokeWidth, "stroke width", 1)
        result.color = decodeColor(element.color)
        requiredTable(element.points, "drawing points")
        result.points = {}
        for _, point in ipairs(element.points) do
            requiredTable(point, "drawing point")
            result.points[#result.points + 1] = {
                x = number(point[1], "drawing point x"),
                y = number(point[2], "drawing point y")
            }
        end
        if #result.points == 0 then
            error("A drawing layer must contain at least one point")
        end
    else
        error("Unsupported .looky element type: " .. tostring(element.type))
    end
    return result
end

function Looky.decode(contents)
    if type(contents) ~= "string" then
        error("A .looky file must contain text")
    end
    local presentation = requiredTable(Json.decode(contents), "document")
    if presentation.format ~= "looky" or presentation.version ~= 1 then
        error("Unsupported .looky format version")
    end
    if type(presentation.title) ~= "string" then
        error("Invalid .looky title")
    end
    requiredTable(presentation.slides, "slides")
    if #presentation.slides == 0 then
        error("A .looky presentation must contain at least one slide")
    end

    local result = {title = presentation.title, slides = {}}
    for _, slide in ipairs(presentation.slides) do
        requiredTable(slide, "slide")
        local decodedSlide = {
            width = number(slide.width, "slide width", 1),
            height = number(slide.height, "slide height", 1),
            elements = {}
        }
        requiredTable(slide.elements, "slide elements")
        for _, element in ipairs(slide.elements) do
            decodedSlide.elements[#decodedSlide.elements + 1] = decodeElement(element)
        end
        result.slides[#result.slides + 1] = decodedSlide
    end
    return result
end

return Looky
