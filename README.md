# ECHO HUNT

Mobile co-op paranormal investigation game built with Godot 4.7.2.

## Current project constraints
- Android landscape orientation.
- Cooperative multiplayer: up to 5 players.
- Inventory capacity: 3 slots.
- Android uses the Mobile renderer; performance and memory budgets take priority over desktop-only effects.

## Development workflow
- Stable project baseline and legacy overlays are assembled by `.github/workflows/build.yml`.
- New Claude/Godot update archives go into [updates/](updates/README.md), not the repository root. Historical source archives are stored under `archive/legacy-overlays/` and are kept only because the baseline build still depends on them.
- Uploading a ZIP to `updates/` triggers GitHub Actions automatically.
- The workflow applies update ZIPs to both the test job and Android APK export, runs every `tests/*_test.gd` script, then publishes build artifacts.
- Keep only update archives that are still required. See [updates/README.md](updates/README.md) for archive structure and ordering.

## Repository layout
- `archive/legacy-overlays/`: historical ZIPs used to reconstruct the pinned baseline; do not upload new work here.
- `updates/`: incoming update ZIPs, automatically applied to both CI jobs.

## CI
Open the [Actions page](../../actions) to inspect test results and download the Android APK artifact.

<!-- build-inputs-restored-from-archive-and-updates -->

<!-- trigger-build-zip-copy-fix-2 -->

<!-- trigger-build-direct-update-paths -->

<!-- trigger-build-updates-paths-both-jobs -->

<!-- trigger-build-optional-legacy-overlays -->

<!-- trigger-build-graphics-settings-debug -->

<!-- trigger-build-graphics-settings-fix -->

<!-- trigger-build-graphics-tier-fix -->


<!-- ci: validate current DOTS projector test -->

<!-- ci: inspect DOTS projector source -->

<!-- ci: run diagnostics against latest workflow -->

<!-- ci: retry DOTS source inspection -->

<!-- ci: validate DOTS self-collision fix -->

<!-- ci: validate corrected DOTS raycast patch -->

<!-- ci: run detailed DOTS raycast diagnostics -->

<!-- ci: execute typed DOTS diagnostics -->

<!-- ci: verify DOTS test synchronization fix -->

<!-- ci: inspect crucifix test expectation -->

<!-- ci: execute crucifix diagnostics -->

<!-- ci: validate crucifix model fix -->
