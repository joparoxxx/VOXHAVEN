# VOXHAVEN — Master Block Library

## 2026-12-05 — Unified active terrain art

All current `World.Block` IDs 1–14 have coordinated original palette and face art; grass side is a stepped green layer over brown dirt. Natural stone, sand, snow, dark stone, copper, silver, gold, iron, diamond, heavensteel and oak planks have their own material patterns; water keeps its separate shader with block-shaped ripples. No changes to IDs, world generation or saves. Runtime procedural padded 512px atlas and close-up shallow rectangular relief. Planned catalog entries not yet implemented remain planned; no new gameplay types introduced.

Status: visual library partially integrated; broader gameplay expansion remains planned. See verified BL-R progress below. Minecraft Dungeons-inspired original voxel art; offline Android colony simulator. Audit existing licensed assets first; no new GLB generation until separately approved.

## Catalog
- Terrain: grass (dry, snowy, forest, jungle, autumn); dirt (coarse, rooted, packed, farmland, wet farmland); stone (cobble, smooth, mossy, cracked); sand (red, white, wet, black); gravel (fine, rocky); clay (red, hardened); mud (wet, packed); deepslate, granite, diorite, andesite, tuff, calcite, basalt, blackstone, obsidian, volcanic rock, snow, powder snow, snow layer, podzol, mycelium, moss, peat, bedrock.
- Liquids: still/flowing/shallow/deep water, source, waterfall, river current, foam; still/flowing lava, source, lavafall; ice, packed/blue/cracked ice, murky/swamp/hot spring/toxic water. Separate rendering and simulation; flow deferred beyond prototype.
- Vegetation: oak, birch, spruce, jungle, acacia, dark oak, cherry, mangrove, willow, palm (logs, stripped logs, leaves, saplings); small/large/berry/flowering/dry bushes; short/tall/dry grass, fern, large fern; rose, daisy, sunflower, tulip, lavender, orchid, dandelion, poppy, bluebell; red/brown/glowing/giant mushrooms; hanging/climbing/flowering vines; lily pad, seagrass, kelp, reeds, cactus, dead bush, desert grass; wheat, rice, carrot, potato, beetroot, corn, tomato, cabbage, onion, pumpkin, watermelon, strawberry, blueberry, bamboo, sugar cane, cotton, herbs; fallen leaves, branches, roots, stumps. Crops: seedling, growing, mature, harvested.
- Ores: coal, copper, iron, tin, gold, silver, platinum, diamond, emerald, ruby, sapphire, amethyst, quartz, sulfur, salt, limestone, redstone-like mineral, lapis, crystal; deep variants; raw iron/copper/gold storage; refined iron/copper/gold/silver/steel; gem storage; small/medium/large crystal and clusters.
- Construction: planks for all wood species; horizontal/vertical/carved panels; beams, supports, crossbeams, timber frames; regular/cracked/mossy/chiseled/polished stone bricks; red/dark/white/weathered clay bricks; regular/smooth/cut/carved/cracked sandstone; white/black/polished marble; regular/mossy/weathered cobble; 16-color concrete, wool, carpet; plain/colored/glazed/patterned terracotta; clear/frosted/tinted/stained/cracked glass and panes; iron/copper/steel plates; normal/exposed/weathered/oxidized copper; wooden shingles, clay/slate tiles, thatch; wooden/stone/marble/patterned flooring; white/colored/cracked plaster; dirt/gravel/stone/brick/wood paths.
- Structures: wood/stone/brick/sandstone/marble stairs; upper/lower/double slabs; wood/stone/dirt ramps; wood/stone/iron fences; wood/iron/reinforced gates; wood/double/iron/reinforced doors; wood/iron trapdoors; small/large/arched/shuttered windows; stone/brick/wood/retaining walls; wood/stone/marble pillars; wood/stone/brick arches; wood/stone/rope bridges; wood/rope/metal ladders; bamboo/wood scaffolding; straight/corner/inner corner/ridge/end roofs; palisades, battlements, barricades, watchtower components.
- Functional: crafting table, advanced workbench, carpenter table, furnace, blast furnace, kiln, smelter, anvil, forge, sharpening wheel, sawmill, chopping block, woodworking bench, stonecutter, masonry bench, campfire, cooking pot, oven, stove, smoker, chest, large chest, barrel, crate, reinforced chest, composter, beehive, grain silo, irrigation channel, well, water tank, pump, trough, grain mill, loom, spinning wheel, tanning rack, research/alchemy/enchanting tables, market stall, merchant counter, trading post, rail, powered rail, minecart, wagon, waterwheel, windmill, mechanical gear, single/double bed, sleeping mat, colony banner, job board, town hall marker, stockpile, supply crate, delivery station, warehouse rack, alarm bell, arrow/spike traps, defensive turret.
- Decoration: torch, wall torch, lantern, hanging lantern, candle, chandelier, chair, bench, stool, table, desk, cabinet, bookshelf, stacked/open books, lectern, flower pot, ceramic pot, vase, basket, jar, banner, flag, curtain, tapestry, rug, human/animal/guardian statues, obelisk, memorial stone, decorative pillar, planter, fountain, garden bench, hedge, bread/fruit baskets, food plate, tool/weapon racks, armor stand, wooden/hanging/directional signs, rope, sack, hay bale, wood/metal buckets, broken pillar, collapsed wall, rubble, broken statue, altar, shrine, offering table, floating crystal, glowing rune, magical pedestal.
- Biomes: plains (wildflowers, meadow grass, rocks); forest (mossy logs, branches, forest floor); dark forest (giant mushrooms, twisted roots, dark vines); jungle (giant leaves, vines, roots); desert (dunes, sandstone ruins, cactus); savanna (dry grass, red soil, acacia roots); swamp (mud, roots, reeds, murky water); snowlands (snowdrifts, frozen rocks, icicles); mountains (cliffs, ores, alpine grass); beach (shells, driftwood, wet sand); ocean (coral, kelp, rocks); volcanic (ash, magma, crystals); underground (stalactites, stalagmites, crystals); autumn forest (orange leaves, fallen leaves, bushes).

