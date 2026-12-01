local Identity = {}
local function isId(value)
    return type(value) == "number" and value >= 1 and value <= 9007199254740991 and value % 1 == 0
end

function Identity.assign(data)
    local used = {}
    local nextId = isId(data.apocbrNextBasementId) and data.apocbrNextBasementId or 1
    for _, record in ipairs(data.digs) do
        local id = record.apocbrBasementId
        if isId(id) and not used[id] then
            used[id] = true
            nextId = math.max(nextId, id + 1)
        else
            record.apocbrBasementId = nil
        end
    end
    for _, record in ipairs(data.digs) do
        if not record.apocbrBasementId then
            record.apocbrBasementId = nextId
            nextId = nextId + 1
        end
    end
    data.apocbrNextBasementId = nextId
end

return Identity
