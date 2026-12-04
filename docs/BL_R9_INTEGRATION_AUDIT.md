# BL-R9 — Visual library integration audit

Baseline: cf6c5f85ed78c3f1bdc11fdf9314ed66ffb87e6e. Godot 4.5.1 CI run 46331501817 passed. This checkpoint concerns visual assets, not completion of the game roadmap.

| Group | Verified baseline inventory | Runtime consumer | Scope |
| --- | ---: | --- | --- |
| Legacy catalog | 1183 distinct paths (471 GLB, 712 glTF) | core/asset_registry.gd | Imported catalog, not necessarily used in world |
| Terrain and water | 10 persisted non-air IDs; 84 atlas cells | world/chunk_mesh.gd, terrain_atlas.gd, water_surface.gdshader | Existing terrain and static water gameplay |
| Trees | 10 medium species | world/terrain_decor.gd, tree_visual_library.gd | Six forest species, four reserved; existing harvest behavior |
| Small plants | 19 visual assets | world/small_vegetation.gd | 15 used in forest/meadow pools; four saplings reserved; decorative only |
| Architecture | 160 IDs, 11 templates | world/architecture_visual_library.gd | Registry/lab only, no placeable construction |
| Functional/decoration | 150 IDs, 14 templates | world/props_visual_library.gd | Registry/lab; refined crate used by stockpile after BL-R9 |
| Colonists | 11 CL1 models, five clips each | colony/cl1_visual_library.gd, colonist_view.gd | Existing worker presentation with original fallback |

The generated manifests retain source provenance and historical offline status; runtime validation is tracked by exact commit CI, not by rewriting the generator output. No new GLBs, persisted block IDs, chunk policy changes or gameplay rules. The expanded props atlas is shared with architecture. Other offline prototypes and alternate tree states remain unintegrated; no claim that all 549 earlier prototypes are live.

## New regression
Run the existing Godot validation workflow, including tests/asset_integration_audit_test.gd and stockpile_view_test.gd. The audit compares all six manifests with runtime ID sets, exact CL1 source hashes, tile mappings, shared atlas, legacy catalog and export preset. Existing geometry, animation, save, world rendering and AI regressions remain mandatory.

## Android QA gate
The current Android preset exports all resources and explicitly includes assets/ASSET_CATALOG.txt. It targets ARM64 with Compatibility renderer. Source manifests are audit-only and need not be read by exported runtime. Dispatch the existing Android prototype APK workflow only after exact revision Godot CI is green. Verify ZIP integrity, debug signature, package/ABI and artifact. Test existing save first; use New World (Backup) for fresh world. Compare frame time/FPS, draw calls, memory, chunk transitions, harvesting, hauling, stockpile, all worker animation roles and appearance at identical seed/camera. Engine counters are not process RSS or GPU timing. Device results: NOT RUN.

## Release blockers
Procedural asset license owner review pending. Cube World original distribution/license and Holiday Bits license not independently verified; retain bundled licenses. APK debug signing is QA only, not release signing. No merge to main or public release authorized. BL-R9 implementation CI pending; physical Android testing remains open.

BL-R9 automated validation completed successfully on c208616 (Godot run 46332779065). BL-R10 QA workflow now records the APK digest, bytes, package, ABI and exact build commit in qa-build.json. Android QA run 46333766427 passed on 0e3572c; artifact 15339231592 verified available. Physical-device gate remains open. This artifact predates the subsequent control changes at 628101a. No gameplay or asset change in the BL-R10 workflow checkpoint.
