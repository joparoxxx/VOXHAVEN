---
name: mobile-asset-optimization
description: Profile or optimize VOXHAVEN assets, rendering and frame rate on Android.
---

# mobile-asset-optimization

## Target

Android ARM64, Godot 4.5.1, Compatibility renderer (`gl_compatibility`), ETC2/ASTC import enabled. Goal: 30 FPS first; 60 FPS only after profiling.

## Do not change without owner instruction

The 16×16 chunk size and zoom-based streaming (`MIN_RADIUS = 2`, `MAX_RADIUS = 4`, `UNLOAD_BUFFER = 1`). The owner already rejected reducing the radius to gain FPS.

## Method

- Measure a baseline (frame time, draw calls, triangles, memory) on representative scenes, change one thing, then measure again with the same world, device and camera.
- Use the HUD (FPS, Chunks, Queue, Mesh, Gravity/s, AI/s) to separate meshing from simulation cost.
- Prefer shared meshes and materials, atlases, and batching or instancing where Compatibility supports it. BL-R8.1 batches repeated species within each chunk using MultiMesh, leaving singletons and fallback trees individual. The --individual-trees CLI flag selects the previous path for comparisons. CI counts actual tree nodes; this is not an FPS benchmark.
- Avoid per-frame allocations, unnecessary materials and copying `world.edits` for every chunk job; reuse the cached mesh snapshot.
- Test both a fresh world and an existing saved world. Test the old save first; Tools → New World (Backup) archives it. Never ask the user to clear app storage.
- Report measured results, not guessed FPS. Software rendering in CI is not a performance measurement. Without a device, mark device performance NOT RUN.

## Completion gate

Report changed paths, checks actually executed with PASS / FAIL / NOT RUN, failures and remaining work. Keep CI results separate from physical-device results. Do not modify `main` or unrelated gameplay systems.

BL-R8.2: both BL-R7 libraries share the expanded atlas/material, with identical 20 padded source cells (old atlas retained). Small plants use lazy CPU templates bounded to 19 IDs. HUD displays draw calls, primitives, engine process frame time, texture memory and static engine memory; unavailable memory counters show n/a. These are engine counters, not Android RSS or GPU timing. Use the same world, camera and simulation state when comparing; do not claim FPS gains from resource counts alone.
