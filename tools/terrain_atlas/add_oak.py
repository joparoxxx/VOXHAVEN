#!/usr/bin/env python3
"""Copy the existing R7 oak tile into the unused R4 terrain atlas slot 84."""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
TEXTURES = ROOT / "assets/block_library/shared/textures"
with Image.open(TEXTURES / "bl_r4_runtime_atlas.png") as terrain, Image.open(TEXTURES / "bl_r7_architecture_atlas.png") as architecture:
    result = terrain.convert("RGBA")
    # Both atlases use 32px tiles surrounded by 4px extruded padding.
    result.paste(architecture.convert("RGBA").crop((0, 0, 40, 40)), (0, 280))
    result.save(TEXTURES / "bl_r4_oak_runtime_atlas.png", optimize=True)
