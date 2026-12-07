# Voxhaven — Master game plan

## 2026-12-05 — Owner-approved land claim and observer camera slice

Offline territory designation by chunk, persistent claims, unclaim and external border visualization. No multiplayer permission system or work restriction. First-person observer follows selected colonist without taking over movement/AI; look and exit controls. Preserve performance fixes, offline save and existing jobs. Full validation and device test required.

## 2026-12-05 — Owner stability-first priority

Defer multiplayer, networking, accounts and hosting. Keep the existing offline colony loop; prioritize frame-time spikes, reliability, saves and physical Android acceptance before new gameplay expansion. Full validation per development batch; performance claims require on-device measurements.

2026-12-07 checkpoint. Terrain collision preparation and colonist job pathfinding have desktop benchmark results in AGENT_STATE.md. Physical ARM64 frame-time acceptance remains open for streaming, voxel edits and concurrent jobs.

## 2026-12-05 — Owner-approved terrain visual direction

Unified original voxel surface language across the existing 14 runtime block types. Visible brown earth under irregular grass cover, stepped shallow geometry, restrained material-specific color clusters, distinct ore inclusions and consistent construction/water appearance. Presentation only: preserve generation, IDs, collision, save and navigation. Full validation after integration; inspect resulting Godot preview and profile on Android.

## 2026-12-04 — Owner-approved character art direction

Rustic stylized voxel: chunky clean color blocks, restrained natural colors, diverse skin/hair/beard silhouettes, matte material and recognizable workwear. Preserve animated CL1 rigs, tools and job logic; generate identity deterministically from existing colonist ID (no save migration). Character-only presentation pass; no new GLBs or gameplay. Inspect actual in-engine previews before visual acceptance. Wider asset redesign is not part of this batch.

## 2026-12-04 — Owner UI usability pass

Full Godot 47328459613 PASS before presentation changes. Reduce mobile scrolling and clutter without removing features: grouped colony navigation (all 17 sections), four visible actions per page, separate live data and optional guide, no inactive feature buttons; five profile tabs with fixed worker selector, grouped HUD menus and direct Haven access, pinned chat composer. UI layout regression and screenshot evidence in Visual validation; physical Android usability/keyboard acceptance remains open. Preserve current camera/Select, work-order APIs, offline and save contracts. No new gameplay or assets.

## 2026-12-04 — Phase 9 Haven Intelligence offline first slice

Phase 8 focused economy 47320664445 PASS on bd76abd. Owner explicitly requests Phase 9 implementation. Preserve prior Android/RTS gates and offline runtime policy. Do not claim previous phases fully accepted.

- 9.1/9.2: strict local versioned command grammar and validation, Tagalog/English/Taglish stock target (1–1000 available main-depot Wood), query, increase target, pause/resume/cancel. One objective with stable ID, persisted target/state/cursor, deterministic 10s planning, bounded four tree route probes, max four pending tree orders before waiting. Actual storage/claims and existing WoodcutJobs/hauling, no stock grants, role overrides or arbitrary commands. Existing job and cargo commitments retained on cancellation. Existing autonomous jobs remain unchanged; exact harvest quantity not guaranteed.
- 9.3: modal Haven Intelligence chat via Colony Overview, strict preview/confirm, live progress/blockers, capped session transcript (not saved), no camera tap-through. No automatic command execution on text submission.
- 9.4: cloud gateway NOT IMPLEMENTED; owner online-policy amendment, credential rotation and secure deployment still required. No API calls/keys in game.
- 9.5/9.6: first Wood objective only; bounded local scan and contextual increase previous target (e.g. dagdagan mo pa ng dalawa). Copper, housing, multi-objective planning, selected entities, other intents and richer continuity pending. Cancel stops additional planning; existing orders remain manually cancellable using existing tool.
- 9.7: parser, malformed input, duplicate objective, saved pause/resume, reserved stock, actual tree designation and cancellation fixtures registered in economy/all/full. Focused economy 47325155959 FAIL on acadd0b (14/15 suites); fixed global hyphen normalization that accepted negative quantities, require digits-only counts and strict integer schema version. Expanded regression cases; corrected economy CI pending. End-to-end physical harvest/haul roundtrip, Android interaction and broader tests remain open. No full Godot or APK requested.

## 2026-12-04 — Phase 8 local progression first vertical slice

Phase 7 focused economy 47317652278 PASS on ea9cae8; remaining combat/physical gates are unchanged. Owner requests Phase 8. Preserve world, jobs, offline operation and existing IDs.

- 8.1: single healthy idle selected colonist round-trip survey from near depot to one of four nearby reachable surface points; normal move/reservation safety, cancel and no-path recovery, saved expedition resumes only by explicit player request. Record last 16 completed surveys with biome/surface/day only after return. No free items, new map or unexplored terrain mutation. Full discovery-map overlay, ruin/cave expeditions and distant parties remain open.
- 8.2: one explicit local depot barter per simulated day after a returned survey (4 unreserved Wood for 2 Dressed Stone). Reserve/consume at commit, respect storage filter and incoming capacity; same-day duplicate guard persisted. Decline by leaving offer unused; no physical merchant, currency or traveling NPC yet. Barter imports excluded from production totals.
- 8.3: two stable local unlocks: 4 Planks for irrigation methods after farm designation, then 4 Dressed Stone for workshop methods after workshop designation; both require completed survey. +5 percentage points to irrigated growth and 10% shorter existing workshop processing, respectively. Exact one-time costs, prerequisite checks and persisted unlocks. Provisional balance; no existing consumer disabled.
- 8.4 diplomacy/quests deferred behind explicit design approval.
- 8.5 existing workshop throughput improvement only; new industrial lines, factories and electricity remain deferred.
- Register settlement_progression_test in economy/all/full. Focused economy 47320664445 PASS on bd76abd; no full Godot explicitly requested for that batch. Phase 8 partial pending device acceptance and remaining content. Phase 9 remains deferred, no AI/combat or map reset.

## 2026-12-04 — Phase 7 event director first vertical slice

Phase 6 full Godot 47314985074 PASS on 9cc84f5. Preserve later CL1 presentation work and world identity.

- 7.1/7.2/7.3: deterministic bounded event director, forecast → offered/active → resolved → cooldown, two opt-in supply opportunities and two mild environmental challenges. Actual crop/collection multipliers only; no free stock, destructive terrain effects, recruitment or NPC rewards. Save current event, sequence, deadlines and last 12 transitions in existing production snapshot.
- 7.4: three-day grace from activation, two-day cooldown, one event at a time, 10s evaluation interval; Normal explicitly enables nonlethal challenges, Calm default opportunities only. Challenges require farm and shore, living workers, available food/water ≥ two per worker, and health/need thresholds; resolve early when safety fails. Provisional multipliers and timings.
- 7.5: Events & alerts summary with forecast, remaining time, impact, advice, history, accept/decline, acknowledge, mode toggle, pause and center settlement. No forced camera or pause.
- 7.6/RTS: night-only Walker combat and defenses remain deferred behind existing physical Android and recovery/housing acceptance gates. No zombie spawn, attacks, structure damage, new units or map changes in this batch. Direction unchanged; no stages. Remaining 7.2 visitors/newcomers/trade/other events depend on later approved systems.
- Added event_director_test to economy/all and full Godot registration; focused economy 47317652278 PASS on ea9cae8. Full validation not explicitly requested for this turn, so retain manual-only policy. Physical QA remains NOT RUN; Phase 7 is partial.

## 2026-12-04 — Phase 6 environment implementation batch

Phase 5 full Godot 47313022394 PASS on eb311e9. Owner explicitly requests Phase 6 and full Godot. Preserve world identity, terrain generation, static water and existing saves.

