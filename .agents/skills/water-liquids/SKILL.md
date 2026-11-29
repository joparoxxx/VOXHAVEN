---
name: water-liquids
description: Change VOXHAVEN water, other liquids, liquid materials or liquid gameplay rules.
---

# water-liquids

## Current implementation (static water)

- `World.Block.WATER = 10`, `World.WATER_LEVEL = 22`. Natural low basins fill with still water.
- `world/chunk_mesh.gd` builds water as separate arrays in the same worker pass. Water faces are emitted only next to air, and the top is lowered by 0.12. Solid faces next to water stay visible.
- `world/world_view.gd` draws water as a child `MeshInstance3D` with a shared transparent BL-R5 `ShaderMaterial` and shadows off. World-coordinate ripples and mesh corner shoreline masks are visual-only; only exposed top cells are lowered by 0.12 on their side quads.
- Water has **no collision**, cannot be mined or hauled, and is neither walkable space nor solid footing. Tools → Place Water adds a voxel.
- Not implemented: flow, swimming, drinking, collection and propagation. Lava is not a runtime block.

## Rules

- Use shared materials, exposed-surface geometry and inexpensive animation. Avoid per-block transparency or simulation.
- Do not add fluid simulation unless the owner or roadmap calls for it.
- Keep liquid gameplay state separate from visuals. Append new liquid IDs only (see `voxel-modeling`).
- Verify depth ordering, shoreline seams and chunk boundaries. A change to `WATER_LEVEL` changes existing worlds.

## Tests

`tests/water_blocks_test.gd`, `tests/chunk_mesh_test.gd`, `tests/world_save_test.gd`. Appearance still needs a screenshot or device check.

## Completion gate

Report changed paths, checks actually executed with PASS / FAIL / NOT RUN, failures and remaining work. Keep CI results separate from physical-device results. Do not modify `main` or unrelated gameplay systems.
