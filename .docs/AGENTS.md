# Documentation index and maintenance

Use lowercase kebab-case filenames and relative Markdown links. Keep this index current when files are added, moved or superseded. Cross-link an issue, report and feature when they describe the same work.

| Directory | What to document |
| --- | --- |
| `issues/` | A reproducible symptom, affected mod and version, evidence, status, and a link to the fix or investigation. Update the issue when it is resolved. |
| `reports/` | Dated investigation or validation evidence. Prefix the filename with `YYYY-MM-DD-` and record the server/game build, inputs, commands, results and limits where known. Distinguish measured timings from code-based expectations. |
| `features/` | Current behavior, original mod and overridden files, event lifecycle, configuration, compatibility, and verification. Update the existing document when behavior changes. |

## Issues

- [Upstream override compatibility](issues/upstream-override-compatibility.md) documents how to check upstream updates and the True Swimming Workshop reference discrepancy.

- [BasementDig room registration stalls the dedicated server tick](issues/basementdig-room-registration-stutter.md) tracks the synchronous registration bottleneck.

- [BasementDig recovery records amplify chunk saves](issues/basementdig-recovery-mirror-size.md) records the measured duplication and migration status.

## Reports

- [2026-12-14 Workshop refresh and Builder 1.14.1](reports/2026-12-14-workshop-refresh-builder-1-14-1.md) records the published manifests and the switch to Builder's upstream roof preview.

- [2026-12-12 Workshop refresh and Builder 1.14.0](reports/2026-12-12-workshop-refresh-builder-1-14.md) records the published dependency manifests and the light-switch migration regression check.

- [2026-12-12 BasementDig client initial registration](reports/2026-12-12-basementdig-client-initial-registration.md) documents the frame-61 stall, the staged package, and the remaining multiplayer timing check.

- [2026-12-10 Workshop refresh and Builder storage compatibility](reports/2026-12-10-workshop-refresh-and-builder-storage.md) records the four Workshop revisions and Build 42.23 shard recovery checks.

- [2026-12-05 Basement Building Workshop refresh](reports/2026-12-05-basement-workshop-refresh.md) records the four current Workshop revisions, the 1.6.16 room registration rebase and package validation.

- [2026-12-05 Builder Workshop refresh](reports/2026-12-05-builder-workshop-refresh.md) records the Builder 1.11.0 rebase, staged validation and separate Basement Building compatibility failure.

- [2026-12-04 Workshop refresh and placement events](reports/2026-12-04-workshop-refresh-and-placement-events.md) records the four current Workshop inputs, the Build 42.23 crash, and staged validation.

- [2026-11-22 dedicated-server square-load snapshot](reports/2026-11-22-dedicated-server-square-load.md) records the baseline and measurement limits.

- [2026-11-22 MinidoracatBuilder migration cache validation](reports/2026-11-22-minidoracatbuilder-migration-cache.md) records the Kahlua checks and staged package build.

- [2026-11-22 Basement Building load callback validation](reports/2026-11-22-basementdig-load-callbacks.md) records the Kahlua checks and staged package build.

- [2026-11-22 dedicated server startup checks](reports/2026-11-22-server-startup-checks.md) records the seven successful startup checks and their coverage.

- [2026-11-27 Workshop refresh and basement adoption](reports/2026-11-27-workshop-refresh-and-basement-adoption.md) records the installed revisions, the floor-adoption spike and the validation of the refreshed package.
- [2026-11-27 Basement Building performance report for the maintainer](reports/2026-11-27-basementdig-telemetry-for-author.md) explains the 30.027-second window, the worst tick, JVM counters and the adoption refactor.

- [2026-11-27 BasementDig room registration stutter](reports/2026-11-27-basementdig-room-registration-stutter.md) ties the 228 ms adoption sample to the world-wide editor passes and records the profiling plan.

## Features

- [Map-load compatibility patches](features/map-load-compatibility-patches.md) documents LiuDing Tiles, True Swimming, MinidoracatBuilder and BasementDig.
- [MinidoracatBuilder migration cache](features/minidoracatbuilder-migration-cache.md) documents the coordinate index, reset action, and deferred refund safeguards.
- [Patch tests and Workshop compatibility](features/patch-tests.md) documents the Lua fixtures, upstream baselines and GitHub Actions workflows.