- 6.1: deterministic clear/cloudy/rain derived from seed and six-hour clock windows; forecast, automatic medium/high atmosphere with independent manual visual override, fixed existing particle caps. No RNG state, world writes or lethal weather.
- 6.2: four four-day seasons; mild crop growth and collection-time multipliers, never zero production; display seasonal day, forecast and current rates. Derived from saved clock/seed, legacy standalone fixtures remain neutral.
- 6.3: bounded cached moisture within two blocks, water at soil height or one below; existing static channels/sources, dry fallback (0.95x), irrigated 1.15x, no new water creation, consumption, material cost or fluid propagation. Existing placement rules unchanged. Provisional tuning; seasonal resource balance not physically profiled.
- 6.4: Inspect reads existing biome, generated surface and bounded underground stand candidate (not guaranteed route); no generator/ore/biome replacement. Further cave exploration, vegetation distribution and access expansion remain open.
- P0 chunk lifecycle: retain pending loaded dirty chunks across camera center/radius changes, including retained unload-buffer chunks; stale active results retry if still loaded. Deterministic queue regression; actual mesh/collision/device acceptance remains open.
- environment_test registered in terrain/economy/worldgen/all and full Godot. Full Godot 47314985074 PASS on 9cc84f5. No APK, no combat, no fluid simulation. Phase 6 broader gates and Android QA remain open.

## 2026-12-04 — Phase 5 implementation batch

Owner authorizes Phase 5 continuation and full Godot validation. Phase 4 economy CI 47311172590 PASS on 7caaf76; physical and P0 chunk regression still open. Phase 5 uses existing systems and does not enable combat, recruitment or alter the persistent map.

- 5.1: preserve workshop/furnace recipes and atomic transactions; commit signal only on successful batch, including consumed fuel, cancellation/recipe regression.
- 5.2: classify existing workshop/furnace station inside roofed enclosed room using shared bounded room/access rules; distinguish mixed residential room and open-air or blocked station. Completed structure copying remains future.
- 5.3: bounded daily material production/consumption counters for gather/reclaim, harvest, water collection, recipe outputs/input/fuel, build escrow consumption and meals/drinks; no hauling or reservation counts. Current and previous day persisted in existing production state; first day partial, malformed or legacy saves safe. Equipment/utility consumption and full historical journal not yet tracked.
- 5.4: bounded symmetric familiarity from nearby idle/resting workers every 10 simulation seconds, stable IDs, max eight contacts and score 100; profile display and v1 settings roundtrip. No automatic social jobs, new bonuses or XP changes.
- 5.5: explicit growth readiness uses accessible beds, available food/water and complete previous day actual output vs projected need. No recruitment until physical profiling and consent design gate.
- Full Godot 47313022394 PASS on eb311e9; settlement and colony simulation regressions passed; no physical Android profile, APK, completed structure copying, expanded social actions or recruitment. Phase 5 stays open until applicable remaining gates are met.

## 2026-12-04 — Phase 4 existing colony acceptance continuation

Phase 4.0–4.9 remains the existing core vertical slice, not a reset. Full Godot 47304089180 PASS covers integrated existing core and Phase 3.

- 4.0–4.2R: automated controls/mining/navigation baselines PASS; physical gestures, traffic and frame pacing open.
- 4.3–4.4: economy baseline PASS; new live material ledger includes main/satellite stock, claims, cargo, drops, construction and production escrow. Focused validation pending; historical transaction log not implemented.
- 4.5: initial construction/room/copy integrated PASS; expanded variants and device QA open.
- 4.6: equipment automated baseline PASS; upgrade models delegated; physical QA open.
- 4.7: food/water/recovery and balance automated baseline PASS; procedural/device balance open.
- 4.8: clock/timetable baseline PASS; optional individual day/night work preference and compatible save field implemented; focused validation pending.
- 4.9: passive wildlife observation baseline PASS; other animal interactions remain design-gated.

Local Godot 4.5.1 on `7caaf76`: terrain 12/12 and economy 11/11 passed, including ledger and shift regressions. The local suites cover simulation behavior; physical acceptance remains open. No clock or default shift change for old saves. Future RTS direction recorded in Phase 7.6, no implementation now.

## Phase 3 — Construction & Settlement Development (2026-12-03)

Owner explicitly requests Phase 3 roadmap reconciliation, implementation and full Godot validation. This execution grouping follows Phase 2's verified economy gate; historical 4B/5.2/5.5 IDs remain the canonical feature cross-references, not duplicate systems. Do not waive device/P0 acceptance. Prioritize existing construction reliability and preserve stable block IDs, 64-order cap, real material deliveries, offline simulation and existing touch rules.

| ID | Scope / existing roadmap mapping | State and acceptance |
| --- | --- | --- |
| 3.1 | 4B-01/02/03 construction lifecycle and material conservation | Full Godot 47111936354 PASS on 5841a71, including secondary-footprint reconciliation, typed refunds and overlapping saved-order guard. Physical QA open. |
| 3.2 | 4B-02/04 and 4R multi-level construction and access | Existing layer groups, prerequisites, clearance and temporary stairs PASS in full 47111936354. Scaffold cancellation persistence and stale cleanup ownership guard PASS: terrain 47232473322, 11/11 on 8c16134. Android open. |
| 3.3 | 5.2 building categories and blueprint management | Catalog shortcuts for Door, Bed and House, categorized selector, full-footprint inspection, typed escrow and bounded queue summary implemented. Focused terrain 47262659094 PASS 11/11 on a16f800; Android layout open. |
| 3.4 | 4B-03 safe demolition and material recovery | Existing wood reclaim retained. Full-footprint demolition protection and final reach/occupancy/stockpile revalidation implemented; deterministic bed/door salvage, protected support and full-drop recovery regressions PASS in focused terrain 47267017398 on 54f49e6. Android open. |
| 3.5 | 4B-04/5.2 furniture and functional rooms | Derived bed-containing enclosed roofed room assessment, door boundaries and bounded access implemented. Construction/Needs summary; full 47304089180 PASS. Other room types remain later work. |
| 3.6 | 5.2 blueprint copying and material substitution | Copy selected queued non-scaffold components, preserve relative gates and layer groups, optional Stone bottom-layer substitution, material preview and atomic overlap/support admission implemented. Full 47304089180 PASS. Completed-building copying and persistent clipboard not included. |
| 3.7 | 5.5 housing and settlement capacity | Live conservative capacity based on accessible room beds and one food/water per resident, unmet housing and spare slots implemented; recruitment remains disabled until profiling and further approved growth mechanics. Full 47304089180 PASS. |
| 3.8 | Cross-phase construction stress acceptance | Added 64-order cap/save/cancel/typed refund stress fixture; existing competing-worker and access regressions retained. Full 47304089180 PASS; physical FPS/frame time/memory NOT RUN. |
| 3.9 | Integrated acceptance | Full 47304089180 PASS on e36322d; device QA separate. Full phase remains open until all acceptance gates are met. |

Phase 3 integrated automated acceptance: Full Godot 47304089180 PASS on e36322d; settlement_test room/copy/64-order stress PASS. Physical Android, broader room variants, completed-building copying and recruitment remain open.

## 2026-12-03 — Phase 2 focused economy acceptance PASS

[Gameplay function tests / economy 47102162406](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47102162406) on db1989b completed successfully: 10/10 scripts PASS, 0 failed; job logs independently confirm mixed production queues, furnace fuel and legacy migration, and complete colony simulation including stone/copper processing and equipment wear. The Phase 2 focused automated economy gate is cleared; this supersedes earlier pending economy notes and resolves the failing colony_simulation_test identified in full run 47100061644. Full Godot validation on the corrected revision, rendering smoke, Android APK and physical device acceptance remain NOT RUN; previous full run remains FAIL in history. Continue the next approved roadmap slice subject to remaining acceptance gates; Phase 9 stays deferred. No gameplay, asset or workflow changes in this reconciliation.

## 2026-12-03 — Phase 2 full validation recovery

Owner-started full Godot 47100061644 failed at colony_simulation_test; mixed production/fuel and low-stamina regressions PASS within that run. Corrected stale stone mixed-queue and copper furnace integration fixtures and included the complete colony simulation test in focused economy. Focused CI pending; do not close Phase 2 until validated. No gameplay mechanics changed. Phase 9 remains deferred.

Current approved design; implementation and balance remain unverified. Historical robot plans are preserved in Git history, not active requirements.

