# Workshop refresh and Builder storage compatibility

Steam's published-file API matched the installed Workshop manifests for all four items on December 10. The build resolves source layers for Build 42.23.0. [Source hashes](../../tests/workshop-baselines.json)

| Workshop item | Release | Manifest | Review |
| --- | --- | --- | --- |
| LiuDing Tiles 3736154771 | Unversioned | `2989609014355045012` | The checked-in converter baseline matches. |
| True Swimming 3802372726 | 1.11 | `2677323567578311032` | The source hashes match and all three fixtures pass. |
| Build Anything 3830045886 | 42.22.2-1.13.0 | `2044023627825514669` | Rebased Place.lua, verified RoofShow.lua and added the Store.lua override. |
| Basement Building 3806513504 | 1.6.17 | `5697646926845740232` | All eight targeted source files match the previous hashes. The placement guard fixture passes against the current dependency. |

Build 42.23 rejects the direct `checkSaveFileExists()` call in `42/media/lua/server/MinidoracatBuilder/Store.lua`. The override uses `getModStorage()` to record the last discovered shard for each world and ledger. The game opens native `gos_*.bin` files in the world save. Unregistered native systems check for existing shards before the mod registers the systems it needs. This preserves discovery after a rollback, a save transfer or a gap in shard numbering. The pre-42.23 path keeps its original behavior. [Store.lua patch](../../patches/minidoracat-builder/Store.patch) · [Build 42.23.0 release notes](https://store.steampowered.com/news/app/108600/view/672886805331184389)

## Validation

- `py -B -m unittest discover -s tests -v` passed all eight offline tests.
- `npm run build -- --workshop-root <installed-cache> --reviewed --check-upstream --output <staging>` passed the four-item compatibility checks, generated fixtures and package verification.
- The storage fixture covers older builds, fresh saves, gaps, stale or malformed indexes, unavailable ModStorage and recovery of existing records.
- The installed 42.23.0-RC3 Kahlua compiler compiled all 24 packaged Lua files with debug mode on and off. An isolated engine smoke test opened a native overlay shard beyond a gap and wrote its index through the mod's real ModStorage API.
- Live dedicated-server validation is pending.
