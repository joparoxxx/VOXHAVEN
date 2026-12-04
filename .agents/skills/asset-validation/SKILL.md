---
name: asset-validation
description: Validate VOXHAVEN assets and their integration before completion. Use as the final step after any asset, texture, terrain, character or liquid change.
---

# asset-validation

## Asset checks

GLB/glTF structure and external dependencies, finite transforms, bounds, scale, pivots, UVs, material references, texture sizes, animation clips and stable IDs. Check collision, navigation, job interactions and save compatibility. Never reuse or overwrite an existing ID without a migration.

## Repository checks (Godot 4.5.1)

1. Import: `godot --headless --editor --path . --import` (CI adds a virtual display).
2. Tests: `godot --headless --path . --script res://tests/<name>.gd` for the relevant tests. For all asset or shared-code changes, run every `tests/*.gd`; `terrain_atlas_test` and `tree_batching_test` need a display. Run tree batching under Xvfb with `--display-driver x11 --rendering-method gl_compatibility --audio-driver Dummy`; dummy headless mesh storage cannot round-trip MultiMesh transforms or AABBs.
3. Smoke runs, as defined in `.github/workflows/godot-validation.yml`: the asset lab (`--smoke`) and the world (`--world-smoke`).
4. Treat any `SCRIPT ERROR:` or `ERROR:` log line as a failure, even if the exit code is zero.

`tests/registry_test.gd` expects exactly 1183 catalog entries. Change that number only together with an intended, reviewed catalog change.

## CI and APK

- Full Godot validation is workflow_dispatch only. Owner policy: gameplay-only changes run Gameplay function tests, visual-only changes run Visual validation. Do not dispatch the full suite for gameplay-only changes even at major milestones. Use explicit full integration checks only when authorized; keep every existing test in the full suite.
- `Block Factory BL1` covers `tools/block_factory/`.
- The Android APK workflow is manual (`workflow_dispatch`); it also runs on pushes that change its own file. Prefer manual dispatch to editing the file as a trigger.
- A result counts only for the commit it ran on.

## Records

Record license, provenance, source, generator version and known limitations in the manifest or `assets/CREDITS.md`. Cube World license and provenance are still unverified according to `assets/CREDITS.md`; flag this before any release.

## Completion gate

Report changed paths, checks actually executed with PASS / FAIL / NOT RUN, failures and remaining work. Keep CI results separate from physical-device results. Do not modify `main` or unrelated gameplay systems.
