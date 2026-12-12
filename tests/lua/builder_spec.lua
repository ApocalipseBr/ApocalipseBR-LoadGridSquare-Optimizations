local mod = "minidoracatbuilderfix"
MinidoracatBuilder = { Entry = {}, Rules = {}, Cost = {} }
IsoFlagType, IsoObjectType, GridSquareEdgeFacingDirection = {}, {}, {}
local client = true
isClient = function() return client end
local cache = load_patch(mod, "media/lua/shared/MinidoracatBuilderFix/MigrationCache.lua")
local squareMethodCalls, listMethodCalls = 0, 0
IsoGridSquare, ArrayList = { class = {} }, { class = {} }
__classmetatables = {
    [IsoGridSquare.class] = { __index = { getSpecialObjects = function(square)
        squareMethodCalls = squareMethodCalls + 1
        return square:getSpecialObjects()
    end } },
    [ArrayList.class] = { __index = { size = function(list)
        listMethodCalls = listMethodCalls + 1
        return list:size()
    end } },
}
require = function(name)
    if name == "MinidoracatBuilderFix/MigrationCache" then return cache end
    assert(name == "MinidoracatBuilder/Entry" or name == "MinidoracatBuilder/Cost", name)
end
load_patch(mod, "media/lua/shared/MinidoracatBuilder/Place.lua")
assert(#Events.LoadGridsquare.callbacks == 0)
assert(#Events.LoadChunk.callbacks == 1 and ApocalipseBR_BuilderChunkHookReady)
assert(#Events.OnObjectAdded.callbacks == 1 and #Events.OnObjectAboutToBeRemoved.callbacks == 1)
assert(#Events.OnTick.callbacks == 0)

local chunk = {
    getMinLevel = function() return 0 end,
    getMaxLevel = function() return 0 end,
}
fire("LoadChunk", chunk)
fire("LoadChunk", chunk)
assert(#Events.OnTick.callbacks == 1, "repeated chunk loads share the deferred worker")

assert(not ApocalipseBR_BuilderMigrationCacheReady)
client = false
ModData = { getOrCreate = function() return {} end }
getModInfoByID = function() return nil end
fire("OnInitGlobalModData")
assert(ApocalipseBR_BuilderMigrationCacheReady and type(cache.index()) == "table")

local Place = MinidoracatBuilder.Place
local Entry, Rules, Cost = MinidoracatBuilder.Entry, MinidoracatBuilder.Rules, MinidoracatBuilder.Cost
Entry.settings = function() return {} end
Entry.sprite = function(name) return name end
Entry.real = function(sprite) return sprite ~= nil end
getTimestampMs = function() return 10 end
ZombRand = function() return 17 end
isServer = function() return true end
instanceof = function(object, kind) return object.kind == kind end
chunk.getGridSquare = function() return nil end
getCell = function() return {} end
fire("OnTick")
assert(#Events.OnTick.callbacks == 0, "empty scan detaches the worker")

local data, materials = {}, { ["Base.Plank"] = 2 }
local square = {}
local floor = {
    kind = "IsoThumpable",
    getSquare = function() return square end,
    hasModData = function() return true end,
    getModData = function() return { builderEntry = "floor" } end,
    getName = function() return "floor" end,
    getTextureName = function() return "floor" end,
    getSprite = function()
        return {
            getName = function() return "floor" end,
            getProperties = function() return { has = function() return false end } end,
        }
    end,
    isFloor = function() return true end,
    isBlockAllTheSquare = function() return false end,
    getThumpDmg = function() return 8 end,
    getContainerCount = function() return 0 end,
    isDismantable = function() return true end,
    setIsDismantable = function() end,
    hasBuildMaterials = function() return materials["Base.Plank"] ~= nil end,
    getBuildMaterials = function() return materials end,
}
local objects = javaList({ floor })
objects.contains = function(_, object) return object == floor end
square.getX = function() return 8 end
square.getY = function() return 8 end
square.getZ = function() return 0 end
square.has = function() return false end
square.getChunk = function() return chunk end
square.getModData = function() return data end
square.hasModData = function() return data.ApocalipseBR_MinidoracatBuilderMigrationStamp ~= nil end
square.getObjects = function() return objects end
square.getSpecialObjects = square.getObjects
local visits = 0
chunk.getGridSquare = function(_, x, y, z)
    visits = visits + 1
    if x == 0 and y == 0 and z == 0 then return square end
end
getCell = function()
    return { getGridSquare = function(_, x, y, z)
        if x == 8 and y == 8 and z == 0 then return square end
    end }
end
local rechecks = 0
Place.recheck = function(x, y, z)
    assert(x == 8 and y == 8 and z == 0)
    rechecks = rechecks + 1
end
Cost.refund = function() return "builder" end

fire("LoadChunk", chunk)
assert(visits == 65 and rechecks == 0, "LoadChunk discovers missing tiles and defers ordinary migration")
squareMethodCalls, listMethodCalls = 0, 0
fire("OnTick")
assert(rechecks == 1 and materials["Base.Plank"] == 2, "keep the refund before the ledger loads")
assert(squareMethodCalls == 1 and listMethodCalls == 1, "reuse the upstream Java method lookups in the deferred scan")
assert(not cache.lookup(cache.index(), square, 0, 0), "unfinished migrations cannot become cache hits")

local ledger, writes = nil, 0
MinidoracatBuilder.Floors = {
    instance = true,
    get = function() return ledger end,
    put = function(_, refund)
        writes = writes + 1
        ledger = { s = "floor", i = { ["Base.Plank"] = refund["Base.Plank"] } }
    end,
}
fire("OnTick")
assert(ledger.i["Base.Plank"] == 2 and not materials["Base.Plank"], "transfer the deferred refund exactly once")
assert(#Events.OnTick.callbacks == 0)
fire("LoadChunk", chunk)
fire("OnTick")
assert(#cache.lookup(cache.index(), square, 0, 0) == 1 and rechecks == 2, "index the migrated square")
visits = 0
fire("LoadChunk", chunk)
fire("OnTick")
assert(visits == 66 and rechecks == 3, "after orphan discovery, cache hits revisit only the anchor and candidate")

ledger, writes, materials["Base.Plank"] = nil, 0, 3
fire("LoadChunk", chunk)
assert(#Events.OnTick.callbacks == 1, "the legacy floor still has a pending chunk scan")
assert(Place.refundOf(floor)["Base.Plank"] == 3, "a dismantle can read the refund before the migration worker runs")
fire("OnTick")
assert(Place.refundOf(floor) == ledger.i and writes == 1 and not materials["Base.Plank"],
    "the migration worker and repeated refund lookups must not transfer materials twice")
ledger.s = "different_floor"
assert(Place.refundOf(floor) == nil, "a stale ledger entry must not pay out for a replacement floor")

local vanillaFloor = {
    getSquare = function() return square end,
    getSprite = function() return nil end,
    hasModData = function() return false end,
    isFloor = function() return true end,
}
local getLedgerEntry = MinidoracatBuilder.Floors.get
MinidoracatBuilder.Floors.get = function() return nil end
isServer = function() return false end
assert(Place.refundOf(vanillaFloor) == nil, "ordinary floors have no buildMaterials methods")
isServer = function() return true end
MinidoracatBuilder.Floors.get = getLedgerEntry

-- Builder treats the wall overlay as the sliding door's only frame.
IsoFlagType.cutN, IsoFlagType.WallSE = "cutN", "WallSE"
Rules.SLIDING_FRAME = "sliding"
local prop = {
    has = function(_, flag) return flag == "cutN" end,
    get = function(_, key) return key == "WindowShape" and "sliding" end,
}
local frame = { getProperties = function() return prop end }
local frameSquare = {
    has = function() return false end,
    getDoor = function() return true end,
    getObjects = function() return javaList({ frame }) end,
}
assert(Place.framesDoor(frame, frameSquare), "the only sliding frame must stay attached")
frameSquare.getObjects = function() return javaList({ frame, { getProperties = frame.getProperties } }) end
assert(not Place.framesDoor(frame, frameSquare), "a second matching frame allows teardown")

-- A tile pack can disappear without changing the Builder version or the cached chunk.
local curtain = { kind = "IsoCurtain", getSquare = function() return square end,
    getTextureName = function() return nil end, hasModData = function() return false end }
local contents = { curtain }
objects = javaList(contents)
objects.contains = function(_, object) return contents[1] == object end
local sheets = 0
square.transmitRemoveItemFromSquare = function(_, object)
    assert(object == curtain)
    contents[1] = nil
end
square.AddWorldInventoryItem = function(_, item)
    assert(item == "Base.Sheet")
    sheets = sheets + 1
end
MinidoracatBuilder.Ledger = { instance = true }
getOnlinePlayers = function() return javaList({}) end
cache.complete(cache.index(), square, 0, 0, {})
fire("LoadChunk", chunk)
assert(#Events.OnTick.callbacks == 0, "an empty cache hit skips ordinary migration")
assert(#Events.OnTickEvenPaused.callbacks == 1 and sheets == 0, "orphan discovery queues serialization repair")
fire("OnTickEvenPaused")
assert(sheets == 1 and #contents == 0 and #Events.OnTickEvenPaused.callbacks == 0,
    "missing-tile curtain is repaired even when the normal tick does not run")

-- The upstream 1.7.1 collision fix also applies on a candidate-cache hit.
local block, stairs, name = true, false, "floor"
floor.getName = function() return name end
floor.setName = function(_, value) name = value end
floor.isBlockAllTheSquare = function() return block end
floor.setBlockAllTheSquare = function(_, value) block = value end
floor.isStairs = function() return stairs end
contents[1] = floor
local recalcs, physics, pathing = 0, 0, 0
square.RecalcAllWithNeighbours = function(_, reverse)
    assert(reverse)
    recalcs = recalcs + 1
end
square.RecalcProperties = function() physics = physics + 1 end
square.setSquareChanged = function() pathing = pathing + 1 end
local restored = false
MinidoracatBuilder.RoofShow = { restore = function() restored = true end }
cache.complete(cache.index(), square, 0, 0, { 0 })
fire("LoadChunk", chunk)
assert(block and not restored, "ordinary collision repair remains deferred")
fire("OnTick")
assert(restored and not block and recalcs == 1 and physics == 1 and pathing == 1,
    "repair clears the flag and refreshes registered collision, physics and pathfinding")
block, stairs = true, true
fire("LoadChunk", chunk)
fire("OnTick")
assert(block and physics == 1, "stairs retain full-square blocking")
block, stairs, name, client = true, false, "unverified", true
fire("LoadChunk", chunk)
fire("OnTick")
assert(block and name == "unverified" and physics == 1, "client collision repair verifies the saved object name")
block, name = true, "floor"
fire("LoadChunk", chunk)
fire("OnTick")
assert(not block and physics == 2, "the client repairs verified collision flags locally")

client = false
local capacity, containerWrites = 70, 0
local container = {
    getCapacity = function() return capacity end,
    setCapacity = function(_, value)
        capacity, containerWrites = value, containerWrites + 1
    end,
}
IsoFlagType.container = "container"
local storageProps = {
    has = function(_, flag) return flag == "container" end,
    get = function(_, key) return ({ container = "crate", ContainerCapacity = "50" })[key] end,
}
local storageData = { CCStorageTier = 1 }
local storage = {
    hasModData = function() return true end,
    getModData = function() return storageData end,
    getContainerCount = function() return 1 end,
    getContainerByIndex = function() return container end,
    getSprite = function() return { getProperties = function() return storageProps end } end,
}
Place.fitContainers(storage, { ContainerCapacityMultiplier = 2 })
assert(capacity == 70 and containerWrites == 0, "upstream capacity logic respects another mod's upgrade")
storageData.CCStorageTier = nil
Place.fitContainers(storage, { ContainerCapacityMultiplier = 2 })
assert(capacity == 100 and storageData.builderCap, "Builder records when it applies its multiplier")
Place.fitContainers(storage, { ContainerCapacityMultiplier = 1 })
assert(capacity == 50 and not storageData.builderCap, "only Builder-managed capacity is restored")

Entry.settings = function() return { ContainerCapacityMultiplier = 1.15 } end
local sprite = storage:getSprite()
local preview = Place.capacitiesOf(sprite)
Place.fitContainers(storage)
assert(preview[1][1] == "crate" and preview[1][2] == 58 and capacity == 58,
    "preview and live settings agree when capacity rounds up from a half unit")
assert(Place.capacitiesOf(sprite, true)[1][2] == 50, "recipe previews use the sprite's base capacity")

-- An untouched vanilla switch may acquire builderOn after the chunk is indexed.
local switchData, restoredSwitches = {}, 0
local switch = {
    kind = "IsoLightSwitch",
    getSquare = function() return square end,
    hasModData = function() return switchData.builderOn ~= nil end,
    getModData = function() return switchData end,
    getTextureName = function() return "vanilla_switch" end,
}
contents[1] = switch
square.isUserDefinedRoom = function() return true end
Place.onLoaded = function(object)
    assert(object == switch and switchData.builderOn == false)
    restoredSwitches = restoredSwitches + 1
end
isServer = function() return false end
cache.invalidate(square)
fire("LoadChunk", chunk)
fire("OnTick")
assert(#cache.lookup(cache.index(), square, 0, 0) == 1 and restoredSwitches == 0)
switchData.builderOn = false
fire("LoadChunk", chunk)
fire("OnTick")
assert(restoredSwitches == 1, "saved switch state is restored on a candidate cache hit")
isServer = function() return true end
fire("LoadChunk", chunk)
fire("OnTick")
client = true
fire("LoadChunk", chunk)
fire("OnTick")
assert(restoredSwitches == 1, "vanilla switch restoration is single-player only")
