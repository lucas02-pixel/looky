local Zip = {}

local xorNibbles = {}
for left = 0, 15 do
    xorNibbles[left] = {}
    for right = 0, 15 do
        local a, b = left, right
        local result = 0
        local bitValue = 1
        for _ = 1, 4 do
            if a % 2 ~= b % 2 then
                result = result + bitValue
            end
            a = math.floor(a / 2)
            b = math.floor(b / 2)
            bitValue = bitValue * 2
        end
        xorNibbles[left][right] = result
    end
end

local function xor32(left, right)
    local result = 0
    local multiplier = 1
    for _ = 1, 8 do
        local leftNibble = left % 16
        local rightNibble = right % 16
        result = result + xorNibbles[leftNibble][rightNibble] * multiplier
        left = math.floor(left / 16)
        right = math.floor(right / 16)
        multiplier = multiplier * 16
    end
    return result
end

local crcTable = {}
for value = 0, 255 do
    local crc = value
    for _ = 1, 8 do
        if crc % 2 == 1 then
            crc = xor32(math.floor(crc / 2), 0xedb88320)
        else
            crc = math.floor(crc / 2)
        end
    end
    crcTable[value] = crc
end

local function crc32(data)
    local crc = 0xffffffff
    for i = 1, #data do
        local index = xor32(crc % 256, data:byte(i))
        crc = xor32(math.floor(crc / 256), crcTable[index])
    end
    return xor32(crc, 0xffffffff)
end

local function u16(value)
    return string.char(value % 256, math.floor(value / 256) % 256)
end

local function u32(value)
    return string.char(
        value % 256,
        math.floor(value / 256) % 256,
        math.floor(value / 65536) % 256,
        math.floor(value / 16777216) % 256
    )
end

function Zip.encode(entries)
    local localParts = {}
    local centralParts = {}
    local offset = 0
    local date = 0x21

    for _, entry in ipairs(entries) do
        local name = entry.name
        local data = entry.data
        if type(name) ~= "string" or type(data) ~= "string" then
            error("ZIP entries require string names and contents")
        end
        if #name > 65535 then
            error("ZIP entry name is too long")
        end
        local crc = crc32(data)
        local size = #data
        local localHeader = "PK\003\004"
            .. u16(20)
            .. u16(0)
            .. u16(0)
            .. u16(0)
            .. u16(date)
            .. u32(crc)
            .. u32(size)
            .. u32(size)
            .. u16(#name)
            .. u16(0)
            .. name
        localParts[#localParts + 1] = localHeader
        localParts[#localParts + 1] = data

        centralParts[#centralParts + 1] = "PK\001\002"
            .. u16(20)
            .. u16(20)
            .. u16(0)
            .. u16(0)
            .. u16(0)
            .. u16(date)
            .. u32(crc)
            .. u32(size)
            .. u32(size)
            .. u16(#name)
            .. u16(0)
            .. u16(0)
            .. u16(0)
            .. u16(0)
            .. u32(0)
            .. u32(offset)
            .. name
        offset = offset + #localHeader + size
    end

    local centralDirectory = table.concat(centralParts)
    local localData = table.concat(localParts)
    local endRecord = "PK\005\006"
        .. u16(0)
        .. u16(0)
        .. u16(#entries)
        .. u16(#entries)
        .. u32(#centralDirectory)
        .. u32(#localData)
        .. u16(0)

    return localData .. centralDirectory .. endRecord
end

return Zip
