---
name: voxhaven-asset-director
description: Coordinate VOXHAVEN asset production and integration. Use first for any task that adds, replaces or audits models, textures, animations, terrain or liquid visuals.
---

# voxhaven-asset-director

## Before editing

Read `AGENTS.md`, `docs/GAME_MASTER_PLAN.md`, `docs/AGENT_STATE.md` and `docs/BLOCK_LIBRARY.md`. Then locate the runtime that will use the asset: `core/asset_registry.gd` (autoload `Assets`), `world/chunk_mesh.gd`, `world/terrain_atlas.gd`, `world/terrain_decor.gd`, `colony/colonist_view.gd`, `world/stockpile_view.gd` and `world/world_save.gd`.

## Hard rules

- Reuse existing assets first. **Do not generate new GLBs without owner approval** (`AGENTS.md`). A skill, roadmap entry or folder layout is not approval.
- Preserve existing asset files, `assets/ASSET_CATALOG.txt` and bundled licenses.
- Preserve visual scale, persisted IDs, 16×16 horizontal chunks and the chunk streaming policy.
- `docs/BLOCK_LIBRARY.md` and `assets/block_library/README.md` describe planned work and layout, not existing assets.
- If a document disagrees with the runtime (for example texture filtering or character pack), report the conflict. Do not change approved visuals just to match older text.

## Routing

All paths are `.agents/skills/<name>/SKILL.md`.

| Task | Skill |
| --- | --- |
| Voxel meshes and block types | `voxel-modeling` |
| Textures and atlases | `pixel-textures` |
| Terrain, ores, trees, crops, structures | `terrain-vegetation` |
| Colonists and creatures | `voxel-characters` |
| Water and other liquids | `water-liquids` |
| Model generation and GLB export | `blender-export` |
| Android performance | `mobile-asset-optimization` |
| Final checks (always run last) | `asset-validation` |

## Deliverables

An asset manifest (stable ID, source path, license/provenance, where it is used, status: planned, sourced, validated, integrated or device-tested), a preview when visuals change, validation results and integration notes. Never claim runtime validation without executing it.

## Completion gate

Report changed paths, checks actually executed with PASS / FAIL / NOT RUN, failures and remaining work. Keep CI results separate from physical-device results. Do not modify `main` or unrelated gameplay systems.
