# Original VOXHAVEN equipment models

Status: **prototype; not integrated or device tested**. All 18 files are original procedural models created for VOXHAVEN by the project AI implementation at the owner's request, using `tools/generate_voxhaven_equipment.py`. Repository license applies; no third-party mesh or texture was used. `tools/render_equipment_preview.py` produces the accompanying preview from the exported GLBs.

IDs are `<material>_<family>`: wood, stone, iron, gold, diamond, heavensteal × pickaxe, axe, mallet. Copper is outside the request. Heavensteal is the owner's chosen spelling; older Havensteel planning text is not an implemented identifier.

Each self-contained GLB has one vertex-color material, no texture dependencies or animation, Y up and bottom-center pivot. Models have 72 triangles, except heavensteal's 84. Source uses Blender 4.3.2. Dimensions are roughly 0.6 by 0.8 by 0.2 Godot units; grip offset is provisional. Models are prototype candidates, not evidence of in-game registration. Existing colonist assets include baked tools, and the mallet uses an attached scene: removing double visuals and fitting sockets need specific integration and Godot checks. Iron, gold, diamond and heavensteal gameplay tiers remain pending; creating these assets adds no recipes or IDs.

Validation: GLB header, length, embedded buffers, one mesh/material and vertex-color attributes PASS via structural check. Blender generation and GLB reimport for preview PASS, with a missing optional Draco library warning; compression was not used. Godot 4.5.1 import, hand placement, animation, visual comparison to terrain and Android device testing NOT RUN. No CI or APK run for this asset prototype.
