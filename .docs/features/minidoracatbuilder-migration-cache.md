# MinidoracatBuilder migration cache

`minidoracatbuilderfix` requires `MinidoracatBuilderFor42` from Workshop item `3830045886`. The build applies the placement diff to upstream `Place.lua` and emits `42/media/lua/shared/MinidoracatBuilder/Place.lua`. The reviewed release is `42.22.2-1.11.0`, Workshop manifest `4045615612003905968`. The override carries forward upstream tree placement, floor-tile refund bookkeeping and container capacity previews. The migration worker passes its settings snapshot to the same capacity calculation used for placement and previews. [Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3830045886) · [Placement diff](../../patches/minidoracat-builder/Place.patch) · [Release validation](../reports/2026-12-05-builder-workshop-refresh.md)

## Chunk loading and cache validity

The original `LoadGridsquare` handler crossed from Java into Lua for each nonempty square. `LoadChunk` looks up the migration cache through the anchor square and queues unfinished work. The `OnTick` worker uses a cursor that can resume within a square's object list. The worker shares limits of 256 scan steps and eight deferred repairs per tick across chunks, with a 2 ms target checked between steps. A single operation can exceed that target. The worker detaches when its queues drain.

Missing-tile doors and curtains can fail chunk serialization before the normal worker gets a tick. On the server and in single-player, `LoadChunk` inspects the loaded special objects and immediately queues matching objects for the original `OnTickEvenPaused` repair. Any real chunk load also wakes repairs waiting for a neighboring chunk, including a chunk with no special objects. This synchronous check runs outside the migration budget and bypasses the migration index because a tile pack can be removed between sessions. The engine's sprite callback rejects the empty placeholder sprite name.

The server and single-player save index completed scans by chunk X and Y in `GlobalModData`. Each record stores the chunk's Z range and candidate square offsets. A marker in the anchor square's saved mod data has to match the index. This lets the loader reject an index entry paired with a different chunk save. Verified chunks with no candidates skip discovery. Chunks with candidates revisit those squares for load-time behavior. Multiplayer clients use the full bounded cursor because they may later receive a changed chunk from the server.

Builder placement, object changes, and the native cross-boundary double-door movement path invalidate affected records. A scan with a failed or pending repair leaves its chunk eligible for a later scan. A change in either mod's reported version or the explicit migration revision replaces the index. The revision handles installs with missing mod version metadata.

Right-click the world and choose **Reset Builder Migration Cache** to clear the coordinate index. The server validates admin access for multiplayer. Loaded chunks observed by the cache are queued for a bounded rescan, and chunks elsewhere in the save are discovered as they next load. The reset affects cache records only. Use it after changing the save while the companion was disabled.

## Deferred gameplay state and refunds

Zombie protection, container capacity, corner and floor flags, and light-switch registration apply when the cursor reaches the object. The worker preserves the author's ownership and container-upgrade checks. The 1.7.1 repair clears the full-square blocking flag on eligible non-solid objects and refreshes square properties, neighboring collision and pathfinding. Builder dismantling can resolve a legacy floor refund before the scan reaches it. Eligible floor materials stay on the original object until its ledger entry is confirmed. A legacy overlay stays in place until replacement attachment and its refund entry are confirmed. The worker restores temporary roof-visibility edits before processing migration. Unavailable ledgers, conflicts, and missing overlay hosts remain eligible for retry.

## Debug-mode loading

The orphan door and curtain worker has a separate function scope in the generated Place.lua. This keeps its locals apart from those in the top-level Lua chunk, within Kahlua's debug compiler limit. [Compatibility issue](../issues/upstream-override-compatibility.md#builder-debug-compiler-limit)

## Verification

The [2026-11-22 validation report](../reports/2026-11-22-minidoracatbuilder-migration-cache.md) records the Kahlua checks and staged package build. Live dedicated-server timing and collision behavior remain to be measured.
