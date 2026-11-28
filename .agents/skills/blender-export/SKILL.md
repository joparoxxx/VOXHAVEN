---
name: blender-export
description: Generate or export VOXHAVEN models with Blender or another procedural tool. Use only for model creation the owner has approved.
---

# blender-export

## Gate

**Do not generate new GLBs without explicit owner approval** (`AGENTS.md`). Without it, stop after auditing existing assets and describing the proposed models.

## Steps

1. Check that Blender or the chosen tool is actually available. If not, report it as NOT RUN.
2. Use deterministic scripts and keep them under `tools/`.
3. Apply intended transforms; verify axes, scale (1 unit = 1 block) and pivots against existing imports.
4. Export GLB with only the required meshes, materials and animations.
5. Reimport in Godot 4.5.1 and inspect bounds, normals, textures and animation clips.

## Placement

- Follow the layout and lowercase snake_case IDs in `assets/block_library/README.md`. Never overwrite third-party files.
- Cube terrain stays procedural chunk geometry; do not export a GLB per terrain block.
- `Assets` only registers `assets/library/` paths listed in `assets/ASSET_CATALOG.txt`. Files in `assets/block_library/` are not picked up automatically, so integration needs explicit, reviewed wiring.
- Record the license, source and generator version.
- Blender must never be needed at game runtime.

## Completion gate

Report changed paths, checks actually executed with PASS / FAIL / NOT RUN, failures and remaining work. Keep CI results separate from physical-device results. Do not modify `main` or unrelated gameplay systems.
