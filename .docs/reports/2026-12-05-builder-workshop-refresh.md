# Build Anything 1.11.0 Workshop refresh

Steam's published-file API and the installed Workshop manifest agreed on revision `4045615612003905968`, published December 5 at 12:47 Fortaleza time. The mod metadata reports `42.22.2-1.11.0` for `MinidoracatBuilderFor42`, item `3830045886`. [Workshop item](https://steamcommunity.com/sharedfiles/filedetails/?id=3830045886)

The `media/lua/shared/MinidoracatBuilder/Place.lua` rebase carries forward upstream tree placement, floor-tile refund bookkeeping and the container preview API. The migration worker supplies its settings snapshot to the upstream capacity helper. Placement and previews read the live settings and use the same rounding as migration. The source hash for `media/lua/client/MinidoracatBuilder/RoofShow.lua` still matches, and its diff applies. [Source baselines](../../tests/workshop-baselines.json) · [Migration behavior](../features/minidoracatbuilder-migration-cache.md)

## Validation

- `py -B -m unittest discover -s tests -v` passed all eight offline tests.
- The build against the installed Steam cache passed both Builder fixtures and stopped at an unmatched hunk in the separate Basement Building `1.6.16` Rooms override.
- `npm run build -- --workshop-root <reviewed-cache> --reviewed --output <staging> --benchmark-output <results.json>` passed package, fixture and benchmark checks with Builder `1.11.0` and hash-verified Basement Building `1.6.15` Lua inputs. The warmed Builder sample used 64 square callbacks per chunk upstream and one chunk callback with the patch.
- The installed game's Kahlua compiler compiled all 22 staged Lua files. Both Builder fixtures also ran against the staged files in Kahlua. These checks passed with debug mode on and off. Live multiplayer validation is pending.
