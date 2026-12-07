# Voxhaven

Tap **Quests** beside the clock to open the Quest Journal. The HUD shows one mission by default, prioritizing rewards ready to claim. Use **Toggle quest tracker** in the Journal to hide or show this line.

The Journal has 19 playable missions in six categories. Choose a category to see objectives, rewards and available claims. **First Watch** runs from nightfall to dawn, **First Aid** starts when a Medic finds a patient, and **A Place to Call Home** checks the furnished House Shell. See the [full mission list](docs/QUEST_NIGHT_PROGRESSION.md).

Choose **Main missions** to see what your next rank still needs. When ready, open **Actions → Promote colony**, then **Claim mission reward**. Found a Camp, Establish a Settlement and Establish an Outpost follow the colony from Level 1 to Level 4. Existing colonies can claim rewards for ranks they already earned.

For **First Foundations**, order a Builder to place 3 permanent Dirt, Stone or Oak Plank blocks. Tap **Quests → Claim mission reward** to collect 2 Dressed Stone and 5 Colony XP.

For **First Haul**, designate a tree for chopping and let a colonist deliver 3 freshly chopped Wood to the main or a satellite stockpile. Claim 1 Plank and 5 Colony XP in the Quest Journal.

For **First Survey**, choose a healthy idle colonist near the depot and use **Exploration & trade → Start nearby survey**. After the colonist returns, open **Quest Journal → Claim mission reward** for 2 Wood and 10 Colony XP. A completed survey from an older save also qualifies.

Assign Shield Guard, Sword Guard or Lookout Archer in **Colonist Profile → Work**. Defender loadouts have six material tiers and ten enhancement ranks. Upgrades consume unreserved main-stockpile materials and stay with the colonist when changing jobs. Shield Guard upgrades apply to both sword and shield. Assign Medic in the same menu to treat reachable injured colonists using the medic’s stamina.

Mobile usability V2 branch: responsive landscape UI, direct colony tabs and scrollable action cards. Terrain validation #226 PASS; rain correction #228 PASS; first frame-spike mitigation #229 PASS; bounded cache and catch-up #232 PASS; land claims and observer camera validation pending. Physical Android usability and performance remain unverified.

Phase 9 Haven Intelligence offline first slice: multilingual Wood stock target, preview/confirm chat, persistent objective, actual woodcut/haul planning and progress. Phase 8 economy 47320664445 PASS; Phase 9 economy 47325155959 FAIL (14/15 suites), signed-quantity parser fixed; corrected economy 47326780858 PASS 15/15; full Godot 47328459613 PASS. No remote AI or API keys; broader intents, Android and earlier RTS gates remain open.

Phase 8 initial progression: nearby survey expedition and return ledger, once-daily local barter, paid irrigation/workshop research. Phase 7 economy 47317652278 PASS; focused Phase 8 economy validation pending. Physical merchant, map overlay, advanced industry and diplomacy remain open.

Phase 7 initial events: deterministic forecasts, optional supply opportunities, Calm/Normal nonlethal challenges, persisted event history and response controls. Phase 6 full Godot 47314985074 PASS. Focused economy validation pending. Night-only zombies/RTS combat remain gated; no map reset or new enemy runtime.

Phase 6 environment batch: deterministic weather/seasons, farm moisture, collection timing, biome inspection and dirty chunk queue retention. Phase 5 full Godot 47313022394 PASS; new integrated validation pending. Existing map and static water unchanged. Physical QA and broader environment gates open.

Phase 5 batch: committed daily material flow history, workstation room classification, nearby colonist familiarity and supply-based growth readiness. Full Godot validation pending; no recruitment or combat. Phase 4 economy CI 47311172590 PASS; Android and earlier P0 acceptance remain open.

