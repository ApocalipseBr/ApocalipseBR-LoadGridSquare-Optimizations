# Workshop refresh and Build 42.23 placement events

The multiplayer join log places the failure at aparosa_BD_PlaceGuard.lua line 145, during Core.ResetLua. Build 42.23.0-RC2 registers OnDoTileBuilding_Keyboard and OnDoTileBuilding_Joypad in LuaEventManager. IsoCell passes the dragged object as the first argument to both events, and vanilla ISBuildingObject.lua subscribes with the new names. Build 42.22.2 uses OnDoTileBuilding2 and OnDoTileBuilding3 for the corresponding calls. The override uses the available event for each input and skips a missing registration. The same fix applies to Builder's roof restoration. [Compatibility issue](../issues/upstream-override-compatibility.md#build-4223-placement-event-rename)

## Workshop inputs

Each installed timeupdated value matched Steam's GetPublishedFileDetails response on December 4. The build resolves the Build 42.22.2 Workshop layers. The same installed targets use the 42 layers on Build 42.23. The [baseline inventory](../../tests/workshop-baselines.json) records the exact Lua paths and normalized hashes.

| Workshop item | Release and manifest | Result |
| --- | --- | --- |
| LiuDing Tiles 3736154771 | Unversioned, 2989609014355045012 | The converter source hash still matches. |
| True Swimming 3802372726 | 1.11, 2677323567578311032 | The shared source hash still matches. The dock and orphan-pontoon fixtures pass. |
| Build Anything 3830045886 | 42.22.2-1.9.0, 4513882743348572262 | Regenerated the placement diff and added a client roof restoration override. |
| Basement Building 3806513504 | 1.6.15, 8321453448945117368 | Rebased the ladder and recovery overrides, refreshed the Rooms and Sync baselines, and added the shared placement guard override. |

BasementDig upstream now uses sprite-filtered ladder loading and chunk-based legacy mirror discovery. The companion retains its deferral and checkpoint migration and carries forward room recovery safeguards, ramp rechecks, and stale backfill detection. Per empty underground chunk, the current upstream fixture counts zero tracked square callbacks, two chunk callbacks and two tick callbacks. The companion counts zero, one and two, respectively. [Runtime behavior](../features/map-load-compatibility-patches.md#basementdig)

## Validation

- Eight tests passed with py -B -m unittest discover.
- The staged npm run build with --workshop-root, --output and --benchmark-output passed the four-item compatibility check, mocked streaming benchmark, package build, and generated-file and metadata verification.
- Ten mocked fixtures passed in Build 42.23.0-RC2 Kahlua, including both event name sets, BasementDig recovery and the server startup reporters. Live multiplayer join, roof rendering and recovery on a real save remain unverified.

## Builder debug-mode follow-up

The installed Place.lua reproduced the join log's LexState.new_localvar exception in Build 42.23.0-RC2 with Core.debug enabled. The same file compiled with Core.debug disabled. The companion's patched orphan worker now has a separate function scope. The portable fixtures and staged benchmark build passed. CompileWorkshopLua.java compiled all 22 Lua files in both modes from the staged package and again from the local Workshop installation. Windows blocked renaming the Workshop package directory, so the verified Place.lua was installed by replacing that one file. A live multiplayer join still needs verification.

## Builder 1.9.1 refresh

Steam installed Build Anything `42.22.2-1.9.1` from Workshop item `3830045886`, manifest `4936602329782990072`. The shared `Place.lua` adds full-wall window support to wall, floor, and roof checks and blocks stair exits across those windows. Its framed-window checks now pass the sprite to the updated upstream `Rules.framedWindow` API. The diff between the two patched releases matches the diff between the two upstream releases. The client `RoofShow.lua` source hash still matches, and its placement-event patch applies as before. [Reviewed source hashes](../../tests/workshop-baselines.json)

All eight offline tests passed. The staged `npm run build` against the installed Workshop cache passed the regression fixtures, mocked benchmark, and package verification. The game’s Build 42.23.0-RC2 Kahlua compiler compiled all 22 packaged Lua files in both debug modes. The verified `Place.lua` was copied to the local Workshop authoring folder. Publishing and live multiplayer validation remain pending.