## Block states
Default, rotated, damaged, broken, mossy, weathered, wet, snow-covered, growing, active/inactive, open/closed, empty/full, lit/unlit, connected, flowing. Use data-driven states rather than duplicate meshes where practical.

## Broader gameplay expansion (targets, not verified inventory)
1. World foundation (~60): terrain, water, trees, basic ores.
2. Construction (~100): planks, bricks, walls, stairs, slabs, doors, windows, roofs.
3. Colony and survival (~80): farming, crafting, storage, workstations, processing.
4. Biome expansion (~100): desert, jungle, swamp, snow, mountain, underground.
5. Decoration and advanced systems (~160): furniture, ruins, machinery, lighting, special structures.
Target ~500 base assets before color/state variants. Existing master implementation order takes precedence; expansion must not block vertical slice.

## Asset refinement status (BL-R, 2026-11-30)

This is separate from BL1–BL5 gameplay expansion. Completion here means the defined visual scope only, not every offline prototype or a finished game.

| Milestone | Status | Evidence / limitations |
| --- | --- | --- |
| BL-R1 full asset audit | Complete (offline scope) | 549 earlier prototypes audited; not all imported into gameplay |
| BL-R2 art direction | Complete | Approved original blocky palette and mobile budgets |
| BL-R3 texture refinement | Complete (visual scope) | 207 offline tiles; runtime atlas baseline |
| BL-R4 seamless terrain | Complete (automated) | 84 padded cells for 10 non-air IDs, deterministic variants |
| BL-R5 water | Complete (automated visual scope) | Shared static water shader; no flow |
| BL-R6 trees/vegetation | Complete (automated visual scope) | 10 tree species (6 in-game), 19 plants (15 in-game) |
| BL-R7 architecture and props | Complete (automated visual scope) | 160 architecture + 150 props; library-only except stockpile crate |
| BL-R8 mobile optimization | Implemented / device gate open | 380 → 270 tree nodes in deterministic test; shared atlas, 19 lazy templates, HUD counters; no measured Android FPS gain |
| BL-R9 integration audit | Complete (automated visual scope) | Godot CI 46332779065, c208616; manifest and runtime audit |
| BL-R10 Android QA | Prior APK PASS / latest runtime FAIL / device gate open | dd55236 APK 46551120058 PASS; b675fd4 last full Godot PASS; 31e5f7f house integration FAIL; focused mining PASS; device NOT RUN |

**QA artifact:** Latest [dd55236 debug APK artifact](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46551120058/artifacts/15440378422) present/unexpired at audit, signature/package/ARM64 verification PASS. Predates newer house and furniture changes. Earlier APKs are historical baselines. Latest house CI fails, so do not claim it is exported or device-tested.

**Remaining gates:** device install/upgrade without deleting saved data, touch/layout and visual checks, old save and fresh world via New World (Backup), stable frame-time profiling, license/provenance review. No new GLB approval or release authorization is implied.

## Asset organization (proposed)
assets/blocks/{terrain,liquids,vegetation/{logs,leaves,saplings,flowers,crops},ores,construction,structures,functional,decoration,biomes,textures/{atlases,materials},animations,registry}
Registry: blocks.json, block_states.json, materials.json, recipes.json, loot_tables.json; adapt to existing Godot registry rather than duplicate it.

## Technical and acceptance standards
GLB 2.0 for complex assets; 1x1x1 logical block units; 16x16 or 32x32 face textures as appropriate to approved art; consistent filtering by approved asset style (runtime terrain uses softened linear mipmaps); shared atlas/materials; preserve 16x16 horizontal chunks; procedural exposed-face chunk meshes for cubes, never one GLB node per terrain block; simplified collisions; frustum/hidden-face culling; MultiMesh for suitable repeated objects; separate transparency/liquid pass; bounded loading. Initial 30 FPS target, 60 FPS stretch subject to physical Android profiling per master plan. Verify scale, pivots, UVs, license, collision, registry IDs, save migration, chunk seams, navigation and Android performance. Original or properly licensed assets only; do not redistribute Minecraft proprietary textures/models. Audit existing water asset before adding another. Track each asset as planned, sourced, validated, integrated or device-tested with evidence.