**Active milestone — Phase 9 Haven Intelligence offline foundation.** Phase 3 construction passed integrated Godot validation on `e36322d`. Current work covers terrain edits, the material ledger, work shifts and physical Android acceptance. See the [Phase 4–9 roadmap](docs/GAME_MASTER_PLAN.md#phase-4--finish-the-existing-colony-loop-on-android) and [next tasks](docs/GAME_MASTER_PLAN.md#immediate-execution-queue-and-handoff).

**Build a world. Grow a civilization.**

Voxhaven is a **work-in-progress, fully offline 3D colony simulator for Android**, developed with Godot 4 and GDScript. The goal is a seeded, Minecraft-inspired voxel world where humanoid colonists independently gather resources, build a settlement, and manage their needs.

> **Development preview — not a finished game.** Audit 2026-12-01: [Godot validation 46582274020](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46582274020) PASS on `9596540`, including 62/62 house components within 4,000 steps, entrance/roof access, furniture delivery and all later colony and rendering regressions. Latest Android APK remains [run 46551120058](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46551120058) on `dd55236`; newest runtime APK and physical Android QA NOT RUN. Primary equipment gameplay [Godot CI PASS on ec144cf](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46583540935); [CL1/KayKit tool presentation CI PASS on 038bb31](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46584845765); [Resource hardness CI PASS on 33cbb94](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46586296628); [Recovery-first CI PASS on 945f9bd](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46587578600); [Farming CI PASS on c3527c2](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46590401734); [Water collection CI PASS on ccfb828](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46592141846); [Rest and needs CI PASS on 2ced81a](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46594602109); [Survival balance CI PASS on d747fd0](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46596110957); [World clock CI PASS on c849675](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46597602122); [Schedule CI PASS on 484c5d1](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46599992675); alerts and wildlife source pending combined validation.

## World Generation V2

New World (Backup) → select integer seed, terrain (Balanced/Flatlands/Mountainous/Islands/Continental), water/ore/tree abundance, and preview the sampled biome map. Confirm to stage a new save and archive the previous world. Existing saves retain V1 terrain; new worlds use V2 with a 16×16 level starter zone, nearby wood, reachable water and stone/copper outcrop. V2 has nine biomes, macro terrain relief, static lowland channels, shore sand, cave/vein fields, protected Y=0 foundation and versioned mesh snapshots. Chunk size/height remain 16×16×64. New ore progression and full hydrology/ecology, vertical section meshes and device measurements remain pending. First V2 batch awaits new runtime validation; prior all-gameplay [46776255439](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46776255439) and visual [46776789748](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46776789748) PASS.

## Focused gameplay testing

GitHub Actions → **Gameplay function tests** → Run workflow → choose `colonist-v2`, `terrain`, `economy`, `worldgen`, `progression` or `all`. The terrain suite includes oak atlas mapping, world persistence and mining/build safety. The test runner is `bash tests/run_gameplay.sh colonist-v2` (after project import with Godot 4.5.1; Linux with bash and timeout). Per-test logs and a Markdown PASS/FAIL summary are retained even if a case fails. This avoids APK exports and the asset/rendering smoke suite; focused tests still use the real Godot simulation and selected profile/controls regressions. Full Godot validation is manual-only for explicitly approved integrated checks; gameplay-only batches run this gameplay workflow only. Visual-only batches run Visual validation. Add a deterministic regression for each new gameplay behavior.

## Temporary construction access and position persistence

Builders can plan one bounded temporary Dirt staircase when an otherwise supported high block is out of reach (3 rises / 6 real Dirt units, flat accessible approach). Standard build jobs pay for each block. On completion/cancellation, eligible temporary blocks are dismantled through standard mining and returned as drops; uncertain support/worker clearance keeps the scaffold. The initial scope excludes arbitrary cliffs, tall shafts and undelivered wood orders. Saved worlds retain temporary ownership and safe colonist feet coordinates; invalid, occupied or threatened saved positions use bounded spawn fallback. Moving-blocker traffic can reroute without dropping the current task. Combined gameplay [46852956396](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46852956396) and full Godot [46852956364](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46852956364) PASS on 0dc0fce. Physical Android NOT RUN.

## Mine stairs and ramps

Select the entrance first and a farther end point second, choose Mine Area → Mine stairs (tunnel) or Mine ramp (tunnel), set depth and confirm. Stairs descend one block per cell; ramps one per two cells. Extra cells form a level passage. The excavation preserves the roof and floor and clears two-block body space plus jump headroom where required. Construction clearance also checks both bed cells before blocking an exit; pausing a closing order releases its evacuation request without discarding delivered materials. Too-short lines, water, missing floors, protected trees/furniture, satellite stockpile floors and existing plans are rejected. Ordinary area mining skips columns that would remove a satellite stockpile floor. A saved column blocked by a satellite floor does not request worker clearance until that floor is unprotected. Work progresses entrance-first; cancelling an unfinished tread also cancels its dependent suffix. Focused terrain regression pending.

## Short rescue access

Select one idle trapped colonist and tap Rescue. If a safe return path already exists, the worker returns normally. Otherwise, the planner may queue one natural wall opening (up to two blocks) if the far side has a reachable depot path, a qualified dig worker can access the wall, and all floor, protection, construction and resource checks pass. Normal mining produces drops and preserves roof/floor. When the opening is clear, the worker attempts an ordinary return; cancellation and manual orders are respected. This is a limited rescue, not a general shaft excavator. Current rescue regression pending; previous group/cutaway/return batch [46856589421](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46856589421) PASS.

## Underground colonist access

Profile → Locate colonist or selected controls → Locate centers the camera on that worker. If a roof hides the worker, the view clips at feet Y+1. Use Y −1 / Y +1, the layer slider or Full view without losing the selected movement group. Return asks selected workers to walk to distinct safe positions near the current depot. Failed return orders keep the previous work/cargo and explain when an access tunnel is required. No automatic excavation or teleportation. The new batch awaits combined runtime verification; Android device NOT RUN.

## Group colonist control and work feedback

Select a colonist, tap Group OFF to enable Group ON, then tap visible living workers to add/remove up to six members. Tap clear ground: workers receive separate reachable destinations in a 3×3 square on that elevation; workers without a safe slot or carrying a delivery retain their orders. Stop move cancels only selected manual routes. Group OFF returns to single control; Deselect, camera pivot and terrain tools clear selection without cancelling accepted movement. Green and gold rings indicate members and active destinations. Profile movement remains single-worker. Management → Work orders now lists actual excavation waiting states and high-priority counts alongside building reasons. The new group/feedback batch awaits runtime and device validation.

## Direct colonist control

With Camera OFF and no terrain work tool active, tap a visible colonist to select, then tap walkable terrain to move or redirect. Tap another worker to switch. Green ring marks the selected worker; gold marks its active destination. Profile, Stop move and Deselect appear contextually. Double-tap opens Profile. Deselect preserves accepted moves; Stop move cancels only that worker's manual route and resumes autonomous work. Camera gestures and terrain work modes never issue a manual move. Delivery/rest/occupancy safety remains enforced. One worker selected at a time. New controls await focused runtime/device validation.

## Advanced production queues

Production orders append mixed recipes to independent 16-batch Workshop and Furnace queues. Explicit orders run FIFO; defer moves unstarted recipe group to end, remove deletes one unstarted batch, pause finishes committed work before holding new starts. Repeat maintains the recipe selected when enabled after explicit batches, with selectable 4/8/12/24 output target (including drops and cargo). Active materials/fuel cannot be reinterpreted by queue edits. Save/load supports old scalar queues and optional mixed tails. Existing animated furnace presentation is retained. Focused economy validation pending.

## Furnace and fuel

Production → Designate furnace on clear reachable ground. Queue copper, iron, gold or Heavensteel smelting; each batch uses one ore and one Wood fuel. A Hauler delivers both inputs, a Builder processes, and the output is hauled normally. Workshop has an independent queue for planks, dressed stone and diamond cutting. Unused input and fuel return on cancel; legacy metal queues migrate to furnace. Separate repeat/cancel controls. Furnace uses the existing stone-brick library mesh with procedural chimney and animated hearth fire while processing paid ore/fuel. Compact visual display preserves the existing work stand. High/Custom shadows permits a small shadowless glow. Visual validation pending; no new GLB.

## Automatic stockpile balancing

Enable Auto-balance overflow for a receiving satellite in Stockpile. Idle Haulers may move overflow when unreserved source stock reaches 80% capacity, retaining at least 75% and filling eligible destinations to at most 50% including pending cargo. Main is preferred, then other receiving satellites. Explicit export, blueprint supply and regular collection take precedence. Filters, reachable routes and existing cargo reservations still apply. Old saves default to off. Focused economy validation pending.

## Stockpile export destinations

Open Stockpile, select a satellite, choose Export to main depot or a receiving satellite, then enable Export stored goods. Haulers physically carry goods to the chosen destination using bag capacity, destination filters and space. Exporting sites do not accept new deliveries; a removed destination disables its source route. Existing cargo keeps its promised destination. Old saves default to main exports. Wood and Planks can also supply construction blueprints directly from receiving satellites when main pickup cannot be reserved. Other consumers still use main stock. Unpicked claims reset on save; carried blueprint recipes recover to main under existing save semantics. Focused economy validation pending.

## Resource collection priority

Haulers select from the existing bounded rotating drop window: low food/water first, missing build materials second, nearest routine materials otherwise. Incoming deliveries to the main depot reduce shortages; satellite goods remain separate. Every fourth successful drop assignment uses queue order. New reservations check storage capacity, filters and reachable destination. Existing cargo is preserved. Focused economy validation pending.

## Hauler bag material progression

Profile → select a Hauler → Enhance bag or Upgrade material. Wood, Stone, Copper, Iron, Diamond and Heavensteel increase base trip capacity from 16 to 56; retained +0–10 rank adds 2 units each and Strength adds up to 4. Material upgrade costs 4 matching next-tier items; enhancement costs 2 current-tier items. Only unreserved main-depot stock is used, existing cargo is unchanged, and old saves retain rank. See [bag rules](docs/HAULER_BAG.md). Focused progression validation pending.

## Primary tool enhancement
Profile → Enhance upgrades the current material tool from +0 to +10 using unreserved matching materials. The cost grows from 1 to 4 units per rank; each rank shortens nominal work time by 2.5%, up to 25%. Requires an idle living worker and usable tool. No free repair; paid rank is lost on break or material change, retained for same-material exchange. Wood rank follows its existing shared starter pool and survives repair. Rank and next cost are shown and saved; existing saves default to +0. External glint rendering is not included. [Focused gameplay CI passed on `ad08084`](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46890674384).

## Advanced equipment and ores

Iron, Gold, Diamond and Heavensteel pickaxes, axes and mallets are selectable from Profile when their material is available. Each costs two refined units. Gold has the fastest base work time but low durability; durable progression continues from copper through iron, diamond and Heavensteel. Mining iron requires Copper or better (including Gold); diamond requires Iron/Diamond/Heavensteel; Heavensteel requires Diamond/Heavensteel. Production queues refine ore through the existing workshop. New worlds use generator V3 with additional deep ores; existing V1/V2 saves keep their original terrain. New ores currently reuse existing atlas tiles, so use Inspect to identify them. No new assets. Dedicated furnace, armor and enhancement visual integration remain pending. Combined gameplay validation pending, including the previous reserved-keyword fix.

## Colonist Development V3 — skills and attributes

Successful work earns XP in Mining (ore), Timber, Building (terrain clearing/building/crafting), Hauling (completed delivery) or Farming. Every 50 XP advances one level up to 20. Profile displays XP, completed jobs, individual trait and Strength, Agility, Endurance, Dexterity, Intelligence. Stats affect work duration, carry capacity, stamina cost, movement cadence (never faster than one cell per simulation tick), and XP gain. Skills and automatic maintenance preference persist in existing saves. Auto repair/replace is enabled by default and can be switched off per worker. Idle workers visit the main depot for repairs using 2 Wood or replacement of a previously selected paid tool using its normal material cost; a worn wood fallback works even without stock. Paid equipment is replaced after breaking, not repaired pre-break. New progression gameplay validation pending; storage [46862171650](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46862171650) PASS. Physical Android NOT RUN.

## Colonist Development V2 — first source milestone

Profile → Move to… → tap a safe top face; Stop move cancels only the manual route. Invalid destinations do not discard existing jobs and current deliveries must finish. Work zone selector limits new jobs to an optional fixed square around the worker; choose unrestricted or ±8/16/32 blocks, recenter when needed. Job reservations, safety rules and offline needs remain. Zone settings survive save/load, manual moves are transient. Mining/Timber/direct building use bounded priority/proximity selection; work faces the target. Baseline Godot [46761899183](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46761899183) and APK [46763363511](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46763363511) passed on 7eeab39. First Colonist V2 slice passed [focused gameplay 46773685303](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46773685303) (6/6), visual [46773543693](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46773543693) PASS. New route-recovery slice: interrupted mining/building/timber orders remain pending, other workers may take them, retry after 4 simulated seconds or terrain edit. Profile shows actual work progress and last interruption. New combined gameplay validation pending; physical Android NOT RUN.

## Current mining & construction milestone

Source now includes shaped selection, depth/level/stair/ramp/tunnel/layer mining, fill/floor/wall/hollow/pillar/stair construction, bounded work reach, saved pause/preference controls, blocked-work diagnostics and non-destructive underground cutaway. See [terrain controls](docs/SELECTION_CONTROLS.md). Combined validation required: prior run [46645212822](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46645212822) passed mining/depth checks but failed wood delivery; repair is in source. Android NOT RUN. Automatic scaffolding and translucent-wall rendering remain pending.

## Frontier UI V1

**Mobile HUD revision:** Colony, Stock, Select, Build and Menu are the main buttons. Select two corners, choose Mine or Place, adjust only that action’s settings, then Confirm. Cancel preview returns to normal without cancelling queued work. One-finger pan, two-finger orbit and pinch work independently of selection. Optional pivot, settings, stats and save are in Menu. Tap to inspect; double-tap a worker for their profile. [Controls guide](docs/SELECTION_CONTROLS.md). New device layout/touch QA NOT RUN.

Owner-approved 172-region original UI atlas now skins the work toolbar, menus, camera, worker/job, depth, zoom, save and new-world confirmation. The shared theme is in `assets/ui/frontier/`; future-screen assets do not imply playable features. Existing controls and simulation are retained. Pinned Godot CI PASS on `24d5eca`; Android layout/performance verification NOT RUN.

Frontier UI follow-up (`0bc78b5`): themed colonist profile with five live wellbeing bars, occupation icons, scrollable content and close/navigation controls. HUD shows gameplay totals by default; **Menu → Performance stats** reveals performance counters. Needs bars show actual stored values (higher hunger/thirst means greater need). Source changes and test coverage pushed; Latest pinned Godot CI PASS; Android layout/performance remain unverified.

## Editable colonist names

New colonists receive three distinct names from an original 120-name offline pool (`colony/colonist_names.gd`), chosen deterministically from the world seed. Open Profile, edit the name or tap the refresh icon for a suggestion, then tap Rename. Names accept 1–24 characters after trimming; empty/control-character names are rejected. Custom names can repeat, while numeric worker IDs, job assignments and simulation state remain unchanged. Rename attempts an immediate save; older version-1 saves without names use the seeded defaults. Regression coverage and latest pinned Godot CI PASS; physical Android verification pending.

## Mobile controls

Use **Work** for terrain and gathering orders, **Build** for blocks and blueprints,
**Colony** for people and alerts, **Stock** for supplies, and **Menu** for game
settings. To mine an area, choose **Work → Mine**, drag on the map or tap two
corners, and review the order before confirming. **More options** opens shape
and depth controls. **Back to map** closes a window or asks before discarding
an active preview.

## Farm animals

Open **Colony → Farming & animals → Toggle find farm animals**. An idle Farmer
can bring a nearby meadow hare to walkable space beside a farm plot. Crop jobs
take priority. The toggle and up to four settled hares are saved with the world.

## Land claims and first-person observer

Use **Menu → Land claims** for the current camera chunk. For a selection, open **More options → Work orders** in the area review and choose Claim or Unclaim. A claim is 16×16 blocks; max 64 chunks. Toggle borders to hide/show. Claims persist with the world; offline territory metadata does not restrict normal jobs. Menu → Camera → First person: select a living worker via People first, then drag to look; Exit first person restores orbit. Worker AI continues normally.

## Developer sandbox (debug builds only)

Tap **Menu → Debug sandbox → Start sandbox** to checkpoint the normal world and enable temporary developer controls. Add randomly named colonists with a selected occupation (up to 16 total), grant 100 each of dirt, stone, wood, copper, silver and gold, stress/restore living workers' needs, pause/resume, advance one 0.25 s simulation tick, or reveal performance statistics. Spawning uses bounded searches for loaded, free, standable cells near the stockpile. Normal save, autosave and New World are blocked while sandbox is active; **Discard sandbox & reload** returns to the checkpoint. Debug workers and injected resources are deliberately not persistent. Release builds and world smoke tests omit the Debug button. Source and regression checks PASS in latest pinned CI; physical Android validation pending.

## V9 World atmosphere

Original animated voxel sky backdrop with sun, moon, stars and stepped clouds. High/Custom fog includes dawn mist; Custom supports Clear/Rain/Snow/Storm with bounded local splash/snow cover and opt-in gentle lightning. Weather is cosmetic only; no persistent snow or thunder audio. See [visual QA](docs/VISUAL_QA.md). Automated and Android acceptance pending for this batch.

## Visual polish and graphics quality

Menu → **Graphics settings** offers Low, Medium (default), High and Custom with optional close-up relief, sun shadows, vegetation wind, shoreline foam, fog, bounded debris, and visual-only clear/rain/snow preview. Lighting uses warm dawn/dusk and day/night color changes. Mining cracks read actual work progress; successful block break/place and tree chop trigger capped visual debris, without extra collision or changes to mining/placement rules. User settings are separate from saved colony data. Expanded [Visual validation](docs/VISUAL_QA.md) covers isolated effects, screenshot comparisons, existing assets and frozen-world screenshots; prior run 46773543693 PASS, expanded run 46776789748 pending result at checkpoint. Android testing NOT RUN.

## Close-up terrain detail

Owner-requested visual refinement: the shared solid terrain shader retains soft distant mipmaps and adds close-up texel sharpening, restrained contrast and procedural fine grains to all current solid block types. Existing source atlas stays unchanged. Exposed natural terrain can have shallow faceted relief (maximum 64 extra triangles per chunk, only visible at zoom <=20). This relief has no collision or shadow casting; grid geometry, save IDs and mining/placement are unchanged. Oak uses shader grain only and water retains its separate smooth ripple material. Source/regression committed; rendered appearance, Godot and Android performance NOT RUN. No new APK.

## Current development focus

Owner-directed P0: reliable mining and terrain block placement. Exact depth/height, safe work access, clearance, queue lifecycle, material conservation, save/load and Android QA must be addressed before unrelated feature expansion. See [master plan priority gate](docs/GAME_MASTER_PLAN.md#owner-priority-override--2026-12-01-mining-and-block-placement-p0). Existing systems remain available.

## Mining floor clearance

Workers automatically step away from queued mining blocks beneath them, including a temporarily occupied next excavation layer that has not yet become an active designation. A bounded safe-floor search avoids occupied cells and other mining/woodcut work positions; mining prefers safe stands. Reservations are released through the existing managers, not cancelled. If no safe walkable exit exists, the block remains protected and the order stays pending. No teleporting or mining underneath living workers or trees. Regression coverage and pinned CI PASS; physical Android verification pending.

## Builder mining cadence

Builder non-ore breaking now takes 0.5 simulated seconds instead of 0.75, costs 1 stamina instead of 4, and clears the idle-search cooldown after successful breaks. Failed searches remain throttled; Miner timing/cost and existing protection rules unchanged. Focused low-stamina two-block regression (at most six 0.25s ticks between nearby completions) PASS on 31e5f7f; actual Android responsiveness NOT RUN.

## Construction clearance and one-block jumps

Area placement retains temporarily occupied block orders. Workers step or jump onto safe adjacent one-block ledges when clearing building sites; Builders prefer unmarked work stands and cannot place blocks through a worker. See [selection controls](docs/SELECTION_CONTROLS.md). Regression source committed; current Godot result and Android verification pending.

## Remote terrain placement

Builders and material Haulers can use a safe stand up to four horizontal blocks and four vertical levels from a terrain target when the extended reach corridor is clear. Furniture retains adjacent access. Placement still checks support, occupied cells and materials. See [controls](docs/SELECTION_CONTROLS.md). New regression source committed; Godot and device validation NOT RUN for this change.

## Construction material claims

Builders now claim one stored dirt per active placement job; competing workers cannot claim the same unit. The claim is released on cancellation, role change, invalid work or reset, and consumed only at successful placement. Saved stock includes reserved units and pending orders are reassigned on load. Wood delivery and placement are a newer prototype; broader multi-material construction and device validation remain pending.

## Multiple stockpiles — Storage V2

Storage Settings → Add satellite stockpile → tap reachable flat ground. Up to four satellite buffers (256 units each; prototype +512 expansion) accept material drops by filter and priority, with actual route-based hauling. Main depot remains the consumption point for food, water, building and crafting. To use satellite goods, choose that site and enable Send stored goods to main depot; Haulers physically transfer stock when main has capacity and accepts the item. Exporting sites stop taking new claims; existing deliveries complete. Remove only an empty site with no incoming/source claims. Satellite inventories and settings persist with legacy saves, cargo recovered once. General multi-source crafting and direct transfers remain pending. Economy validation pending; physical Android NOT RUN.

## Stockpile capacity and filters

Menu → Storage Settings shows stored, incoming and free units. The single depot starts at 1,024 units, accepts all or a selected item, and can expand by 512 units for free (provisional until storage buildings). Haulers claim available space before pickup and split oversized stacks; new filters do not delete stock or cancel existing deliveries. Capacity and filter persist in version-1 saves. Older saves and recovered carried items are not truncated. New regression and pinned CI PASS; physical testing pending. Multiple depots and broader blueprint delivery remain pending.

## Wooden voxel foundation

OAK_PLANK (terrain ID 11) is persisted separately from Wood item 100. The existing oak texture is reused in padded atlas slot 84; demolition returns 2 Wood and preserves the block if the drop registry is full. Pinned Godot 4.5.1 CI PASS on `8d5a320` for the voxel foundation. The newer Place selector, Hauler delivery and Builder construction passed pinned Godot 4.5.1 CI on `b8193ac`; device validation remains pending.

## Colony management and construction

The redesigned Frontier HUD separates the summary from contextual work controls. Menu → Colony management opens a 17-section management modal with real inventory, population, jobs, storage and needs summaries; unavailable gameplay actions are marked Planned. Wood placement uses two-tap confirmation, site/access feedback, queued order inspection, Hauler delivery and persistent Builder progress. The 4×4 house with 62 components (124 Wood), door, bed and staircase passed full Godot CI on `9596540`. Android QA remains open. See [Colony management](docs/UI_COLONY_MANAGEMENT.md) and [Frontier HUD](docs/UI_FRONTIER_HUD.md).

## Current development branch

**Active implementation:** [`game/colony-foundation`](https://github.com/joparoxxx/VOXHAVEN/tree/game/colony-foundation)

- `main` remains the protected project/reference entry point; gameplay changes are not merged there without owner approval.
- Historical branches, including `development` and `game/asset-integration`, are **not** the active development target.
- Continue from the actual branch HEAD and [agent checkpoint](docs/AGENT_STATE.md), not from an old chat report or a fixed commit SHA.
- The roadmap and approved design are in [docs/GAME_MASTER_PLAN.md](docs/GAME_MASTER_PLAN.md); separate asset refinement progress is in [docs/BLOCK_LIBRARY.md](docs/BLOCK_LIBRARY.md).

## Prototype snapshot from December 1, 2026

| Area | Implemented in source | Limitations / validation |
| --- | --- | --- |
| Procedural terrain | Deterministic seed, 16 × 16 horizontal chunks, six biome classifications, caves and ore distribution | Visual seams, biome balance, collision and mobile frame times still need runtime checks |
| World streaming | Exposed-face chunk meshes, collision, bounded chunk loading, background CPU mesh generation, terrain edits | Threading and rendering need full Godot / Android testing |
| Cube World art | 107 GLTF models and two atlas images; four humanoid character variants; softened Cube World pixel-textured blocks; scaled low-poly forest trees | Godot CI passed; device screenshot comparison remains pending |
| Colonists | Three workers; Profile shows needs/activity and assigns Miner, Timber, Hauler, Builder | Full needs recovery, richer AI and device layout pending |
| Mining and excavation | Unified Mine, area/depth, protected targets; Miner autonomously searches nearby reachable ores and Timber nearby trees; Builder digs marked non-ore terrain | Long-range/targeted discovery, ramps and device QA pending |
| Resources | Mining and tree chopping create distinct stone/block and wood resource records | Resource drops are still logical records rather than world item meshes |
| Hauling and storage | Fair rotating queue, occupied-stand avoidance, mixed-drop conservation, one relocatable stockpile | Single-depot capacity/filters implemented; multiple stockpiles and full inventory UI pending |
| Save/load | Seed, edits, mining/woodcut, excavation, stock, roles and queued dirt build orders | Explicit full colonist needs/progress persistence and physical upgrade pending |

These entries describe **prototype functionality**, supported by passing automated checks. CI validation does not substitute for Android device gameplay, touch controls, screenshots or performance testing.

## Development roadmap

Follow the [Phase 4 acceptance table](docs/GAME_MASTER_PLAN.md#phase-4--finish-the-existing-colony-loop-on-android) for implemented baselines, remaining work and tests. Phases 5–8 extend the existing settlement. Optional night survival shares the existing world and save. Phase 9 natural-language control remains deferred until the gameplay and device gates are met.

Optional owner-funded online AI configuration is documented in [AI_GATEWAY_SETUP.md](docs/AI_GATEWAY_SETUP.md); no gateway or provider integration is implemented and the offline runtime policy remains unchanged.

## Technology and architecture

| Component | Current target |
| --- | --- |
| Engine | Godot 4.5.1 |
| Scripting | GDScript |
| Renderer | Compatibility / `gl_compatibility` |
| Device | Android ARM64 |
| App ID | `com.urfavxbf.voxhaven` |
| World | Deterministic 16 × 16 horizontal chunks, bounded vertical height |
| Performance goal | 30 FPS initially; 60 FPS only after actual profiling |
| Online services | None required; no cloud AI, API key or mandatory network connection |

Core implementation is separated into:

- `world/` — terrain data, chunk meshing, streaming/view, visual decoration, atlas extraction and persistence.
- `colony/` — colonist state, pathfinding, decision-making, mining jobs and resource logistics.
- `core/` and `scenes/` — asset registry and representative model/scene validation.
- `tests/` — deterministic simulation, data, asset and scene checks.
- `assets/` — third-party source models, catalog and attribution.
- `.github/workflows/` — Godot validation and on-demand Android debug APK export.

## Run locally

Clone **the active development branch**, not `main`:

```bash
git clone --branch game/colony-foundation https://github.com/joparoxxx/VOXHAVEN.git
cd VOXHAVEN
```

Use Godot **4.5.1** to open `project.godot` and allow imports to finish. The main scene is `world/world_view.tscn`; an asset lab is also included for model checks.

Import and run the code-level checks with an installed `godot` executable:

```bash
godot --headless --editor --path . --import
godot --headless --path . --script res://tests/voxel_world_test.gd
godot --headless --path . --script res://tests/world_save_test.gd
godot --headless --path . --script res://tests/colony_ai_test.gd
godot --headless --path . --script res://tests/mining_jobs_test.gd
godot --headless --path . --script res://tests/resource_logistics_test.gd
godot --headless --path . --script res://tests/woodcut_stockpile_test.gd
godot --headless --path . --script res://tests/stockpile_view_test.gd
godot --headless --path . --script res://tests/role_and_mine_tool_test.gd
```

These are commands to **run**, not claims that the latest commit has passed them. The full [Godot validation workflow](.github/workflows/godot-validation.yml) also checks registry, mesh generation, decoration, Cube World textures, character animation imports and a rendered world smoke scene.

### Prototype controls

- **Mine:** tap a solid block (or left-click with a mouse) to designate it for autonomous mining; tap again to cancel a designation.
- **Place:** choose Dirt (1 Dirt) or Wood (2 Wood), tap a cell to preview it, then tap the same cell again to queue. Green shows a valid site with a nearby Builder route, yellow warns about missing roles or a route not found within the search limit, and red shows a blocked site and its reason. Wood can attach to a solid side for anchored roof blocks; Dirt still requires support below. Wood requires a Hauler and a Builder. Tap a queued target to cancel it; Cancel clears an unsubmitted preview. Inspect a queued site to see its material, worker or blocked status. House shell previews and queues a 4x4 floor, walls, open doorway, roof and exterior block staircase for 120 Wood; a functional door and bed are not yet included. Select the full area and Cancel to remove pending shell orders.
- **Chop:** tap the ground directly beneath a Cube World tree to mark/unmark a woodcutting job. Colonists navigate, chop, produce wood, and autonomously haul it.
- **Stockpile:** tap walkable ground to place or relocate the visible storage area (the existing stock moves with it in this prototype). Colonists carry drops here; the crate label shows total stock and wood count.
- **Save:** write terrain edits, mining/woodcut tasks, harvested trees, stockpile location and stored/unhauled items to local user storage.
- **Camera:** one-finger drag pans and two-finger drag rotates in either Camera mode. Pinch changes zoom. Camera ON reserves taps for setting the pivot; OFF permits work-tool taps. Fixed rotate/follow buttons remain removed.
- **Camera tools:** Tools → Center Colony moves the camera pivot to the living colonists without following them. Tools → Camera Speed cycles 0.5×, 1× and 1.5× for orbit and pan and saves the setting separately from the world. Tools → Reset Camera returns to the starting view. Interrupted gestures are cleared when the app loses focus or pauses.
- **Modes:** Pan is the default. Mine and Select turn Camera OFF automatically; the active work button is highlighted. Tap Select, tap two visible block corners, choose Mine or Place, adjust depth or height/material, then Confirm. Tap Select again to disable it, discard only the preview and return to Pan. Desktop mouse drag selection remains available. After the first corner, Mine waits for the second corner.
- **Clear Selection** removes only the current area preview, leaving submitted work orders intact. The status shows selection size, depth and the 64-column limit. After a two-finger gesture, drag the remaining finger to pan; releasing it cannot issue a work order.
- **Colonists:** open **Profile** to browse colonists, inspect needs/activity and assign Miner, Timber, Builder or Hauler; use the simulation-speed button to pause or accelerate time.

The 2026-11-30 owner-directed touch changes are committed; revised regression tests and physical Android device testing remain unverified for this revision.


For rectangular **Area** selections larger than the active queue, confirm once to stage batches. Fill, Floor, Excavate, Level and Layer modes add work as slots open. The remaining batches are session-only and can be cancelled under **Colony → Work orders**. Active orders still use the existing save. For horizontal placement, choose **Build → Place block on a face**, select Wood, tap the exposed side, and confirm the adjacent preview.

### Restored gravity, safe mining and 3D-viewer camera

- **Gravity restored:** colonists fall to the next standable lower block if terrain disappears beneath them, with cached support probes and interpolated falling animations.
- **Prevent unsafe mines:** living colonists and standing trees protect all blocks below their vertical column. The Mine command checks protection when creating, reserving and completing work; unsafe jobs remain pending instead of deleting the floor.
- **3D-viewer Camera ON/OFF:** one-finger pan, two-finger orbit and pinch zoom in both modes. Camera ON sets the pivot on tap; OFF allows gameplay tools. No follow button.
- **Original streaming unchanged:** horizontal chunks remain 16×16, zoom-based loading/unloading radius 2–4.
- **Saved data performance fix:** the renderer caches a read-only snapshot of world edits across chunk meshes, rebuilding that snapshot only when terrain actually changes. Previously, all saved edits were duplicated for every queued chunk, potentially expensive on older saves.
- **Save recovery:** Tools → **New World (Backup)** asks for confirmation, archives the old `world.json` inside app storage and restarts fresh. It never silently clears the player's save. Legacy version-1 saves still load, and invalid saves cannot be auto-overwritten.

### Idle FPS diagnostics

The HUD shows **FPS, Chunks, Queue, Mesh, Gravity/s and AI/s**. A busy mesh queue may indicate rendering work; high gravity/AI readings indicate simulation work. The actual idle FPS impact needs testing with both the old save and a fresh world on the same phone.

### Water blocks (static lakes)

VOXHAVEN now includes **Water** as block ID 10 (appended after Gold, preserving all existing block IDs). Low terrain below water level **Y=22** fills with still water. Its blue semi-transparent mesh is generated alongside the 16×16 terrain chunk in one background worker pass, but is rendered separately **without collision**. The shoreline and exposed solid faces remain visible.

- **Tools → Place Water** places a water voxel on a solid surface for testing or building.
- Water is not mineable or haulable. Colonists cannot path through water or treat it as solid walking support.
- Existing version-1 saves remain compatible. Manually placed water blocks use the existing `edits` persistence format.
- This is a first static-water implementation: **no flowing water, swimming, drinking, water collection or fluid propagation yet**. Those systems remain future roadmap work. The 16×16 chunk size and zoom-based loading/unloading settings are unchanged.

## Compact tools and single Mine workflow

The Android Frontier HUD separates the top resource/time summary from the bottom Colony, Stock, Select, Build and Menu toolbar. The selection toolbar replaces the main toolbar after two corners; depth appears only for Mine, and height/material only for Place. Confirm submits; Cancel preview returns to normal without cancelling queued orders. Secondary actions are in Menu. The edge-docked panels and wrapping rows are intended to preserve the central world view; physical Android layout QA is pending.

- **Mine** is the only resource work order: tap exposed terrain to excavate the block or the chosen depth (1–8). Tap the ground supporting a standing Cube World tree to designate **woodcutting instead**. Tap again to cancel that one order.
- Mining job searches rotate through pending targets so unreachable jobs do not permanently hide later reachable ones. Cancelling a reserved mining job stops its assigned route, and temporarily worker-blocked saved orders remain pending until safe. Tapping an existing excavation column again cancels that column's excavation request.
- Colonists briefly yield when another worker blocks their route, then try a bounded alternate path around living workers. In a head-on encounter one yields while the other detours. If no route exists, the reservation is released and the order remains pending for a later retry.
- Hauling searches rotate through pending drops, and different resource types sharing a drop location are kept separate. When the bounded drop registry is full, mining waits instead of destroying a block without preserving its resource.
- **Select** uses two ground taps (or desktop mouse drag) to outline up to 64 columns. Choose **Mine**, set depth, then Confirm to automatically designate mining on suitable columns and chopping on standing trees in the area. Blocks under **living colonists or standing trees** are never mined. Once a tree is cut or a colonist moves away, the block can be designated again. Any already-queued job rechecks protection before mining.
- Selection is a preview while the colony continues working. Mine adds new columns; columns already in the queue retain their existing depth. Assigned jobs can finish when a new higher area is added; new assignments prefer higher blocks. Clear Selection removes only the preview.
- The three in-game colonists start as **Miner, Timber (Woodcutter), Hauler**. Open **Profile**, browse with the arrows and choose a job, including Builder. Timber retains the `Woodcutter` save ID. Miner searches nearby for reachable copper, silver and gold; Timber searches nearby for trees; Builder digs marked non-ore terrain and places queued dirt; Hauler delivers drops. Search and placement are bounded prototypes, not global resource discovery or full construction. A role change releases its reservation and preserves carried resources. Each worker is limited to one active job at a time.
- Worker roles, excavation requests, felling history, mine/chop orders, stockpile and terrain remain locally saveable. Old saves without a worker-roles field get the default roles.
- This is a prototype: if no walkable path exists, deep excavations can remain blocked until an access/ramp system is implemented. Godot CI and physical Android UX are tracked separately.

## Continuous colonist movement (development)

The colony now advances one navigable cell every 0.25 simulation seconds instead of one cell per second, with matching render interpolation and eased facing. Miners play their available Punch clip during a 0.75-second work phase, and carriers use the existing Walk_Hold animation. The simulation remains deterministic, offline, grid-based and collision-aware, with brief yielding when another colonist occupies the next cell. These changes are committed for validation and Android visual review; they do not alter the imported humanoid GLTF models.

## CI and Android APK

[GitHub Actions](https://github.com/joparoxxx/VOXHAVEN/actions) contains two separate workflows:

1. **Godot validation** — automatically runs on selected gameplay/asset/test changes to `game/colony-foundation`; imports assets and executes scene/data/AI tests. [View workflow runs](https://github.com/joparoxxx/VOXHAVEN/actions/workflows/godot-validation.yml).
2. **Android prototype APK** — manually dispatched debug export using Godot 4.5.1 and Android ARM64. [View APK runs](https://github.com/joparoxxx/VOXHAVEN/actions/workflows/android-build.yml).

**Validation snapshot (November 28, 2026):** Godot validation for `83cc578` (unified Mine, job roles, protected roots) passed [run #46152304537](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46152304537): assets, terrain, mining/hauling, woodcutting, excavation depth, role persistence and rendered smoke tests. Android ARM64 debug export passed [run #46152358440](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46152358440) on `caf5396`, which changes only the APK workflow trigger after the validated gameplay commit. The debug artifact is `voxhaven-android-debug`. Physical device behavior and performance remain unverified.

For a trustworthy release candidate, require passing Godot imports/tests for the exact commit, a successful Android debug export for that same commit, verified artifact availability, and separate physical-device performance/interaction testing.

## Design, assets and contribution rules

The approved direction is an offline humanoid colony simulator—not the older Cubot/battery-based concept. The included Cube World subset contains **107 GLTF models plus `Atlas.png` and `Blocks_PixelArt.png`**. Gameplay terrain now uses the original BL-R4 512×512 runtime atlas: four deterministic texture variants for each of six terrain materials, with the existing BL3 ores preserved. Static water now has a shared BL-R5 world-space ripple shader and shoreline tint, without fluid simulation. The texture assignment is visual-only and stable across chunk boundaries. The approved soft shader (linear mipmap, muted saturation/contrast) remains in use. Cube World source textures are retained. BL-R4/R5 Godot validation passed on f4bff43; BL-R6.1 Godot validation passed on 3ecb1b3. BL-R6.2 extends the tree library to ten procedural species (76–140 triangles, one shared atlas/material), with six forest visuals and four species reserved for future biomes. Placement and Cube World fallback remain unchanged. BL-R6.2 Godot and Block Factory validation passed on e079016. BL-R6.3 adds 19 small decorative vegetation assets, with up to six deterministic placements batched into one shadowless mesh per eligible chunk. BL-R6.3 Godot and Block Factory validation passed on 13b19a8. BL-R7.1 adds 160 visual-only construction/structure IDs, 11 mesh templates and 20 refined materials in a 256×256 atlas. Asset lab supports `--architecture`; no new construction gameplay or persisted block IDs. BL-R7.1 Godot validation passed on 1fed93d. BL-R7.2 adds 150 functional/decorative visual IDs using 14 source geometry templates and a 26-tile padded atlas, including six accent materials. The asset lab supports `--props`; no gameplay behavior or persisted IDs are added. BL-R7.2 Godot and Block Factory validation passed on d3912b0. BL-R8.1 batches repeated trees by species per chunk with MultiMesh, preserving the original placement and shared meshes. Optional `--individual-trees` restores individual tree visuals for comparison. BL-R8.1 Godot validation passed on 7656146. BL-R8.2 shares one architecture/props material and atlas, caches up to 19 decoded plant templates and exposes engine rendering counters in the HUD. BL-R8.2 Godot validation passed on cf6c5f8. BL-R9 adds cross-library ID/resource auditing and uses the refined crate in the stockpile with the old visual fallback. BL-R9 Godot validation passed on c208616. BL-R10 Android QA workflow exports the debug APK with SHA-256/commit metadata and verifies signature, package and ARM64 ABI. Android QA export passed on 0e3572c (run 46333766427); the later f40fc81 build passed run 46345322975; physical-device validation remains pending. The CL1 character integration candidate selects 11 original mobile-optimized GLBs by worker role/activity, with the four Cube World scenes retained as fallback. CL1 Godot validation passed; physical Android testing is pending; see [CL1 integration](docs/CL1_INTEGRATION.md). The repository's wider asset catalog reports **1,183 registered legacy model paths (471 GLB, 712 glTF)**, plus 310 separate refined architecture/prop visual IDs; counts include variants and animation assets and do not indicate unique designs.

See [assets/ASSET_CATALOG.txt](assets/ASSET_CATALOG.txt) and [assets/CREDITS.md](assets/CREDITS.md) for provenance and credits. Retain bundled third-party licensing files. Asset licenses do not automatically license the complete game.

Anyone continuing development should read [AGENTS.md](AGENTS.md), [the autonomous development skill](.agents/skills/voxhaven-development/SKILL.md), [the current checkpoint](docs/AGENT_STATE.md) and [the master plan](docs/GAME_MASTER_PLAN.md). Work **only in `game/colony-foundation`**, preserve unrelated changes, validate actual outcomes, and do not merge to `main` or publish a release without explicit owner authorization.

### Colony management interface shell

Use **Colony** in the top HUD to open the 17-section management menu. Live colonist, work-order, stock/reservation, storage, construction, needs, simulation and settings summaries reuse existing data. Available buttons route to existing tools/dialogs; planned farming, production, equipment, research, trade, events and other backend-dependent controls are disabled and labeled Planned. See [UI scope and QA](docs/UI_COLONY_MANAGEMENT.md). This is not implementation of the future gameplay systems. Exact-revision Godot and Android QA pending.
