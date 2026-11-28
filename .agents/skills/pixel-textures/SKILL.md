---
name: pixel-textures
description: Create or change VOXHAVEN pixel-art textures, atlases, UVs or the terrain shader.
---

# pixel-textures

## Current runtime look (owner-directed)

- Terrain UVs come from `assets/library/Quaternius_Cube_World/Pixel Blocks/` with `Blocks_PixelArt.png`, extracted by `world/terrain_atlas.gd`.
- `world/terrain_soft_palette.gdshader` deliberately uses **linear mipmap filtering**, saturation 0.76 and contrast 0.78, because the owner found sharp, high-contrast terrain tiring to look at. **Do not switch terrain back to nearest filtering** without a new owner instruction, even though `docs/BLOCK_LIBRARY.md` lists nearest filtering for planned blocks.
- For other textures, follow the consuming material and ask when the intended filtering is unclear.

## Rules

- Inspect existing texel density and UV extraction before choosing a resolution.
- Use a consistent palette and avoid noisy high-contrast tiles.
- In atlases, add padding and extruded borders so mipmaps and linear filtering do not bleed between tiles.
- Verify UV orientation and seams on all six faces. `tests/terrain_atlas_test.gd` checks face count and UV range, not appearance; CI runs it under a virtual display.
- Do not edit third-party source atlases in place.

## Block factory (prototypes only)

`tools/block_factory/generate.py` creates original 32 px tiles: 69 blocks (49 terrain, 20 liquid/ice), 207 face tiles. Run it, then `tools/block_factory/validate.py`. It needs Pillow (CI pins 11.3.0). Output goes to `assets/generated_blocks/`, which is staging: it is not wired into the game and not a release asset. It is not in `.gitignore`, so do not commit it by accident.

## Completion gate

Report changed paths, checks actually executed with PASS / FAIL / NOT RUN, failures and remaining work. Keep CI results separate from physical-device results. Do not modify `main` or unrelated gameplay systems.