## 2026-12-03 — low-stamina lag priority fix

Owner reports Android stutter during low stamina. Bound bed search to a single local BFS (128 visited cells, 12 steps), globally stagger attempts, back off unreachable beds while safe ground rest continues. Added multi-worker deterministic workload regression; focused colonist-v2 CI pending. Actual Android profiling and reproduction pending.

## 2026-12-03 — Phase 2 validation recovery

Mixed queue economy CI 47087730242 FAIL (8/9; equipment mixed-production fixture only). Save target normalization and fixture diagnostics added; focused rerun pending. Furnace visual CI 47088440839 PASS on 6242eb1. Do not advance Phase 3 before final economy gate.

## 2026-12-03 — Phase 2 mixed production queues

Furnace/fuel economy CI PASS on f3a9744. Both stations now queue mixed recipe batches (16 per station), support pause after committed work, defer/remove unstarted orders and repeat a selected recipe to 4/8/12/24 stock. Active ore/fuel stays locked; existing animated furnace preserved. Economy CI pending for final Phase 2 slice. Physical Android acceptance remains open.

## 2026-12-03 — Phase 2 furnace and fuel

Automatic balancing economy CI PASS on 4806107. Separate furnace station and queue for copper, iron, gold and Heavensteel; one Wood fuel per ore, real delivery, escrow and output hauling. Workshop retains planks, dressed stone and diamond cutting. Optional nested save state and legacy queue migration. Focused economy CI pending. Advanced production queues remain next.

## 2026-12-03 — Phase 2 automatic stockpile balancing

Direct satellite blueprint supply economy CI PASS on dbf29c2. Optional idle Hauler overflow balancing transfers from satellites at 80% projected fill to main or receiving satellites below 50%, keeping at least 75% at source. Manual exports override; old saves default disabled. Economy CI pending. Dedicated furnace and fuel next.

## 2026-12-03 — Phase 2 direct building material supply

Direct stockpile exports economy CI PASS on 0d59429. Haulers may now supply wood/furniture blueprints from a receiving satellite when main-stock pickup cannot be reserved; complete recipes, source reservations and actual pickup remain required. Save recovery and cancellation preserve existing main-ledger refund semantics. Other consumers still require main stock. Economy CI pending; automatic balancing remains next.

## 2026-12-03 — Phase 2 direct stockpile transfers

Collection priority economy CI PASS on 1452d7d. Explicit one-way exports can now choose another receiving satellite or main, with real cargo trips, stable save references and existing source/destination reservations. Direct consumer access and automatic balancing remain pending. Focused economy CI pending.

## 2026-12-03 — Phase 2 collection priority

Bag progression focused CI PASS. Drop collection now prioritizes low survival stock and missing construction materials, considers incoming main-depot claims, and reserves every fourth successful assignment for the rotating queue. Existing job routing and storage constraints remain. Focused economy validation pending; automatic direct inter-satellite transfers and consumer delivery remain future work.

## 2026-12-03 — Phase 2 authorized transition

[Full Godot validation 47028439225](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47028439225) PASS on 20dd832. Owner authorized proceeding to storage/logistics after this integrated gate. Physical Android QA and remaining broad P0 acceptance are not waived. First Phase 2 slice: bag material tiers with retained rank, costs, carrying capacity, profile and legacy persistence. See [Hauler bags](HAULER_BAG.md). [Focused progression gameplay CI 47033189470](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47033189470) PASS on the bag progression batch (8bf47e4): asset import and focused gameplay regression steps succeeded. Phase 2 bag progression is automated-verified within this scope; collection priority, satellite-to-satellite hauling and logistics balancing remain pending. Full Godot on the bag batch, APK and physical Android offline/touch/FPS/memory acceptance remain NOT RUN.

## 2026-12-03 — P0 terrain and save repair

Godot 4.5.1 reproduced the wood regression on `7abcb02`. V3 added three ores and the independent atlas validation correctly reported 192 face entries. The wood regression now checks all six oak faces against tile 84. Loading a saved world also restores harvested trees and storage protection before replaying mining orders. Local terrain (11/11) and economy (8/8) suites passed. See [the checkpoint](AGENT_STATE.md) for combined gameplay validation and remaining Android acceptance.

## Independent CI reconciliation — 2026-12-03 (source HEAD `dddd9dd`)

- **Verified automated progression:** [Gameplay 47003822377](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47003822377) completed successfully on `dddd9dd`; job steps confirm asset import and combined colonist, equipment and enhancement progression regressions passed. Earlier [46890674384](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46890674384) also passed those steps. This is not evidence that every terrain/economy test ran.
- **Verified historical visual repair:** [Visual 46890265403](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46890265403) passed canvas-backdrop atmosphere regression, material/geometry, model/texture/animation and frozen-world rendering steps. Supersedes the earlier cloud-motion failure for that revision; current-head visual and physical Android acceptance remain unverified.
- **P0 terrain repair implemented, local verification reported:** `6338b72` oak atlas and felled-tree replay repair; `dddd9dd` protected satellite floors, ordinary area column skipping, atomic stair/ramp rejection and blocked saved-plan recovery. AGENT_STATE reports local terrain 11/11 and earlier economy 8/8; independent current-head terrain/economy CI not established. Historical full Godot/APK atlas failures remain recorded; no replacement APK verified.
- **Next:** retain P0 mining/building/hauling access, clearance and placement acceptance; verify focused terrain/economy on the repaired revision, then owner-authorized integrated validation and Android offline/touch/FPS/memory QA. Glint artwork and broader expansion remain pending; bag material tiers are superseded by the Phase 2 verified slice above. No gameplay, asset or scene changes since the preceding audit baseline; no checks dispatched by this audit. Historical pending labels below are superseded only within the verified scopes above.

## Independent audit — 2026-12-03 (source HEAD `ad08084`)

- **Regression / blocked Android export:** [Godot validation 46894096416](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46894096416) and [Android prototype APK 46892947836](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46892947836) both FAILED on the wooden voxel atlas assertion (job logs: `FAIL: wooden voxel atlas`). Full validation passed import, mining/deadlock safety, registry, voxel data, scene/architecture/props smoke and chunk mesh steps before failing world persistence; later colony/render/asset checks were skipped. APK import passed but gameplay preflight failed; export, identity verification and APK upload skipped. Root cause not yet established. No current APK or device acceptance.
- **Verified historical automated slices (checkpoint evidence, not current-head PASS):** `0dc0fce` scaffold/traffic/position persistence (46852956396, 46852956364); `e29cd00` group/cutaway/return (46856589421); `1fa8ca9` bounded rescue (46858700804); `e2cb428` satellite storage (46862171650). Current-head mining safety step passed, but integrated P0 acceptance remains open.
- **Implemented, current runtime unverified:** colony mastery/profile and maintenance, advanced Iron/Gold/Diamond/Heavensteel tools, V3 ores, +1–10 enhancements (`colony/tool_registry.gd`, `tests/equipment_progression_test.gd`). Older pending descriptions below are historical; these slices exist but are not fully accepted. Existing placeholders and atlas mappings are not final artwork. Glint rendering, bag tiers, dedicated furnace/fuel and broader progression remain pending.
- **In progress / regression:** atmosphere V9 replacement after cloud-motion/toggle failure 46887056871 (checkpoint evidence); replacement validation not independently confirmed. Camera/touch, UI layout, terrain performance, FPS/memory and offline lifecycle on physical ARM64 Android remain pending; no new device evidence.
- **Next priority:** diagnose wooden voxel atlas regression and restore focused terrain/persistence coverage, then verify P0 mining/building/hauling and access/clearance; verify progression and visual repair in their respective focused workflows. Full Godot manual-only and APK only on owner request. Preserve all planned features and existing priorities. This audit is incremental (branch unchanged since ad08084), not a fresh exhaustive asset or source inventory; no checks dispatched.

## Equipment enhancement V1 — 2026-12-02
Owner assigned primary tool enhancement independently of visual repair. Material-paid +1–10 with bounded duration bonuses, idle-only transaction, wear-preserving rank and save compatibility, profile controls and external glint rank hook implemented. Focused gameplay regression pending; no new visuals or APK. Bag material tiers, furnace/fuel, armor and external equipment presentation remain pending.

