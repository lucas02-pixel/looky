local Zip = require("src.export.zip")

local Pptx = {}

local EMU_PER_PIXEL = 9525
local xmlDeclaration = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
local ns = {
    p = "http://schemas.openxmlformats.org/presentationml/2006/main",
    a = "http://schemas.openxmlformats.org/drawingml/2006/main",
    r = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
}

local function escapeXml(value)
    value = tostring(value)
    value = value:gsub("[%z\1-\8\11\12\14-\31]", "")
    value = value:gsub("&", "&amp;")
    value = value:gsub("<", "&lt;")
    value = value:gsub(">", "&gt;")
    value = value:gsub('"', "&quot;")
    value = value:gsub("'", "&apos;")
    return value
end

local function emu(value)
    return tostring(math.floor(value * EMU_PER_PIXEL + 0.5))
end

local function rgb(color)
    local function component(value)
        value = math.max(0, math.min(1, value or 0))
        return string.format("%02X", math.floor(value * 255 + 0.5))
    end
    return component(color[1]) .. component(color[2]) .. component(color[3])
end

local function transform(x, y, width, height)
    return '<a:xfrm><a:off x="' .. emu(x) .. '" y="' .. emu(y)
        .. '"/><a:ext cx="' .. emu(math.max(width, 0.01))
        .. '" cy="' .. emu(math.max(height, 0.01)) .. '"/></a:xfrm>'
end

local function noFillLine()
    return "<a:ln><a:noFill/></a:ln>"
end

local function shapeHeader(id, name, textBox)
    return '<p:nvSpPr><p:cNvPr id="' .. id .. '" name="' .. escapeXml(name)
        .. '"/><p:cNvSpPr' .. (textBox and ' txBox="1"' or "")
        .. '/><p:nvPr/></p:nvSpPr>'
end

