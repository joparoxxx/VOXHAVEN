# Voxhaven — Master game plan

Current approved design; implementation and balance remain unverified. Historical robot plans are preserved in Git history, not active requirements.

## Current approved direction — 2026-11-26
Voxhaven is a fully offline Minecraft-inspired 3D colony simulator for Android. KayKit humanoid characters replace Cubots as the primary colonists; exact character selection follows rig and animation tests. Preserve legacy branches and plans for reference, but do not treat robot batteries, charging, robot manufacturing or mechanical slots as current requirements. No Gemini, cloud AI, API keys, external LLM or mandatory network service. Use Godot 4 and local deterministic simulation.

### Living colony AI
- Perception: bounded spatial queries and event-driven awareness.
- Memory: bounded local records of locations, events, relationships and task outcomes; persist relevant records.
- Personality and needs: hunger, thirst, stamina, health, happiness, traits, preferences, skills, experience, goals and relationships.
- Utility AI: score feasible goals from needs, danger, personality and colony priorities; use hysteresis and emergency overrides.
- GOAP: bounded planning for multi-step goals; reserve resources and jobs, replan on invalidation, avoid infinite retries.
- Behavior trees and state machines: execute movement, gathering, hauling, crafting, construction, eating, resting and combat with explicit failure/cancellation handling.
- Local navigation: chunk-aware A* or suitable Godot navigation, invalidate routes after terrain edits, stagger path requests.
- Procedural dialogue and skill progression: local templates and gameplay rules, not an LLM.
- Performance: stagger decision ticks, cap planning work, simplify distant agents, keep simulation independent of rendering. Profile on Android before increasing population.

### Gameplay and assets
Start with a proposed three colonists and storage area in a safe seeded world. Assign mining and woodcutting, haul resources, build a house, then expand to farming, crafting, survival, exploration and technology. Replace battery-centric needs with biological needs. Adapt equipment to humanoid rigs (head, body, primary tool, secondary tool, footwear and backpack proposed); retain offline crafting, rarity and enhancement concepts subject to balance. Fantasy Town and Furniture Bits are initial building candidates; Space Base and Factory Kit are later technology candidates. Exact asset mapping remains pending audit. Do not generate new GLBs yet.

### Current asset inventory
Commit 90e266103900ee7bdb2942d49d154896eb26a517 uploaded 485 additional model files: Mini-Game Variety 134, Adventurers 39, Character Animations 16, Furniture 53, Skeletons 19, Space Base 57, Fantasy Town 167. Total 1,076 GLB/glTF files across 14 packs, approximately 50 MB on disk. User's Termux import reported zero dependency errors and included CC0 license checks. These counts include animation files and are not necessarily unique meshes. This is a historical inventory snapshot; the later catalog audit counted 1,183 distinct legacy paths (471 GLB, 712 glTF) plus 310 refined visual IDs. Godot import and representative rig tests passed on the asset baseline; physical-device performance remains unverified. 45 standalone models and Holiday Bits remain local/pending provenance or license verification.

### Implementation order (supersedes historical roadmap)
1. Create a clean Godot 4 project from main on a development branch. Audit the asset catalog only; do not reuse legacy project code, scenes, UI, AI or build configuration.
2. Create data-driven asset registry and Godot smoke scene; validate representative terrain, humanoid rigs, animation clips, tools and buildings, materials, scale and pivots.
3. Implement deterministic voxel chunks, block registry, edits, collision, navigation invalidation and save/load tests.
4. Implement small offline colony vertical slice: three colonists, job reservations, utility selection, bounded planning and execution, mining/woodcutting, hauling and storage.
5. Add construction and needs, then farming, crafting, equipment, relationships, exploration and progression incrementally.
6. Test headless logic, smoke scenes, Android build and physical-device performance separately. Initial target 30 FPS; 60 FPS optional subject to profiling. No implementation or test success claims without evidence.

### Clean-slate development decision (owner approved)
Start a new Godot 4 project from main. Do not migrate or reuse any legacy Godot source, scenes, project settings, UI, AI, persistence or robot mechanics from stable/debug-85 or other old branches. Preserve those branches untouched as historical archives. Reuse only the approved asset library, asset catalog, credits/licenses and current game design documentation. This decision supersedes every earlier instruction to audit or reuse legacy code. Build fresh tests and Android configuration. No new GLB generation at this stage.

## Current progress — 2026-11-30

Audit 2026-12-01: source `0be57c5`, latest runtime `31e5f7f`. [Latest Godot validation 46576309969](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46576309969): focused mining refinement and excavation depth PASS, full CI FAIL in World persistence test group because the house integration stalls at 43/62 components (Hauler and Builder both yielding on narrow stairs, 32 Wood remains). Later colony regression group skipped. Last full PASS: `b675fd4`, [46570407772](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46570407772), including the 60-component shell within 4,000 simulation steps. Latest [Android APK run 46551120058](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46551120058) PASS on `dd55236`; [artifact 15440378422](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46551120058/artifacts/15440378422) present/unexpired at audit. APK predates construction preview, house/furniture and Builder pace changes. Latest-runtime APK and physical Android QA: NOT RUN.

| Approved implementation order | Current status | Remaining |
| --- | --- | --- |
| 1. Clean Godot project | Implemented | Maintain active development branch |
| 2. Asset registry and smoke scene | Implemented; automated validation PASS | License review, device appearance |
| 3. Deterministic chunks, edits, collision, persistence | Prototype implemented; baseline tests PASS | Device save upgrade and frame-time checks |
| 4. Small offline colony vertical slice | In progress: 4.0–4.2 baseline, 4J jobs/profile, 4.3 partial ledger, 4.4 single-depot capacity/filter/claims CI PASS | Device QA, multiple depots, full ledger UI, resource targets and broader AI |
| 5. Construction and needs; farming, crafting, equipment, relationships, exploration, progression | 4.5 partial: wood delivery/build/preview and 60-component shell PASS on earlier revisions; door/bed integration FAIL at 43/62 | Resolve narrow-passage deadlock, verify complete house and persistence; later systems pending |
| 6. Logic, rendering, Android and physical testing | Latest Godot CI FAIL; last full PASS b675fd4; older UI/wood APK PASS dd55236 | Fix house regression, then full CI and newer export; device QA open |