## Equipment progression V2 — 2026-12-02

Implemented advanced material tools, recipes, mining requirements and versioned V3 ore generation. Gold remains fastest but fragile; Iron → Diamond → Heavensteel is durable progression. Stable IDs append only, existing V1/V2 terrain unchanged. Existing workshop processes single material recipes; dedicated furnace/fuel, armor, combat equipment and bag material tiers pending; enhancement +1–10 implemented in subsequent V1 slice above, runtime unverified. Temporary atlas mappings and existing character models retained. Prior colonist progression run failed reserved keyword trait; source fix included. Combined gameplay validation pending, physical Android NOT RUN.

## Colonist Development V3 — 2026-12-02

Implemented first role-mastery progression: five skills, bounded level 1–20 XP and completed jobs, five deterministic derived attributes and trait, conservative timing/energy/carry modifiers, profile feedback, optional v1 save fields. Idle auto-maintenance (per-worker toggle) uses main depot stock to repair worn Wood tools or replace a previously selected paid tool after break; preserves claims/cargo/manual routes. No new equipment tiers, paid-tool pre-break repair, combat or population changes in this slice. Storage e2cb428 economy gameplay PASS; new progression validation pending. Android acceptance NOT RUN. Next: verify, then material/production and equipment progression.

## Storage V2 — 2026-12-02

4L-02/4L-03 first slice: main depot and up to four independent satellite material buffers; per-site capacity/filter/priority, nearest feasible delivery within equal priority, reserved incoming stock, real Hauler export trips to main, safe empty removal, optional v1 persistence. Main depot remains the consumption source; no satellite food/water delivery or direct inter-satellite transfers in this slice. Existing stock and in-flight claims preserved. Prior rescue 1fa8ca9 gameplay PASS; new economy gameplay validation pending, full Godot NOT RUN. Follow with verification, generalized storage consumers and colonist progression.

## Owner CI routing and P0 rescue — 2026-12-02

Gameplay-only changes run Gameplay function tests only; full Godot is manual-only for explicitly authorized integrated checks. Visual-only batches use Visual validation. Previous group/cutaway/access e29cd00 passed both automated workflows before the CI policy changed. Short rescue source now implements an explicit one-worker command, natural-wall clearance of at most two blocks, existing safe far-side route and eligible dig worker checks, normal staged mining and return. Arbitrary shafts, deeper tunnel planning and physical Android acceptance remain pending. New focused gameplay validation pending; next milestone multiple stockpiles after P0 acceptance.

## Underground visibility and access — 2026-12-02

Implemented Locate from profile/selected controls, depth-aware cutaway and one-layer shortcuts, selection retention while adjusting the view, and explicit safe Return to depot. No auto-digging or teleportation; fully isolated workers still require player-designated access. Existing terrain, save schema, cargo and movement protection retained. Source regression coverage added; current combined runtime and Android acceptance pending. Next: validate this batch, then general rescue and stockpile expansion.

## P0 continuation — 2026-12-02

Verified 0dc0fce via [gameplay 46852956396](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46852956396) and [Godot 46852956364](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46852956364): temporary access scaffold, moving-blocker detour and worker position persistence regressions PASS. Group movement and excavation work-state diagnostics implemented in subsequent source; runtime validation pending. Group scope max six workers, nine same-level destination candidates per worker, existing safety/cargo checks and partial success feedback. No strict priority preemption or general rescue. Next: validate group controls, improve cutaway and underground access reliability, then storage/progression according to owner sequence. Device acceptance NOT RUN.

## Independent CI reconciliation — 2026-12-02

Audit HEAD `a55e273`; repository checkpoint identifies runtime baseline `670104a`. GitHub Actions job/step results independently confirm [gameplay 46802414520](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46802414520), [full Godot 46802414521](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46802414521) and [Android export 46804042467](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46804042467) succeeded. Full validation includes mining safety, world persistence, colony AI, scene/render smoke, asset libraries, tree batching and CL1 animation. Android preflight, export, APK identity verification and artifact upload succeeded; physical offline, touch and FPS acceptance remains NOT RUN. These results supersede older failure/APK references below as the current automated baseline, not as proof of current-head or device acceptance.

- Verified automated baseline: mining/building safety and persistence, colony simulation, terrain and asset integration checks above. Historical wood-delivery and mining safety failures are no longer the latest combined result.
- Implemented, current-head unverified: direct worker control and expanded seven-case colonist suite; `tests/run_gameplay.sh` registers controls and uses Xvfb/software OpenGL for tree batching. Earlier integrated run 46779644417 failed; checkpoint attributes the sole failure to headless MultiMesh validation. New baseline passes the combined gameplay step.
- In progress: P0 acceptance, including deep access, reservation fairness, worker clearance, profile/work-zone feedback and camera gesture isolation. Pending: automatic scaffolding, additional worldgen ecology/hydrology, distinct clips and later progression. Device acceptance blocked on representative Android testing, including offline launch/save/load, UI layout, touch and measured frame pacing. No new build or test was triggered by this documentation audit.
- Next: validate direct-control changes in the focused suite under repository CI policy, then physical Android QA and remaining P0 acceptance before unrelated expansion.

## Incremental P0 audit — 2026-12-02 (`7cf1d22`)

- Regression independently confirmed: [focused gameplay 46805974970](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46805974970) and [full Godot 46805975183](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46805975183) failed at asset import; gameplay steps were skipped. AGENT_STATE attributes this to `open_profile` type inference on `a55e273`. `world/world_view.gd` now explicitly declares `open_profile: bool` at `7cf1d22`; repair implemented, not verified. Current-head combined statuses and PR workflow lookup returned empty; push-triggered terrain run outcome unknown, not PASS.
- Implemented, unverified: descending stair/ramp tunnels in `colony/terrain_plan.gd`, `colony/dig_planner.gd` and `world/world_view.gd`: exact body/headroom bounds, preserved floor/roof, entrance-first staging, atomic obstruction/capacity guards, dependent cancellation. `tests/dig_depth_test.gd` adds real stair and guard regressions; `tests/controls_test.gd` updates terrain expectations. Workflow defaults to terrain for its push trigger. P0-3 deep access is now partial implementation awaiting runtime acceptance, not wholly pending.
- Six commits since `4365922` change nine files; no asset, scene, hauling/job simulation, profile, Android export configuration or worldgen source changes in this delta. Prior automated baseline `670104a` remains the last independently confirmed successful combined/Android baseline; no new APK or physical offline/FPS/touch evidence. Existing acceptance gates and priorities remain open.
- Next: obtain focused terrain import and regression results, then verify direct controls and full combined suite at a meaningful milestone; retain exact-depth, worker clearance, reservation and delivery checks. Automatic scaffolding pending; representative Android offline/touch/performance acceptance blocked on device testing. No CI dispatched by this audit.

## Owner-approved World Generation V2 — 2026-12-02

Keep existing saves and mining/construction contracts intact. Preserve 16×16×64 and static water while improving generation in order: generator revision persistence → safe starter layout → macro terrain profiles and biome transitions → lowland channels and caves/veins → deterministic biome vegetation → configurable seeds/presets and preview → bounded data caching and regression suite. First integrated source batch covers these foundations; see AGENT_STATE. New ore types require full append-only registry, tools, crafting/economy and texture integration; no unsupported drops or new GLB. Broader ecology, connected hydrology, additional cave features, vertical sections/LOD and Android acceptance remain pending. Gameplay all 23 run 46776255439 and visual 46776789748 PASS before new world changes; new validation pending.

## Owner-approved Colonist Development V2 — 2026-12-02

Direct worker control approved: tap visible colonist in idle Camera OFF mode, tap walkable destination or redirect, switch worker, stop or deselect. Preserve autonomous work and existing delivery/safety constraints. Contextual markers and controls; no accidental moves during terrain selection or camera gestures. Source and controls regressions added; focused validation pending.