local function textShape(id, element)
    local fontSize = math.max(1, math.min(400000, math.floor(element.fontSize * 75 + 0.5)))
    local color = rgb(element.color)
    local paragraphs = {}
    local text = element.text:gsub("\r\n", "\n"):gsub("\r", "\n")
    for line in (text .. "\n"):gmatch("(.-)\n") do
        paragraphs[#paragraphs + 1] = '<a:p><a:pPr algn="l"/><a:r><a:rPr lang="en-US" sz="'
            .. fontSize .. '"><a:solidFill><a:srgbClr val="' .. color
            .. '"/></a:solidFill><a:latin typeface="Arial"/><a:ea typeface="Arial"/>'
            .. '<a:cs typeface="Arial"/></a:rPr><a:t xml:space="preserve">'
            .. escapeXml(line) .. '</a:t></a:r><a:endParaRPr lang="en-US" sz="'
            .. fontSize .. '"/></a:p>'
    end
    return "<p:sp>" .. shapeHeader(id, "Texto " .. id, true)
        .. "<p:spPr>" .. transform(element.x, element.y, element.width, element:getBounds().height)
        .. '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom><a:noFill/>'
        .. noFillLine() .. "</p:spPr><p:txBody>"
        .. '<a:bodyPr wrap="square" lIns="0" rIns="0" tIns="0" bIns="0" anchor="t"><a:noAutofit/></a:bodyPr>'
        .. "<a:lstStyle/>" .. table.concat(paragraphs) .. "</p:txBody></p:sp>"
end

local function rectangleShape(id, element)
    return "<p:sp>" .. shapeHeader(id, "Retângulo " .. id, false)
        .. "<p:spPr>" .. transform(element.x, element.y, element.width, element.height)
        .. '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom>'
        .. '<a:solidFill><a:srgbClr val="' .. rgb(element.color) .. '"/></a:solidFill>'
        .. noFillLine() .. "</p:spPr></p:sp>"
end

local function ellipseShape(id, x, y, size, color)
    return "<p:sp>" .. shapeHeader(id, "Ponto " .. id, false)
        .. "<p:spPr>" .. transform(x, y, size, size)
        .. '<a:prstGeom prst="ellipse"><a:avLst/></a:prstGeom>'
        .. '<a:solidFill><a:srgbClr val="' .. rgb(color) .. '"/></a:solidFill>'
        .. noFillLine() .. "</p:spPr></p:sp>"
end

local function lineShape(id, first, second, color, width)
    local x = math.min(first.x, second.x)
    local y = math.min(first.y, second.y)
    local dx = math.abs(second.x - first.x)
    local dy = math.abs(second.y - first.y)
    local flipH = first.x > second.x and ' flipH="1"' or ""
    local flipV = first.y > second.y and ' flipV="1"' or ""
    return "<p:sp>" .. shapeHeader(id, "Traço " .. id, false)
        .. "<p:spPr><a:xfrm" .. flipH .. flipV .. '><a:off x="' .. emu(x)
        .. '" y="' .. emu(y) .. '"/><a:ext cx="' .. emu(math.max(dx, 0.01))
        .. '" cy="' .. emu(math.max(dy, 0.01)) .. '"/></a:xfrm>'
        .. '<a:prstGeom prst="line"><a:avLst/></a:prstGeom><a:ln cap="rnd" w="'
        .. emu(width) .. '"><a:solidFill><a:srgbClr val="' .. rgb(color)
        .. '"/></a:solidFill><a:prstDash val="solid"/></a:ln></p:spPr></p:sp>'
end

local function imageShape(id, relationId, element)
    return '<p:pic><p:nvPicPr><p:cNvPr id="' .. id .. '" name="Imagem ' .. id
        .. '"/><p:cNvPicPr><a:picLocks noChangeAspect="1"/></p:cNvPicPr><p:nvPr/></p:nvPicPr>'
        .. '<p:blipFill><a:blip r:embed="' .. relationId
        .. '"/><a:stretch><a:fillRect/></a:stretch></p:blipFill><p:spPr>'
        .. transform(element.x, element.y, element.width, element.height)
        .. '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></p:spPr></p:pic>'
end

local function groupShapeTree(shapes)
    return '<p:spTree><p:nvGrpSpPr><p:cNvPr id="1" name=""/>'
        .. "<p:cNvGrpSpPr/><p:nvPr/></p:nvGrpSpPr><p:grpSpPr><a:xfrm>"
        .. '<a:off x="0" y="0"/><a:ext cx="0" cy="0"/>'
        .. '<a:chOff x="0" y="0"/><a:chExt cx="0" cy="0"/>'
        .. "</a:xfrm></p:grpSpPr>" .. table.concat(shapes) .. "</p:spTree>"
end

local function slideXml(slide, shapes)
    local background = rgb({0.96, 0.96, 0.95})
    return xmlDeclaration .. '<p:sld xmlns:p="' .. ns.p .. '" xmlns:a="' .. ns.a
        .. '" xmlns:r="' .. ns.r .. '"><p:cSld><p:bg><p:bgPr><a:solidFill>'
        .. '<a:srgbClr val="' .. background .. '"/></a:solidFill><a:effectLst/>'
        .. "</p:bgPr></p:bg>" .. groupShapeTree(shapes)
        .. '</p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sld>'
end

local function slideRelationships(imageRelationships)
    local relationships = {
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/>'
    }
    for _, relationship in ipairs(imageRelationships) do
        relationships[#relationships + 1] = '<Relationship Id="' .. relationship.id
            .. '" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="../media/'
            .. relationship.target .. '"/>'
    end
    return xmlDeclaration .. '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        .. table.concat(relationships) .. "</Relationships>"
end

local function contentTypes(slideCount)
    local overrides = {
        '<Override PartName="/ppt/presentation.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.presentation.main+xml"/>',
        '<Override PartName="/ppt/slideMasters/slideMaster1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideMaster+xml"/>',
        '<Override PartName="/ppt/slideLayouts/slideLayout1.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slideLayout+xml"/>',
        '<Override PartName="/ppt/theme/theme1.xml" ContentType="application/vnd.openxmlformats-officedocument.theme+xml"/>',
        '<Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>',
        '<Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>'
    }
    for i = 1, slideCount do
        overrides[#overrides + 1] = '<Override PartName="/ppt/slides/slide' .. i
            .. '.xml" ContentType="application/vnd.openxmlformats-officedocument.presentationml.slide+xml"/>'
    end
    return xmlDeclaration .. '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        .. '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        .. '<Default Extension="xml" ContentType="application/xml"/>'
        .. '<Default Extension="png" ContentType="image/png"/>'
        .. table.concat(overrides) .. "</Types>"
end

local function presentationXml(slides)
    local slideIds = {}
    for i = 1, #slides do
        slideIds[#slideIds + 1] = '<p:sldId id="' .. (255 + i) .. '" r:id="rId' .. (i + 1) .. '"/>'
    end
    local first = slides[1]
    return xmlDeclaration .. '<p:presentation xmlns:a="' .. ns.a .. '" xmlns:r="' .. ns.r
        .. '" xmlns:p="' .. ns.p .. '"><p:sldMasterIdLst>'
        .. '<p:sldMasterId id="2147483648" r:id="rId1"/></p:sldMasterIdLst><p:sldIdLst>'
        .. table.concat(slideIds) .. '</p:sldIdLst><p:sldSz cx="' .. emu(first.width)
        .. '" cy="' .. emu(first.height) .. '" type="wide"/><p:notesSz cx="6858000" cy="9144000"/>'
        .. "<p:defaultTextStyle/></p:presentation>"
end

local function presentationRelationships(slideCount)
    local relationships = {
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="slideMasters/slideMaster1.xml"/>'
    }
    for i = 1, slideCount do
        relationships[#relationships + 1] = '<Relationship Id="rId' .. (i + 1)
            .. '" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slide" Target="slides/slide'
            .. i .. '.xml"/>'
    end
    return xmlDeclaration .. '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        .. table.concat(relationships) .. "</Relationships>"
end

local function masterXml()
    return xmlDeclaration .. '<p:sldMaster xmlns:a="' .. ns.a .. '" xmlns:r="' .. ns.r
        .. '" xmlns:p="' .. ns.p .. '"><p:cSld name="Looky">'
        .. groupShapeTree({})
        .. '</p:cSld><p:clrMap bg1="lt1" tx1="dk1" bg2="lt2" tx2="dk2" accent1="accent1" accent2="accent2" accent3="accent3" accent4="accent4" accent5="accent5" accent6="accent6" hlink="hlink" folHlink="folHlink"/>'
        .. '<p:sldLayoutIdLst><p:sldLayoutId id="1" r:id="rId1"/></p:sldLayoutIdLst>'
        .. '<p:txStyles><p:titleStyle/><p:bodyStyle/><p:otherStyle/></p:txStyles></p:sldMaster>'
end

local function layoutXml()
    return xmlDeclaration .. '<p:sldLayout xmlns:a="' .. ns.a .. '" xmlns:r="' .. ns.r
        .. '" xmlns:p="' .. ns.p .. '" type="blank" preserve="1"><p:cSld name="Blank">'
        .. groupShapeTree({}) .. '</p:cSld><p:clrMapOvr><a:masterClrMapping/></p:clrMapOvr></p:sldLayout>'
end

local function themeXml()
    return xmlDeclaration .. '<a:theme xmlns:a="' .. ns.a .. '" name="Looky">'
        .. '<a:themeElements><a:clrScheme name="Looky">'
        .. '<a:dk1><a:srgbClr val="000000"/></a:dk1><a:lt1><a:srgbClr val="FFFFFF"/></a:lt1>'
        .. '<a:dk2><a:srgbClr val="1F1F1F"/></a:dk2><a:lt2><a:srgbClr val="F2F2F2"/></a:lt2>'
        .. '<a:accent1><a:srgbClr val="598FE0"/></a:accent1><a:accent2><a:srgbClr val="F36F63"/></a:accent2>'
        .. '<a:accent3><a:srgbClr val="F7C75D"/></a:accent3><a:accent4><a:srgbClr val="70B987"/></a:accent4>'
        .. '<a:accent5><a:srgbClr val="8B6AC8"/></a:accent5><a:accent6><a:srgbClr val="55B8C6"/></a:accent6>'
        .. '<a:hlink><a:srgbClr val="0563C1"/></a:hlink><a:folHlink><a:srgbClr val="954F72"/></a:folHlink>'
        .. '</a:clrScheme><a:fontScheme name="Looky"><a:majorFont><a:latin typeface="Arial"/>'
        .. '<a:ea typeface="Arial"/><a:cs typeface="Arial"/></a:majorFont><a:minorFont><a:latin typeface="Arial"/>'
        .. '<a:ea typeface="Arial"/><a:cs typeface="Arial"/></a:minorFont></a:fontScheme>'
        .. '<a:fmtScheme name="Looky"><a:fillStyleLst>'
        .. '<a:solidFill><a:schemeClr val="phClr"/></a:solidFill>'
        .. '<a:solidFill><a:schemeClr val="phClr"><a:alpha val="95000"/></a:schemeClr></a:solidFill>'
        .. '<a:solidFill><a:schemeClr val="phClr"><a:alpha val="90000"/></a:schemeClr></a:solidFill>'
        .. '</a:fillStyleLst><a:lnStyleLst><a:ln w="6350"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill><a:prstDash val="solid"/></a:ln>'
        .. '<a:ln w="12700"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill><a:prstDash val="solid"/></a:ln>'
        .. '<a:ln w="19050"><a:solidFill><a:schemeClr val="phClr"/></a:solidFill><a:prstDash val="solid"/></a:ln>'
        .. '</a:lnStyleLst><a:effectStyleLst><a:effectStyle><a:effectLst/></a:effectStyle>'
        .. '<a:effectStyle><a:effectLst/></a:effectStyle><a:effectStyle><a:effectLst/></a:effectStyle>'
        .. '</a:effectStyleLst><a:bgFillStyleLst><a:solidFill><a:schemeClr val="phClr"/></a:solidFill>'
        .. '<a:solidFill><a:schemeClr val="phClr"/></a:solidFill><a:solidFill><a:schemeClr val="phClr"/></a:solidFill>'
        .. '</a:bgFillStyleLst></a:fmtScheme></a:themeElements><a:objectDefaults/><a:extraClrSchemeLst/>'
        .. '</a:theme>'
end

local function coreProperties(title)
    return xmlDeclaration .. '<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties"'
        .. ' xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/"'
        .. ' xmlns:dcmitype="http://purl.org/dc/dcmitype/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">'
        .. "<dc:title>" .. escapeXml(title) .. "</dc:title><dc:creator>Looky</dc:creator></cp:coreProperties>"
end

function Pptx.encode(slides, title)
    if type(slides) ~= "table" or #slides == 0 then
        error("A PowerPoint export needs at least one slide")
    end
    local entries = {}
    local function add(name, data)
        entries[#entries + 1] = {name = name, data = data}
    end

    add("[Content_Types].xml", contentTypes(#slides))
    add("_rels/.rels", xmlDeclaration .. '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        .. '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="ppt/presentation.xml"/>'
        .. '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>'
        .. '<Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/>'
        .. "</Relationships>")
    add("docProps/core.xml", coreProperties(title or "Looky"))
    add("docProps/app.xml", xmlDeclaration .. '<Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties">'
        .. "<Application>Looky</Application></Properties>")
    add("ppt/presentation.xml", presentationXml(slides))
    add("ppt/_rels/presentation.xml.rels", presentationRelationships(#slides))
    add("ppt/slideMasters/slideMaster1.xml", masterXml())
    add("ppt/slideMasters/_rels/slideMaster1.xml.rels", xmlDeclaration
        .. '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        .. '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideLayout" Target="../slideLayouts/slideLayout1.xml"/>'
        .. '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/theme" Target="../theme/theme1.xml"/>'
        .. "</Relationships>")
    add("ppt/slideLayouts/slideLayout1.xml", layoutXml())
    add("ppt/slideLayouts/_rels/slideLayout1.xml.rels", xmlDeclaration
        .. '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        .. '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/slideMaster" Target="../slideMasters/slideMaster1.xml"/>'
        .. "</Relationships>")
    add("ppt/theme/theme1.xml", themeXml())

    local mediaIndex = 0
    for slideIndex, slide in ipairs(slides) do
        local shapes = {}
        local imageRelationships = {}
        local shapeId = 1
        local function nextId()
            shapeId = shapeId + 1
            return shapeId
        end

        for _, element in ipairs(slide.elements) do
            if element.visible ~= false then
                if element.type == "text" then
                    shapes[#shapes + 1] = textShape(nextId(), element)
                elseif element.type == "rectangle" then
                    shapes[#shapes + 1] = rectangleShape(nextId(), element)
                elseif element.type == "image" then
                    if type(element.data) ~= "string" then
                        error("An image is missing its embedded PNG data")
                    end
                    mediaIndex = mediaIndex + 1
                    local relationId = "rId" .. (#imageRelationships + 2)
                    local mediaName = "image" .. mediaIndex .. ".png"
                    imageRelationships[#imageRelationships + 1] = {
                        id = relationId,
                        target = mediaName
                    }
                    add("ppt/media/" .. mediaName, element.data)
                    shapes[#shapes + 1] = imageShape(nextId(), relationId, element)
                elseif element.type == "freehand" then
                    if #element.points == 1 then
                        local point = element.points[1]
                        local diameter = element.strokeWidth
                        shapes[#shapes + 1] = ellipseShape(
                            nextId(),
                            point.x - diameter / 2,
                            point.y - diameter / 2,
                            diameter,
                            element.color
                        )
                    else
                        for i = 2, #element.points do
                            shapes[#shapes + 1] = lineShape(
                                nextId(),
                                element.points[i - 1],
                                element.points[i],
                                element.color,
                                element.strokeWidth
                            )
                        end
                    end
                else
                    error("Unsupported PowerPoint element type: " .. tostring(element.type))
                end
            end
        end

        add("ppt/slides/slide" .. slideIndex .. ".xml", slideXml(slide, shapes))
        add("ppt/slides/_rels/slide" .. slideIndex .. ".xml.rels", slideRelationships(imageRelationships))
    end

    return Zip.encode(entries)
end

return Pptx