**Current position:** Phase 4.5 / 4B-04 house integration. Wooden material delivery, placement, progress persistence, preview/Inspect, anchored roof and build-site clearance are implemented and passed prior pinned CI. The 4×4 shell passed at 60 components; newer door/bed variant queues 62 components costing 124 Wood but stalls at 43/62. Do not mark house complete. Colony management modal has 17 categories with live supported values/actions and disabled Planned placeholders. Phase 4.4 single-depot baseline is verified; multiple depots remain open. Builder pace improvement passed focused CI; physical responsiveness unverified. No overall completion percentage inferred.

### Next execution and acceptance gates

**Implementation follow-up (2026-12-01):** deterministic staircase passage handoff committed in `d6cdf82`, with focused single-width staircase regression in `371031f`. Exact-head CI is not yet verified; the last established full-suite result remains FAIL on `31e5f7f`. The original 62-component house, 4,000-step integration bound, resource conservation and entrance/roof access remain mandatory acceptance gates. See `docs/AGENT_STATE.md` for the next validation action.

- Latest Godot CI FAIL on 31e5f7f; focused Builder pace and mining/depth regressions PASS; prior 60-component shell full CI PASS on b675fd4. Resolve the narrow staircase deadlock: inspect both workers' routes, yield timers and reservations; implement a deterministic passage handoff without teleportation, resource loss, or weakening the 4,000-step test. Verify 62 components, door/bed persistence, entrance/roof access and full pinned CI, then Android QA when requested.
- Retain verified storage, material claims and two-order delivery batching. Test the available dd55236 APK for UI and wooden construction without erasing saves; do not treat it as a house/furniture build. No new GLB.
- Risk: source `colony/colonist_state.gd` still increases hunger and thirst and damages health at maximum need. Recovery is not established by this audit; farming/food/drinking remain pending. Explicit needs persistence is absent from the inspected world save API. Verify recovery and actual simulation scheduling before changing survival rules; do not make new lethal state persistent or increase pressure without a playable remedy.
- Route design through `.agents/skills/gameplay-design/SKILL.md` and implementation through `voxhaven-development`. Preserve 16×16 chunks, streaming policy, existing save IDs and owner approval boundaries.

## Official branding
Game title: Voxhaven. Repository: joparoxxx/VOXHAVEN. Proposed Android application ID: com.urfavxbf.voxhaven. AI architecture name: Living Colony Engine. Tagline: Build a world. Grow a civilization. Historical Cubyte references refer to this same project before rebranding. Trademark availability has not been verified.

## Approved procedural voxel world and terrain
Use Minecraft-inspired deterministic seed-based procedural generation, not a prebuilt map. Voxhaven is a colony management game: autonomous colonists mine, haul, excavate, level terrain, build roads and factories. Use Godot FastNoiseLite for elevation, temperature, moisture, cave and ore fields; generate contiguous biomes and deposits using world coordinates. Start in a safe accessible grassland with reachable resources. Use 16×16 horizontal chunks with bounded vertical sections, streaming and background data generation; apply mesh/physics updates safely on the main thread. Render exposed faces in chunk meshes (greedy meshing where compatible with texture UVs), not one node per block. Use MultiMesh for suitable decorations, shared materials, chunk-local collision and navigation, and rebuild affected chunks and neighbors after edits. Preserve seed, generator version and modified blocks in local saves. Keep offscreen simulation bounded and profile on Android.

### Existing block inventory (40 models)
Source: assets/ASSET_CATALOG.txt and assets/library/KayKit_BlockBits_1.0_FREE; all names below are .gltf files.
- Natural terrain (18): grass, dirt, dirt_with_grass, dirt_with_snow, grass_with_snow, gravel, gravel_with_grass, gravel_with_snow, sand_A, sand_B, sand_with_grass, sand_with_snow, snow, stone, stone_dark, tree, tree_with_snow, wood.
- Mineral deposits (3): stone_with_copper, stone_with_silver, stone_with_gold.
- Liquids (2): water, lava.
- Construction (4): bricks_A, bricks_B, glass, metal.
- Industrial (12): colored_block_blue/green/red/yellow, decorative_block_blue/green/red/yellow, striped_block_blue/green/red/yellow.
- Development (1): prototype (testing and placement previews).
Use a stable block ID registry with properties for solidity, mining hardness, required tool, drops, hazard and rendering. Inspect actual geometry, scale, pivots, textures and licenses before integration. Trees may be separate decorations rather than solid terrain cubes.

### Biomes and underground
Six approved biome directions: grasslands (grass/dirt), forest (grass/tree/wood), desert (sand variants), frozen lands (snow and snowy variants), rocky mountains (stone/gravel), volcanic lands (dark stone/lava). Water for lakes and rivers; blend boundaries using available mixed blocks. Underground layers: surface, soil, stone, deep dark stone; caves and clustered ore deposits. Proposed progression: copper common, silver uncommon, gold rare, with harder/deeper deposits requiring upgraded tools. Exact depths, rarity and hardness remain provisional. Iron, titanium, coal and energy crystal lack dedicated terrain ore models; reuse existing stone geometry with material variations after inspection, without generating new GLBs at this stage. Existing iron resource models can represent drops. Liquid flow is not required for the initial prototype.

### Gameplay and acceptance
Mining removes blocks and yields physical resources through inventory transactions; colonists reserve jobs, navigate to reachable faces, haul drops, and update paths after terrain edits. Construction places blocks with occupancy and support checks as appropriate. Use existing KayKit Resource Bits and RPG Tools Bits for drops and equipment, Kenney Factory Kit for production lines. Test deterministic seeds, chunk seams, ore distribution, safe spawn, mining/placement, save/load round trips, collision and navigation invalidation, and mobile frame time/memory. Implement a small playable graybox before expanding world size. Integrate terrain foundation before construction and exploration roadmap stages.


## Block library expansion roadmap — 2026-11-29
See [Master Block Library](BLOCK_LIBRARY.md) for the detailed catalog, block states, asset standards and acceptance gates. The expansion list below remains the broader gameplay/content target, not the refined visual inventory. See the separate BL-R refinement progress in [BLOCK_LIBRARY.md](BLOCK_LIBRARY.md). Existing assets must be audited and reused first; no new GLB generation is authorized by this documentation update.

