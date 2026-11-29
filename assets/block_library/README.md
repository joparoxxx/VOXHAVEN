# VOXHAVEN Block Library

Canonical destination for original block assets. Existing asset packs remain untouched.

## Layout

```
assets/block_library/
  terrain/models/<block_id>.glb
  liquids/models/<block_id>.glb
  vegetation/models/<species>/<block_id>.glb
  ores_minerals/models/<block_id>.glb
  construction/models/<block_id>.glb
  structures/models/<block_id>.glb
  functional/models/<block_id>.glb
  decoration/models/<block_id>.glb
  characters/models/<character_id>.glb
  shared/textures/<atlas_id>.png
  shared/materials/<material_id>.tres
  shared/registries/<category>.json
  previews/<release_id>.png
```

Use lowercase snake_case stable IDs. Keep one canonical model per ID. Shared atlases must not be duplicated by category. Registry entries must identify model path, texture references, render pass and validation status. Keep source generation scripts under tools/block_factory. Generated staging output under assets/generated_blocks is not the canonical release library.

BL1: 49 terrain and 20 liquid/ice prototypes. Binary import pending; this document establishes the layout only. Do not mark assets imported or production-ready until files exist and validation passes. No gameplay or chunk changes.

BL-R3 runtime: shared/textures/bl_r3_runtime_atlas.png and shared/registries/bl_r3_runtime.json map the existing 10 non-air block IDs to 30 padded face cells. Remaining offline BL1–BL7 assets are not registered for gameplay. See tools/block_factory/pack_runtime_atlas.py; Godot and Android verification must be recorded separately.

BL-R4: shared/textures/bl_r4_runtime_atlas.png, shared/registries/bl_r4_runtime.json and tools/block_factory/refine_seamless.py provide 84 face cells, 4px padding, deterministic variations and the retained ore/water pixels. Original BL-R3 files remain for reference. No new block IDs or GLBs.

BL-R5: world/water_surface.gdshader is original procedural water presentation, shared across the existing water meshes. Existing BL-R4 atlas and registry are unchanged. Status: integration candidate; engine/device verification pending.
