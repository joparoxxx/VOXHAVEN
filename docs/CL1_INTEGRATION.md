# CL1 character integration (development candidate)

The original CL1 procedural models use 1 Godot unit/block, Y up, +Z forward, bottom-centered pivots. The presentation loader selects 11 mobile-optimized GLBs from `assets/block_library/characters/models/`. The existing catalog/third-party packs are not modified. Original procedural assets: VOXHAVEN CL1, license selection pending owner review; do not release until approved.

- Dedicated Miner, Woodcutter and Hauler appearances are selected by existing `job_role`. Generalists retain their male/female appearance by stable ID, switching equipment variants only when their activity changes. The crate is hidden outside carrying work. Role changes intentionally select different role-specific appearances; no persistent cosmetic schema is added.
- Existing five clip names and loop policy are retained; playback uses measured in-place stride speed and the horizontal displacement of the presentation node over unscaled frame time. The world caller passes the original simulation delta plus unscaled frame delta. Simulation and save format are unchanged. The 4.0 cells/s baseline is retained.
- Fallback to legacy Cube World scenes if CL1 is missing or clips are missing. This is logged; tests must verify no fallback is used. Current Master Plan mentions KayKit; actual existing runtime uses Cube World. No third-party assets removed.
- The runtime scope is 11 selected variants, not all 31 roles/25 equipment or arbitrary appearance generation. Python is authoring-only. Generalist changes instantiate a new scene at job transitions, not every frame; dedicated workers do not swap on activity changes. Profile transition costs on device.

## Validation gates
The offline authoring pass reimported all 11 models using trimesh, verified all 55 clip endpoints, embedded textures, four socket names, triangle count <=600, source hashes, six newly regenerated generalist equipment variants, and 2745 sampled equipment poses using the original unbatched source bounds/vertex-centroid screen. This is not exact mesh intersection or Godot validation. The preview is a software render, not the engine. Godot 4.5.1 import, `tests/cl1_models_test.gd`, legacy `tests/colonist_models_test.gd`, `tests/colonist_movement_test.gd`, all relevant CI tests, smoke scenes and Android build/device profiling remain NOT RUN until executed on the integrated commit. Actual target-facing/contact, visual gait at 4 cells/s and transition costs need runtime verification. Do not claim FPS, frame time or memory savings from asset sizes alone.

## Primary tool presentation — 2026-12-01

Equipment follows stable primary-tool state. Existing CL1 pickaxe/axe variants are reused, baked tools hide for empty hands, and cargo takes priority for Haulers. When an explicit axe/pickaxe differs from a dedicated role, the existing male/female variant is selected by worker ID; appearance may change for that mismatch. Builder automatic/explicit mallet uses the existing KayKit RPG Tools Bits mallet (catalog path `assets/library/KayKit_RPGToolsBits_1.0_FREE/Assets/gltf/mallet.gltf`, pack credited CC0 in assets/CREDITS.md and original licenses retained). The mallet is attached to socket_hand_r at provisional scale 0.45, instantiated at most once per active model and hidden when unequipped. No new GLB, texture or catalog entry. Imported dimensions from source POSITION bounds are approximately 0.64 × 0.98 × 0.43 units before scale. Exact grip orientation, visual preview and device QA NOT RUN; Godot integration and full CI PASS on 038bb31 (run 46584845765). CL1 license selection remains pending owner review. Existing legacy fallback does not attach tools.

## Colonist workwear and faces

![Miner, Woodcutter, Hauler and two general colonist body styles rendered in Godot](images/colonist-lineup.png)

The animated head carries the ears, nose and stepped fringe or cap band. The torso carries the folded neckerchief, pocket and buckle. Each of the five body styles shares its two detail meshes across workers and equipment variants. The existing GLBs supply the underlying bodies, sockets and animation clips.