- [ ] BL1 — World foundation (~60 assets): terrain, water, vegetation, basic ores; prioritize existing water asset integration and registry validation.
- [ ] BL2 — Construction (~100): planks, bricks, walls, stairs, slabs, doors, windows, roofs.
- [ ] BL3 — Colony and survival (~80): farming, crafting, storage, workstations and processing.
- [ ] BL4 — Biome expansion (~100): desert, jungle, swamp, snow, mountains and underground.
- [ ] BL5 — Decoration and advanced systems (~160): furniture, ruins, machinery, lighting and special structures.

Planning target: approximately 500 base assets, excluding state/color variants. Integrate incrementally alongside the existing implementation order; preserve 16×16 horizontal chunks, chunk meshing, offline simulation and Android performance gates. Validate licensing, visual consistency, collisions, stable IDs, save compatibility and physical-device performance before marking milestones complete. Initial 30 FPS target; 60 FPS stretch.


---

## Gameplay systems expansion roadmap — 2026-11-30

Owner-requested continuation of the existing roadmap, covering functions, player tools and world events. This is a development backlog, not implementation evidence. Preserve Phase 4.0–4.9 and the existing implementation order. Phase 5 onward elaborates the previously approved long-term direction. Combat, irreversible loss, fluid simulation, diplomacy and other major new mechanics are planning candidates requiring explicit implementation approval.

### Design references

Use mechanical lessons only; create original rules, code, visuals, UI, balance and event text.

