---
name: voxel-modeling
description: Create or change grid-aligned voxel meshes and block types in VOXHAVEN. Use for chunk meshing, new block IDs or block-shaped models.
---

# voxel-modeling

## Conventions

- 1 Godot unit = 1 block, Y is up. A block at `p` spans `p` to `p + (1,1,1)`.
- Chunks are 16×16 horizontal (`World.CHUNK_SIZE`), height 64 (`World.HEIGHT`).
- Terrain cubes are exposed-face chunk meshes built in `world/chunk_mesh.gd`, never one node or GLB per block.
- Follow the existing face order (`DIRS`) and index winding in `_append_face`. Faces need outward normals and no duplicates.
- Keep pivots stable and materials shared. Keep collision separate from visual-only geometry.
- Mesh generation runs on a worker thread: no scene-tree access there. Upload meshes and create collision on the main thread.

## Adding a block type

IDs in the `World.Block` enum are persisted in saves (currently 0 `AIR` to 10 `WATER`). **Append only**; never reorder, reuse or remove. Check and update every dependent place:

- `world/voxel_world.gd`: enum, upper bound in `set_block`, and both `block_at` and `generate_chunk` if it generates naturally.
- `world/chunk_mesh.gd`: `COLORS`, `TINTS`, face culling and render pass.
- `world/terrain_atlas.gd`: `MODELS`; `tests/terrain_atlas_test.gd` expects 54 faces (9 solid blocks × 6).
- `colony/navigation.gd`, `colony/mining_jobs.gd`: walkability and mineability.
- `colony/resource_types.gd`: `is_valid` accepts block drops 1–9 plus `WOOD = 100`. A block ID must not collide with an item ID.
- Save/load tests. Version-1 saves must still load.

New GLB files need owner approval first.

## Completion gate

Report changed paths, checks actually executed with PASS / FAIL / NOT RUN, failures and remaining work. Keep CI results separate from physical-device results. Do not modify `main` or unrelated gameplay systems.
