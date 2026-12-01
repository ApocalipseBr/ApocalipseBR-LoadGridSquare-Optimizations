-- Alternating Lua-cache files preserve a complete checkpoint across a torn write.
-- Pack fields into UTF blocks to avoid a filesystem call for every layout value.
local Checkpoint = {}
local MAGIC = "ApocBR BasementDig checkpoint 1"
local BLOCK_CHARS = 8192
local MAX_ENTRIES = 1000000
local MAX_CHARS = 32 * 1024 * 1024
local path, sequence, activeSlot

local function emit(writer, token)
    local first = 1
    while first <= #token do
        local used = math.min(BLOCK_CHARS - writer.size, #token - first + 1)
        writer.parts[#writer.parts + 1] = token:sub(first, first + used - 1)
        writer.size = writer.size + used
        writer.total = writer.total + used
        assert(writer.total <= MAX_CHARS, "basement checkpoint exceeds size limit")
        first = first + used
        if writer.size == BLOCK_CHARS then
            writer.out:writeUTF(table.concat(writer.parts))
            writer.parts, writer.size = {}, 0
        end
    end
end

local function emitField(writer, tag, value)
    emit(writer, tag .. #value .. ":" .. value)
end

local function writeValue(writer, value, depth)
    assert(depth <= 32, "basement record nesting exceeds checkpoint limit")
    local kind = type(value)
    if kind == "string" then
        emitField(writer, "s", value)
    elseif kind == "number" then
        local text = tostring(value)
        if tonumber(text) ~= value then text = string.format("%.17g", value) end
        assert(tonumber(text) == value, "basement checkpoint number cannot round-trip")
        emitField(writer, "n", text)
    elseif kind == "boolean" then
        emit(writer, value and "t" or "f")
    elseif kind == "table" then
        local count = 0
        for _ in pairs(value) do count = count + 1 end
        assert(count <= MAX_ENTRIES, "basement record exceeds checkpoint limit")
        emit(writer, "{" .. count .. ":")
        for key, child in pairs(value) do
            writeValue(writer, key, depth + 1)
            writeValue(writer, child, depth + 1)
        end
    else
        error("unsupported basement checkpoint field type: " .. kind)
    end
end

local function readValue(reader, depth)
    assert(depth <= 32, "invalid basement checkpoint nesting")
    local position, text = reader.position, reader.text
    local tag = text:sub(position, position)
    reader.position = position + 1
    if tag == "t" then return true end
    if tag == "f" then return false end
    assert(tag == "n" or tag == "s" or tag == "{", "invalid basement checkpoint value")
    local separator = text:find(":", position + 1, true)
    assert(separator and separator - position <= 9, "invalid basement checkpoint field")
    local count = tonumber(text:sub(position + 1, separator - 1))
    assert(count and count >= 0 and count % 1 == 0, "invalid basement checkpoint length")
    reader.position = separator + 1
    if tag ~= "{" then
        assert(separator + count <= #text, "truncated basement checkpoint field")
        local value = text:sub(separator + 1, separator + count)
        reader.position = separator + count + 1
        if tag == "n" then
            local number = tonumber(value)
            assert(number and number == number and math.abs(number) < math.huge, "invalid basement checkpoint number")
            return number
        end
        return value
    end
    assert(count <= MAX_ENTRIES and count <= (#text - separator) / 2, "invalid basement checkpoint entries")
    local result = {}
    for _ = 1, count do
        local key = readValue(reader, depth + 1)
        result[key] = readValue(reader, depth + 1)
    end
    return result
end

local function readSlot(slot)
    local ok, input = pcall(getFileInput, path .. slot .. ".bin")
    if not ok or not input then return nil end
    local valid, snapshot = pcall(function()
        assert(input:readUTF() == MAGIC)
        local generation, nextId = input:readDouble(), input:readDouble()
        assert(generation >= 1 and generation % 1 == 0 and nextId >= 1 and nextId % 1 == 0)
        local blocks, size = {}, 0
        while true do
            local block = input:readUTF()
            if block == "" then break end
            size = size + #block
            assert(size <= MAX_CHARS and #block <= BLOCK_CHARS)
            blocks[#blocks + 1] = block
        end
        assert(input:readDouble() == generation and input:read() == -1)
        local reader = { text = table.concat(blocks), position = 1 }
        local records, retired = readValue(reader, 0), readValue(reader, 0)
        assert(type(records) == "table" and type(retired) == "table" and reader.position == #reader.text + 1)
        return { generation = generation, nextId = nextId, records = records, retired = retired }
    end)
    local closed = pcall(function() input:close() end)
    if valid and closed then return snapshot end
end

function Checkpoint.open()
    local worldKey = (isServer() and "server" or tostring(getWorld():getGameMode())) .. ":" .. getCurrentSaveName()
    path = "ApocalipseBR/BasementDig/" .. worldKey:gsub(".", function(character)
        return string.format("%02x", string.byte(character))
    end) .. "-"
    local first, second = readSlot(1), readSlot(2)
    if first and (not second or first.generation > second.generation) then
        activeSlot, sequence = 1, first.generation
        return first
    end
    activeSlot, sequence = 2, second and second.generation or 0
    return second
end

function Checkpoint.save(data)
    if getCore and getCore():isNoSave() then return false end
    local slot, generation = 3 - activeSlot, math.max(sequence, data.apocbrCheckpoint or 0) + 1
    local out
    local wrote = pcall(function()
        out = getFileOutput(path .. slot .. ".bin")
        assert(out)
        out:writeUTF(MAGIC)
        out:writeDouble(generation)
        out:writeDouble(data.apocbrNextBasementId)
        local writer = { out = out, parts = {}, size = 0, total = 0 }
        writeValue(writer, data.digs, 0)
        writeValue(writer, data.apocbrRetiredBasements, 0)
        if writer.size > 0 then out:writeUTF(table.concat(writer.parts)) end
        out:writeUTF("")
        out:writeDouble(generation)
        out:close()
        out = nil
    end)
    if out then pcall(function() out:close() end) end
    if not wrote then return false end
    local verified = readSlot(slot)
    if not verified or verified.generation ~= generation then return false end
    activeSlot, sequence = slot, generation
    data.apocbrCheckpoint = generation
    return verified
end

return Checkpoint