Maintain mining/construction acceptance and extend colonists in order: P0 movement/repath/anti-stuck → bounded role job choice → manual movement and work zones → work presentation/feedback. Then P1 stats/skill XP, equipment gameplay (models delegated), individual schedules/housing/medical and personality/relationships; P2 recruitment/population cap and measured Android optimization. Do not expand population before reliability and device profiling. Local deterministic AI only. Baseline 7eeab39: Godot 46761899183 and Android export 46763363511 PASS; physical QA NOT RUN. First P0 slice verified by focused Gameplay function tests 46773685303 (6/6 PASS on 78a2e16); Visual validation 46773543693 PASS. Next P0 slice: worker-local route-failure cooldown/retry memory and real work progress implemented, awaiting focused combined gameplay validation. Automatic scaffolding, distinct clips and later systems remain open; physical QA NOT RUN.

## Owner-approved P0 continuation — 2026-12-02

Verified runtime baseline 7cf1d22: [focused terrain 46838823936](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46838823936) and [full Godot 46838824082](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46838824082) PASS. Continue access/scaffolding, traffic, save position safety, blocked feedback, group movement, underground cutaway, storage, skill XP and later approved progression. Initial scaffold implementation: bounded paid Dirt stairs, conservative cleanup and saved ownership; arbitrary vertical access and undelivered wood jobs remain open. Added moving blocker detour and safe optional position persistence with old-save migration. New integrated regression pending; device NOT RUN. See AGENT_STATE for precise constraints.

## Owner clarification — 2026-12-02: Mine stairs

Mine stairs/ramp must create a descending underground tunnel, retaining overhead terrain and a solid floor. Ordered stages advance from entrance; clear two blocks of body space plus one extra at uphill launch cells for jumping. Reject incomplete/unsafe routes and preserve existing safety rules. Implemented source and regression tests; focused terrain validation pending.

## Owner priority override — 2026-12-01: Mining and block placement (P0)

The owner directs development to focus on reliable mining and terrain block placement before any unrelated gameplay or asset expansion. This is an acceptance gate, not a reset or deletion of the longer roadmap. Retain existing systems, save compatibility, 16x16 chunks and Android rendering policy.

| Priority | Acceptance work | Current evidence |
|---|---|---|
| P0-1 | Verify the combined depth-limit, occupied 3x4 fill and one-block jump regressions; fix failures before expanding scope | Godot runs 46643815165 (mining safety regression) and 46645212822 (World persistence test / wood delivery) FAILED; later combined baseline PASS (46802414521); current-head/device NOT RUN |
| P0-2 | Mining: exact 1–8 layers per column, uneven surfaces, safe top-down order, no autonomous over-dig, no digging protected floors, explicit revised/cancelled orders, saved remaining depth | Source exists; current integration unverified |
| P0-3 | Navigation: reachable work faces, safe jump up/down, deep pit access by player-designated stairs/ramps or safe staging; no trapping, clipping or teleporting; blocked reason if no legal route | One-block jump source exists; descending tunnel access implemented, focused validation pending (`7cf1d22`) |
| P0-4 | Placement: exact rectangular footprint and height, support-first order, occupied cells wait, workers exit before closure, clear unsupported/invalid feedback; test 1x1, 3x4, multi-layer and uneven terrain | Area fill and clearance source exists; complete end-to-end QA pending |
| P0-5 | Multi-worker traffic, reservation fairness, prompt next jobs, mining/build overlap, cancellation/revision of dependent upper orders, resource conservation and save/load | Baseline exists; targeted stress tests and dependency lifecycle pending |
| P0-6 | HUD: clear preview dimensions, depth/height, queued/completed/blocked counts, materials and specific reasons; explicit confirm/cancel; no accidental command from camera gestures | Baseline exists; richer feedback and physical touch QA pending |
| P0-7 | Batch Godot tests and representative Android gameplay/FPS QA: no occupied placement, protected-floor removal, duplicate consumption, stale orders, or avoidable stalls | Device NOT RUN; APK only on owner request |

Current milestone source: safe bounded remote mining, shared stand reservations, projected local closure clearance, fair rotation, cancellation/refunds, staged area building, shaped selection/presets, saved pause/priority and layer cutaway. Regressions authored; later combined baseline 670104a PASS (46802414521), current-head validation pending. Run 46645212822 failed wood delivery after mining/depth passed; historical failure superseded by the later combined PASS. Audit 2026-12-02: GitHub Actions job results independently confirm both failures; HEAD `2893341` adds stair-depth and two-cell ramp-tread assertions in `tests/controls_test.gd`, not a passing runtime result. Android debug artifact from run 46551120058 remains listed and unexpired, but does not cover current HEAD. Next: validate current-head direct controls and test deep access, touch layout and FPS on a representative Android device. Automatic scaffolding, translucent walls and strict priority preemption remain pending. Small updates use [skip ci]; batch validation at meaningful milestones or failed-run repairs. Do not start new tool tiers, wildlife, combat, research or unrelated features while this gate is open unless the owner changes priority. Existing unrelated systems must not be removed. Do not claim device acceptance from CI alone.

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

Audit 2026-12-01: [Godot validation 46582274020](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46582274020) PASS on `9596540`, including 62/62 house components within 4,000 steps, entrance/roof access, furniture delivery and all later colony and rendering regressions. Latest Android APK remains [run 46551120058](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46551120058) on `dd55236`; newest runtime APK and physical Android QA NOT RUN.

| Approved implementation order | Current status | Remaining |
| --- | --- | --- |
| 1. Clean Godot project | Implemented | Maintain active development branch |
| 2. Asset registry and smoke scene | Implemented; automated validation PASS | License review, device appearance |
| 3. Deterministic chunks, edits, collision, persistence | Prototype implemented; baseline tests PASS | Device save upgrade and frame-time checks |
| 4. Small offline colony vertical slice | In progress: 4.0–4.2 baseline, 4J jobs/profile, 4.3 partial ledger, 4.4 single-depot capacity/filter/claims CI PASS | Device QA, multiple depots, full ledger UI, resource targets and broader AI |
| 5. Construction and needs; farming, crafting, equipment, relationships, exploration, progression | 4.5 house integration CI PASS on 9596540; 4T-01 starter tools, visuals and hardness CI PASS 33cbb94; 4N-01, 4N-02, 4N-03, 4N-04, 4N-05 CI PASS d747fd0; world clock CI PASS c849675; schedule source pending | Device QA, equipment visuals/progression, later systems pending |
| 6. Logic, rendering, Android and physical testing | Full Godot CI PASS on c3527c2; water pending CI; older UI/wood APK PASS dd55236 | Verify equipment revision; physical Android QA open |

**Current position:** Phase 5.1; concurrent owner-directed HUD, Hauler bag and Haven Beacon slices. Latest documented full Godot PASS acda8d5 (46634312593); contextual HUD follow-up at 092103e0 is implemented in source, latest checks unverified. Wood/Stone/Copper equipment and durability require explicit lifecycle acceptance evidence. Tier prerequisites, Iron, optional Gold, Diamond and final alloy remain open. See [Equipment progression](EQUIPMENT_PROGRESSION.md).

**Incremental audit — 2026-12-01 (source HEAD `092103e0`):**
- Contextual HUD: implemented, unverified at HEAD. `world/world_view.gd` adds explicit queued-order cancellation dialog, separate preview cancellation, live 64-order capacity guard and action refresh. Prior selection-first baseline documented PASS [acda8d5 / 46634312593](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46634312593); see `docs/SELECTION_CONTROLS.md`. Physical camera/touch/layout and FPS NOT RUN.
- Hauler bag +0–10 (16–36 ordinary cargo units) and Haven Beacon first slice: documented full PASS [b25a7cab / 46624046372](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46624046372) and [102baad / 46630091547](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46630091547), respectively, per `docs/AGENT_STATE.md`; material tiers, visual assets and device QA remain pending. Earlier beacon regression documented resolved; no new GLB authorized.
- Existing colony profile/jobs, mining, building, hauling, terrain and offline target retain their prior acceptance status; this incremental diff changes only HUD source. No independent full asset/scene or runtime revalidation in this audit. Latest documented Android export remains dd55236 / 46551120058; current export and physical offline/device checks pending. No CI dispatched for this docs-only change.


