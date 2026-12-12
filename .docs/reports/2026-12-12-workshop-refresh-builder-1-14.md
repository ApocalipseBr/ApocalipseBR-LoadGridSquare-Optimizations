# Workshop refresh and Builder 1.14.0

Steam's published-file API matched the installed Workshop manifest for each dependency. The package uses their Build 42.23.0 source layers. [Reviewed source hashes](../../tests/workshop-baselines.json)

| Dependency | Release | Manifest |
| --- | --- | --- |
| LiuDing Tiles `3736154771` | Unversioned | `2989609014355045012` |
| True Swimming `3802372726` | `1.11` | `2677323567578311032` |
| Build Anything `3830045886` | `42.22.2-1.14.0` | `8915286085909762744` |
| Basement Building `3806513504` | `1.6.17` | `5697646926845740232` |

Builder's `Place.lua` was the only tracked upstream file with a new hash. The rebase preserves 1.14.0's saved switch state for player-built rooms and retains unmarked single-player light-switch squares in the migration index. A switch that acquires `builderOn` after its chunk was first scanned can therefore restore its state on a later cache hit. The changed upstream placement code and the companion's deferred scanner are both covered by the generated override. [Placement patch](../../patches/minidoracat-builder/Place.patch) · [Regression fixture](../../tests/lua/builder_spec.lua)

## Validation

- The reviewed four-dependency build passed the source checks, all 11 generated Lua fixtures and PZ Studio package verification. It used the current installed Workshop sources for every dependency.
- Eight offline tests passed. The installed 42.23.0-RC4 Kahlua runtime compiled 24 packaged Lua files with debug mode on and off, and passed 13 mocked behavior and startup fixtures.
- Live save reloads and multiplayer gameplay remain unverified.
