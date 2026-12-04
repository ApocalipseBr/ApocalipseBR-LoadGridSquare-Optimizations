local client, server = true, false
isClient = function() return client end
isServer = function() return server end
aparosa_BD_Rooms = { log = function() end, live = {}, rectsOf = function() return {} end }
aparosa_BD_Check = { BOTTOM = -32 }
local worldData = { digs = {} }
local storage, writeFails, writes = {}, false, 0
local function writer(path)
    if writeFails then return nil end
    local values = {}
    local function write(_, v) values[#values + 1] = v end
    return { writeUTF = write, writeDouble = write, writeByte = write, writeBoolean = write,
        writeInt = write, close = function() storage[path] = values; writes = writes + 1 end }
end
local function reader(path)
    local values = storage[path]
    if not values then return nil end
    local i = 0
    local function read()
        i = i + 1
        assert(values[i] ~= nil, "truncated checkpoint")
        return values[i]
    end
    return { readUTF = read, readDouble = read, readByte = read, readBoolean = read,
        readInt = read, read = function() return values[i + 1] and 0 or -1 end, close = function() end }
end
getFileInput, getFileOutput = reader, writer
getWorld = function() return { getGameMode = function() return "server" end } end
getCurrentSaveName = function() return "isolated" end
ModData = { getOrCreate = function() return worldData end }
local function load(name)
    load_patch("apocalipsebr_basementdig_fix", "media/lua/shared/aparosa_BasementDig/aparosa_BD_" .. name .. ".lua")
end
local dependencies = {
    Edge = true, Lights = true, Layout = true, Rooms = true, Check = true,
    ZExtent = true, Build = true, Expand = true, SwitchMove = true, Sync = true,
    Sandbox = true, Owner = true,
}
local queuedCommands, pendingSnapshot, cleanupStep = {}, nil, nil
local overBudget, checkpointChecks = false, 0
local library = {
    Commands = { onClientCommandJob = function(module, command, handler, owner)
        assert(module == "aparosa_BasementDig" and command == "adopt" and owner == module)
        Events.OnClientCommand.Add(function(receivedModule, receivedCommand, player, args)
            if receivedModule == module and receivedCommand == command then
                queuedCommands[#queuedCommands + 1] = function() return handler(module, command, player, args) end
            end
        end)
    end },
    Jobs = { checkpoint = function()
        checkpointChecks = checkpointChecks + 1
        return overBudget
    end, forMod = function(owner)
        assert(owner == "aparosa_BasementDig")
        return { start = function(callback)
            cleanupStep = callback
            return {}
        end }
    end },
    Coalesce = {
        latest = function(key, callback, delayMs, owner)
            assert(key == "basement-records" and delayMs == 500 and owner == "aparosa_BasementDig")
            pendingSnapshot = callback
            return true
        end,
        cancel = function(key, owner)
            assert(key == "basement-records" and owner == "aparosa_BasementDig")
            pendingSnapshot = nil
        end,
    },
}
require = function(name)
    if name == "ApocalipseBR_BPLib" then return library end
    if name:match("^ApocalipseBR_BasementDig/") then
        return load_patch("apocalipsebr_basementdig_fix", "media/lua/shared/" .. name .. ".lua")
    end
    local module = name:match("^aparosa_BasementDig/aparosa_BD_(%w+)$")
    assert(dependencies[module], name)
end

local identity = require "ApocalipseBR_BasementDig/Identity"
local registry = { digs = { {}, { apocbrBasementId = 9 }, { apocbrBasementId = 9 } } }
identity.assign(registry)
assert(registry.digs[1].apocbrBasementId == 10 and registry.digs[2].apocbrBasementId == 9)
assert(registry.digs[3].apocbrBasementId == 11 and registry.apocbrNextBasementId == 12)
identity.assign(registry)
assert(registry.digs[1].apocbrBasementId == 10 and registry.apocbrNextBasementId == 12)

local onLadder
MapObjects = { OnLoadWithSprite = function(sprites, callback, priority)
    assert(#sprites == 4 and priority == 23)
    local expected = { carpentry_02_84 = true, carpentry_02_85 = true, carpentry_02_86 = true, carpentry_02_87 = true }
    for _, sprite in ipairs(sprites) do
        assert(expected[sprite], sprite)
        expected[sprite] = nil
    end
    onLadder = callback
end }

load("Build")
load("Ladder")
load("Mirror")
fire("OnInitGlobalModData")
assert(not onLadder and not ApocalipseBR_BasementLadderHookReady, "clients must leave ladder discovery to the server")
fire("LoadChunk", {}) -- A client must never inspect this chunk.
client = false
fire("OnInitGlobalModData")
assert(onLadder and ApocalipseBR_BasementLadderHookReady and #Events.LoadGridsquare.callbacks == 0)
assert(ApocalipseBR_BasementChunkHookReady and not ApocalipseBR_BasementRecoveryReady)

local existingWorkers = #Events.OnTick.callbacks
local chunk = { getMinLevel = function() return 0 end }
fire("LoadChunk", chunk) -- A surface-only chunk needs no basement scan.
assert(#Events.OnTick.callbacks == existingWorkers)
local square = { getZ = function() return -1 end, getX = function() return 12 end, getY = function() return 20 end }
local ladder = { getSquare = function() return square end }
onLadder(ladder)
onLadder(ladder)
assert(#Events.OnTick.callbacks == existingWorkers + 1, "ladder discovery must defer repair")
local lookups = 0
getCell = function()
    return { getGridSquare = function(_, x, y, z)
        assert(x == 12 and y == 20 and z == -1)
        lookups = lookups + 1
        return nil -- The candidate unloaded before the worker ran.
    end }
end
fire("OnTick")
assert(lookups == 1 and #Events.OnTick.callbacks == existingWorkers, "discard a duplicate stale candidate and detach")

fire("OnServerStarted")
assert(ApocalipseBR_BasementRecoveryReady, "the server startup callback armed record recovery")

local key = "aparosa_BD_record"
local saved, batches, publishes, retries = worldData.digs, 0, 0, 0
aparosa_BD_Rooms.saved = function() return saved end
aparosa_BD_Rooms.registerRecordsBatch = function(changed)
    assert(#changed == 1 and changed[1] == saved[1])
    batches = batches + 1
    return 1
end
aparosa_BD_Expand = {
    findRecordAt = function() return saved[1] end,
    tilesOf = function() return {} end,
}
aparosa_BD_Sync = { publishRecovered = function() publishes = publishes + 1 end }
aparosa_BD_Ladder.retryRestoredRecord = function(_, record)
    assert(record == saved[1])
    retries = retries + 1
end

local anchor, expansion
local function makeSquare(x, record, floor)
    local data = { [key] = record }
    return {
        getX = function() return x end,
        getY = function() return 0 end,
        getZ = function() return -1 end,
        getFloor = function() return floor end,
        hasSlopedSurface = function() return data.sloped end,
        flagForHotSave = function() data.hotSaved = true end,
        getObjects = function() return { isEmpty = function() return false end } end,
        hasModData = function() for _ in pairs(data) do return true end; return false end,
        getModData = function() return data end,
    }
end
local loaded = {}
local mapLoading = false
local chunkMap = {
    getWorldXMinTiles = function() return 8 end,
    getWorldXMaxTiles = function() return 24 end,
    getWorldYMinTiles = function() return 0 end,
    getWorldYMaxTiles = function() return 8 end,
    getChunkForGridSquare = function() return not mapLoading end,
}
local function chunkFor(square)
    local chunk = {
        getLoadID = function() return square:getX() end,
        getMinLevel = function() return -1 end,
        getMaxLevel = function() return 0 end,
        getGridSquare = function(_, x, y, z)
            if x == 0 and y == 0 and (z == -1 or z == 0) then return square end
        end,
    }
    loaded[square:getX()] = chunk
    return chunk
end
getCell = function()
    return {
        getGridSquare = function(_, x, y, z)
            if y == 0 and z == -1 then
                if x == 8 then return anchor end
                if x == 16 then return expansion end
            end
        end,
        getChunkMap = function() return chunkMap end,
        getChunkForGridSquare = function(_, x) return loaded[x] end,
    }
end
local function tick(times)
    for _ = 1, times do fire("OnTick") end
end
local function copyAt(version, variant)
    return { ax = 8, ay = 0, z = -1, kind = "dug", orient = "N", mirrorVer = version, variant = variant }
end

expansion = makeSquare(16, copyAt(1, "initial"))
fire("LoadChunk", chunkFor(expansion))
tick(125)
assert(#saved == 0 and aparosa_BD_Mirror.hasWaitingAnchors(), "wait for an unloaded anchor")
anchor = makeSquare(8, nil, true)
-- This case isolates recovery from the existing, independent level marker path.
aparosa_BD_Check.BOTTOM = -1
mapLoading = true
fire("LoadChunk", chunkFor(anchor))
tick(10)
assert(#saved == 0 and batches == 0 and expansion:getModData()[key],
    "single-player recovery must wait before replacing a room referenced by loading chunks")
mapLoading = false
tick(40)
assert(#saved == 1 and saved[1].mirrorVer == 1 and not aparosa_BD_Mirror.hasWaitingAnchors())
local id = saved[1].apocbrBasementId
assert(id and batches == 1 and publishes == 1 and retries == 1)
assert(not expansion:getModData()[key] and expansion:getModData().apocbrBasementId == id)
assert(expansion:getModData().apocbrBasementRevision == 1 and expansion:getModData().hotSaved)

expansion = makeSquare(16, copyAt(2, "expanded"))
writeFails = true
fire("LoadChunk", chunkFor(expansion))
tick(10)
assert(#saved == 1 and saved[1].mirrorVer == 2 and saved[1].variant == "expanded")
assert(expansion:getModData()[key], "a failed checkpoint must retain newer legacy evidence")
writeFails = false
getTimestampMs = function() return 100 end
aparosa_BD_Mirror.sync()
fire("LoadChunk", chunkFor(expansion))
tick(10)
assert(not expansion:getModData()[key] and expansion:getModData().apocbrBasementId == id)
assert(batches == 2 and publishes == 2 and retries == 2 and #Events.OnTick.callbacks == existingWorkers)

-- The real command keeps the full network snapshot and mirrors only the surviving record.
server = true
local host = saved[1]
local merged = { ax = 17, ay = 0, z = -1 }
local unrelated = { ax = 24, ay = 0, z = -1 }
saved[2], saved[3] = merged, unrelated
local recalcs, transmissions, frozen = 0, 0, 0
local now, slowAdoptLog = 1234, nil
local lookup = getCell().getGridSquare
local recalcOrder = {}
local function refresh(label)
    return function()
        recalcs = recalcs + 1
        recalcOrder[#recalcOrder + 1] = label
        now = now + 11
    end
end
local west = { RecalcAllWithNeighbours = function() error("reused a square from a previous tick") end }
local east = { RecalcAllWithNeighbours = refresh("east") }
expansion.RecalcAllWithNeighbours = refresh("center")
expansion.getFloor = function() return true end
getCell = function()
    return { getChunkForGridSquare = function(_, x) return loaded[x] end,
        getGridSquare = function(cell, x, y, z)
        if y == 0 and z == -1 then
            if x == 15 then return west end
            if x == 17 then return east end
        end
        return lookup(cell, x, y, z)
    end }
end
getWorld = function()
    return { getMetaGrid = function() return { getRoomAt = function() return nil end } end }
end
getTimestampMs = function() return now end
print = function(message) slowAdoptLog = message end
aparosa_BD_Rooms.MODDATA_KEY = "basement-records"
aparosa_BD_Rooms.growRecord = function(record, tiles)
    assert(record == host and #tiles == 1 and tiles[1].x == 16 and tiles[1].y == 0)
    now = now + 101
    return true
end
aparosa_BD_Expand.findHost = function() return host end
aparosa_BD_Expand.othersAround = function() return { merged } end
aparosa_BD_Expand.joinOthers = function(record, others)
    assert(record == host and others[1] == merged)
    record.joined = others
    table.remove(saved, 2)
end
aparosa_BD_Expand.localEdges = function()
    now = now + 7
    return {}
end
aparosa_BD_Expand.withFrozenIndex = function(fn, ...)
    frozen = frozen + 1
    return fn(...)
end
local copied = {}
aparosa_BD_Expand.tilesOf = function(record)
    copied[#copied + 1] = record
    return record.extra or {}
end
aparosa_BD_Sandbox = {
    modEnabled = function() return true end,
    allowAdopt = function() return true end,
}
local player = { getOnlineID = function() return 7 end }
getPlayerByOnlineID = function(id)
    assert(id == 7)
    return player
end
local nearby, withinLimit, notice = false, false, nil
local limitNotice = "IGUI_aparosa_BasementDig_Reason_LimitTiles"
aparosa_BD_Owner = { canGrow = function(character, record)
    assert(character == player and record == host)
    return withinLimit, limitNotice
end }
aparosa_BD_Check.isBasementLevel = function(z) return z == -1 end
aparosa_BD_Check.requesterNear = function() return nearby, "far" end
aparosa_BD_Check.notifyFailure = function(character, key)
    assert(character == player)
    notice = key
end
aparosa_BD_Build.SPRITE.dirt.wall = {}
local libraryEnabled = false
getActivatedMods = function()
    return { contains = function(_, modId) return libraryEnabled and modId == "apocalipsebr_bplib" end }
end
ModData.transmit = function(name)
    assert(name == aparosa_BD_Rooms.MODDATA_KEY and #saved == 2 and saved[2] == unrelated)
    transmissions = transmissions + 1
end
load("Sync")
load("Adopt")
local command = { x = 16, y = 0, z = -1 }
fire("OnClientCommand", "aparosa_BasementDig", "adopt", player, command)
assert(#queuedCommands == 0 and notice == "IGUI_aparosa_BasementAdopt_Far", "the original path works without the library")
Events.OnClientCommand.Remove(Events.OnClientCommand.callbacks[1])
notice, libraryEnabled = nil, true
load("Adopt")
assert(#Events.OnClientCommand.callbacks == 1, "the optional library replaces the original listener")
fire("OnClientCommand", "aparosa_BasementDig", "adopt", player, command)
assert(#queuedCommands == 1 and notice == nil, "delivery only queues the handler")
table.remove(queuedCommands, 1)()
assert(not host.extra and transmissions == 0 and #copied == 0 and notice == "IGUI_aparosa_BasementAdopt_Far")
nearby = true
fire("OnClientCommand", "aparosa_BasementDig", "adopt", player, command)
table.remove(queuedCommands, 1)()
assert(not host.extra and #saved == 3 and transmissions == 0 and #copied == 0 and notice == limitNotice,
    "a floor rejected by the owner limit cannot be merged, published or mirrored")
withinLimit, overBudget = true, true
fire("OnClientCommand", "aparosa_BasementDig", "adopt", player, command)
assert(not pendingSnapshot and transmissions == 0 and not host.extra)
local resumeAdoption = table.remove(queuedCommands, 1)()
assert(checkpointChecks == 1 and type(resumeAdoption) == "function")
local adoptionRevision = host.mirrorVer
assert(host.extra[1].adopted and #saved == 2 and recalcs == 0, "the first pause follows the structural edit")
assert(not pendingSnapshot and transmissions == 0 and #copied == 0 and notice == limitNotice)
west = { RecalcAllWithNeighbours = refresh("west") }
now = now + 1000 -- Tick gaps must not be charged to any phase of adoption.
assert(resumeAdoption() == false and table.concat(recalcOrder, ",") == "west")
assert(not pendingSnapshot and #copied == 0 and notice == limitNotice)
now = now + 1000
assert(resumeAdoption() == false and table.concat(recalcOrder, ",") == "west,center")
assert(not pendingSnapshot and #copied == 0 and notice == limitNotice)
now, overBudget = now + 1000, false
assert(resumeAdoption() == true, "the continuation completes the original command job")
assert(table.concat(recalcOrder, ",") == "west,center,east")
assert(pendingSnapshot and transmissions == 0 and #copied == 0 and frozen == 2 and recalcs == 3)
assert(host.extra[1].adopted and host.mirrorVer == adoptionRevision and not anchor:getModData()[key])
assert(slowAdoptLog and slowAdoptLog:find(
    "applyMs=141 roomRegistrationMs=101 dirtEdgesMs=7 neighborhoodRecalcMs=33 publicationWorkMs=0", 1, true))
assert(not expansion:getModData()[key] and unrelated.mirrorVer == nil)
assert(notice == "IGUI_aparosa_BasementAdopt_Done")
aparosa_BD_Sync.publishAdoption(merged, true)
assert(#copied == 0, "a removed record cannot gain a new recovery copy after yielding")
aparosa_BD_Sync.publishAdoption(host)
assert(pendingSnapshot and transmissions == 0 and #copied == 0)
local send = pendingSnapshot
pendingSnapshot = nil
send()
assert(transmissions == 1, "completed adoptions share one full broadcast")
aparosa_BD_Sync.publishAdoption(host)
assert(pendingSnapshot)
aparosa_BD_Sync.publish()
assert(not pendingSnapshot and transmissions == 2 and #copied == 0,
    "immediate publishers still scan all records and supersede the pending snapshot")
local previouslyWritten = writes
aparosa_BD_Mirror.sync()
assert(writes == previouslyWritten, "publishing an unchanged registry does not rewrite a checkpoint")

-- One chunk cleanup job uses the shared lane and honors its budget.
local cleanupLogs = {}
local printBeforeCleanup = print
print = function(message)
    if message:find("Cleared legacy", 1, true) then
        cleanupLogs[#cleanupLogs + 1] = message
    else
        printBeforeCleanup(message)
    end
end
local legacy = makeSquare(16, copyAt(2, "expanded"))
legacy:getModData().anotherMod = "keep"
legacy:getModData().rampMarker = true
local rampRechecks = 0
aparosa_BD_Ramp = { MARK = "rampMarker", onLoadSquare = function(square)
    assert(square == legacy)
    rampRechecks = rampRechecks + 1
end }
fire("LoadChunk", chunkFor(legacy))
assert(cleanupStep and #Events.OnTick.callbacks == existingWorkers)
local steps = 0
while not cleanupStep(nil, function() return true end) do
    steps = steps + 1
    assert(steps < 40)
end
assert(steps > 1 and not legacy:getModData()[key] and legacy:getModData().anotherMod == "keep")
assert(rampRechecks == 1, "a saved ramp marker is rechecked once during discovery")
legacy:getModData().rampMarker = nil
legacy:getModData().sloped = true
assert(#cleanupLogs == 1 and cleanupLogs[1]:find(
    "Cleared legacy aparosa_BD_record square modData mirror at x=16 y=0 z=-1", 1, true))
fire("LoadChunk", chunkFor(legacy))
while not cleanupStep() do end
assert(#cleanupLogs == 1, "a square without a legacy mirror must not log another removal")
assert(rampRechecks == 2, "a sloped square is rechecked even without a ramp marker")
aparosa_BD_Ramp = nil

-- An old GlobalModData checkpoint must recover the current record from the sidecar.
aparosa_BD_Rooms.reapplyAll = function() end
local durableVersion = host.mirrorVer
local durableId = host.apocbrBasementId
worldData.digs = { copyAt(1, "old-global") }
worldData.apocbrCheckpoint = 1
fire("OnInitGlobalModData")
fire("OnServerStarted")
assert(worldData.digs[1].apocbrBasementId == durableId)
assert(worldData.digs[1].mirrorVer == durableVersion and worldData.digs[1].extra[1].adopted)

-- A torn newer slot falls back to the preceding complete slot.
for _, values in pairs(storage) do
    if values[2] == worldData.apocbrCheckpoint then values[#values] = nil end
end
worldData.digs = {}
worldData.apocbrCheckpoint = 0
fire("OnInitGlobalModData")
assert(worldData.digs[1].apocbrBasementId == durableId)

-- A backfilled record can survive in the registry after its floor chunks were saved.
local backfilled = copyAt(3, "backfilled")
worldData = { digs = { backfilled } }
aparosa_BD_Rooms.rectsOf = function() return { { x = 8, y = 0, w = 9, h = 1 } } end
aparosa_BD_Expand.tilesOf = function() return { { x = 8, y = 0 }, { x = 16, y = 0 } } end
local staleRoom, roomRemovals = {}, 0
aparosa_BD_Rooms.live[backfilled] = staleRoom
aparosa_BD_Rooms.removeRooms = function(tiles, z, room)
    assert(#tiles == 2 and z == -1 and room == staleRoom)
    roomRemovals = roomRemovals + 1
    return true
end
local surfaceChunks, floor = {}, true
local function surfaceChunk(x)
    local square = makeSquare(x)
    local chunk = {
        getMinLevel = function() return 0 end,
        getMaxLevel = function() return 0 end,
        getLoadID = function() return x end,
        getGridSquare = function(_, lx, ly, z)
            if lx == 0 and ly == 0 and z == 0 then return square end
        end,
    }
    surfaceChunks[x] = chunk
    fire("LoadChunk", chunk)
end
getCell = function()
    return {
        getGridSquare = function(_, x, _, z)
            if x == 16 and z == -1 and floor then return makeSquare(x, nil, true) end
        end,
        getChunkForGridSquare = function(_, x) return surfaceChunks[math.floor(x / 8) * 8] end,
    }
end
local backfillPublishes = 0
aparosa_BD_Sync.publishRecovered = function() backfillPublishes = backfillPublishes + 1 end
fire("OnInitGlobalModData", true)
fire("OnServerStarted")
local function drainRecovery()
    for _ = 1, 160 do
        if cleanupStep() then return end
    end
    error("recovery worker did not finish")
end
surfaceChunk(8)
drainRecovery()
assert(#worldData.digs == 1 and roomRemovals == 0, "an unloaded floor is not evidence of backfill")
surfaceChunk(16)
drainRecovery()
assert(#worldData.digs == 1 and roomRemovals == 0, "a surviving floor preserves the record")
floor = false
surfaceChunk(16)
drainRecovery()
assert(#worldData.digs == 0 and roomRemovals == 1 and backfillPublishes == 1)
assert(aparosa_BD_Rooms.live[backfilled] == nil and worldData.apocbrRetiredBasements["dug:8,0,-1:N"])
