# Workshop refresh and Builder 1.14.1

Steam's published-file API and the installed Workshop cache agreed on the manifest and update timestamp for all four dependencies. The build resolved source layers for Project Zomboid 42.23.0.

| Upstream dependency | Reported mod version | Current manifest | Review |
| --- | --- | --- | --- |
| [LiuDing Tiles](https://steamcommunity.com/sharedfiles/filedetails/?id=3736154771) | Unversioned | `2989609014355045012` | The marker source matches the reviewed hash. |
| [True Swimming](https://steamcommunity.com/sharedfiles/filedetails/?id=3802372726) | `1.11` | `2677323567578311032` | All three override targets match the reviewed hashes. |
| [Build Anything](https://steamcommunity.com/sharedfiles/filedetails/?id=3830045886) | `42.22.2-1.14.1` | `2356950739355780411` | The upstream roof preview now supports both versions of the placement events. The placement and storage override targets match the reviewed hashes. |
| [Basement Building](https://steamcommunity.com/sharedfiles/filedetails/?id=3806513504) | `1.6.17` | `3187695659067495309` | Steam published a new manifest with the same mod version. All eight override targets match the reviewed hashes. |

Build Anything 1.14.1 updates how selected roof tiles stay visible and registers roof restoration on the Build 42.23 keyboard and joypad events, with the older event names as fallbacks. The companion no longer packages an override for `media/lua/client/MinidoracatBuilder/RoofShow.lua`. The existing regression fixture runs against the upstream file and verifies one restoration callback per input on both event sets. The installed game's `IsoCell` bytecode uses the renamed events. [Implementation reference](../features/map-load-compatibility-patches.md#minidoracatbuilder)

## Validation

- `py -3 -B -m unittest discover -s tests -v` passed all eight offline tests.
- `npm run build -- --workshop-root <installed-cache> --reviewed --check-upstream` passed all 11 Workshop Lua fixtures and verified the generated files and dependency metadata in the local package. The package retains Workshop item ID `3844304838` and uses the dependency's roof preview.
- The installed game's Kahlua compiler accepted all 23 packaged Lua files and both upstream fixture files with debug mode on and off.
- Live multiplayer gameplay and roof rendering remain unverified.
