
local Slide = {}

function Slide.new()
    local self = {
        width = 1280,
        height = 720,
        elements = {}
    }

    return self
end

function Slide.addElement(slide, element)
    table.insert(slide.elements, element)
end

function Slide.draw(slide)
    for _, element in ipairs(slide.elements) do
        element:draw()
    end
end

return Slide