### Next execution and acceptance gates

**Implementation follow-up (2026-12-01):** [Godot validation 46615355884](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46615355884) PASS on `f82b39a`. Copper equipment source pending batched validation.

- Latest documented full Godot CI PASS on acda8d5 (46634312593); latest HUD revision 092103e0 has no combined statuses or PR workflow runs returned by the connector (push checks not independently confirmed). Physical Phase 4 gates remain open.
- Retain verified storage, material claims and two-order delivery batching. Test the available dd55236 APK for UI and wooden construction without erasing saves; do not treat it as a house/furniture build. No new GLB.
- Risk: survival recovery, farming, drinking, rest and needs persistence have documented automated baseline PASS through d747fd0; procedural balance, medical care, sleep visuals and physical Android acceptance remain open. Preserve nonlethal recovery and migration.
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
| 4R-04 | Partial / historical staircase regression 31e5f7f superseded by documented house full PASS 9596540 | Physical traffic QA and regression monitoring |
| 4R-05 | Partial / CI PASS: four selectable roles, one active job, exclusive job claims, bounded rotating scans, role-change cleanup | Player priorities, detailed idle reasons and unified inspector |
| 4J-01 | Implemented profile baseline / CI PASS: four occupations, five wellbeing bars, editable names and seeded 120-name pool, old-save defaults | Physical keyboard/layout and save upgrade |
| 4J-02 | Partial / CI PASS: automatic nearby reachable copper/silver/gold and tree searches; ore radius 4 and vertical radius 4, eight columns per search, tree candidates capped | Long-range discovery, specific resource targets, work zones, depletion feedback |
| 4J-03 | Partial / focused mining CI PASS: faster Builder non-ore breaks, lower stamina cost, immediate next-job eligibility; Dirt/Wood placement and Hauler delivery passed earlier CI | Physical pace, house traffic and full latest-runtime CI |
| 4R-06 | Documented full Godot PASS acda8d5; latest HUD source unverified; older APK PASS dd55236 | Exact-runtime APK, physical install/upgrade/touch/FPS |
| 4L-01 (4.3) | Partial / prior CI PASS: stored/reserved/available inventory summary in colony modal, wood escrow and progress persistence, conservation | Full transaction history, broader consumers and current integrated regression |
| 4L-02 (4.4) | Partial / CI PASS: 1024-unit single depot, all/single-item filter, free +512 expansion, persisted settings and non-destructive old-save overflow | Multiple zones, paid storage construction, device QA |
| 4L-03 (4.4) | Partial / prior CI PASS: incoming claims, split pickup, tracked Wood delivery, bounded two-order construction batches | Narrow passage handoff, multiple destinations, device QA |
| 4.5 / 4B | House baseline / CI PASS 9596540: 62/62, door/bed and access; delivery, cancellation and persistence regression pass | Device QA and remaining lifecycle acceptance; rest integration belongs to 4.7 |
| 4.6 / 4T | Starter equipment, visuals and hardness CI PASS 33cbb94 | Improved tools after production, physical QA and grip |
| 4.7 / 4N | Automated baseline and sustained balance CI PASS d747fd0 | Medical care, crop/sleep visuals, procedural and physical QA |
| 4.8 / 4D | Clock, schedule and HUD alerts CI PASS 9a12ed0 | Physical readability, editable shifts, event history |
| 4.9 / 4W | Passive wildlife CI PASS 9a12ed0; observation pending combined CI | Visual/device QA and design-gated husbandry |
| 5–8 | Pending expansion systems | Production, rooms, progression, environment, events, exploration, trade and research; approval gates unchanged |

Evidence: `world/world_view.gd`, `world/world_save.gd`, `colony/colony_simulation.gd`, `navigation.gd`, `work_orders.gd`, `dig_planner.gd`, `mining_jobs.gd`, `resource_logistics.gd`, `resource_types.gd`, `colonist_state.gd`, `decision.gd`; regression tests `controls_test.gd`, `camera_controls_test.gd`, `selection_concurrency_test.gd`, `mining_refinement_test.gd`, `colonist_path_avoidance_test.gd` plus existing logistics/roles/save/terrain tests in pinned CI. New source: `colony/builder_jobs.gd`, `colony/resource_discovery.gd`, `world/colonist_profile.gd`; new tests: `builder_jobs_test.gd`, `worker_jobs_test.gd`, `colonist_profile_test.gd`, `hauling_queue_test.gd`, `resource_conservation_test.gd`, all in passing pinned CI. Full equipment, farming, clock, wildlife, crafting and event director remain pending. Visual architecture and prop libraries are not functional substitutes. Static water is not drinking; simulation speed is not a world clock.

Asset progress remains in BLOCK_LIBRARY: BL-R1–R9 visual scope implemented with automated baseline; BL-R8 physical performance and BL-R10 current Android/device gate open. Frontier UI, editable names and debug sandbox automated regressions PASS; Android layout/touch NOT RUN. No overall completion percentage inferred.

### Phase 4 — finish the existing colony loop on Android

