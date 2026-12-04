---
name: voxel-characters
description: Integrate, animate or change VOXHAVEN colonists and creatures.
---

# voxel-characters

## Current runtime

- Colonists are humanoids, with no robot mechanics. `colony/colonist_view.gd` loads four Quaternius Cube World variants (`Character_Male_1/2`, `Character_Female_1/2`) at scale 0.65.
- `docs/GAME_MASTER_PLAN.md` still names KayKit humanoids. Keep the runtime models unless the owner asks for a change, and report the mismatch.
- Clips used at runtime: `Idle`, `Walk`, `Punch` (mining and chopping), `Walk_Hold` and `Idle_Hold` (carrying). Falling currently uses `Idle`.
- `_play_motion` matches the final path segment of a clip name, ignoring case, forces it to loop, and silently does nothing if the clip is missing.
- Visual movement (`WALK_SPEED = 4.0` cells/s) matches the 0.25 s simulation step. Change them together. Rendering must not drive simulation state.
- Creature models under `Animals/` and `Enemies/` exist but wildlife is Phase 4.9; check the roadmap.

## Rules

- Reuse existing rigs and clips before authoring new ones. New GLBs need owner approval.
- Match existing proportions and voxel style, with a stable root pivot and reusable materials.
- Verify foot contact, seamless looping, facing direction and every clip name used at runtime.

## Tests

`tests/colonist_models_test.gd` checks only that `Idle` and `Walk` exist, so verify `Punch`, `Walk_Hold` and `Idle_Hold` separately. Also run `tests/colonist_movement_test.gd`.

## Completion gate

Report changed paths, checks actually executed with PASS / FAIL / NOT RUN, failures and remaining work. Keep CI results separate from physical-device results. Do not modify `main` or unrelated gameplay systems.
