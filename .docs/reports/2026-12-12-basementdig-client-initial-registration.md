# BasementDig client initial registration

The December 12 client log on Build 42.23.0-RC4 recorded 363 ms on frame 61 for one initial basement room. Three groups of 95 building-ID diagnostics preceded the completion line. The same mismatches were already present during native map loading on frame 0. The batch timer covered registration and its follow-up work.

The implementation targets Workshop item `3806513504`, mod ID `aparosa_BasementDig`, release `1.6.17`. It changes the generated `42/media/lua/shared/aparosa_BasementDig/aparosa_BD_Rooms.lua` and `aparosa_BD_Sync.lua`. BPLib checks the 2 ms client job target after committing each record. Loaded switches and records that need a full editor commit retain the native fallback. [Behavior and fallbacks](../features/map-load-compatibility-patches.md#basementdig)

## Validation

- `py -3 -B -m unittest discover -s tests -v` passed eight tests.
- Generation from the installed BasementDig 1.6.17 files passed all five BasementDig fixtures. The installed game's Kahlua runtime also passed 13 mocked behavior and startup fixtures and compiled 24 staged Lua files with debug on and off.
- The normal package build stopped because the installed Builder source advanced to 1.14.0 and the existing 1.13.0 Place patch no longer matched. The staged validation package reused the three previously validated Builder overrides from December 10 and generated the BasementDig and True Swimming overrides from their reviewed inputs. PZ Studio package verification passed.
- A live multiplayer join still needs to verify frame time and room behavior for both the append and fallback paths. The 2 ms target is a scheduling limit between records. Native work inside a record can run longer.
