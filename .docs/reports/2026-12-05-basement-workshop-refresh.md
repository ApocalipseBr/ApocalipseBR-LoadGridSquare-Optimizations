# Workshop refresh and Basement Building 1.6.16

Steam's GetPublishedFileDetails timestamps matched the local installed Workshop manifest for all four items on December 5. The build resolved the project’s Build 42.22.2 source layers.

| Workshop item | Release | Manifest | Review |
| --- | --- | --- | --- |
| LiuDing Tiles 3736154771 | Unversioned | `2989609014355045012` | The checked-in converter baseline still matches. |
| True Swimming 3802372726 | 1.11 | `2677323567578311032` | The source hash matches and both fixtures pass. |
| Build Anything 3830045886 | 42.22.2-1.11.0 | `4045615612003905968` | Both source hashes match and both fixtures pass. |
| Basement Building 3806513504 | 1.6.16 | `4694621064435998706` | Rebased room registration and reviewed client sync. Eight overrides generate. |

The Rooms override keeps 1.6.16's fast one-tile building registration and delayed merge. The server can use the scoped Java agent for the delayed merge and legacy main-room growth. The decompiled `BREBuilding.applyChanges` adds the building and its rooms to the owner cell. `BuildingRoomsEditor.applyChanges` handles replacements, ID checks, reindexing and loaded-square updates for the merge. The agent's scoped commit calls that editor and tracks affected ID-owner cells.

The existing Sync patch applies cleanly and preserves the upstream client backfill change, which includes fast-registered tiles when identifying removed floor. The upstream placement guard now supports both event name sets. It loads from the original mod at `media/lua/shared/aparosa_BasementDig/aparosa_BD_PlaceGuard.lua`, with reviewed SHA-256 `f6ccbbf5aa825ad715d1759ffd9d7faefcdff15cc052c68c383ee145432e7ae2`. [Override hashes](../../tests/workshop-baselines.json) · [Room and sync behavior](../features/map-load-compatibility-patches.md#basementdig)

## Validation

- `py -B -m unittest discover -s tests -v` passed all eight tests.
- `npm run build -- --workshop-root <installed-cache> --output <staging> --benchmark-output <results.json>` passed the four-item compatibility checks, generated override fixtures, mock benchmark and package verification. For each warmed empty chunk, Basement Building went from two tracked chunk callbacks to one. Both versions had zero tracked square callbacks and two tracked tick callbacks.
- Build 42.23.0-RC2 Kahlua compiled all 21 staged Lua files. The room registration fixture and upstream placement guard fixture passed in both debug modes. Live multiplayer, room lighting through the merge and production merge timing remain unverified.
