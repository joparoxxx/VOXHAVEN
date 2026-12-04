---
name: terrain-vegetation
description: Change VOXHAVEN procedural terrain, biomes, caves, ores, trees, crops or structures.
---

# terrain-vegetation

## Save compatibility

Saves store the seed and edited blocks, not the generated terrain. Changing noise settings, thresholds, `WATER_LEVEL` or generation order **changes existing saved worlds**. The current save format has no generator version, so get owner approval and plan a migration before such a change.

## Rules

- Generation must be deterministic from the seed and global coordinates, including negative ones.
- `World.generate_chunk` must return the same blocks as `World.block_at`; change both together (`tests/voxel_world_test.gd`).
- Keep 16×16 chunks and do not change chunk loading.
- Match the terrain palette and grid. Keep trunks and foliage separate if a new gameplay rule needs separate harvesting.

## Trees

`world/terrain_decor.gd` selects six forest-compatible BL-R6 tree meshes from the ten-species library authored in block units on forest grass; the old Cube World trees at scale 0.56 remain fallback. BL-R8.1 uses per-chunk species MultiMesh batches only for repeated species; exact placement and harvested filtering are retained. `Decor.tree_positions` also drives woodcutting, protection of the blocks under a tree, and harvested-tree persistence, so placement changes affect gameplay and saves. `MiningJobs.is_tree_above` hardcodes the same 4-block grid (offset 2); change both together.

Living trees and living colonists protect every block below them in the same column. Preserve this. Small vegetation is visual-only: up to six plants are batched per forest/grassland chunk by world/small_vegetation.gd, with no mining protection, collision, growth or persistence.

## Status

Farming and crops belong to Phase 4.7 and construction to Phase 4.5. Check `docs/AGENT_STATE.md` and the roadmap before assuming a system exists.

## Tests

`voxel_world_test`, `terrain_decor_test`, `mining_support_camera_test`, `woodcut_stockpile_test`, `water_blocks_test`, `saved_world_cache_test`.

## Completion gate

Report changed paths, checks actually executed with PASS / FAIL / NOT RUN, failures and remaining work. Keep CI results separate from physical-device results. Do not modify `main` or unrelated gameplay systems.
