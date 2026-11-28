local Base64 = {}

local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local decodeMap = {}
for i = 1, #alphabet do
    decodeMap[alphabet:sub(i, i)] = i - 1
end

function Base64.encode(data)
    local output = {}
    for i = 1, #data, 3 do
        local a = data:byte(i)
        local b = data:byte(i + 1)
        local c = data:byte(i + 2)
        local value = a * 65536 + (b or 0) * 256 + (c or 0)
        output[#output + 1] = alphabet:sub(math.floor(value / 262144) % 64 + 1, math.floor(value / 262144) % 64 + 1)
            .. alphabet:sub(math.floor(value / 4096) % 64 + 1, math.floor(value / 4096) % 64 + 1)
        if b then
            local index = math.floor(value / 64) % 64 + 1
            output[#output + 1] = alphabet:sub(index, index)
        else
            output[#output + 1] = "="
        end
        if c then
            local index = value % 64 + 1
            output[#output + 1] = alphabet:sub(index, index)
        else
            output[#output + 1] = "="
        end
    end
    return table.concat(output)
end

function Base64.decode(encoded)
    local source = encoded:gsub("%s", "")
    if #source % 4 ~= 0 then
        return nil, "invalid base64 length"
    end
    local output = {}
    for i = 1, #source, 4 do
        local a, b, c, d = source:sub(i, i), source:sub(i + 1, i + 1), source:sub(i + 2, i + 2), source:sub(i + 3, i + 3)
        local va, vb = decodeMap[a], decodeMap[b]
        local vc = c == "=" and 0 or decodeMap[c]
        local vd = d == "=" and 0 or decodeMap[d]
        if not va or not vb or not vc or not vd then
            return nil, "invalid base64 character"
        end
        if c == "=" and d ~= "=" then
            return nil, "invalid base64 padding"
        end
        local value = va * 262144 + vb * 4096 + vc * 64 + vd
        output[#output + 1] = string.char(math.floor(value / 65536) % 256)
        if c ~= "=" then
            output[#output + 1] = string.char(math.floor(value / 256) % 256)
        end
        if d ~= "=" then
            output[#output + 1] = string.char(value % 256)
        end
    end
    return table.concat(output)
end

return Base64
