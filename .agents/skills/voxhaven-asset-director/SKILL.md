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

## Original 3D production workflow (2026-12-01)

Use this project-native workflow for approved modeling tasks, rather than installing an entire external skill pack. The owner priority in AGENTS.md still applies: while mining/placement P0 is open, do not start unrelated asset expansion. Equipment upgrade models, source and textures remain delegated to another agent. General skill setup does not grant GLB approval.

### Select an available backend

- Audit the asset catalog, block library, runtime registrations and existing generator scripts first. Reuse a fitting approved asset. Never modify a third-party original.
- Default to deterministic procedural Python for original static cuboid props and modular shapes. Check the actual interpreter, NumPy, Pillow and trimesh before use; no mandatory new dependencies. Use the existing tools/block_factory conventions. Prefer existing Godot procedural mesh templates for terrain, trees or repeated decorations where applicable.
- Use Blockbench Generic Model with editable .bbmodel for pixel-textured articulated models if the application or its MCP is actually accessible. Do not use Minecraft-specific entity templates or third-party assets as tracing references.
- Use Blender headless or interactive for UV refinement, rigging, animation and GLB export only when installed and compatible. A static trimesh export is not evidence of rigged animation support. Do not substitute an unrigged static model for a required animated asset.
- For any external script/tool, inspect source and license, pin the reviewed revision, and avoid executing unreviewed installers. Tool availability and export capabilities must be tested per environment. No runtime network or AI dependencies.

### Design and review loop

1. Record stable ID, purpose, gameplay context, size (W x H x D in blocks), allowed silhouette, palette, materials, required clips, budget, source/license and explicit owner approval. If no approval for the proposed GLB, return an audit and plan only.
2. Sketch original front/side silhouettes; build the largest volumes before small details. Use connected forms, recognizable silhouettes at gameplay zoom, clean positive dimensions and purposeful asymmetry. Avoid floating parts, coplanar overlaps, excessive noise and geometry that is invisible in play.
3. Use 16 source pixels per block as a proposed texel density, 1 block = 1 Godot unit, Y up. Props and characters have bottom-center origins; humanoids face +Z. Colonists target 1.8 blocks and remain below 2. Use restrained 2–3 shade ramps and consistent UV density. Prefer 16–64 px model textures, a single shared material/atlas, and padded atlas cells. Preserve the approved terrain linear-mipmap filtering and contrast.
4. Suggested triangle budgets: static prop <=200, character <=600, measured after triangulation. These are targets, not proof of performance. Inspect normals, UV range, degenerate/duplicate faces, visible seams, disconnected pieces, z-fighting, bounds and scale. Remove truly hidden faces without creating visible holes across animation poses.
5. For a new approved colonist, match runtime animation names and hierarchy: root/body/head/arms and root/legs, joint-centered pivots, Idle, Walk, Punch, Walk_Hold and Idle_Hold. All loops are in place with no root translation. Confirm attachments and clearance throughout key poses. Other creatures use their own verified runtime contract.
6. Produce front, back, left, right, top, bottom and two three-quarter previews from the actual geometry, including a gameplay-scale comparison against approved assets. Inspect them, revise the largest visible defects and repeat a bounded review loop. Do not claim visual review from a script exit status alone.
7. Preserve editable source or deterministic generator and parameters. If approved, export the actual GLB with embedded textures; parse/reimport to confirm mesh counts, units, pivot, animation names and dependencies. Never rename a .gltf to .glb. Use asset-validation for final Godot 4.5.1 checks and mobile-asset-optimization for device measurements. Honor AGENTS.md CI policy (skip CI for skill/docs-only changes).
8. Deliver source, preview, texture and approved model, plus manifest with stable ID, path, author, license, generator/version, dimensions, triangle/material counts, integration status and actual PASS/FAIL/NOT RUN evidence. Keep offline staging separate from canonical assets. Do not mark runtime integration or physical Android QA complete without evidence.

### External learning references (not installed dependencies)

- Procedural Python workflow: https://github.com/Be1l-ai/asset-maker/blob/master/skills/create-game-assets/SKILL.md
- Blockbench modeling and inspection: https://github.com/sosadly/blockbench-mcp/blob/main/skills/blockbench-mcp-modeling/SKILL.md
- Blender specialized workflows: https://github.com/EL4CTEO/blender-skills
- Geometry checks and multi-view iteration: https://github.com/calebrisc/blender-modeler

These are reference links, not vendored skills, scripts, or permissions. Project rules override upstream advice. Use original VOXHAVEN assets; never copy, edit or trace Minecraft or other third-party models, textures, logos, characters, audio or fonts. Check provenance and licensing before using any externally sourced asset or code.

## Deliverables

An asset manifest (stable ID, source path, license/provenance, where it is used, status: planned, sourced, validated, integrated or device-tested), a preview when visuals change, validation results and integration notes. Never claim runtime validation without executing it.

## Completion gate

Report changed paths, checks actually executed with PASS / FAIL / NOT RUN, failures and remaining work. Keep CI results separate from physical-device results. Do not modify `main` or unrelated gameplay systems.
