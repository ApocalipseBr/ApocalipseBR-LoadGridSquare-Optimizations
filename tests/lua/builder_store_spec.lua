local companion = "minidoracatbuilderfix"
local source = "media/lua/server/MinidoracatBuilder/Store.lua"
local ledger = "MinidoracatBuilderOverlays"
local index = "builder-shards/Multiplayer%2FExample/" .. ledger .. ".txt"

local luaPcall = pcall
local function kahluaResult(ok, ...)
    if ok then return ok, ... end
    return false, (...), "stack trace", {}
end

local function run(files, cache, legacy, storageDisabled, world)
    local opened, probes = {}, 0
    local storage = {}
    function storage:reader(path)
        if cache[path] == nil then return nil end
        return { readLine = function() return cache[path] end, close = function() end }
    end
    function storage:writer(path)
        return { writeln = function(_, value) cache[path] = value end, close = function() end }
    end

    isClient = function() return false end
    getCurrentSaveName = function() return world or "C:\\Zomboid\\Saves\\Multiplayer\\Example" end
    pcall = storageDisabled and function(...) return kahluaResult(luaPcall(...)) end or luaPcall
    getModStorage = function()
        assert(not storageDisabled, "storage unavailable")
        return storage
    end
    if legacy then getModStorage = nil end
    checkSaveFileExists = function(path)
        assert(legacy, "42.23 must never use the restricted file check")
        return files[string.match(path, "^gos_(.*)%.bin$")] ~= nil
    end

    zombie = { globalObjects = { SGlobalObjectSystem = {
        new = function(name)
            local loaded = false
            return {
                load = function() loaded = true; probes = probes + 1 end,
                loadedWorldVersion = function()
                    assert(loaded)
                    return files[name] and 223 or -1
                end,
            }
        end,
    } } }
    SGlobalObjects = {
        getSystemCount = function() return #opened end,
        registerSystem = function(name)
            opened[#opened + 1] = name
            return {
                setModDataKeys = function() end,
                setObjectModDataKeys = function() end,
                setObjectSyncKeys = function() end,
                getModData = function() return files[name] or {} end,
            }
        end,
    }

    load_patch(companion, source)
    local store = MinidoracatBuilder.Store
    local book = store.open(ledger, { id = "overlays", label = "overlay", valid = function() return true end })
    return book, opened, probes
end

local files = { [ledger .. "_1"] = { v = 1, data = { [1] = "floor" } },
    [ledger .. "_3"] = { v = 1, data = { [3] = "wall" } } }
local cache = {}
local book, opened = run(files, cache)
assert(cache[index] == "3" and #opened == 3 and opened[3] == ledger .. "_3")
assert(book:get(1) == "floor" and book:get(3) == "wall", "recover shards beyond a missing shard")

cache[index] = "1"
book, opened = run(files, cache)
assert(cache[index] == "3" and #opened == 3 and book:get(3) == "wall", "discover new shards")

cache[index] = "12"
book, opened = run(files, cache)
assert(cache[index] == "3" and #opened == 3 and book:get(3) == "wall", "ignore a stale index")

cache[index] = "bogus"
book = run(files, cache)
assert(cache[index] == "3" and book:get(3) == "wall", "recover a malformed index")

book, opened = run({}, cache, false, false, "Multiplayer/Fresh")
assert(cache[index] == "3" and cache["builder-shards/Multiplayer%2FFresh/" .. ledger .. ".txt"] == "0")
assert(#opened == 0 and book:put(1, "floor") and #opened == 1, "allocate the first shard on demand")

book, opened = run(files, {}, false, true)
assert(#opened == 3 and book:get(3) == "wall", "recover when ModStorage is unavailable")

local probes
book, opened, probes = run(files, {}, true)
assert(#opened == 3 and probes == 0 and book:get(3) == "wall", "support pre-42.23 saves")
