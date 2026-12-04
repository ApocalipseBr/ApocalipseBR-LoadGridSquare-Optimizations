local function event()
    local callbacks = {}
    return { callbacks = callbacks, Add = function(fn) table.insert(callbacks, fn) end }
end

local function checkPlacement(handler)
    local baseCalls = 0
    local owner = { isValid = function()
        baseCalls = baseCalls + 1
        return true
    end }
    local item = setmetatable({ Type = "ISBuildWall" }, owner)
    handler(item)
    local wrapped = owner.isValid
    handler(item)
    assert(owner.isValid == wrapped, "a cursor class is wrapped only once")
    local square = { getZ = function() return -1 end, getRoom = function() return nil end }
    assert(not owner.isValid(item, square) and baseCalls == 1, "the void is blocked after base validation")
    square.getRoom = function() return {} end
    assert(owner.isValid(item, square) and baseCalls == 2, "placement in a room keeps the base result")
end

require = function(name)
    assert(name == "aparosa_BasementDig/aparosa_BD_Rooms")
end
aparosa_BD_Rooms = { log = function() end }
local function loadGuard(events)
    Events = events -- Missing events must resolve to nil as they do in the game.
    load_patch("apocalipsebr_basementdig_fix", "media/lua/shared/aparosa_BasementDig/aparosa_BD_PlaceGuard.lua")
end

for _, names in ipairs({
    { "OnDoTileBuilding_Keyboard", "OnDoTileBuilding_Joypad" },
    { "OnDoTileBuilding2", "OnDoTileBuilding3" },
}) do
    local keyboard, joypad = event(), event()
    loadGuard({ [names[1]] = keyboard, [names[2]] = joypad })
    assert(#keyboard.callbacks == 1 and #joypad.callbacks == 1)
    checkPlacement(keyboard.callbacks[1])
    checkPlacement(joypad.callbacks[1])
end

local keyboard, oldKeyboard = event(), event()
loadGuard({ OnDoTileBuilding_Keyboard = keyboard, OnDoTileBuilding2 = oldKeyboard })
assert(#keyboard.callbacks == 1 and #oldKeyboard.callbacks == 0)
loadGuard({})
