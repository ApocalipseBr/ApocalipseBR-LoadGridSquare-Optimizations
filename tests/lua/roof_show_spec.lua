local function event()
    local callbacks = {}
    return { callbacks = callbacks, Add = function(fn) table.insert(callbacks, fn) end }
end

IsoObjectType = { WestRoofB = "b", WestRoofM = "m", WestRoofT = "t", UNUSED9 = 9, UNUSED10 = 10, UNUSED24 = 24 }
for _, names in ipairs({
    { "OnDoTileBuilding_Keyboard", "OnDoTileBuilding_Joypad" },
    { "OnDoTileBuilding2", "OnDoTileBuilding3" },
}) do
    local keyboard, joypad = event(), event()
    Events = {
        [names[1]] = keyboard,
        [names[2]] = joypad,
        OnPostRender = event(),
        OnTickEvenPaused = event(),
        OnSave = event(),
    }
    local roof = load_patch("minidoracatbuilderfix", "media/lua/client/MinidoracatBuilder/RoofShow.lua")
    assert(#keyboard.callbacks == 1 and keyboard.callbacks[1] == roof.restore)
    assert(#joypad.callbacks == 1 and joypad.callbacks[1] == roof.restore)
    assert(#Events.OnPostRender.callbacks == 1)
end
