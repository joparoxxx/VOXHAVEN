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
