local companion = "ApocalipseBR_TrueSwimming_fix"
local function noop() end

local client = true
local now = 1000
local roll = 0
local awards = {}
local swimmer = { x = 0, endurance = 0.8, moving = true, swimming = true }
local square = { water = true }

function isServer() return true end
function isClient() return client end
function getTimestampMs() return now end
function getOnlinePlayers() return javaList(swimmer.disconnected and {} or { swimmer }) end
function ZombRandFloat() return roll end
function addXp(player, perk, amount)
    assert(player == swimmer)
    awards[perk] = (awards[perk] or 0) + amount
end

CharacterStat = { ENDURANCE = "endurance" }
CharacterTrait = setmetatable({}, { __index = function(_, key) return key end })
MoodleType, BodyPartType = CharacterTrait, CharacterTrait
Perks = { Fitness = "Fitness", Swimming = "Swimming" }
GameTime = { getInstance = function() return { getMultiplier = function() return 1 end } end }
ISPanel = { derive = function() return {} end }
addVariableToSyncList = noop

function swimmer:getPlayerNum() return 0 end
function swimmer:getOnlineID() return 1 end
function swimmer:getSquare() return square end
function swimmer:isDead() return self.dead end
function swimmer:getVehicle() return self.vehicle end
function swimmer:isPlayerMoving() return self.moving end
function swimmer:getX() return self.x end
function swimmer:getY() return 0 end
function swimmer:getVariableBoolean(key)
    if key == "tswim" then return self.swimming end
    if key == "tswimPlanche" then return self.floating end
end
function swimmer:setIsResting() end
function swimmer:getMaxWeight() return 10 end
function swimmer:getInventory() return { getCapacityWeight = function() return 0 end } end
function swimmer:getStats()
    return { get = function() return self.endurance end, getEnduranceWarning = function() return 0.3 end }
end

load_patch(companion, "media/lua/shared/TrueSwimmingShared.lua")
local TS = TrueSwimming
TS.updateClipFor, TS.keepZombiesAshore, TS.wetAll, TS.restoreOwner, TS.drain = noop, noop, noop, noop, noop
TS.isWater = function(sq) return sq and sq.water end
TS.peuProfond = function(sq) return sq and sq.shallow end

-- Dependencies are represented by the stubs above and the loaded shared override.
require = noop
load_patch(companion, "media/lua/client/TrueSwimming.lua")
require = nil
TS.onPlayerMove(swimmer)
assert(awards.Fitness == nil and awards.Swimming == nil, "multiplayer client awarded XP")
client = false
TS.onPlayerMove(swimmer)
assert(awards.Fitness == 0.05 and awards.Swimming == 1.25, "single-player XP")

resetEvents()
load_patch(companion, "media/lua/server/TrueSwimmingServer.lua")
awards = {}

local function tick(ms, dx)
    now = now + ms
    swimmer.x = swimmer.x + dx
    fire("OnTick")
end

tick(0, 0)
tick(100, 0)
assert(awards.Fitness == nil and awards.Swimming == nil, "stationary player awarded XP")
tick(100, 1)
assert(math.abs(awards.Fitness - 0.6) < 0.0001 and awards.Swimming == 1.25, "server XP")
swimmer.endurance = 0.2
tick(200, 1)
assert(math.abs(awards.Fitness - 1.2) < 0.0001 and awards.Swimming == 1.25, "endurance threshold")
swimmer.endurance = 0.8
roll = 699
tick(200, 1)
assert(math.abs(awards.Fitness - 1.8) < 0.0001 and awards.Swimming == 1.25, "failed Swimming roll")
roll = 0
tick(10000, 0)
tick(200, 1)
assert(math.abs(awards.Fitness - 1.85) < 0.0001 and awards.Swimming == 2.5, "idle interval counted as swimming")

awards = {}
local function checkExcluded(object, field, value)
    local previous = object[field]
    object[field] = value
    tick(200, 1)
    tick(200, 1)
    object[field] = previous
    tick(200, 0)
    assert(awards.Fitness == nil and awards.Swimming == nil, field .. " awarded XP")
end
checkExcluded(swimmer, "floating", true)
checkExcluded(swimmer, "swimming", false)
checkExcluded(swimmer, "moving", false)
checkExcluded(swimmer, "dead", true)
checkExcluded(swimmer, "vehicle", {})
checkExcluded(swimmer, "disconnected", true)
checkExcluded(square, "shallow", true)
checkExcluded(square, "water", false)
SandboxVars = { TrueSwimming = { Enabled = false } }
tick(200, 1)
assert(awards.Fitness == nil and awards.Swimming == nil, "disabled mod awarded XP")
