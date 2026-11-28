local Json = {}
local arrayMetatable = {}

Json.null = {}

function Json.array(values)
    return setmetatable(values or {}, arrayMetatable)
end

local function quote(value)
    local parts = {'"'}
    for i = 1, #value do
        local byte = value:byte(i)
        if byte == 34 then
            parts[#parts + 1] = '\\"'
        elseif byte == 92 then
            parts[#parts + 1] = '\\\\'
        elseif byte == 8 then
            parts[#parts + 1] = '\\b'
        elseif byte == 9 then
            parts[#parts + 1] = '\\t'
        elseif byte == 10 then
            parts[#parts + 1] = '\\n'
        elseif byte == 12 then
            parts[#parts + 1] = '\\f'
        elseif byte == 13 then
            parts[#parts + 1] = '\\r'
        elseif byte < 32 then
            parts[#parts + 1] = string.format('\\u%04x', byte)
        else
            parts[#parts + 1] = string.char(byte)
        end
    end
    parts[#parts + 1] = '"'
    return table.concat(parts)
end

local function arrayLength(value)
    if getmetatable(value) == arrayMetatable then
        return true, #value
    end
    local maxIndex = 0
    local count = 0
    for key in pairs(value) do
        if type(key) ~= "number" or key < 1 or key % 1 ~= 0 then
            return false
        end
        maxIndex = math.max(maxIndex, key)
        count = count + 1
    end
    return count > 0 and count == maxIndex, maxIndex
end

local function encodeValue(value, seen)
    local kind = type(value)
    if value == Json.null then
        return "null"
    elseif kind == "nil" then
        return "null"
    elseif kind == "boolean" then
        return value and "true" or "false"
    elseif kind == "number" then
        if value ~= value or value == math.huge or value == -math.huge then
            error("JSON cannot encode a non-finite number")
        end
        return string.format("%.17g", value)
    elseif kind == "string" then
        return quote(value)
    elseif kind ~= "table" then
        error("JSON cannot encode a " .. kind)
    end

    if seen[value] then
        error("JSON cannot encode a cyclic table")
    end
    seen[value] = true

    local isArray, length = arrayLength(value)
    local parts = {}
    if isArray then
        for i = 1, length do
            parts[i] = encodeValue(value[i], seen)
        end
        seen[value] = nil
        return "[" .. table.concat(parts, ",") .. "]"
    end

    local keys = {}
    for key in pairs(value) do
        if type(key) ~= "string" then
            error("JSON object keys must be strings")
        end
        keys[#keys + 1] = key
    end
    table.sort(keys)
    for i, key in ipairs(keys) do
        parts[i] = quote(key) .. ":" .. encodeValue(value[key], seen)
    end
    seen[value] = nil
    return "{" .. table.concat(parts, ",") .. "}"
end

function Json.encode(value)
    return encodeValue(value, {})
end

local function utf8Character(codepoint)
    if codepoint <= 0x7f then
        return string.char(codepoint)
    elseif codepoint <= 0x7ff then
        return string.char(
            0xc0 + math.floor(codepoint / 0x40),
            0x80 + codepoint % 0x40
        )
    elseif codepoint <= 0xffff then
        return string.char(
            0xe0 + math.floor(codepoint / 0x1000),
            0x80 + math.floor(codepoint / 0x40) % 0x40,
            0x80 + codepoint % 0x40
        )
    end
    return string.char(
        0xf0 + math.floor(codepoint / 0x40000),
        0x80 + math.floor(codepoint / 0x1000) % 0x40,
        0x80 + math.floor(codepoint / 0x40) % 0x40,
        0x80 + codepoint % 0x40
    )
end

function Json.decode(source)
    local position = 1
    local length = #source

    local function fail(message)
        error("Invalid JSON at byte " .. position .. ": " .. message, 0)
    end

    local function skipWhitespace()
        while position <= length do
            local byte = source:byte(position)
            if byte == 32 or byte == 9 or byte == 10 or byte == 13 then
                position = position + 1
            else
                break
            end
        end
    end

    local function parseString()
        if source:byte(position) ~= 34 then
            fail("expected string")
        end
        position = position + 1
        local parts = {}
        local start = position
        while position <= length do
            local byte = source:byte(position)
            if byte == 34 then
                parts[#parts + 1] = source:sub(start, position - 1)
                position = position + 1
                return table.concat(parts)
            elseif byte == 92 then
                parts[#parts + 1] = source:sub(start, position - 1)
                position = position + 1
                local escape = source:sub(position, position)
                local escaped = {
                    ['"'] = '"',
                    ["\\"] = "\\",
                    ["/"] = "/",
                    b = "\b",
                    f = "\f",
                    n = "\n",
                    r = "\r",
                    t = "\t"
                }
                if escaped[escape] then
                    parts[#parts + 1] = escaped[escape]
                    position = position + 1
                elseif escape == "u" then
                    local hex = source:sub(position + 1, position + 4)
                    local codepoint = tonumber(hex, 16)
                    if not codepoint or #hex ~= 4 then
                        fail("invalid unicode escape")
                    end
                    position = position + 5
                    if codepoint >= 0xd800 and codepoint <= 0xdbff
                        and source:sub(position, position + 1) == "\\u" then
                        local lowHex = source:sub(position + 2, position + 5)
                        local low = tonumber(lowHex, 16)
                        if low and low >= 0xdc00 and low <= 0xdfff then
                            codepoint = 0x10000 + (codepoint - 0xd800) * 0x400 + (low - 0xdc00)
                            position = position + 6
                        end
                    end
                    parts[#parts + 1] = utf8Character(codepoint)
                else
                    fail("invalid string escape")
                end
                start = position
            elseif byte < 32 then
                fail("unescaped control character")
            else
                position = position + 1
            end
        end
        fail("unterminated string")
    end

    local parseValue

    local function parseArray(depth)
        position = position + 1
        skipWhitespace()
        local result = Json.array()
        if source:sub(position, position) == "]" then
            position = position + 1
            return result
        end
        while true do
            result[#result + 1] = parseValue(depth + 1)
            skipWhitespace()
            local delimiter = source:sub(position, position)
            if delimiter == "]" then
                position = position + 1
                return result
            elseif delimiter == "," then
                position = position + 1
                skipWhitespace()
            else
                fail("expected ',' or ']'")
            end
        end
    end

    local function parseObject(depth)
        position = position + 1
        skipWhitespace()
        local result = {}
        if source:sub(position, position) == "}" then
            position = position + 1
            return result
        end
        while true do
            local key = parseString()
            skipWhitespace()
            if source:sub(position, position) ~= ":" then
                fail("expected ':'")
            end
            position = position + 1
            skipWhitespace()
            result[key] = parseValue(depth + 1)
            skipWhitespace()
            local delimiter = source:sub(position, position)
            if delimiter == "}" then
                position = position + 1
                return result
            elseif delimiter == "," then
                position = position + 1
                skipWhitespace()
            else
                fail("expected ',' or '}'")
            end
        end
    end

    parseValue = function(depth)
        if depth > 100 then
            fail("nesting limit exceeded")
        end
        skipWhitespace()
        local first = source:sub(position, position)
        if first == '"' then
            return parseString()
        elseif first == "{" then
            return parseObject(depth)
        elseif first == "[" then
            return parseArray(depth)
        elseif source:sub(position, position + 3) == "true" then
            position = position + 4
            return true
        elseif source:sub(position, position + 4) == "false" then
            position = position + 5
            return false
        elseif source:sub(position, position + 3) == "null" then
            position = position + 4
            return Json.null
        end

        local rest = source:sub(position)
        local number = rest:match("^-?%d+%.%d+[eE][+-]?%d+")
            or rest:match("^-?%d+[eE][+-]?%d+")
            or rest:match("^-?%d+%.%d+")
            or rest:match("^-?%d+")
        if number then
            local nextChar = rest:sub(#number + 1, #number + 1)
            if nextChar == "." or nextChar:match("[%d%a%+%-]") then
                fail("invalid number")
            end
            position = position + #number
            return tonumber(number)
        end
        fail("unexpected value")
    end

    local result = parseValue(0)
    skipWhitespace()
    if position <= length then
        fail("trailing data")
    end
    return result
end

return Json
