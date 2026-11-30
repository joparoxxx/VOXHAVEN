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

BL-R6 runtime tree candidate: shared/textures/bl_r6_tree_atlas.png, shared/registries/bl_r6_trees.json, world/tree_mesh_data.gd and world/tree_visual_library.gd. Three original BL2-derived species share cached one-surface meshes and material; old assets retained. See tools/block_factory/generate_trees.py for deterministic generation.

BL-R6.2: shared/textures/bl_r6_all_tree_atlas.png, shared/registries/bl_r6_all_trees.json and world/tree_mesh_data_compact.gd contain the expanded 10-species library. Regenerate with tools/block_factory/generate_all_trees.py --source <BL2 archive> --out <dir>, then python tools/block_factory/pack_tree_quads.py <dir>. Old assets retained. Six forest visuals are wired; four reserved for future biomes.

BL-R6.3: shared/textures/bl_r6_small_vegetation.png and shared/registries/bl_r6_small_vegetation.json, world/small_vegetation_data.gd and world/small_vegetation.gd. Regenerate with tools/block_factory/generate_small_vegetation.py --source <BL2 archive> --out <dir>. 19 assets, up to six decorative instances batched per eligible chunk; no new GLBs or block IDs.

BL-R7.1: shared/textures/bl_r7_architecture_atlas.png, shared/registries/bl_r7_architecture.json, world/architecture_data.gd and world/architecture_visual_library.gd. 160 IDs and 11 compact shape templates. Regenerate with tools/block_factory/generate_construction.py --bl34 <BL3_BL4 archive> --bl567 <BL5_BL7 archive> --out <dir>. Use asset_lab.tscn -- --architecture. Visual only, no gameplay IDs.

BL-R7.2: shared/textures/bl_r7_props_atlas.png, shared/registries/bl_r7_props.json, world/props_data.gd and world/props_visual_library.gd. 150 exact IDs backed by 14 source shape templates, 26 padded materials. Rebuild with tools/block_factory/generate_props.py --source <BL5_BL7 archive> --out <dir> (uses generate_construction.py). Use asset_lab.tscn -- --props. No new GLBs or gameplay behavior.

BL-R8.2 runtime uses the expanded BL-R7.2 props atlas through world/architecture_prop_material.gd for both architecture and props. The original BL-R7.1 atlas is retained for audit/regression, not loaded by the runtime architecture library. No asset IDs or original source files removed.

BL-R9: Assets.visual_asset_ids() enumerates all 310 architecture/prop IDs without changing the legacy paths dictionary. The stockpile uses functional_oak_plank_crate, falling back to the old crate. tests/asset_integration_audit_test.gd cross-checks source manifests, runtime resource paths and export settings. See docs/BL_R9_INTEGRATION_AUDIT.md for scope and release blockers.

Current milestone status and evidence: [Master Block Library](../../docs/BLOCK_LIBRARY.md#asset-refinement-status-bl-r-2026-11-30). BL-R9 CI passed and BL-R10 QA APK passed on 0e3572c. Physical Android testing and license review remain open.