| Reference | Design lesson |
| --- | --- |
| [Going Medieval](https://store.steampowered.com/app/1029780/) | Multi-level excavation, reachable work faces, building orders, priorities and layer views |
| [Stonehearth](https://store.steampowered.com/app/253250/) | Autonomous workers, job selection, construction, settlement growth and encounters |
| [RimWorld](https://store.steampowered.com/app/294100/) | Job reservations, stockpiles, needs, alerts and condition-aware events |
| [Colony Survival](https://store.steampowered.com/app/366090/) | Voxel economy, professions, production chains and technology |
| [Timberborn](https://store.steampowered.com/app/1062090/) | Water availability, irrigation, drought and resilient infrastructure |
| [Dwarf Fortress](https://store.steampowered.com/app/975370/) | Underground access, work orders and resource accounting |
| [The Bonfire 2](https://store.steampowered.com/app/1155880/) | Compact worker management, day/night choices and trade |
| [Oxygen Not Included](https://store.steampowered.com/app/457140/) | Priority tools, diagnostic overlays and actionable alerts |
| Townsmen | Mobile-first controls, production, seasonal economy |
| [Kingdoms and Castles](https://store.steampowered.com/app/569480/) | Settlement growth, winter preparation and optional defense |

### Execution contract

- Work only on `game/colony-foundation`. Read AGENTS.md, README, AGENT_STATE and relevant skills/source/tests at each handoff. Use existing implementations first; no duplicate scheduler, input router, save system or asset registry.
- Core loop: inspect world → designate → reserve work → gather → haul/store → build → satisfy needs → produce → expand → respond to events.
- Offline Godot 4.5.1 / GDScript, Android ARM64, Compatibility renderer; preserve 16×16 horizontal chunks and current zoom streaming policy. No per-block terrain nodes, full-world scans per frame, unlimited path searches or external AI.
- Keep stable IDs append-only; maintain old saves, original assets and attribution. Reuse cataloged assets; no new GLB without owner approval. Terrain water and visual-only props are not automatically gameplay systems.
- Priorities: P0 foundation/reliability; P1 core playable loop; P2 expansion; P3 optional advanced systems. Complete dependency gates before starting their consumers. All unchecked items are pending acceptance, not necessarily absent from code. Existing implementations receive regression coverage rather than rewrites.
- Each task must define data/state transitions, touch flow, failure recovery, tuning, persistence and workload bounds. Add deterministic regression coverage and integrate it in existing CI. Mark source implementation, Godot CI, Android APK and device verification separately. No merge to main or release without approval.

### Current implementation and acceptance matrix (audit 2026-11-30)

Status reconciled against source and tests at `0be57c5`. **Implemented baseline / CI PASS** means the current slice exists and the automated suite passed on a specified earlier runtime (latest full PASS `b675fd4`); latest runtime `31e5f7f` is FAIL (focused mining PASS), not that every acceptance requirement is closed. **Partial** means some requested functionality exists. **Pending** means the new system is not present in inspected runtime modules. Keep checkboxes open until all acceptance requirements pass.

| Roadmap ID | Source / automated status | Remaining acceptance |
| --- | --- | --- |
| 4.0 | Implemented baseline / CI PASS: seeded terrain, six biomes, caves/ores, 16×16 chunks, streaming/collision, static water ID 10, refined atlas/vegetation, CL1 characters and fallback | Android visual consistency, memory/frame pacing and old-save performance |
| 4R-01 | Implemented baseline / CI PASS: one-finger pan, two-finger orbit/pinch, Camera switch, center/reset/speed, Frontier UI | Physical gestures/layout/focus-loss QA |
| 4R-02 | Partial / CI PASS: Select toggle, two corner taps/desktop drag, depth 1–8, 64-column cap, independent preview clearing, concurrent orders | Arbitrary add/remove selection, richer invalid/protected feedback, device QA |
| 4R-03 | Partial / CI PASS: top-down staging, worker/tree protection, safe-floor clearance for occupied final/next-layer blocks, bounded 96-cell search | Ramp/stair access, blocked-depth feedback, physical multi-worker QA |
| 4R-04 | Partial / previous CI PASS; latest house integration FAIL: both workers yield at narrow staircase, bounded passing-route attempt insufficient | Deterministic passage handoff, route/reservation diagnostics, full regression and physical traffic QA |
| 4R-05 | Partial / CI PASS: four selectable roles, one active job, exclusive job claims, bounded rotating scans, role-change cleanup | Player priorities, detailed idle reasons and unified inspector |
| 4J-01 | Implemented profile baseline / CI PASS: four occupations, five wellbeing bars, editable names and seeded 120-name pool, old-save defaults | Physical keyboard/layout and save upgrade |
| 4J-02 | Partial / CI PASS: automatic nearby reachable copper/silver/gold and tree searches; ore radius 4 and vertical radius 4, eight columns per search, tree candidates capped | Long-range discovery, specific resource targets, work zones, depletion feedback |
| 4J-03 | Partial / focused mining CI PASS: faster Builder non-ore breaks, lower stamina cost, immediate next-job eligibility; Dirt/Wood placement and Hauler delivery passed earlier CI | Physical pace, house traffic and full latest-runtime CI |
| 4R-06 | Latest Godot FAIL 31e5f7f; focused mining PASS; last full PASS b675fd4; APK PASS dd55236 | House regression, exact-runtime APK, physical install/upgrade/touch/FPS |
| 4L-01 (4.3) | Partial / prior CI PASS: stored/reserved/available inventory summary in colony modal, wood escrow and progress persistence, conservation | Full transaction history, broader consumers and current integrated regression |
| 4L-02 (4.4) | Partial / CI PASS: 1024-unit single depot, all/single-item filter, free +512 expansion, persisted settings and non-destructive old-save overflow | Multiple zones, paid storage construction, device QA |
| 4L-03 (4.4) | Partial / prior CI PASS: incoming claims, split pickup, tracked Wood delivery, bounded two-order construction batches | Narrow passage handoff, multiple destinations, device QA |
| 4.5 / 4B | Partial: Dirt/Wood placement, preview, Inspect, delivery, cancellation/refunds and persistence pass earlier CI; 60-component shell PASS b675fd4; door/bed unit PASS but integrated 62-component house FAIL | Resolve staircase deadlock, furniture lifecycle/access, house acceptance and later rest integration |
| 4.6 / 4T | Pending | Functional equipment/tool registry and modifiers; assets/animations are not equipment gameplay |
| 4.7 / 4N | Partial needs prototype only; farming/drinking/recovery pending | Existing hunger/thirst damage needs recovery; food/water collection, rest/health, explicit needs save state |
| 4.8 / 4D | Pending clock/day-night; existing simulation speed and elapsed ticks are foundations | Persisted day/time, lighting and schedules |
| 4.9 / 4W | Pending | Bounded passive wildlife and interactions |
| 5–8 | Pending expansion systems | Production, rooms, progression, environment, events, exploration, trade and research; approval gates unchanged |

Evidence: `world/world_view.gd`, `world/world_save.gd`, `colony/colony_simulation.gd`, `navigation.gd`, `work_orders.gd`, `dig_planner.gd`, `mining_jobs.gd`, `resource_logistics.gd`, `resource_types.gd`, `colonist_state.gd`, `decision.gd`; regression tests `controls_test.gd`, `camera_controls_test.gd`, `selection_concurrency_test.gd`, `mining_refinement_test.gd`, `colonist_path_avoidance_test.gd` plus existing logistics/roles/save/terrain tests in pinned CI. New source: `colony/builder_jobs.gd`, `colony/resource_discovery.gd`, `world/colonist_profile.gd`; new tests: `builder_jobs_test.gd`, `worker_jobs_test.gd`, `colonist_profile_test.gd`, `hauling_queue_test.gd`, `resource_conservation_test.gd`, all in passing pinned CI. Full equipment, farming, clock, wildlife, crafting and event director remain pending. Visual architecture and prop libraries are not functional substitutes. Static water is not drinking; simulation speed is not a world clock.

Asset progress remains in BLOCK_LIBRARY: BL-R1–R9 visual scope implemented with automated baseline; BL-R8 physical performance and BL-R10 current Android/device gate open. Frontier UI, editable names and debug sandbox automated regressions PASS; Android layout/touch NOT RUN. No overall completion percentage inferred.

### Phase 4 — complete the existing colony vertical slice (P0/P1)

#### 4.0–4.2R — foundation, controls, excavation and worker reliability (P0)

Owner feedback 2026-11-30: camera and selection usability is a blocking P0 device issue. Revised gesture mapping and Select toggle (runtime `93bafda`, regression `a5d14cb`) are covered by passing latest CI; physical usability remains unverified.

Existing baseline includes deterministic terrain, unified Mine, Select/depth, role-specific workers, bounded alternate routes and camera switch. These are acceptance refinements, not new phases or a reset.

- [ ] **4R-01 Input and camera:** [IMPLEMENTED BASELINE / CI PASS; device gate open] owner-directed mobile controls: one-finger pan and two-finger rotation/pinch in both modes; Camera ON permits pivot taps and OFF permits work taps. UI captures input first; no pinch, orbit, focus loss or stale touch may create orders. Preserve Center Colony, camera speed and Reset Camera. Test rapid mode changes, rotation/pan, multitouch and app resume on actual Android.
- [ ] **4R-02 Selection and order ownership:** [PARTIAL / CI PASS baseline] preview two touch corners (desktop drag retained), Select ON/OFF toggle, selected columns, depth 1–8, valid/protected targets and existing cap (64 columns). Unified Mine auto-resolves dig/mine/chop; adding an area during active work must not erase or duplicate existing jobs. Clear preview separately from cancelling submitted orders; cancellation releases only affected reservations. Show explicit blocked/invalid feedback.
- [ ] **4R-03 Excavation access:** [PARTIAL / CI PASS baseline] top-down staging; higher eligible work preferred, already assigned jobs may finish; never mine beneath living workers or standing trees. Target a reachable adjacent stand cell; revalidate before commit. Show inaccessible depth and ramp/stair access suggestions. Floor/layer view follows only after reliable picking/occlusion tests.
- [ ] **4R-04 Navigation and traffic:** [PARTIAL / CI PASS baseline] preserve existing bounded A* and yield/detour logic. Replan on relevant terrain edit or persistent blockage, not each frame. Stable worker-ID tie-break, short occupancy reservations and retry backoff prevent head-on oscillation. In genuinely impassable corridors yield/backtrack when safe, otherwise release job and retry later. Test crossing paths, head-on corridor, occupied destination, blocked alternate route, terrain edits and chunk boundary; no overlap, teleport or permanently retained reservation.
- [ ] **4R-05 Jobs and priorities:** [PARTIAL / CI PASS baseline] one occupation and at most one active job per worker. Explicit states pending/reserved/moving/working/completing/blocked/cancelled. Role eligibility, safety and feasibility before scoring; stable tie-break and fair rotating scans. Add low/normal/high designation priorities and inspectable idle reasons without preempting valid active work arbitrarily. Role change/cancel/load releases claims and reconciles carried resources.
- [ ] **4J-01 Colonist profile and occupations:** [IMPLEMENTED PROTOTYPE / CI PASS; device QA pending] Profiles inspect needs/activity and assign Miner, Timber, Builder or Hauler. Timber keeps the existing `Woodcutter` save ID; Generalist remains legacy compatibility only. Verify job changes, save upgrades and mobile layout.
- [ ] **4J-02 Miner and Timber autonomy:** [PARTIAL PROTOTYPE / CI PASS] Miner incrementally searches a nearby 9×9 area and ±4 vertical cells for reachable ore; Timber checks bounded nearby chunks for trees. Explicit marked jobs remain supported. Broader exploration, player-controlled work zones, exhausted-resource feedback and Android profiling remain pending.
- [ ] **4J-03 Builder and Hauler:** [PARTIAL / focused mining CI PASS; previous construction CI PASS] Builder non-ore breaking now takes 0.5 simulated seconds instead of 0.75, costs 1 stamina instead of 4, and clears the idle-search cooldown after successful breaks. Failed searches remain throttled; Miner timing/cost and existing protection rules unchanged. Focused low-stamina two-block regression (at most six 0.25s ticks between nearby completions) PASS on 31e5f7f; actual Android responsiveness NOT RUN. Dirt/Wood construction, material claims and delivery exist; finish house traffic, comprehensive lifecycle and physical QA.
- [ ] **4R-06 Device/save gate:** [Latest full CI FAIL; prior APK PASS; device NOT RUN] use verified dd55236 APK for its supported UI/construction scope. Latest 31e5f7f APK NOT RUN. Test existing save first, then New World (Backup), compare mining cadence, traffic, camera, frame pacing, streaming and save/resume. No save wiping or chunk policy change.

Exit: existing control, mining, pathfinding, role, save and rendering tests pass; actual Android gestures and performance documented separately. Any missing device evidence remains NOT RUN.

#### 4.3–4.4 — inventory, hauling and storage (P0/P1)

Current baseline: logical drops, resource counts and autonomous hauling to one visible stockpile. Single-depot capacity/filter/expansion implemented and CI PASS; physical acceptance and multiple depots remain open.

- [ ] **4L-01 Inventory ledger:** [PARTIAL / earlier baseline CI PASS; stock claims CI PASS] Builder now reserves stock at assignment and releases or consumes its own claim; reserved stock remains included in totals and transient claims rebuild after reload. data-driven item IDs, quantities, available/reserved/in-transit/consumed accounting; transaction boundaries at gather, pickup, delivery and use. No accidental duplication or loss during cancellation, role change, interruption or reload. Show resource totals and unhauled amounts. Physical item presentation may use pooled existing assets; simulation must not depend on mesh.
- [ ] **4L-02 Stockpile capacity:** [PARTIAL / CI PASS single-depot baseline] 1024 starting units, free +512 expansion via Storage Settings (provisional until construction), all or single-resource filter for new deliveries, existing stock preserved. define slots or unit capacity, accepted resource filters, reachable delivery cells, full-storage feedback and safe overflow policy. First close the single-stockpile acceptance; then allow multiple zones/containers with nearest feasible delivery, filter priority and relocation/removal without deleting inventory.
- [ ] **4L-03 Hauling scheduler:** [PARTIAL / CI PASS single-depot baseline] Incoming units claimed before pickup; split oversized stacks, preserve accepted in-flight claims across filter changes and release on cancellation. exclusive pickup and delivery reservation, bounded searches, retry if destination becomes full/unreachable, return or drop carried stock on failure. Hauler remains a distinct occupation. Persist enough state to recover transactions safely without duplicating reservations.

Exit: mine/chop → pickup → deliver → inspect; tests for full/filtered storage, two workers racing, cancelled pickup, changed depot, reload mid-haul and resource conservation.

#### 4.5 — construction and blueprints (P1, next gameplay milestone after prerequisites)

- [ ] **4B-01 First blueprint:** [DIRT + WOOD PREVIEW/DELIVERY PROTOTYPE / preview and inspect feedback CI PASS; device and lifecycle verification pending] extend existing BuilderJobs; choose one existing cataloged wood structure (e.g. floor/wall segment); define exact recipe and build time as provisional tuning before implementation. Build tool previews footprint, rotation, support, access and material availability. Designation is not completed geometry.
- [ ] **4B-02 Construction lifecycle:** [PARTIAL / wood delivery and progress CI PASS; physical QA pending] dirt orders and wood planned → waiting stock → reserved delivery → delivered → builder working → completed are implemented; continue validating edge cases. Preserve existing Builder occupation with one active job; material claim is atomic, hauling deposits to blueprint, consume once on completion. Revalidate support, occupancy and target version; update affected mesh/collision/navigation only.
- [ ] **4B-03 Cancel/repair/remove:** [PARTIAL / wood delivery and progress CI PASS; physical QA pending] cancellations release wood reservations and return delivered materials, including full-stock cases; extend lifecycle coverage and specify any intentional salvage loss from completed demolition. Block unsafe demolition under workers/trees; no automatic structural collapse yet. Persist blueprint IDs, positions, costs, delivered quantities and progress; restore safely.
- [ ] **4B-04 House slice:** [PARTIAL / 60-component shell PASS b675fd4; 62-component house FAIL 31e5f7f] 4×4 shell has floor, walls, flat roof and external staircase; latest source adds door and bed with persistence, removal and Wood recovery. Latest integrated test stalls at 43/62 due to both workers yielding on narrow stairs. Resolve the narrow staircase deadlock: inspect both workers' routes, yield timers and reservations; implement a deterministic passage handoff without teleportation, resource loss, or weakening the 4,000-step test. Verify 62 components, door/bed persistence, entrance/roof access and full pinned CI, then Android QA when requested. Rest/health connection belongs to 4.7; advanced rooms, copy/paste and multi-floor tools remain pending.

#### 4B-01 implementation specification — first wooden building block (prepared 2026-11-30)

Status: wood terrain, tracked Hauler delivery, Builder placement, bounded access preview and side-supported wood for anchored roofs are implemented as a prototype; access and anchored wood CI PASS; idle build-site clearance CI PASS. Pinned Godot 4.5.1 CI passed on the delivery flow; physical testing and remaining lifecycle cases are pending.

- Goal: one placeable full-cell wood building element, using the existing original `oak_plank_block` appearance from `world/architecture_data.gd` / `architecture_visual_library.gd`. A full voxel has no meaningful rotation; defer slabs/stairs/walls with non-cubic geometry until their collision/navigation rules are ready. No new GLB, third-party assets, or per-block scene nodes.
- Provisional tuning: 2 stored Wood (existing item 100) per block, 1.5 simulated seconds of Builder work at 1x; retain 64 queued build orders, 8-order scan and existing bounded navigation. Do not change dirt cost (1) or speed (0.75 s). Verify resource bootstrap from normal Timber → Hauler → stockpile.
- Terrain/persistence: append a new persisted block ID after WATER (10), never change old IDs. Keep wood resource ID 100 distinct from the placed block ID. Audit every block bounds check (world.set_block, save loader, atlas, mesh, mining/drop resource validation, inspection, navigation) before introducing the ID. Reuse existing oak plank pixels in unused terrain-atlas tiles with padding and existing mipmap policy; validate texels, seams, UVs, and atlas lookup keys. Do not use the architecture library's separate mesh for each voxel.
- Commands: keep existing Place dirt behavior; add a material selection for the current Place tool, show cost and available Wood, tap supported empty cell to queue, show a queued ghost and clear waiting/blocked reason. Tap queued cell again or use Cancel to remove it. No camera/selection gesture changes.
- Lifecycle: queued → waiting stock → reserve materials once → material delivery to target → Builder work → completed. Extend the current BuilderJobs and ResourceLogistics rather than introducing a parallel job scheduler. Builder/Hauler roles remain distinct. Treat delivery as a tracked transfer of reserved stock, not an extra resource grant. No resource deduction on a mere designation. At completion, consume exactly the recipe, commit terrain once and update existing chunk mesh/collision/navigation. Distinguish delivered quantities from reserved and in-transit amounts to avoid double spending. Persist delivered quantities if implemented; restore queued orders without stale worker/path claims. On cancel or invalid target, release undelivered stock and return delivered stock without silent deletion, including full stockpile cases (preserve recoverable drops or an explicit overflow record). Revalidate support, living worker occupancy, trees and depot footprint at assignment and completion. Do not mine a supporting block underneath a worker or tree.
- Demolition accounting: define a reclaim mapping for a built wooden block before enabling mining it (initial proposal: return 2 Wood, exactly matching recipe; do not add an unintended second output). Use existing drop registry conservation path; leave terrain unchanged if a drop cannot be registered. No structural-collapse mechanic.
- Validation: new tests must cover 0/1/2 Wood, two orders competing for one recipe, assignment and cancellation, material delivery and cancellation, role changes, invalid site/support, blocked route, reload before and after delivery, full depot refunds, build→mine conservation, old version-1 saves, new ID/atlas lookup, chunk remesh/collision and existing dirt tests. Physical QA remains separate. Start with deterministic small flat-world fixtures; use existing Godot validation workflow and do not weaken existing P0 tests.

Implementation gate: tracked wood delivery/progress, preview, anchored roof and build-site clearance passed prior pinned CI. House shell and bounded two-order deliveries PASS on b675fd4; door/bed integrated variant FAIL on 31e5f7f. Current priority is the passage regression, not additional gameplay.

Exit: starting colony gathers materials and constructs one structure through real jobs; insufficient materials, occupied tile, cancellation at every stage, reload mid-build and route invalidation pass; visual asset availability is not completion.

#### 4.6 — equipment and tools (P1)

- [ ] **4T-01 Tool/equipment registry:** hand/primary tool first; resource hardness, role compatibility, tool requirement and work-time modifiers. Bootstrap starting tools so new worlds cannot deadlock. Inspect/equip via Worker panel, reuse approved models and animations.
- [ ] **4T-02 Progression:** pickaxe, axe and basic building tool; introduce improved tools only when production chain exists. Durability and repair are optional later tuning; if introduced, provide repair/replacement before tools can permanently block jobs. Store stable item/equipment IDs and test missing tool, tool replacement, invalid old-save IDs and reservation cleanup.

Exit: correct tool enables work, wrong/missing tool gives actionable reason, upgraded tool effect is measurable, save round trip succeeds.

#### 4.7 — food, farming, drinking and needs (P1)

- [ ] **4N-01 Recovery first:** [PARTIAL needs prototype; recovery pending] audit existing hunger/thirst damage, update cadence and save state. Introduce accessible starting food/water, eating, drinking and resting actions, warnings and grace. Do not increase damage or persist lethal state before recovery is proven; permanent death remains separate approval.
- [ ] **4N-02 Farm zone:** valid soil and reachable plots; farmer occupation; prepare → sow → grow → harvest → haul → store → eat. Use deterministic growth ticks, cap active plots and support cancellation/blocked harvest. Starter seeds and recipe prevent bootstrap lock. Add only basic crops initially.
- [ ] **4N-03 Water loop:** existing water ID 10 is static, non-solid and not currently drinkable. Define safe shore collection spot, container or storage, hauling and consumption. Water availability affects needs only once the loop works. No fluid propagation required.
- [ ] **4N-04 Rest and health:** accessible bed/rest spot, stamina recovery, visible needs and work interruption/resume. Health recovery with bounded rates and reachable care supplies. Persist needs, health and relevant activity safely with defaults for old saves.
- [ ] **4N-05 Balance:** simulate starting three colonists at 1×, travel/wait/haul time, low resources and one unavailable worker. Record net food/water per day, time to warning, recovery margin and achievable player response. Centralize provisional tuning; no unavoidable starvation on safe starting seed.

Exit: gathering/farming and water supply sustain a small colony; need interrupts return work safely; storage/consumption ledger reconciles; warning and recovery tests pass.

#### 4.8 — time, day/night and scheduling (P1)

- [ ] **4D-01 World clock:** [PENDING clock; simulation speed exists] fixed-step simulated time with pause/1×/speed controls; persist day and time. Rendering light transitions separate from simulation. Pause freezes jobs, crop and event timers; no unlimited catch-up after app resume.
- [ ] **4D-02 Work/rest scheduling:** simple time-of-day preference and safe rest; player can inspect schedule, workers can finish atomic action before transitioning. No mandatory night danger yet.
- [ ] **4D-03 HUD:** day/time indicator, basic alerts and daylight readability; low-cost lighting compatible with Android. Test save/load at midnight, speed changes and pause consistency.

#### 4.9 — wildlife and animals (P1/P2)

- [ ] **4W-01 Passive wildlife:** one original/approved existing animal species, bounded population, simple wander/flee behavior and chunk-local spawn/despawn; deterministic identity, no population explosion.
- [ ] **4W-02 Animal interaction:** peaceful observation and optional gathering/husbandry design; introduce food, enclosure or hunting only with explicit rules and nonlethal fallback where appropriate. No hostile wildlife or lethal combat in this first slice.

Exit: stable spawn/save behavior, navigation separation from workers, bounded AI cost, no duplication across streaming.

### Phase 5 — production, construction expansion and living colonists (P2)

Dependencies: complete Phase 4 core loop and relevant validation gates.

- [ ] **5.1 Crafting workstations:** recipe registry (input/output IDs, quantities, work time, occupation, tool), craft queue and repeat/until-stock target; reserve materials, deliver, process, output and haul. First wood processing recipe, then stone and metal chain; avoid circular recipes. Tests for insufficient stock, full output, cancel and reload.
- [ ] **5.2 Building systems:** construction categories, roofs/doors/windows/stairs, furniture, rooms, storage buildings, repair and safe demolition; multi-level floor view, copy blueprint and material substitution only after support and transactions are stable. No unsupported structural physics by default.
- [ ] **5.3 Economy panel:** production/consumption per simulated day, available/reserved/in-transit totals, bottleneck alerts and storage filters. No external currency or monetization needed; player can trace source to consumer.
- [ ] **5.4 Colonist progression:** names, traits, preferences, skill XP based on completed work, role-specific levels with capped modifiers. Relationships and short local-template interactions at bounded intervals; happiness signals rather than expensive continuous social simulation. Persist relevant memories with explicit caps.
- [ ] **5.5 Settlement growth:** propose housing/food/water capacity check and newcomer choice; recruit only with sufficient support or player consent. Start with measured small population and increase cap only after Android profiling. Avoid forced population growth and irreversible expulsion.

Exit: complete gather → craft → build → consume cycle and a sustainable expanding settlement; deterministic economy and persistence tests.

### Phase 6 — environment and water management (P2)

Dependencies: water collection, farm and time loops working.

- [ ] **6.1 Weather:** clear/cloudy/rain as original low-cost visual and logical states; local deterministic schedule, transitions, optional effects on crops and collection. No expensive full-world particles or lighting rebuilds.
- [ ] **6.2 Seasons:** season length and forecast shown in HUD; crop growth and water availability modifiers, clear preparation windows and storage remedies. Verify a full deterministic seasonal cycle, speed/pause and reload.
- [ ] **6.3 Irrigation:** begin with bounded farm moisture based on nearby water/irrigation source and simple channels; no block-by-block fluid updates every frame. Define dry fallback and resource costs. Dams, reservoirs and true fluid propagation are separate approval/profiling candidates; preserve existing static-water saves.
- [ ] **6.4 Biomes and exploration access:** expand use of existing desert/snow/mountain/volcanic vegetation and deposits; deterministic cave access and rare resources, safe spawn and readable region transitions. Hazards remain nonlethal or informational until appropriate remedies are approved.

Exit: weather/season changes are understandable, farming responds predictably, water and environment persist, chunk performance does not regress.

### Phase 7 — dynamic events and optional survival pressure (P2/P3)

Dependencies: construction, recoverable needs, day/night, stable saves and relevant environment systems. Event director is original, local and deterministic; never call cloud services.

- [ ] **7.1 Event framework:** data definitions contain stable ID, category, prerequisites, weight, severity, warning duration, cooldown, active duration, effects, resolution and recovery. Seeded RNG state persists; evaluate at bounded simulation intervals, not each frame. States eligible → forecast → offered/active → resolved → cooldown; no duplicate rewards/effects on load.
- [ ] **7.2 Positive/neutral events:** newcomer request, traveling visitor (trade unlocked in Phase 8), abundant harvest, resource discovery, animal migration, festival. Gate by systems available; player may accept/decline where relevant, no unusable rewards.
- [ ] **7.3 Environmental challenges:** dry spell, heavy rain, cold/heat period, crop shortage; first use warning and reversible resource/growth modifiers. Flood, wildfire, disease and structural collapse require corresponding validated prevention/recovery systems and owner approval for destructive effects.
- [ ] **7.4 Director fairness:** read colony population, stock, health, capacity, season and recent events. Provisional starting policy: grace period at least 3 simulated days; one major challenge at a time; at least 2 simulated days recovery between challenges; no severe event while basic needs are unrecoverable. Centralize and balance values at 1×; offer calm/normal tuning only after tested.
- [ ] **7.5 Event UI:** forecast, reason, impact, suggested response, inspect/location shortcut, dismiss or acknowledge, history. Pause option for critical notices; no forced camera movement. Keep event notifications distinct from tool selection feedback.
- [ ] **7.6 Optional defense proposal — implementation approval required:** only after recovery and housing work. Start with one enemy, warning, small capped encounters, retreat/guard and repair, peaceful mode. Specify health, pathfinding, damage, recovery, save state and no-path behavior. No raids, monsters, permanent death, bosses or structural destruction added automatically. Expand only after owner approval and mobile tests.

Exit: same seed/state yields same events, eligibility and cooldown respected, events can be resolved, pause/speed/reload safe, no unavoidable failure, measured event processing bounded.

### Phase 8 — exploration, trading, research and long-term progression (P3)

- [ ] **8.1 Exploration:** local discovery map, points of interest, reachable ruins/caves and resource surveys; distinguish known from unexplored; keep expedition simulation bounded. Return path and reward ledger; no automatic new GLBs.
- [ ] **8.2 Trading:** visiting merchant and local trade ledger; explicit offer, stock reservation, accept/cancel and atomic exchange. Prevent duplicate trade on reload and trading reserved resources. First bartering, optional currency later.
- [ ] **8.3 Research:** small dependency-based technology tree with meaningful unlocks (better tools, production, storage, irrigation); reachable bootstrap, clear costs and prerequisites; no pay-to-progress. Stable unlock IDs and old-save defaults.
- [ ] **8.4 Optional diplomacy/quests:** owner approval before faction conflicts, alliance or faction simulation. Begin with local template requests, explicit success/failure conditions and recoverable rewards. No persistent external service.
- [ ] **8.5 Advanced industry:** only after core crafting and research; introduce one workshop/production line at a time, defined throughput, storage and bottleneck; defer electricity, automation networks and factories until a profiled need exists.

Exit: player can progress from first house to a self-sustaining settlement, unlock improvements and choose longer-term goals without losing offline functionality.

### Player tool roadmap (touch-first contract)

Keep current toolbar and Frontier UI; reuse assets. Future categories are logical groupings, not an instruction to replace working controls or expose unusable buttons.

| Tool / category | Required behavior | Dependency |
| --- | --- | --- |
| Mine (existing) | Unified dig/mine/chop, single and area orders, depth, protected targets, progress/cancel | 4R |
| Select (existing) | Toggle ON/OFF; two touch corners or desktop drag, preview bounds/depth, add/remove selection pending, clear preview independent of queue | 4R |
| Priority / order inspector | Low/normal/high, pending/assigned/blocked states, cancel selected order only | 4R |
| Camera (existing) | One finger pan; two fingers rotate/pinch; ON pivot taps, OFF work taps; center, reset, persisted speed; camera gestures never issue orders | 4R |
| Profile (existing) | Browse colonists, needs/activity, four selectable jobs; detailed idle reasons, carried resources and skills pending | 4R–5.4 |
| Stockpile / Zone | Placement, capacity/filter, allowed resources; later farm, restricted zones | 4L, 4.7 |
| Place / Build | Existing queued dirt placement/cancel; pending category, costs, ghost, rotation, building blueprints, demolish/repair/copy | 4.5, 5.2 |
| Inspect / overlays | Block info, accessible path, blocked targets, job/resource overlay; floor/layer view | 4R, 4.5 |
| Time / alerts | Pause/speed, day/time, forecast, actionable notices, event log | 4.8, 7 |
| Colony / economy | Inventory, production, needs, professions and settlement statistics | 4L–5 |
| Research / trade / explore | Contextual panels, only enabled when playable | 8 |

Interaction rule: one active world tool at a time; explicit preview versus committed orders, valid/invalid markers and accessible explanation. UI > multi-touch camera > world gesture. Preserve jobs across menu changes. Prefer existing theme/atlas and compact secondary Tools menu; do not add separate Dig/Chop buttons or follow toggle. Test reachability, readable labels, touch targets and layout on Android.

### Cross-phase verification and performance gates

- Unit/data: deterministic seeds, stable IDs, queue fairness, exclusive reservations, transaction conservation, state transitions, migration defaults and failure recovery.
- Integration: starting three workers complete Mine → Haul → Build → Eat/Drink/Rest → Produce, with overlapping selection, blocked paths, insufficient stock, cancellation and reload mid-task. Assert no missing resources or stranded claims.
- Rendering: existing import/smoke checks, chunk neighbor invalidation, texture/asset validation; use shared materials/atlas, batching and existing animation clips. Physical visuals and UI tested separately.
- Workload: fixed-step simulation; stagger AI/needs/events, cap job/path searches per tick and use backoff; no per-frame global scan. Reuse cached chunk data and dirty-region invalidation. Cap spawned wildlife, particles, active blueprints and visible markers based on profiling. Document caps and worst-case scenarios per slice.
- Android: baseline 30 FPS target (60 stretch), record device/model, build SHA, seed/save, population, FPS/frame-time distribution, mesh queue, AI/s, draw calls and memory during comparable idle, mining, building, camera movement, streaming and resume. Suggested initial soak: 10 minutes active + 5 minutes idle; tune population benchmark only after measured baseline. No unmeasured FPS claim.
- Persistence: preserve block IDs, schema compatibility and invalid-save protection; verify old save and backup fresh-world independently. Record saved RNG/clock, queues, material claims, worker state and events as each system lands. No destructive reset as a routine fix.
- Delivery: Godot pinned CI on gameplay revision, exact-commit Android export and available artifact, physical checks marked PASS/FAIL/NOT RUN, documentation and checkpoint updated. Release/license verification remains separate.

### Optional online AI track — configuration only

See [AI_GATEWAY_SETUP.md](AI_GATEWAY_SETUP.md). Owner-funded, no player-facing credits or keys; gateway/provider routing and local fallback are documented only. The offline-only runtime policy in AGENTS.md remains in force until explicitly amended. No API credentials, gateway deployment, cloud command interpreter or connectivity tests are verified. Pending approval/dependencies: secure rotated server-side secrets, authentication, global cost limits, allowlisted commands and offline fallback. Nearby ore/tree discovery and Builder dirt jobs are local simulation, not an LLM integration; target-stock orders and full house blueprints remain pending.

### Immediate execution queue and handoff

1. Latest Godot FAIL on 31e5f7f (46576309969); focused mining/depth PASS; last full PASS b675fd4. Resolve the narrow staircase deadlock: inspect both workers' routes, yield timers and reservations; implement a deterministic passage handoff without teleportation, resource loss, or weakening the 4,000-step test. Verify 62 components, door/bed persistence, entrance/roof access and full pinned CI, then Android QA when requested.
2. Preserve verified 4.3/4.4 single-depot capacity, filter, incoming and stock claims; full ledger UI and multiple stockpiles remain future acceptance work.
3. After full house CI passes, finish remaining 4B-01/02/03/04 lifecycle and device acceptance. Preserve working delivery, preview and shell systems; do not restart them from scratch.
4. Continue 4.6 equipment, 4.7 recoverable needs/farm/water, 4.8 time and 4.9 wildlife in existing order.
5. Advance Phase 5–8 one complete vertical slice at a time after dependency gates. Major optional mechanics remain gated by owner approval. Record each completed ID, commit, test evidence, remaining blocker and exact next task in AGENT_STATE; do not estimate completion percentages from unchecked items.

Status at reconciliation: documentation only; delivered baselines and verified CI are identified in the current implementation matrix; unchecked items retain outstanding acceptance work. No new game code, assets, GLBs, APK, save migration, branch merge or release is implied by this roadmap.
