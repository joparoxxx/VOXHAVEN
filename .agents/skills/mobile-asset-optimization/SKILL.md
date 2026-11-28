---
name: mobile-asset-optimization
description: Optimize voxel assets for Android.
---

# mobile-asset-optimization

Measure baseline frame time, draw calls, triangles and memory on representative scenes. Prefer shared meshes, atlases, batching or instancing where supported. Avoid per-frame allocations and unnecessary materials. Preserve 16×16 chunks. Test fresh and existing saves; report measured results rather than guessed FPS.

## Completion gate

Report changed paths, actual checks executed, failures and remaining work. Do not modify main or unrelated gameplay systems.
