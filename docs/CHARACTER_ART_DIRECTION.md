# VOXHAVEN rustic colonist art direction
Owner-approved reference: original rustic voxel style, not a traced or copied character.
- Palette: warm ivory, charcoal, leather, muted greens, terracotta, antique gold.
- Block-shaped hair, step-like fringe, sideburns, beards, readable eyes and broad workwear panels.
- 24 stable identity variants from colonist ID; six natural skin colors, six hair colors, six silhouettes including bald/elder-like, four facial-hair choices; role accents are separate from identity. Not every combination is independent.
- Existing CL1 male/female/miner/lumberjack/hauler animated rig, bounds and sockets retained; six original mesh batches hidden and replaced by cached single-surface colored geometry in their existing joint coordinates.
- No new textures, GLBs, gameplay, physical age or save fields. Original model files are untouched. New original procedural source: colony/rustic_colonist_visual.gd. Project-owned art, pending visual acceptance.
- Validation: existing CL1 import/clip tests plus identity, batch replacement, reuse checks. Device measurements and actual gameplay-scale render inspection remain mandatory before acceptance.

## Detail pass V2
- Expanded geometry (not textures): cheek/ear/eye layering, distinct stepped hair and beard silhouettes, placket, collars, buckles, pockets, braces, apron, shoulder/cuff and boot layers. Miner and farmer headwear, timber braces, hauler harness; existing tools remain untouched.
- Body mesh ceiling 1100 triangles, excluding original attached equipment. Six surfaces across animated body joints; cache reuses identity/role/bounds. Higher detail than prior target; device performance NOT RUN.
- Full validation produces `rustic_characters_01_12.png`, `rustic_characters_13_24.png`, and `rustic_job_outfits.png` from actual runtime mesh/rig. These are studio previews, not gameplay performance evidence.

## Owner-approved hair study V4
Six original silhouettes: short brown, side part, layered bob, curly brown, bald/shaved, silver elder. Connected voxel crown with sculpted stepped fringe, rear volume and sidewalls cut around ears. Greedy exposed-face meshing removes interior faces. Geometry—not image-derived textures. All 24 identities retain their deterministic colors and hair-family assignment. Silver elder retains white hair and existing beard variants. Review concept first, integrate only after approval, then run full Godot validation. Actual Godot studio renders and Android checks remain separate from concept approval.
