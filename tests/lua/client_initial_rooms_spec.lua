local companion = "apocalipsebr_basementdig_fix"
local prefix = "media/lua/shared/aparosa_BasementDig/aparosa_BD_"
local now, appends, refreshes, house, removals = 0, 0, 0, 0, 0
local data, job, ticket
local budgetExpired, libraryEnabled, queueFull = false, true, false
local mods = { contains = function(_, name) return libraryEnabled and name == "apocalipsebr_bplib" end }
local function key(x, y) return x .. "," .. y end

function isClient() return true end
function isServer() return false end
function getActivatedMods() return mods end
function getTimestampMs() return now end
function getFileWriter() return nil end
function invalidateLighting() refreshes = refreshes + 1 end
function instanceof(object, name) return object == name end
function print() end
local library = { Jobs = {
    forMod = function(owner)
        assert(owner == "aparosa_BasementDig")
        return { start = function(step, state)
            if queueFull then return nil end
            assert(not job)
            job = function() return step(state, function() return budgetExpired end) end
            ticket = { status = "pending" }
            return ticket
        end }
    end,
    cancel = function(value)
        assert(value == ticket)
        value.status, job = "cancelled", nil
    end,
} }
function require(name)
    if name == "ApocalipseBR_BPLib" then return library end
end

local defs, outside, squares = {}, {}, {}
local meta = {
    getCellData = function() return true end,
    getRoomAt = function(_, x, y) return defs[key(x, y)] end,
    getEmptyOutsideAt = function(_, x, y) return outside[key(x, y)] end,
}
local cell = { getGridSquare = function(_, x, y) return squares[key(x, y)] end }
function getCell() return cell end
function getWorld() return { getMetaGrid = function() return meta end } end

local function makeSquare(x, objects)
    local square = {
        getRoom = function(self) return self.room end,
        getObjects = function() return javaList(objects or {}) end,
        setRoomID = function(self, id) self.id = id end,
        setRoom = function(self, room) self.room = room end,
        RecalcProperties = function(self) self.recalculated = true end,
        invalidateRenderChunkLevel = function(self, flags)
            assert(flags == 2112)
            self.invalidated = true
        end,
    }
    squares[key(x, 8)] = square
    return square
end
local canAdd, draft = true, nil
local editor = {
    setCurrentBuilding = function() end,
    canAddRoomRectangle = function() return canAdd end,
    isValid = function() return true end,
    createBuilding = function()
        assert(not draft, "a draft must not survive between appends")
        draft = true
        local tiles = {}
        return {
            createRoom = function()
                return { setName = function() end, addRectangle = function(_, x, y)
                    tiles[#tiles + 1] = key(x, y)
                end }
            end,
            applyChanges = function(_, loading)
                assert(loading == false)
                appends, now = appends + 1, now + 2
                local room = {
                    addSquare = function(_, square) square.added = true end,
                    getLightSwitches = function() return javaList({}) end,
                }
                for _, tile in ipairs(tiles) do
                    defs[tile] = {
                        getID = function() return 1 end,
                        getIsoRoom = function() return room end,
                    }
                end
            end,
        }
    end,
    applyChanges = function() error("append should call BREBuilding directly") end,
}
BuildingRoomsEditor = { Reset = function() draft = nil end, getInstance = function() return editor end }

load_patch(companion, prefix .. "Rooms.lua")
local rooms = aparosa_BD_Rooms
local function record(x) return { x = x, z = -1 } end
rooms.rectsOf = function(value) return { { x = value.x, y = 8, w = 1, h = 1 } } end
rooms.splitRooms = function(rects) return { rects }, "shape" end
rooms.detachFromPlayerBuildings = function(rect)
    assert(defs[key(rect.x, rect.y)])
end
rooms.markExplored = function() end
rooms.turnLightsOn = function() end
rooms.saved = function() return data.digs end
rooms.removeRooms = function() removals = removals + 1 end
local batches = {}
rooms.registerRecordsBatch = function(digs, replacing)
    batches[#batches + 1] = digs
    for _, value in ipairs(digs) do
        assert(replacing(value))
        rooms.live[value] = { tiles = {} }
    end
end
ModData = { add = function(_, value) data = value end }
aparosa_BD_House = { applyReceived = function() house = house + 1 end }
load_patch(companion, prefix .. "Sync.lua")

local function snapshot(...)
    fire("OnReceiveGlobalModData", rooms.MODDATA_KEY, { digs = { ... } })
end
local function tick()
    assert(job)
    ticket.status = "running"
    local done = job()
    ticket.status = done and "done" or "pending"
    if done then job = nil end
end
local first, second, lit, overlap = record(40), record(41), record(42), record(43)
local loaded = makeSquare(first.x)
makeSquare(lit.x, { "IsoLightSwitch" })
outside[key(overlap.x, 8)] = true
snapshot(first, second, lit, overlap)
assert(appends == 0 and #batches == 0 and house == 0)
tick()
assert(appends == 1 and rooms.live[first] and not rooms.live[second] and not draft)
assert(loaded.id == 1 and loaded.room and loaded.added and loaded.recalculated and loaded.invalidated)
assert(refreshes == 1 and house == 0)
tick()
assert(appends == 2 and rooms.live[second] and refreshes == 1 and #batches == 0)
budgetExpired = true
tick()
assert(#batches == 0, "a rejected record must still respect the scheduler checkpoint")
budgetExpired = false
tick()
assert(#batches == 0, "the full editor fallback gets its own step")
tick()
assert(#batches == 1 and #batches[1] == 2 and batches[1][1] == lit and batches[1][2] == overlap)
assert(house == 1 and not job)

-- A replacement snapshot reconciles just the committed prefix and ignores earlier queued data.
fire("OnDisconnect")
local stale, abandoned, newest = record(50), record(51), record(52)
snapshot(stale, abandoned)
tick()
assert(rooms.live[stale] and not rooms.live[abandoned])
snapshot(abandoned)
snapshot(newest)
assert(not rooms.live[newest] and removals == 0)
tick()
assert(rooms.live[newest] and not rooms.live[abandoned] and removals == 1 and not job)

-- Disconnect cancels the work. A disabled or full BPLib queue falls back to the original batch.
fire("OnDisconnect")
snapshot(record(60))
fire("OnDisconnect")
assert(not job and ticket.status == "cancelled")
queueFull = true
snapshot(record(61))
assert(not job and #batches == 3)
fire("OnDisconnect")
libraryEnabled = false
snapshot(record(62))
assert(not job and #batches == 4)