Active on `game/colony-foundation`. The IDs below identify features across delivery batches. Phase 2 delivered production and logistics work under 4L and 5.1. Phase 3 delivered construction and housing work under 4B, 5.2 and 5.5. Extend those systems in place. Use this section and the [execution queue](#immediate-execution-queue-and-handoff) for current work. Dated entries above record earlier decisions and results.

| Scope | Working baseline | Remaining work and acceptance |
| --- | --- | --- |
| 4.0–4.2R · 4R-01, 4R-02 | Streamed terrain, layer view, unified Mine, camera and selection modes, bounded area preview and cancellation. | Fix lost chunk rebuilds when the camera crosses a chunk boundary after an edit. Keep edited chunks dirty until their current mesh and collision are installed. Test mining and placement across an edge, with a worker already generating a mesh. On Android, pan, pinch, rotate, cancel and resume without issuing an accidental order. |
| 4R-03, 4R-04, 4R-05 · 4J-01, 4J-02, 4J-03 | Occupations, nearby ore/tree discovery, staged excavation, temporary access, work priorities, limited rescue and bounded navigation. | Exercise two workers competing for a stand, a blocked corridor and a cancelled stair job. Check that support remains safe, claims are released once, and the player can inspect why work stopped. Keep valid assignments through unrelated edits. Profile low-stamina bed searches on device. |
| 4R-06 · save and device | Versioned world data, worker settings, invalid-save protection and New World with backup. | Resume an older save on ARM64, cancel an in-flight delivery, save again and compare stock and assigned jobs. Record build SHA, device, touch behavior, frame time and memory under the cross-phase gates. |
| 4.3–4.4 · 4L-01, 4L-02, 4L-03 | Live material ledger, main depot and satellite stores, filters, incoming reservations, collection priority, direct transfers and blueprint supply. | Follow one stack from pickup to delivery, cancellation and reload. Reconcile stock, cargo, drops and materials held for construction or production. Reservations are claims on stock. Count each physical unit once. Historical production/consumption totals belong to 5.3. |
| 4.5 · 4B-01, 4B-02 | Dirt and wood orders, recipes, worker delivery, previews and multi-level prerequisites. | Retain the 64-order cap, 8-order scan, real material deliveries and reachable stand checks. Run two orders against one available recipe. After a terrain change or reload, only the eligible order may consume it. |
| 4.5 · 4B-03, 4B-04 | Typed refunds, safe demolition, the 62-component house, enclosed bed rooms and queued-blueprint copying passed their integrated baseline. | Verify door/bed footprints and refunds under interruption. Check house entrance, stairs, layer picking and roof placement on a touch device. Reuse the Phase 3 room and copy implementations for 5.2. |
| 4.6 · 4T-01, 4T-02 | Tool registry, material tiers, durability, repair, enhancement and Hauler bag capacity. | Exercise tool breakage during work, repair cost and migration of older equipment. Verify grip, wheel and narrow-path presentation separately. The Hauler models have prototype import coverage; runtime attachment and device art acceptance remain open. |
| 4.7 · 4N-01, 4N-02, 4N-03, 4N-04, 4N-05 | Starter provisions, farming, shoreline collection, depot consumption, bed/ground recovery and bounded balance fixtures. | Run procedural seeds with an inaccessible bed, a depleted store and an interrupted haul. Verify recovery, conservation and the existing nonlethal needs policy. Irrigation depends on 6.3. |
| 4.8 · 4D-01, 4D-02, 4D-03 | World clock, pause/speed, alerts and individual day/night preference, with day as the old-save default. | Test both shifts across midnight and reload. Urgent production and committed work retain their existing rules. Check alert legibility and responsiveness on device. |
| 4.9 · 4W-01, 4W-02 | Passive wildlife and inspection. | Stream an occupied area out and back in. Check bounded population, observation and worker routing. Husbandry and harvesting need their own approved design. |

Phase 4 acceptance follows one playable sequence on the same world: designate, gather, haul, build, eat/drink/rest, produce, then save and resume. Record automated results and physical observations separately. Keep the original [wood-block recipe, lifecycle and regression specification](https://github.com/joparoxxx/VOXHAVEN/blob/7caaf7673b9b27f33362bd924ab664f7ba9e3efd/docs/GAME_MASTER_PLAN.md#4b-01-implementation-specification--first-wooden-building-block-prepared-2026-11-30) as design history.

### Phase 5 — extend production, buildings and settlement growth

| ID | Build on | Next implementation and acceptance |
| --- | --- | --- |
| 5.1 Crafting workstations | Existing workshop, fueled furnace, mixed FIFO queues, repeat targets, stable tool IDs and the approved [equipment progression](EQUIPMENT_PROGRESSION.md). | Extend the recipe registry when adding a consumer. Test an unavailable ingredient, cancel after pickup and reload during processing. Each completed batch consumes its reserved input and fuel exactly once. |
| 5.2 Building systems | Phase 3 catalog, room assessment, demolition and transient copying of queued orders with Stone foundation substitution. | Add room variants one at a time. For copy extensions, share footprint, support and material validation with normal build orders. Preview the whole footprint; a failed paste leaves orders, reservations and delivered materials intact. Completed-building copying is a future extension. |
| 5.3 Economy panel | 4L-01 already provides a live stock breakdown. | Add daily production and consumption counters at the existing commit points. Test a cancelled transfer, a completed recipe and a save spanning midnight. A transfer changes location and contributes zero to production. |
| 5.4 Colonist progression | Existing names, traits, role XP, equipment and profile. | Add bounded preferences, relationships and local interactions to the existing state. Award XP on completion, cap stored memories and verify reload during a job cannot award it twice. |
| 5.5 Settlement growth | Existing housing report counts accessible beds and currently available meals/drinks. | Before enabling recruitment, measure sustained food/water supply and the cost of one more worker on Android. Offer a newcomer only after the growth rules are approved. Show the reason when housing or supplies are insufficient and let the player decline. |

Accept an expansion with a complete gather → craft → build → consume cycle, conservation through reload, and the relevant device evidence. Keep established equipment IDs and existing saves compatible.

### Phase 6 — environment and water management (P2)

Start with one seeded weather transition driven by the existing world clock. Reuse the atmosphere renderer for presentation. Introduce a farm or collection modifier only after its simulation rule passes a deterministic replay test. Extend to seasons, then bounded irrigation; retain static water in legacy worlds.

- [ ] **6.1 Weather:** clear/cloudy/rain as original low-cost visual and logical states; local deterministic schedule, transitions, optional effects on crops and collection. No expensive full-world particles or lighting rebuilds.
- [ ] **6.2 Seasons:** season length and forecast shown in HUD; crop growth and water availability modifiers, clear preparation windows and storage remedies. Verify a full deterministic seasonal cycle, speed/pause and reload.
- [ ] **6.3 Irrigation:** begin with bounded farm moisture based on nearby water/irrigation source and simple channels; no block-by-block fluid updates every frame. Define dry fallback and resource costs. Dams, reservoirs and true fluid propagation are separate approval/profiling candidates; preserve existing static-water saves.
- [ ] **6.4 Biomes and exploration access:** expand use of existing desert/snow/mountain/volcanic vegetation and deposits; deterministic cave access and rare resources, safe spawn and readable region transitions. Hazards remain nonlethal or informational until appropriate remedies are approved.

Exit: weather/season changes are understandable, farming responds predictably, water and environment persist, chunk performance does not regress.

### Phase 7 — dynamic events and optional survival pressure (P2/P3)

Start with one reversible event that exercises forecast, response and cooldown. Test save/reload before and after resolution. Connect later events only to working construction, needs, clock and environment systems. Event director is original, local and deterministic; never call cloud services.

- [ ] **7.1 Event framework:** data definitions contain stable ID, category, prerequisites, weight, severity, warning duration, cooldown, active duration, effects, resolution and recovery. Seeded RNG state persists; evaluate at bounded simulation intervals, not each frame. States eligible → forecast → offered/active → resolved → cooldown; no duplicate rewards/effects on load.
- [ ] **7.2 Positive/neutral events:** newcomer request, traveling visitor (trade unlocked in Phase 8), abundant harvest, resource discovery, animal migration, festival. Gate by systems available; player may accept/decline where relevant, no unusable rewards.
- [ ] **7.3 Environmental challenges:** dry spell, heavy rain, cold/heat period, crop shortage; first use warning and reversible resource/growth modifiers. Flood, wildfire, disease and structural collapse require corresponding validated prevention/recovery systems and owner approval for destructive effects.
- [ ] **7.4 Director fairness:** read colony population, stock, health, capacity, season and recent events. Provisional starting policy: grace period at least 3 simulated days; one major challenge at a time; at least 2 simulated days recovery between challenges; no severe event while basic needs are unrecoverable. Centralize and balance values at 1×; offer calm/normal tuning only after tested.
- [ ] **7.5 Event UI:** forecast, reason, impact, suggested response, inspect/location shortcut, dismiss or acknowledge, history. Pause option for critical notices; no forced camera movement. Keep event notifications distinct from tool selection feedback.
- [ ] **7.6 Owner-approved RTS survival direction — implementation deferred:** only after recovery and housing work. Start with one enemy, warning, small capped encounters, retreat/guard and repair, peaceful mode. Specify health, pathfinding, damage, recovery, save state and no-path behavior. See future RTS specification below; implementation deferred, destructive effects separately gated.

Exit: same seed/state yields same events, eligibility and cooldown respected, events can be resolved, pause/speed/reload safe, no unavoidable failure, measured event processing bounded.

### Owner-approved future direction — persistent RTS + night zombie survival (2026-12-04)

Additive expansion only. Preserve existing procedural voxel world, save identity, terrain edits, controls, jobs, construction, equipment, economy, farming, needs and clock. No stages, map switching, settlement reset, fixed enemy lanes or compulsory combat. Implement after existing dependencies and physical gates; Phase 9 remains the final deferred natural-language milestone.

- RTS-01: bounded local combat foundation, reversible recovery, civilian roles preserved; optional guard/militia duty.
- RTS-02: night-only zombie director on the existing map; preparation warnings, provisional 21:00–06:00 attack window, no daylight spawning, resolve remaining attackers at sunrise. Dynamic pressure, not numbered stages; save/reload without duplicated enemies.
- RTS-03: player-designed voxel walls, gates, towers, moats and shelters; no fixed construction slots. Optional structure damage and repair only after safe recovery design.
- RTS-04: military roles, melee/ranged equipment, group orders, formations, patrol, guard and retreat. Reuse existing selection and jobs.
- RTS-05: customizable peaceful/invasion mode, difficulty, grace days, attack frequency, night/cycle options, enemy caps, scaling and optional damage. Existing worlds default peaceful; permanent loss disabled by default and separately gated.
- RTS-06: expand original zombie types, weapons, animations and feedback after one Walker slice passes. No unapproved asset generation.
- RTS-07: deterministic day/night, pause/speed/save, terrain/repath, recovery, mobile stress and fair no-path acceptance. Numeric tuning and caps provisional until measured. No combat runtime changes in Phase 4.

### Phase 8 — exploration, trading, research and long-term progression (P3)

Start with one reachable expedition and its return ledger. Use the same reservations for the first barter transaction. Add a research unlock only when its consumer is playable and its inputs are obtainable on an ordinary seed. Test reload between commitment and reward before extending the catalog.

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
| Profile (existing) | Browse colonists, needs/activity, role assignment, needs, shifts and skill progress; verify device readability | 4R–5.4 |
| Stockpile / Zone | Main and satellite placement, capacity, filters, transfers and farm zones; verify access and reservations | 4L, 4.7 |
| Place / Build | Catalog, previews, costs, queued blueprints, cancellation, demolition and queued-order copy; confirm footprint and refunds | 4.5, 5.2 |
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

See [AI_GATEWAY_SETUP.md](AI_GATEWAY_SETUP.md). Owner-funded, no player-facing credits or keys; gateway/provider routing and local fallback are documented only. The offline-only runtime policy in AGENTS.md remains in force until explicitly amended. No API credentials, gateway deployment, cloud command interpreter or connectivity tests are verified. Pending approval/dependencies: secure rotated server-side secrets, authentication, global cost limits, allowlisted commands and offline fallback. Phase 9 can later expose supported local jobs through its action registry. The existing house blueprint and production repeat targets provide concrete integration fixtures.

### Quest and night progression (Q1–Q8)

The [implementation specification](QUEST_NIGHT_PROGRESSION.md) maps quests, colony ranks and night difficulty to existing systems and acceptance gates. The owner reported an acceptable Android retest and requested the next step. Q1 now has a starter main quest and daily mission. Broader P0 device measurements and the persistent RTS recovery, housing and device gates still apply to combat.

### Immediate execution queue and handoff

1. **Terrain reliability (4R/4B).** Automated seam regression PASS in the Godot 4.5.1 terrain group (13/13). Queue a boundary voxel edit and reconcile the camera window before the worker starts. Both rebuilt meshes and collision shapes agree with the terrain. Physical acceptance remains open.
2. **Ledger and shifts (4L/4D).** Godot 4.5.1 economy group PASS 15/15. Claims add no stock, carried blueprint materials recover once on disk reload, saved night shifts retain their schedule, and older saves default to day.
3. **Physical acceptance (4R-06).** On an authorized ARM64 build, exercise mining, placement, a blocked route, low-stamina recovery, background/resume and an older save. Record device, seed, frame-time distribution and memory. Keep unmeasured cases open.
4. **Dependent expansion.** Take the next eligible Phase 5 consumer, then the Phase 6–8 slices with their stated dependencies. Optional night survival starts with the peaceful migration and recovery rules in RTS-01–07. Phase 9 follows the gameplay and device gates.

## Phase 9 — Haven Intelligence: Natural Language Colony Control (owner-requested, deferred)

Added 2026-12-03 at the owner's request. This is the final roadmap milestone, after the existing Phase 1–8 gameplay, stability and Android acceptance gates. **Status: OFFLINE FIRST SLICE IMPLEMENTED; validation pending.** Owner requested Phase 9 on 2026-12-04; previous physical and combat gates remain open. The owner requested an in-game chat that causes the game to act on player instructions, not merely an advisory chatbot. This entry authorizes roadmap placement only; the existing offline-only runtime policy remains in force until the owner explicitly approves its optional-online amendment and deployment.

### Goal and player experience

Provide a touch-friendly Haven Intelligence chat panel accepting Tagalog, English and Taglish. The player can issue single or multi-step objectives, ask about actual colony state, refer to selected terrain/colonists, clarify follow-up commands, monitor real progress, pause/cancel and revise objectives. Examples: "Mag-ipon ng 100 wood", "Maghanap ng copper", "Gumawa ng bahay dito", "Pagpahingahin ang mga pagod", "Unahin ang pagkain", and "Bakit walang ginagawa si Juan?". Only supported, implemented capabilities may be offered; never claim an objective has completed without simulation evidence.

### Delivery sequence and acceptance

The first end-to-end example is a local “Mag-ipon ng 100 wood” objective. Reuse the stock ledger and work-order API, show outstanding demand, then cancel or reload mid-haul and verify the same reservations and progress. Apply the same checks to any later optional interpreter.

| ID | Planned slice | Acceptance gate |
|---|---|---|
| 9.1 | Local action registry and typed command schema | Allowlisted, versioned actions for supported resource targets, jobs, production, construction, exploration, needs, queries and order control. Validate quantities, target IDs, coordinates, ownership, permissions, reachable terrain and available materials. Reject unknown actions and arbitrary code. |
| 9.2 | Offline command parser and objective manager | Simple multilingual commands work without internet; persistent objective IDs, dependencies, progress and blocked reasons; bounded queue, idempotency, safe cancellation and save/load without duplicate reservations or consumption. Unsupported instructions give a clear explanation. |
| 9.3 | Chat UI and contextual feedback | In-game touch chat, current selection and compact colony context, plan preview, clarification, confirmation for costly/destructive actions, real progress and cancel controls. No input conflicts with camera/selection. |
| 9.4 | Optional secure AI gateway and interpreter | After explicit online-policy approval, use owner-funded Gemini/OpenAI/OpenRouter via authenticated server-side gateway; structured output only, redacted/minimal context, strict schema and request limits. Offline parser remains available. |
| 9.5 | Multi-step colony planning and replanning | Convert valid intents into existing local work orders and prerequisites (e.g. gather Wood before housing); assign suitable available workers without overriding safety or existing commitments. Bounded retries and transparent blockers, no per-frame/per-colonist API calls. |
| 9.6 | Context and conversation continuity | Resolve references such as "dito", "si Juan" and "dagdagan mo pa ng dalawa" against selected entities and confirmed prior objectives. Limit context, isolate player sessions, do not retain unnecessary personal data. |
| 9.7 | Integration, abuse and Android acceptance | Deterministic tests using fake provider responses, unsupported/malformed and hostile input, duplicate requests, insufficient stock, no path, cancellation, save/reload, provider timeout/outage, quota exhaustion and offline behavior. Verify cost limits, secret scanning, physical touch/latency/frame time and resource conservation. |

### Architecture and security

Player chat -> local parser or optional cloud interpreter -> typed intent -> local validator -> bounded objective planner -> existing GDScript job, logistics, terrain and production systems -> simulation-derived progress. The engine remains authoritative; no LLM-generated code execution, direct inventory mutation, teleportation, rule bypass or unsupervised destructive changes. Normal colonist AI, pathfinding, needs, reservations and resource accounting stay deterministic and offline.

Reuse [AI_GATEWAY_SETUP.md](AI_GATEWAY_SETUP.md) for provider configuration. The owner reports existing GitHub Actions secrets; their values, rotation, permissions, provisioning and connectivity have not been verified. Rotate previously exposed credentials before use. GitHub Secrets alone are not a live runtime gateway. Store credentials only in the backend secret manager; never bundle provider keys in an APK or send them to clients. Developer-funded access with no player-facing keys or credits; use authentication, quotas, global spending cap, timeouts, permitted provider fallback, cache and minimal event-driven requests. No promise of unlimited cloud usage.

Suggested modules (names provisional): `ai/action_registry.gd`, `ai/action_validator.gd`, `ai/action_executor.gd`, `ai/objective_manager.gd`, `ai/task_planner.gd`, `ai/colony_context.gd`, `ai/offline_command_parser.gd`, `ai/conversation_memory.gd`, `ai/command_interpreter.gd`, `ai/ai_gateway_client.gd` and `world/ai_chat_panel.gd` / `.tscn`. Reuse existing functions rather than replacing the simulation. Follow repository gameplay/visual/full-CI routing; no APK without owner request.

Current evidence: offline first slice committed; focused gameplay validation pending. Gateway deployment, API requests and device validation NOT RUN. Existing Phase 1–8 priorities and gates are unchanged.
