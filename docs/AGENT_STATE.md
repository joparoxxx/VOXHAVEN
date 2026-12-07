# VOXHAVEN agent checkpoint — mobile usability branch

## 2026-12-07 — Main questline through Outpost
- Current phase: Q1–Q3 and Q7, Survivor through Outpost (Level 4).
- Completed: three rank missions and one-time claims. The Journal shows missing promotion requirements under All and Main. Existing colonies receive credit for earned ranks.
- Modified: quest ledger, WorldView and Journal help, quest catalog, settlement progression and UI regressions, README and quest roadmap.
- Verified: 43/43 local gameplay suites. Godot 4.5.1 integration fixture reached all three promotions with a furnished room, satellite, survey, research and stock reservations. Saved to disk before and after the Outpost reward and verified the XP and stock receipt. The fixture supplies the harvest commit and research materials. Separate rendered UI regression at 854×480 passed.
- Pending: physical Android touch and save/resume check. Level 4 is the endpoint of this milestone.

## 2026-12-07 — Terrain and colony frame-time investigation

- Current phase: Q8 stability on `game/colony-foundation`.
- Completed: the terrain worker prepares solid collision. Voxel edits refresh only chunks within the one-cell sampling border. Each colonist route reuses walkability checks within that search. Miner, Woodcutter and Hauler skip destinations whose minimum distance already exceeds or ties the best route.
- Modified files: chunk mesher and WorldView, navigation and the three job scripts, chunk mesh, environment and colonist path regressions.
- Verified locally against 5a2d628 with Godot 4.5.1. At 960×540 with Linux software OpenGL, main-thread publication of 49 chunks took 10.32 ms at P95 before and 3.53 ms after. Across 480 starter-colony simulation ticks, P95 fell from 7.19 to 2.17 ms and the slowest tick from 171.88 to 26.32 ms. These timings cover individual stages.
- Next task: measure whole-frame times on physical Android while panning, editing a chunk boundary and running simultaneous colony jobs.

## 2026-12-07 — Playable quest catalog and Journal
- Phase: Q1/Q2 playable objectives, Q7 quest persistence. 16 authored missions in six categories. First Watch uses existing 19:00 and 05:00 world-clock boundaries. House completion checks the full 62-component furnished blueprint at the committed site.
- Completed: event-indexed tracking, prerequisite/rank/night gates, one-time filtered claims, optional night bonus, retry after cancelled/failed watches, eight expired daily records, category filtering, completion feedback and sandbox-only quest controls.
- Modified: quest progress, colony simulation, clock, house blueprint validation, land-claim events, Journal/HUD, gameplay regression suites and validation registration.
- Verified: Godot 4.5.1 gameplay group `all` passed 43/43 locally. Rendered HUD-to-Journal category switch and window fit passed at 960×540 and 854×480. Prior full CI passed on b3c44d7. Physical Android untested.
- Gated: recruitment is disabled in release gameplay. Enemy defeat and structure defense require the combat/damage runtime and existing RTS acceptance. No normal quest references these systems.
- Next task: Android Journal usability and save/resume acceptance. See the quest roadmap for the separate Q4 clock migration.

## 2026-12-07 — First Foundations Builder milestone
- Three permanent Builder voxel placements qualify across single, area and blueprint orders. The simulation observes the completed build signal, filters temporary scaffold cells and furniture jobs, and verifies the terrain at the target. Existing worlds start this objective at zero.
- Modified quest progress, simulation and the builder, scaffold and wood delivery regressions. Godot 4.5.1 builder jobs, scaffold, wood delivery, colony simulation and UI layout passed locally, including partial progress reload and a one-time reward claim. Physical Android untested.
- Next task is the construct-building objective. Verify a complete blueprint at its designated site before awarding structure credit.

## 2026-12-07 — Quest Journal HUD shortcut
- Quests beside the clock opens the Journal directly. The tracker starts visible and shows one claimable, in-progress or available mission in that order. The Journal can hide it while the shortcut stays accessible.
- Modified WorldView, quest presentation and the UI layout regression. Godot 4.5.1 UI layout and controls passed locally. A 960×540 Compatibility-rendered game verified the visible touch target, startup progress and Journal activation. Android untested.
- Next gameplay slice remains permanent player-designated block placement.

## 2026-12-07 — First Haul transport milestone
- Woodcut drops track freshly harvested units through stacking, split pickups, interrupted hauling, terrain clearance and ground-stack saves. A committed main or satellite deposit advances First Haul. The Journal pays 1 Plank and 5 Colony XP for 3 fresh Wood once.
- Legacy drops have unknown origin and start uncredited. The existing in-flight save recovery deposits cargo without simulating delivery. Previously earned progress and receipts persist.
- Modified mining, woodcutting, logistics, simulation and quest progress. Godot 4.5.1 woodcut/stockpile, hauling queue, resource logistics, wood delivery, colony simulation and UI layout passed locally. Full CI passed on aa45eb4. Android untested.
- Next eligible objective is permanent player-designated block placement. Check the Builder commit and temporary scaffold ownership before advancing progress.

## 2026-12-07 — First Survey exploration quest
- Completed the first exploration objective using the existing expedition return and validated survey history. The Journal and tracker show its progress. Stockpile filters and capacity govern reward claims.
- Modified quest progress, expedition completion, simulation restore, Journal copy and the settlement progression regression. Godot 4.5.1 settlement progression, colony simulation and UI layout passed locally. Previous full CI passed on 929972c. Physical Android untested.
- Next eligible objective is transport. Distinguish committed deposit of gathered resources from stock transfers and refunds before counting deliveries.

## 2026-12-07 — Daily mission variety
- Even-numbered days offer Timber Supply when a living Woodcutter has a tool eligible for chopping. Other days keep Stone Supply. The offered template is fixed at rollover. An older completed daily keeps its reward and the following eligible offer is saved.
- Timber Supply rewards 2 Planks and 5 Colony XP after 6 Wood from committed chops. Existing saves without a template continue as Stone Supply. Godot 4.5.1 simulation and UI layout pass locally. Full validation runs on push. Android and APK NOT RUN.


## 2026-12-07 — Outpost promotion
- Outpost requires 45 Colony XP, the existing Settlement checks, six unreserved Dressed Stone and Workshop methods. Promotion uses existing stock availability and research state. Rank 4 persists in the existing save.
- Godot 4.5.1 simulation, settlement progression and UI layout passed. Full validation runs on push. Further ranks and daily templates remain pending. Android and APK NOT RUN.


## 2026-12-07 — Q3 starter colony ranks
- Quest reward claims award 20 Colony XP for First Timber and 5 for Stone Supply. Colony Overview and Quest Journal show rank and XP. Journal promotion validates living population, accessible furnished housing, stockpile infrastructure and unreserved materials as applicable.
- Survivor, Camp and Settlement are available. Rank and XP use the existing quest save record. Legacy quest saves credit only receipts still present. No content gates were added to existing features.
- Godot 4.5.1 simulation, UI layout and controls PASS. Full validation runs on push. Q3 later ranks, research prerequisites and more varied eligible dailies remain open. Physical Android and APK NOT RUN.


## 2026-12-07 — Large rectangular selections and side placement
- Large rectangular Fill/Floor and Excavate/Level/Layer confirmations stage up to eight columns per HUD interval as existing job capacity opens. Work orders shows the remaining count and can cancel unstaged batches. Staged work is session-only and advanced shapes retain their existing bounds.
- Build labels the single-block route as face placement. Controls, UI layout and selection concurrency regressions cover the 81-column queue, real excavation dispatch and side-face coordinates. Godot 4.5.1 local PASS. Full validation runs on push. Android and APK NOT RUN.


## 2026-12-07 — Quest tracker
- Quest Journal toggles a compact, session-only progress tracker below the clock. It listens for actual quest changes, shows completed missions awaiting reward, and drops claimed missions. It starts hidden and passes map input through.
- Godot 4.5.1 UI layout and colony simulation regressions passed. Full Godot validation runs on push. Physical Android and APK NOT RUN. Separate daily filtering remains open along with Q3 colony ranks.


## 2026-12-07 — Quest Journal in Colony navigation
- Added a Quest Journal entry using the existing mobile side panel and Colony management tabs. Open directly on the main and daily progress view. Claims return to the journal with feedback and keep the dialog open. Overview continues to show the compact progress summary.
- Godot 4.5.1 UI layout regression checks real reward dispatch, stockpile credit, and persistent dialog visibility. Full Godot validation runs on push. Standalone tracker and physical Android verification remain pending.


## 2026-12-06 — Defender and Medic animation transition fix
- Reproduced shoulder offsets collapsing into the hips after blending the custom defender pose with imported clips. Defender idle and walking now reuse the CL1 track layout and change only arm rotations. Returning to a civilian role clears the Defender animation library.
- Godot 4.5.1 equipment and CL1 suites cover both rigs, all three defender roles, multiple blend frames, socket height, and Medic idle/walk after switching roles. Full Godot validation runs on push. Physical Android and APK NOT RUN.


## 2026-12-06 — Q1 starter quests
- **Current phase:** Q1 starter delivery following the owner's Android feedback and request to proceed. No device model, timing data or per-scenario P0 results supplied.
- **Completed:** First Timber and Stone Supply count committed chopping and mining. Colony Overview displays progress and allows stockpile reward claims. Quest receipts and inventory share the existing save. Unfinished dailies reset at day rollover, while completed ones remain claimable.
- **Modified files:** Quest manager, colony simulation, Colony Overview routing, existing simulation and woodcut tests, roadmap and checkpoint.
- **Verified:** Godot 4.5.1 colony simulation, woodcut/stockpile and UI layout PASS. Full Godot validation triggered on push. Physical verification of this quest batch and APK NOT RUN.
- **Pending:** Broader quest lifecycle and objective registry, Q2 Journal and tracker, then colony ranks and night progression.
- **Blockers:** Combat and advanced nights still depend on existing RTS recovery, housing and device gates.
- **Next task:** Validate the Q1 build and extend the lifecycle/Journal using the existing UI.


## 2026-12-06 — Mobile swipe routing
- Side panels, Colony, Profile, and scrollable settings use the native vertical scroll container with an 8-pixel threshold. Scroll rows propagate pointer input. Dropdowns open on release, allowing Godot to cancel the tap after a drag starts.
- Godot 4.5.1 Compatibility UI layout passed with simulated swipes starting on a dropdown and a button, and normal taps after scrolling. Controls and Profile regressions passed. Physical Android and APK NOT RUN for this batch. Full Godot validation runs on push.


## 2026-12-06 — Background autosave hitch mitigation
- Capture an isolated save snapshot and run record formatting, JSON serialization and atomic file replacement on one background writer. Explicit saves, backups and world teardown wait for the older writer. The JSON version and restore path are unchanged.
- Godot 4.5.1 local save regression covers detached terrain, queued mining and nested stock state. Synthetic 30,000-edit capture median 4.9 ms, formatting/write median 26.6 ms over nine runs on the cloud host. Android measurement NOT RUN. Full Godot validation runs on the development push.


## 2026-12-06 — Godot 4.5.1 profile import repair
- Full validation #242 (21a3dd7) FAIL during import: `world/colonist_profile.gd:11` uses array concatenation in a constant expression. Replaced it with an explicit literal preserving all nine role IDs and dropdown order; profile regression checks alignment with canonical defender roles. Pinned Godot 4.5.1, all existing test stages and warnings-as-errors retained. Full validation required on corrected commit; device QA not run.

## 2026-12-06 — Medic job
- Profile → Work exposes Medic. The medic approaches a reachable injured colonist using the existing movement constraints, reserves one patient, heals 20 health after two simulated seconds in reach and spends 10 stamina. Treatment assignments are transient. Job, health and stamina remain in their existing save records.
- Worker and Profile suites cover assignment, movement, healing, cancellation, role persistence and the Profile menu. The Medic uses the normal colonist outfit. A custom outfit can follow visual review.

## 2026-12-06 — Defender outfits and loadout progression
- Colonist Profile → Work exposes Shield Guard, Sword Guard and Lookout Archer. The existing colonist retains its identity and rig. The Shield Guard uses the fitted left-hand grip, and both pieces share the colonist's loadout tier and rank. All three jobs reuse the existing sword and bow assets, overlays and shader.
- Material tier purchases use four units of the next tier's unreserved main stockpile material. Enhancement uses the worker-tool rank cost curve with the current tier material. Tier and rank are optional save fields and persist through job changes. Enemy targeting, attacks and projectiles are a later gameplay slice.
- Focused role, equipment, UI and save regressions and local world rendering smoke PASS. Godot 4.7.2 completed the validation test steps, but its graphical asset import logged an environment Vulkan error. Android device validation not run.

## 2026-12-05 — Land claims and colonist observer
- Owner reports lag gone; full Godot #232 PASS. Owner authorizes two offline features. Chunk-based colony claims (16×16, max 64) via existing selection/current focus, persisted optional save field, toggleable green external boundary mesh on loaded chunks. Ownership designation only in single-player; no new restrictions, PvP, costs, networking or automated expansion. Observer camera follows selected living colonist at eye height with drag look and perspective; preserves jobs and restores orbit on exit. Model hidden for observer only, not simulation. Full regression validation pending; border contour follows generated terrain and physical controls need device testing.

## 2026-12-05 — Offline stability first; bounded frame catch-up
- Owner deferred online/multiplayer indefinitely until the offline core is stable. Full validation #229 (a6685c1) PASS. CI software-rendered smoke logged CPU 0.3–4.4 ms but incoming frame gaps 137–147 ms; not representative of phone GPU or actual gameplay. Fixed two additional code-level spike risks: column profile cache no longer flushes all 2048 entries on overflow, uses bounded FIFO eviction; interactive world drains at most two 250ms simulation ticks per render frame, retaining the existing capped backlog and fixed-step semantics. Other callers retain 16-step default. Existing worldgen and colony suites expanded to verify cache retention, deterministic output, bounded catch-up and equivalent simulation results. Full Godot validation pending; real device timing still required. No new gameplay, assets, network or APK.

## 2026-12-05 — Recurring frame-spike investigation
- Rain validation #228 PASS; Android APK run 47479899889 PASS, physical user reports intermittent hitching. Code audit: fixed simulation/HUD 250ms batches, wildlife spawn attempts each HUD poll, 16 weather column scans each second, main-thread chunk mesh/collision/decor upload, synchronous 60s autosave. These are candidates, not measured phone root cause. Weather sampler now refreshes max two columns per frame and atomically publishes 16 results; wildlife discovery polling lowered to once per second (movement unchanged). Added stage timings for slow frames, log throttled to 1/sec, CPU time vs incoming frame gap distinguished. Full validation on correction required. Device trace remains needed.

## 2026-12-05 — Rain import correction
- Full validation #227 (409a782) FAIL at import: `ambient_weather.gd:167`, mixed BoxMesh/ArrayMesh ternary inferred Variant under warnings-as-errors. Explicit common `Mesh` type fixes the source expression without changing rain behavior. Full validation required on corrected commit; visual/performance acceptance pending.

## 2026-12-05 — Rain presentation correction
- Terrain full validation #226 (bfeda75) PASS. Rain replaces identical short boxes with thin varied translucent falling streaks, 160 normal / 240 storm instances, world-anchored horizontal field, wind-aligned motion and per-instance opacity. Open voxel ripples expand and fade at up to 16 sampled ground hits; no extra scene nodes, terrain writes or climate changes. Snow remains 64 visible instances. Regression screenshots and bounded particle/sampling checks in atmosphere suite; phone profiling and visual acceptance pending.

## 2026-12-05 — Owner-approved unified terrain style
- All 14 runtime non-air block IDs covered by original earthy voxel palette; grass sides retain stepped green cover over brown earth; four coordinate-selected variants for natural terrain, distinct mineral clusters for copper/silver/gold/iron/diamond/heavensteel, oak planks and separate voxel-ripple water. Runtime 512px atlas generated once, padded, mipmapped, cached; existing file preserved. Shallow rectangular visual relief max 96 patches × 10 triangles per chunk, no collision or save/generator changes. Owner explicitly authorized immediate integration and full validation. Android profiling and render approval remain open.

## 2026-12-04 — Owner-approved hair study V4
- Approved six hairstyle concepts (Short Brown, Side Part, Layered Bob, Curly Brown, Bald/Shaved, Silver Elder). Implemented as connected 16-cell normalized hair volumes with flat crown, ear openings, stepped front fringe, long bob/elder sides and greedy exposed-face meshing. Existing colors, identity IDs, clothing, rigs and animation contracts retained; no texture crops or GLBs. Added connectivity, bounds, crown and triangle-budget regression for all 24 identities. Full Godot validation required; compare actual studio previews to concept before final art acceptance.

## 2026-12-04 — Rustic character detail pass
- Owner requests more detail. Added stepped hair locks, ears, cheek and eye layers, split beards, visible shirt panels, collars, metal buckles, straps, role-specific workwear and small miner/farmer headgear, cuff/boot detail. Still six cached single-surface body meshes; triangle ceiling 1100 for body geometry (equipment separate). Higher geometry cost than original 600-triangle target; device profiling pending. Full Godot validation captures actual model preview sheets; visual acceptance not claimed until inspected.

## 2026-12-04 — Rustic voxel colonist direction
- Owner approved rustic voxel character design, varied natural skin/hair, ivory/charcoal/earth tones, chunky geometry, job-colored outfits. First implementation replaces six CL1 body mesh batches with deterministic, cached vertex-colored cuboids while retaining original animated joints/sockets/equipment, stable ID, scale and save format. Existing GLBs preserved. 24 identity variants; role updates refresh clothing even if scene ID is unchanged. New tests in CL1 suite; actual rendered and phone acceptance pending.

## 2026-12-04 — UI touch feedback
- Added shared node-bound tap animation (instant darkening, short release highlight and settle), tab fades, cancel/reset on hide, idempotent wiring and stable hit rectangles. Applies to decorated and plain buttons, dropdowns, check controls in HUD, management/profile, storage, settings, debug, Haven. No audio or gameplay changes. Full Godot validation pending.

## 2026-12-04 — Original voxel UI icons
- Owner approved the concept design, not cropped preview pixels. Created 72 fresh SVG atlas icons using faceted earthy shapes, dark outlines, material highlights and transparent backgrounds. Integrated navigation, resource indicators and selection actions; existing panel atlas and unmapped IDs preserved. Full Godot validation required; Android device and APK not requested.

## 2026-12-04 — Transparent HUD
- Removed gameplay HUD background plates and side zoom buttons. Existing touch pinch and mouse-wheel zoom remain. Transparent containers allow world input; buttons retain Frontier skins. Added dock transparency/input regression. Full Godot validation pending; no APK requested.

## 2026-12-04 — Visual failure recovery
- Visual validation 47342561544 failed on b299bee: duplicate HUD resized connection and outdated weather maximum assertion (auto-climate mode 4 is valid).
- Corrected dock callbacks and expanded weather boundary regression; registered atmosphere validation in full Godot CI. New full run pending; physical Android remains NOT RUN.

## 2026-12-04 — Owner CI policy override
- Run full Godot validation on every development change batch, including minor and visual/UI changes; no additional approval required. Focused workflows are supplementary, APK remains owner-requested only. Previous scope-only and manual-only instructions are superseded.

## 2026-12-04 — Mobile UI V2
- New branch ui/mobile-usability-v2 from 7f58c6c; no merge. Responsive 960×540 expand, landscape, Frontier 56×56 targets, resource chips and safe-area offsets.
- Colony groups/sections direct buttons, scrolling action cards and visible descriptions, Production headings; duplicate storage/center/save management shortcuts removed.
- Touch drag selects in Select mode, preview only on release, two-finger handling retained. More options collapsed by default; legacy two-corner fallback. Profile and Haven sizing updates.
- Visual CI and real-device acceptance not yet verified. Full Godot and APK not authorized for this batch. Corner handles/animation polish pending.


## 2026-12-06 — P0 ledger and shift save verification

- **Current phase:** P0 economy and scheduling verification (4L/4D).
- **Completed:** Added disk save/load regressions for claimed and carried blueprint materials, conserved stock recovery, night-shift scheduling after reload and the default day preference when the old save has no worker settings.
- **Modified files:** `tests/hauling_queue_test.gd`, `tests/colony_simulation_test.gd`, roadmap and checkpoint.
- **Verified:** Godot 4.5.1 economy group PASS 15/15 with the new assertions. Full Godot CI, APK and physical Android validation NOT RUN.
- **Pending:** Physical P0 acceptance and remaining device-dependent gates.
- **Blockers:** The device test needs an authorized representative ARM64 build.
- **Next task:** Run the P0 mining, placement, blocked-route, recovery, background/resume and older-save scenarios on Android. Record frame-time and memory measurements.

## 2026-12-06 — P0 chunk-boundary regression

- **Current phase:** P0 terrain reliability.
- **Completed:** A real queued boundary edit followed by a camera chunk transition rebuilds both affected chunks. The regression checks the removed block's top and exposed neighbor face in the published render mesh and concave collision shape.
- **Modified files:** `world/world_view.gd`, `tests/environment_test.gd`, roadmap and checkpoint.
- **Verified:** Godot 4.5.1 headless import and terrain group PASS 13/13. Full CI, APK and Android device validation NOT RUN.
- **Pending:** Economy ledger and shift regressions, broader P0 checks and physical acceptance.
- **Blockers:** Physical acceptance is still open. The quest and combat gates remain active.
- **Next task:** Run economy validation for ledger claims, in-transit stock, and saved work-shift preferences.

## 2026-12-06 — Quest and night progression handoff

- **Current phase:** Q1 specification on `game/colony-foundation`, audited at `7f58c6c`.
- **Completed:** Mapped Q1–Q8 to committed job events, calendar migration, reward receipts, night snapshots, combat dependencies and Android acceptance.
- **Modified files:** `docs/QUEST_NIGHT_PROGRESSION.md`, `docs/GAME_MASTER_PLAN.md`, `docs/AGENT_STATE.md`.
- **Verified:** Active owner restrictions and candidate code hooks checked against branch source. Gameplay, full Godot, and Android validation NOT RUN for this documentation batch.
- **Pending:** Q1–Q8 runtime delivery.
- **Blockers:** P0 terrain reliability and physical acceptance still open. Combat also requires RTS recovery and housing dependencies.
- **Next task:** Verify the queued terrain edit immediately followed by a chunk-boundary pan in the terrain suite. Resume Q1 after P0 acceptance.

## 2026-12-04 — Touch-first UI organization

- Full Godot 47328459613 PASS on 9a19a26 (same corrected Phase 9 gameplay). Owner requests less clutter and easier scrolling.
- Management preserves all 17 section IDs and command routing; five groups, four actions per page, separate live data and guide tabs, planned actions hidden from active action grids. No single long action list.
- Fixed colonist navigation with Status / Work / Tools / Bag / Profile tabs, existing controls and signals retained. HUD direct Colony/People/Stock/Haven access; grouped work/camera/settlement/settings popup menus; responsive dialog sizes and pinned chat composer.
- UI layout fixture covers group completeness, action pagination, fixed profile header, chat preview/reset, landscape fit and screenshot evidence. Visual validation pending; physical Android touch/keyboard, actual frame pacing and owner review NOT RUN. No gameplay logic or save changes, no APK, no main merge.

## 2026-12-04 — Phase 9 Haven Intelligence offline foundation

- Phase 8 focused economy 47320664445 PASS on bd76abd.
- Implemented ai/offline_command_parser.gd and ai/objective_manager.gd, persistent single Wood stock target, contextual increase, query/pause/resume/cancel and bounded real woodcut designations. Existing jobs/roles/stock accounting authoritative. Cancel stops planning, does not revoke accepted jobs.
- Haven chat via Overview, explicit preview and confirmation, live progress and bounded unsaved transcript. No remote AI, API credentials, combat, or map change. Copper, housing and multi-step intents not yet implemented.
- haven_intelligence_test registered economy/all/full. Run 47325155959 on acadd0b failed (14/15 suites passed; parser failed, persistence and real tree designation passed). Root cause: global hyphen replacement converted negative input to positive. Normalize only the mag-ipon verb; require ASCII digits and integer schema version. Expanded signed/malformed-input regressions; corrected economy CI [47326780858](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47326780858) PASS 15/15 on d8ad4fa. Owner requested full Godot [47328459613](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47328459613) on workflow-only 9a19a26; PASS. Manual-only workflow restored. Physical Android, end-to-end harvest/haul objective, optional cloud approval/deployment and remaining Phase 9 gates open.

## 2026-12-04 — Phase 8 local progression foundation

- Phase 7 focused economy 47317652278 PASS on ea9cae8.
- New settlement_progression.gd and colony integration: bounded round-trip survey through existing movement, saved paused expedition/resume, return-only survey records, local one-per-day barter with atomic stock claim, two paid research unlocks that modify real irrigation and workshop processing. UI actions and regression fixtures wired.
- No physical merchant, distant expedition, full map overlay, new industrial line, diplomacy or combat. No AI or map changes. Existing gates remain open.
- settlement_progression_test registered economy/all/full; focused economy validation pending. No full Godot or APK requested in this turn.

## 2026-12-04 — Phase 7 deterministic nonlethal events

- Phase 6 full 47314985074 PASS on 9cc84f5; preserve d49efb3 CL1 presentation and documentation.
- Implemented bounded event_director.gd: two reversible opportunities, two mild challenges (Normal opt-in), forecast, response, activation, cooldown, early safety resolution and persisted 12-entry history. Existing crop/shore rates only; no grants or destruction.
- Events UI actions and notices wired; test lifecycle, fairness, save/load, clock pause and rates. Registered economy/all/full; focused economy CI pending. No full Godot dispatch or APK requested in this turn.
- RTS combat is still deferred by roadmap physical gates, not implemented. Next verify event suite, complete physical acceptance and extend event/defense slices only when eligible.

## 2026-12-04 — CL1 colonist presentation

The five CL1 body styles share joint-mounted face and workwear details across all 11 model variants. Godot 4.5.1 Compatibility passed CL1 view integration, legacy colonist imports, the local visual-only suite and frozen-world startup. See the [rendered lineup](images/colonist-lineup.png). Physical Android frame time and owner art review remain open.

## 2026-12-04 — Phase 6 climate, irrigation and terrain queue

- Phase 5 full 47313022394 PASS; physical acceptance remains open.
- Climate derived from persisted world seed/clock; six-hour windows, four four-day seasons, clear/cloudy/rain, forecasts, bounded growth/collection rates and auto visual atmosphere using existing rendering. No terrain generation change.
- Cached irrigation based on existing nearby static water; dry fallback and per-plot status. Read-only biome/underground stand inspection. Preserve old saves and existing water placement. True fluid simulation and expanded cave/biome content deferred.
- Preserve pending loaded dirty chunks across refresh, including buffer, and retry stale active loaded chunks; new queue regression (actual collision/device QA open).
- environment_test registered in focused and full suites; owner-authorized [Full Godot 47314985074](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47314985074) on 9cc84f5 registered; result pending. Manual-only trigger restored. No APK or combat.

## 2026-12-04 — Phase 5 production, rooms, economy and social foundation

- Phase 4 focused economy 47311172590 verified successful; preserve latest documentation reconciliation f2935e9.
- Added daily_economy.gd, commit-point recipe/build/farm/water signals and mining/wood/recovery counters, two-day bounded snapshot in existing craft save. No transfer production or double-counted claims; first day partial. Equipment/utility outflows not included.
- Added workstation room classification, supply growth-readiness reasons and bounded observational familiarity with profile/save integration. Existing terrain, job control, roles, combat-disabled and population unchanged. Tests extended in settlement_test and colony_simulation_test. Full Godot explicitly requested: [47313022394](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47313022394) on eb311e9 registered; result pending. Manual-only trigger restored. Physical QA, P0 chunk rebuild regression, completed-building copying, social action expansion and recruitment remain open.

## 2026-12-04 — Phase 4–9 roadmap reconciliation

- The [Phase 4 acceptance table](GAME_MASTER_PLAN.md#phase-4--finish-the-existing-colony-loop-on-android) maps the live terrain, stockpile, construction, survival and scheduling systems to their remaining work. Phase 5 reuses the Phase 2 production and Phase 3 settlement systems. Phase 7.6 retains the optional persistent RTS direction. Phase 9 stays deferred.
- Local Godot 4.5.1 gameplay at `7caaf76`: terrain 12/12 and economy 11/11 passed. No full CI dispatch, APK export or physical-device run for this documentation change.
- Next terrain regression: edit a loaded chunk and cross a chunk boundary before the queued rebuild starts. Check that the edited mesh and collision update. See the [execution queue](GAME_MASTER_PLAN.md#immediate-execution-queue-and-handoff).

## 2026-12-04 — Phase 4 and persistent survival RTS direction

- Full Godot 47304089180 PASS e36322d; three settlement_test sections PASS. Integrated automated Phase 3 accepted, physical and expanded variants open.
- Added owner-approved additive RTS/night zombies to Phase 7.6, persistent existing world and no stages/map reset. No combat implementation, Phase 9 remains deferred.
- Phase 4: read-only typed material ledger (stock, claims, ground/cargo, build escrow, workshop/furnace transit and fuel); individual day/night work preferences in profile, existing saves default day; urgent producer override retained. Added economy/full-suite regressions to existing tests. Focused economy CI pending. Historical transaction history and physical gates open. No full Godot, APK or merge.

## 2026-12-04 — Phase 3 remaining construction/housing batch

- Verified terrain 47267017398 PASS on 54f49e6, completing 3.4 automated scope. Owner requested remaining Phase 3 plus full Godot.
- 3.5/3.7 derived bed-containing rooms require solid floor, two-high walls, roof and door; count only bounded depot-reachable bed stands (16 access checks, room cap 64). Cached by terrain revision/depot/world; no persisted room IDs or changes to existing ground/bed recovery. Capacity is one meal and drink per supported resident, not sustainable population forecast; no forced recruitment or increased cap before Android profiling.
- 3.6 copy queued selected non-scaffold components and relative dependencies/layer groups. Optional Stone substitution only at bottom layer, original roof/furniture retained. Preview real recipe costs, reject overlap/unsupported sites/queue overflow, atomic commit; no copied escrow, progress or reservations. Clipboard transient.
- 3.8 settlement_test covers rooms, access, supply capacity, atomic copy/substitution and 64-order typed save/cancel conservation. Registered in terrain/economy/all and full validation. Full Godot explicitly requested, one guarded workflow-file trigger because connector lacks dispatch; [Full Godot 47304089180](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47304089180) on e36322d registered and in progress; manual-only trigger restored. No APK or physical benchmark. Broader room types, completed structure copying and population growth remain open; do not mark full Phase 3 accepted without evidence.

## 2026-12-04 — Phase 3.4 safe demolition and recovery

- [Focused terrain 47262659094](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47262659094) PASS 11/11 on a16f800; Phase 3.3 automated acceptance cleared. Android layout open.
- Furniture mining now checks both footprint cells for worker body/head/above, storage and other existing terrain protections when designating, reserving and completing. Final reach and planned stable-stand check matches ordinary mining. Blocked removal retains order and releases assignment; existing drop-cap guard preserves the object until salvage fits. Preserve 2 Wood salvage (equivalent to 4 Planks), ordinary Stone/Dirt rules, old saves and no structural collapse.
- Extended mining_jobs_test (existing terrain/all/full registrations) with actual bed/door reservations, support protection, secondary-cell occupancy, stale reach, late storage protection, exhausted drop ledger and exact-once typed salvage. Focused terrain CI pending. No full Godot or APK. Next verify, then 3.5 functional rooms.

## 2026-12-04 — Phase 3.3 construction catalog and inspector

- [Focused terrain 47232473322](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47232473322) PASS 11/11 on 8c16134; both scaffold regressions PASS. Phase 3.2 automated gate cleared; device QA open.
- Existing Door, Bed and House shortcuts now route to single placement after clearing stale preview. Categorized selector, accurate alternative Wood/Planks preview, full furniture footprint inspection, typed escrow/priority and read-only bounded construction queue demand summary.
- Extended controls_test (already registered in terrain/economy/all and full) for command routing, footprint lookup and nonmutating accounting. Focused terrain pending. No full Godot, APK, asset or save schema change. Next verify, then 3.4 safe demolition and recovery.

## 2026-12-04 — Phase 3.2 scaffold access lifecycle

- Independently verified [Full Godot 47111936354](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47111936354) PASS on 5841a71; all job steps succeeded. Phase 3.1 automated gate cleared, Android physical acceptance open.
- Existing scaffold abandonment suppression was transient and could regenerate cancelled access on reload. Persist bounded optional scaffold_suppressed coordinates in existing build save; only valid existing targets restored, including abandonment saved before housekeeping. Cancel/reissue of the original order clears its suppression. If placed temporary Dirt is replaced, cancel any owned automatic cleanup designation before erasing ownership so it cannot mine the replacement.
- Added deterministic before/after-housekeeping JSON roundtrip, explicit reissue and replaced cleanup fixtures to scaffold_test (already registered in terrain/all/full). Focused terrain CI selected; result pending. No full Godot or APK initiated in this batch. Next verify terrain, then 3.3 categories/blueprint inspector.

## 2026-12-03 — Phase 3 construction roadmap and lifecycle slice

- Owner authorized Phase 3 and full Godot validation. Phase 2 economy 47102162406 PASS 10/10; requested Android QA APK 47105020474 on 2baf971 PASS (physical testing remains open).
- Reconciled Phase 3 IDs 3.1–3.9 with existing 4B/5.2/5.5 backlog in GAME_MASTER_PLAN; no existing roadmap removed. Implemented 3.1: complete validates entire furniture footprint, existing one-second scaffold cadence reconciles replaced targets with cancellation and typed escrow refund, save restore rejects overlapping target footprints. Temporary missing support remains queued; duplicate anchor not refunded twice. Added deterministic builder_jobs_test fixture (already registered in terrain/all and full CI).
- Owner-authorized full validation triggered on this batch using a workflow-file push plus exact commit-message guard because direct workflow dispatch is unavailable in the connector. No gameplay push trigger without explicit marker; restore manual-only after run registration. [Full Godot run 47111936354](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47111936354) registered on 5841a71, in progress at inspection. Manual-only trigger restored after registration. Full result pending, new APK/device NOT RUN. Phase 3 NOT COMPLETE; next verify run, then remaining access/blueprint/demolition/rooms/capacity/stress tasks.

## 2026-12-03 — Phase 2 focused economy acceptance PASS

[Gameplay function tests / economy 47102162406](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47102162406) on db1989b completed successfully: 10/10 scripts PASS, 0 failed; job logs independently confirm mixed production queues, furnace fuel and legacy migration, and complete colony simulation including stone/copper processing and equipment wear. The Phase 2 focused automated economy gate is cleared; this supersedes earlier pending economy notes and resolves the failing colony_simulation_test identified in full run 47100061644. Full Godot validation on the corrected revision, rendering smoke, Android APK and physical device acceptance remain NOT RUN; previous full run remains FAIL in history. Continue the next approved roadmap slice subject to remaining acceptance gates; Phase 9 stays deferred. No gameplay, asset or workflow changes in this reconciliation.

## 2026-12-03 — full validation regression reconciliation

- Owner-started [full Godot 47100061644](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47100061644) on 8c2b4a3 FAILED only colony_simulation_test in the 22-script colony group (21/22 passed); rendering smoke skipped. Mixed production queues, furnace fuel/legacy migration, low-stamina bed search, mining, construction and hauling passed within that run. Earlier focused economy rerun was owner-cancelled.
- Found stale integration expectations: stone fixture rejected now-valid mixed recipe enqueue, and later copper fixture still used the workshop and no fuel. Updated fixtures to assert locked active recipe, FIFO tail save/remove, typed cancellation, independent furnace routing, actual Wood fuel consumption/refund and JSON round trip; no gameplay rule changes or removed checks. Registered colony_simulation_test in focused economy (already in all and full validation). Push-triggered economy CI selected; result pending. No new full Godot, APK or device test authorized by this batch. Phase 2 integrated acceptance remains open until results are verified.

## 2026-12-03 — Hauler visual model prototypes
- Owner approved original six-tier Hauler visuals: hand carry, shoulder sack, carrier frame, wheelbarrow, cart and Haven Sled; six GLBs plus ten optional shared rank badges, editable deterministic generators and Blender multiview previews. One/ two wheel nodes are separate for future animation; no embedded animation. Existing CL1 baked crate retained. No gameplay, catalog, file renames or integration changed. Asset license selection pending owner review.
- Blender reimport/geometry and local isolated Godot 4.7.2 visual import PASS. Added scoped `tests/hauler_models_visual_test.gd` to Visual validation for Godot 4.5.1; visual CI PASS on 0574a7e (run 47096947146). Actual rig attachment, animated wheels, narrow paths/stairs fallback, optional glint, asset comparison, physical Android and performance NOT RUN. See assets/block_library/equipment/hauler/README.md.

## 2026-12-03 — reported Android lag during low stamina

- Owner reports low-stamina stutter. Latest successful APK visible in Actions: 46804042467 on 670104a; confirmed old bed_route uses up to eight 256-expansion A* calls every 2 simulation seconds per resting worker. Replace with one local multi-goal BFS, cap 128 discovered cells and 12 steps, one colony-wide search per 0.5 simulation seconds; failed searches wait 8 seconds while workers recover on ground. No changes to stamina gain, safe clearance, needs or existing cargo rules.
- Added deterministic regression in already registered colonist_v2_gameplay_test: three exhausted workers with disconnected beds, bounded search count, ongoing ground rest, reachable bed and no-bed fast path. Focused colonist-v2 CI pending; Android profiler/physical reproduction NOT RUN. Latest mixed-queue rerun 47090108214 cancelled; separate full Godot 47090887068 was in progress, not initiated by this patch. No APK build.


## 2026-12-03 — mixed production queue regression recovery

- [Economy CI 47087730242](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47087730242) FAIL 8/9; equipment_progression_test reported only mixed production fixture FAIL, fuel escrow/advanced equipment/ore generation passed. Import succeeded. Normalize finite integral JSON stock targets before integer membership checks; compare queue IDs explicitly in fixture and add per-stage ledger diagnostics to isolate any remaining failure. Exact failing assertion unavailable from original logs; focused rerun required. No full Godot/APK/device run.
- [Visual CI 47088440839](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47088440839) PASS on 6242eb1 after furnace mesh channel fix; presentation retained.


## 2026-12-03 — furnace mesh repair
- Visual 47086829363 FAILED only furnace fixture: stale tangent channel from original surface after chimney vertices appended caused invalid array format and empty body. Other visual steps including atmosphere PASS. Build fresh attribute arrays, validate vertex channels and indices, guard surface creation, preserve original fallback on error. Stronger fixture requires actual visible idle body, exact geometry and four evidence PNGs; new visual CI pending. No gameplay/GLB/APK changes, Android NOT RUN.


## 2026-12-03 — Phase 2 mixed production queues

- Furnace/fuel [economy CI 47084408417](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47084408417) PASS on f3a9744. Animated furnace presentation 259dd8b retained unchanged; its separate visual CI 47086829363 was running at this checkpoint.
- Both processors support up to 16 total explicit batches (FIFO mixed recipes), pause after committed work, defer an unstarted recipe group, remove unstarted batch, independent repeat recipe and selectable 4/8/12/24 stock target after explicit orders. Keep recipe locked throughout transport and buffered escrow; existing fuel/refund/route semantics preserved. Optional save fields validated and capped; legacy scalar counts supported. Production menu displays both queue orders and controls.
- Extended equipment regression for FIFO, defer/remove, pause, stock targets, independent furnace escrow and malformed/legacy save. Economy CI pending. Full Godot/APK/physical Android NOT RUN. Phase 2 automated verification requires this final economy result; physical acceptance remains open.


## 2026-12-03 — animated furnace presentation
- Owner approved furnace preview and asked for in-game fire animation. Reused existing BL-R7.2 stone-brick furnace mesh, shared atlas, appended hollow chimney and three bounded flame cuboids. Active fire reads actual processing, paid Wood fuel, buffered ore and worker state. Compact rear-edge display avoids changing the existing traversable station rule; no collision, gameplay, saves or GLB changes. Added furnace visual regression and 4 PNGs to Visual validation. New CI pending; Android and art review NOT RUN.


## 2026-12-03 — Phase 2 dedicated furnace and fuel

- Automatic overflow balancing [economy CI 47079396409](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47079396409) PASS on 4806107. Split metal recipes into an independent furnace station and queue; copper, iron, gold and Heavensteel need one Wood fuel per ore. Diamond cutting stays in workshop. Hauler physically delivers ore and fuel together, Builder processes, output enters ordinary drop hauling. Fuel rechecked against available stock at pickup; ore and fuel escrow refunded on cancellation/invalid site, consumed only on successful output. No new resource IDs or asset files; simple ground marker.
- Existing craft save dictionary gains optional nested furnace state; legacy metal queue/site migrated, unfueled legacy ore escrow returned. Added production controls, focused economy regression registration and equipment/fuel tests. Economy CI pending; full Godot/APK/device NOT RUN. Next: verify and implement mixed production queues.


## 2026-12-03 — Phase 2 automatic stockpile balancing

- Satellite blueprint supply [economy CI 47076985115](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47076985115) PASS on dbf29c2. Added opt-in satellite overflow balancing as idle Hauler work after ordinary collection, explicit exports and blueprint supply. At 80% source fill (minus reserved outgoing stock), reserve real transfers keeping at least 75% source stock and capping destination fill at 50%, including incoming claims. Prefer main then eligible receiving satellites. Filters, work zones, routes and bag capacity apply; explicit export overrides auto mode.
- Optional auto_balance field defaults off in old saves; existing claims and cargo recovery unchanged. Stockpile dialog toggle; regression covers disabled mode, filter, two workers, projected destination cap, save, manual override and conservation. Focused economy CI pending; no full Godot/APK/device validation. Next: verify economy, dedicated furnace and fuel.


## 2026-12-03 — Phase 2 direct satellite blueprint delivery

- Direct stockpile exports [economy CI 47075120405](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47075120405) PASS on 0d59429. Added main-first fallback to receiving satellites for complete Wood/Planks recipes, real pickup and delivery, bounded by existing four satellite limit and blueprint batch size. Source reservations share accounting with export transfers, release on cancel, and consume only at pickup. Existing promised pickup survives configuration changes. Building order shortage status includes eligible satellite recipes.
- No new save schema: unpicked reservations reset without removing goods; picked undelivered recipes recover to main ledger exactly once under existing policy; delivered escrow uses normal construction and cancellation refund. Dirt/Stone construction and other consumers retain main-stock transactions.
- Added hauling regression covering competing Haulers/exports, cancellation, before/after pickup saves, direct delivery and refund. Focused economy CI pending; full Godot, APK, physical Android NOT RUN. Next: verify economy then automatic stockpile balancing.


## 2026-12-03 — Phase 2 direct stockpile export routes

- Collection priority economy [CI 47072675253](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47072675253) PASS on 1452d7d. Added selectable main/satellite export destination in Stockpile dialog. Real Hauler transfers reserve source quantity and destination capacity; receiving-only targets prevent autonomous cycles, filters and work zones apply. In-flight promises remain unchanged by reconfiguration. Removing empty destination disables referring exports. Save v1 optional stable export_target defaults to main for legacy saves; invalid explicit routes stop.
- Existing hauling regression extended for two Haulers, full main, filtered destination, partial capacity, cancel, before/after pickup save, conservation and removal. Economy CI pending; full Godot/APK/physical Android NOT RUN. No new models. Next: verify economy, then direct construction delivery from satellite stock.


## 2026-12-03 — Phase 2 collection priority

- Bag progression [focused gameplay CI 47033189470](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47033189470) PASS on 8bf47e4; full Godot baseline 20dd832 PASS remains separate.
- Implemented bounded drop selection: low food/water stock first, then missing active build materials, then nearest routine cargo. Main-depot incoming claims reduce outstanding demand; satellite stock is not counted as main supply. Every fourth successful drop assignment uses the rotating queue to prevent priority starvation. Existing eight-drop scan, work zones, filter/capacity and claim ownership retained. New drop claims require a reachable delivery site including main depot. No changes to in-flight cargo, save schema, assets or existing higher-level job dispatch.
- Extended hauling_queue_test (existing economy/progression/full registrations) with survival, construction, incoming reservation, fairness and conservation checks. Focused economy workflow requested; result pending. Full Godot, APK, visual and Android NOT RUN for this batch. Next: verify economy; then explicit satellite-to-satellite transfers.


## 2026-12-03 — Phase 2 bag material progression

- Owner authorized Phase 2 after successful [full Godot 47028439225](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47028439225) on 20dd832. Phase 1 automated integration gate PASS; physical touch/offline/FPS and broader access stress acceptance remain open. Restored manual-only full Godot trigger.
- Added six stable bag material tiers, 16–56 base carrying capacity, retained +0–10 rank and Strength bonus. Tier costs 4 next-tier materials; rank costs 2 current materials. No gold requirement, no downgrade, no cargo/claim mutation or new artwork. Profile and optional v1 bag_tier persistence integrated; old saves retain Wood rank.
- Extended hauling and profile regression tests, selected focused progression CI; results pending. Full Godot for this new batch, APK, visual and Android NOT RUN. Next: verify progression, then collection priority and satellite-to-satellite hauling.

## 2026-12-03 — P0 construction closure and integration gate

- Previous [terrain CI 47026661260](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47026661260) PASS on c0147b2. Extended projected construction clearance to both bed footprint cells; furniture blocks passage but does not provide jump support. Open doors retain existing behavior. Pausing a closing order cancels its evacuation requests while preserving delivered resources.
- Added deterministic bed corridor, pause/resume and material conservation coverage to builder_jobs_test (already registered in terrain and full Godot). Owner explicitly requested full Godot validation before proceeding to Phase 2. Connector has no dispatch action; this batch uses a workflow-file-only push with explicit phase1-validation marker, guarded against ordinary gameplay pushes. Restore manual-only trigger after this integration run. Result pending; physical Android/APK NOT RUN.
- Phase 1 remains open until integrated results and remaining access/traffic/placement acceptance are reconciled. Do not start Phase 2 on a failed or pending result.

## 2026-12-03 — Protected excavation clearance integration (P0-3)

- Fixed the simulation-level clearance merge reintroducing saved excavation columns blocked by satellite floors, even after the dig planner excluded them. Probe only the bounded storage footprint; ignore protected stale individual designations. Neighboring legal excavation still requests clearance and the protected column resumes after empty satellite removal.
- Extended the existing dig depth regression (already registered in focused terrain and full Godot suites) to check the actual simulation clearance map, stale individual target and recovery. Focused terrain workflow selected for this batch; results pending/not yet verified. Full Godot, APK and physical Android NOT RUN. No asset or save schema changes.
- Next: inspect focused terrain CI outcome and fix failures, run focused economy when authorized tooling permits, then continue P0 placement/clearance acceptance.

## 2026-12-03 — Excavation around satellite stockpiles (P0-2/P0-3)

- Reproduced a stair being accepted through a satellite floor and a saved protected upper target preventing the next lower job in a neighboring column. New ordinary areas skip the conflicting column. Stair and ramp previews report the conflict before any order or depth authorization is created. Stored goods and protected floors remain intact.
- Previously saved conflicting jobs remain available to cancel or resume when the empty satellite is removed. Their protected target no longer requests worker clearance or holds up unrelated ordinary excavation. Ordered tunnel stages keep their original dependencies.
- Godot 4.5.1 local terrain suite 11/11 PASS, including mixed-area acceptance, atomic stair rejection and recovery of a blocked saved plan. Previous repair commit `6338b72` covers oak atlas and felled-tree job replay. Combined gameplay CI and physical Android acceptance are tracked separately.

## 2026-12-03 — Oak atlas regression and mining order recovery (P0-2/P0-5)

- Reproduced the wooden voxel failure on `7abcb02` with pinned Godot 4.5.1. The V3 ores added 18 valid face entries (174 → 192). The oak test now checks all six face UVs against tile 84. The atlas-wide test still checks the complete lookup. Registered the wood regression in terrain, worldgen and all gameplay groups, with atlas and save coverage in terrain.
- Reproduced a valid mining order under a harvested tree disappearing on load. The playable load path now restores storage and woodcut state before replaying mining orders. Replayed orders use the regular terrain protections while allowing a temporarily occupied target to remain pending. Extended the woodcut/stockpile save test to reject stale orders under a satellite and a standing tree and retain the felled-tree order with its stock intact.
- Local Godot 4.5.1: terrain 11/11 PASS and economy 8/8 PASS. Previous focused [equipment/enhancement CI](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46890674384) and [atmosphere CI](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46890265403) both passed on their respective commits. Current combined gameplay CI pending. Full validation, APK export and physical Android QA NOT RUN for this batch.
- Next: verify the combined gameplay run on this revision, then continue the P0 access/clearance and placement acceptance work. Physical touch, offline save/reload and frame pacing still require a representative Android device.

## 2026-12-02 — Primary tool enhancement +1–10
- Owner assigned enhancement while separate visual agent handles atmosphere. Added material-paid +0–10 ranks for Wood and current paid tier, 1/2/3/4 same-tier material cost at successive rank bands, 2.5 percentage points shorter nominal work time each rank, max 25%. No durability reset or change to ore gates. Existing Wood pool preserves its own rank on repair/role swaps; paid rank survives same-material exchange but is lost on break, role reset or material change; enhancement cost is not salvaged. Worn Wood bonus inactive until repair.
- Idle-only atomic stock transaction, respects claims and movement/cargo; profile shows rank, next cost and refusal reason; existing save signal persists optional wood_rank/paid_rank fields (legacy +0, bounded recovery). Stable equipment_glint_rank() hook only; external visual agent owns rendering/assets. Existing bag progression untouched.
- Expanded existing equipment and profile regression cases and triggered focused progression CI only. Runtime pending; full Godot, visual and Android NOT RUN. Next verify CI and fix failures, then enhancement balance and bag material tiers.


## 2026-12-02 — V9 background renderer replacement
- Visual 46887056871 FAILED with cloud movement delta 0.0 and cloud toggle delta failure; other visual jobs passed. Do not repeat the failed GLES3 sky UV normalization. Replaced sky pass with CanvasItem shader / dedicated negative CanvasLayer and Environment.BG_CANVAS, with pointer input ignored, Low/cutaway hiding and correct foreground compositing. Existing pixel assertions unchanged, additional gameplay orthographic motion and opaque terrain checks. New Visual validation pending; no gameplay or APK changes. Device NOT RUN.


## 2026-12-02 — V9 visual CI root cause repair
- 46881230599 failed import because equipment registry IDS was not a constant expression; 17149dd fixed it and gameplay 46883046615 PASS. Visual retry 46884004272 passed import, material/geometry, model/animation and frozen-world, but failed actual rendered cloud movement (one atmosphere assertion). Confirmed Godot 4.5.1 GLES3 sky source supplies gl_FragCoord.xy instead of normalized SCREEN_UV (upstream issue #121522). Repair normalizes by render-target size and flips Y only on Compatibility, preserves existing movement pixel threshold, adds visible cloud-toggle check and settles two frames per capture. Visual retry pending; device NOT RUN, no APK or gameplay changes.


## 2026-12-02 — Gameplay registry compile repair
- Gameplay run [46879976080](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46879976080) on 169812f FAILED at import: tool_registry.gd:50, IDS constant expression. Progression tests were skipped. Replaced all three concatenated constant arrays with equivalent literal arrays, preserving stable IDs, paid ordering and equipment behavior. Added exact membership regression and requested only focused progression CI. Runtime result pending; full Godot, visual and Android NOT RUN for this repair.

## 2026-12-02 — V9 atmosphere
- Prior expanded visual run 46776789748 PASS. Original atmosphere implementation fe47d3f: sky shader (screen-space background, stepped animated clouds, square sun/moon/stars), weather palette, dawn mist, optional low-intensity storm lightning, capped ground splash and growing snow patches. Graphics custom options and scrollable dialog; only loaded exposed voxels sampled; no GLBs, new block IDs, terrain/save edits or simulation weather. Lightning default off, no thunder audio. Dedicated atmosphere renderer fixture added. Latest visual CI pending; Android profiling and screenshot art review NOT RUN.


## 2026-12-02 — Equipment progression and V3 ore generation
- Prior colonist progression b0937fd gameplay [46877357713](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46877357713) FAILED on GDScript reserved identifier trait at colonist_state.gd:60. Renamed to trait_slot in 82a6276. Combined regression still pending, not PASS.
- Added stable tool IDs 13–24: Iron, Gold, Diamond, Heavensteel pickaxe/axe/mallet. Two processed materials each, durability 420/80/800/1600 and duration factors .65/.40/.55/.45. Gold optional fastest, low durability; advanced ore gate Copper+ for iron, Iron/Diamond/Heavensteel for diamond, Diamond/Heavensteel for Heavensteel. Legacy ore behavior retained. Existing paid equipment transaction, wear, salvage and auto replacement generalized; new profile options and stable asset IDs. Existing visual placeholders retained.
- Appended terrain IDs 12–14, processed item IDs 106–109, recipes 4–7, production commands and inventory/filter options. Existing single-input workshop processing handles iron/gold smelting, diamond cutting and Heavensteel refining; fuel/furnace-specific structure not implemented. New worlds use generator V3 with same starter terrain and deep ore noise; V1/V2 saves keep their original generated blocks and cannot find newly generated advanced ores. V3 persisted through existing versioned save and snapshot paths. Existing atlas tiles temporarily reused, no new textures/models. Distinct ore artwork and balance/rarity profiling pending.
- Added equipment_progression_test; expanded atlas and management regressions; combined progression gameplay suite includes prior colonist and economy regressions. Full Godot suite registration only, no dispatch. Current validation pending; physical Android/visual/APK NOT RUN. Next verify, then equipment enhancements and specialized furnace, armor and bag tiers.


## 2026-12-02 — Colonist Development V3 first progression slice
- Verified storage e2cb428 via [economy gameplay 46862171650](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46862171650) PASS. Physical Android NOT RUN.
- Five mastery tracks Mining/Timber/Building/Hauling/Farming; successful ore breaks, terrain/building jobs, tree cutting, actual deliveries, farming stages and completed crafting award bounded XP and job counts once at commit. 50 XP per level, levels 1–20, cap 950 XP, job count cap 1,000,000. No XP for reservation, blocked job, or pickup. Five deterministic ID-derived traits provide +5/-5 base attributes, skills raise related stats to max 70. Strength adds up to 4 bag units; strength/dexterity/mastery work duration factor clamped 0.78–1.05, endurance energy factor 0.84–1.05, agility movement cadence 0.88–1.0 cells/tick (one cell/tick hard collision cap), intelligence modifies XP. Existing fixtures remain baseline unless progression explicitly enabled; playable/debug workers opt in. Tuning provisional.
- Optional version-1 worker_settings.progression stores skill counters, maintenance preference and preferred paid tool. Missing/invalid fields recover bounded defaults; no schema bump. Profile lists skill levels/current XP/job counts, five stats and trait; maintenance toggle persisted. Default auto-maintain ON; idle workers use normal routes to main depot, consume unreserved Wood for worn wood or buy previously selected paid tool after break, no free paid replacement or interruption of jobs, cargo, manual movement or rescue. If no supplies, existing slow worn wood fallback remains. Paid tools replaced on break, not repaired before break. No new assets, tiers or API.
- Extended colonist_v2_gameplay_test and colonist_profile_test with real work/haul XP, no XP on failure, caps, JSON round trip, malformed counters, actual material claims, opt-out, safe replacement and manual movement refusal. Current-head focused gameplay validation pending. Full Godot/visual/APK/device NOT RUN. Next verify and tune; then new material tiers/furnace/equipment progression.


## 2026-12-02 — Storage V2 first vertical slice
- Verified prior rescue commit 1fa8ca9: gameplay [46858700804](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46858700804) PASS. Full Godot NOT RUN on that batch.
- Implemented main depot plus up to four satellite material buffers (256 units each, +512 prototype expansion). Stable IDs, exact position, individual filters and low/normal/high priority; route to nearest feasible site within equal priority. Real separate inventories and per-site incoming reservations, no teleporting goods. Existing consumers use main ledger; satellites accept materials, not food/drinking water. Enable export to drain a buffer through ordinary Hauler pickup/transport with reserved source goods and main capacity; new incoming orders avoid exporting buffers. No direct satellite-to-satellite routing or consumer pickup yet. Delete empty/claim-free buffers only. Ordinary mining/build placement protects satellite feet/head/floor. Old main relocation unchanged except overlap refusal.
- UI Storage Settings site selector, Add satellite tap mode, priority/filter/export/capacity/removal, actual counts and reused crate marker; no new asset. Restore optional satellite rows in v1 logistics, in-flight cargo recovered once to promised destination, unpicked source stock remains in its buffer. Invalid saved satellite geometry recovers valid goods into main. Active routes/claims remain transient. Bounded drop scans and site searches; Android profiling NOT RUN.
- Extended hauling_queue_test with placement/protection, per-site claims, filter changes, in-flight save recovery, transfer cancellation and real transport, conservation, empty removal, old save. Economy suite includes controls test. Current gameplay-only validation pending; no full Godot, APK, visual or device validation. Next: verify and fix economy regression; later generalized consumer logistics and colonist XP/traits.


## 2026-12-02 — owner CI routing and bounded rescue
- Verified previous e29cd00: [gameplay 46856589421](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46856589421) PASS; [full Godot 46856589452](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46856589452) PASS (launched before new owner CI policy). Group-only runs on a1813ef were cancelled in favor of that combined commit. Device NOT RUN.
- Owner explicitly directs gameplay-only changes to Gameplay function tests ONLY. Commit bfe8df8 made full Godot workflow manual-only and updated AGENTS, development/asset-validation skills and README. Keep all full-suite cases; no auto full Godot or APK on ordinary gameplay batches. Visual-only changes use Visual validation. Small increments use [skip ci].
- New explicit Rescue command for one selected idle worker: first try normal return; otherwise search four cardinal single-wall openings, same-level solid floor, two body cells, reachable far-side route to a free depot stand, qualified dig worker with reachable stand on either side, and ordinary mining protection. Reject edited/player-built blocks, ores/water/furniture, occupied/protected columns, existing excavation floors/designations and conflicting construction. One active rescue; at most two natural blocks, normal staged top-down high-priority excavation and normal drops. After completion use ordinary return when worker idle, never teleport or override cargo/manual routes. Cancelling the dig cancels the automatic return when processed. Excavation persists normally; return intent is transient. No general shaft/tunnel routing, no guaranteed rescue of arbitrary isolated pockets.
- Regression in colonist_v2_gameplay_test: actual two-block excavation, preserved floor/roof, conserved drops, safe return, no eligible builder/edited wall refusal and cancellation. Existing gameplay suite registration retained. New gameplay-only validation pending. Full Godot / visual / Android export and device NOT RUN for this batch. Next: verify rescue and proceed with multiple stockpiles once P0 is stable.


## 2026-12-02 — underground visibility and access recovery
- Last verified automated baseline remains 0dc0fce (gameplay 46852956396 and full Godot 46852956364 PASS). Prior group/feedback tests 46855493891 and 46855493877 still running when this slice began; do not infer PASS from source.
- Locate colonist from Profile or selected controls centers the actual feet position and clips overhead terrain to feet Y+1 if an actual roof exists or cutaway is active. Existing Move to also locates the worker. Quick layer +/-1 and Full view plus slider preserve explicit move selection; work previews still clear. Rebuild uses existing revisioned mesh/collision pipeline, no terrain edits or new assets. Hidden or unloaded colonists cannot be picked; newly visible workers still snap through frame sync. Site markers may show at their own visible depth.
- Explicit Return command requests normal safe paths to one of five depot-adjacent feet cells, individually for group members, respects cargo/rest/occupancy/queued terrain and unique manual destinations; failure preserves prior orders and advises inspecting access stairs. Not automatic excavation, teleportation or general rescue of fully isolated shafts. No new save schema or gameplay resource cost.
- Tests extended in controls_test, colonist_profile_test and colonist_v2_gameplay_test: constructed-roof locate, cutaway/group preservation, no terrain mutation, profile locate signal, real descending-route return, severed access and cargo refusal. New batch validation pending; no APK or Android device testing. Next: verify combined group/cutaway/access regressions, then general underground rescue and multiple stockpiles (not implemented in this slice).


## 2026-12-02 — group movement and excavation feedback
- Independently verified baseline 0dc0fce: focused gameplay 46852956396 PASS and full Godot 46852956364 PASS, including scaffold lifecycle/position persistence/traffic regressions. Physical Android NOT RUN.
- Next owner-approved slice: explicit Group ON/OFF toggle in selected-colonist controls, tap workers to add/remove (max 6), tap terrain to move the group. Deterministic best-effort distinct slots at the tapped Y within a 3x3 square, max 9 candidates per worker, existing route limit and manual-move safety. Reject destination reserved by another manual move; refused workers retain their previous jobs/orders/cargo. Selected group stop affects only its manual moves. Camera/work tools/deselect clear selection without cancelling accepted routes; profile Move to remains single worker. Bounded pooled extra selection/destination rings. No new assets.
- Excavation management summary includes paused, earlier tunnel stage, upper layer, clearance/protection, assigned, queued, and slot-wait reasons from live planner state; build and dig priority counts. Read-only, no route search. Existing bounded priority preference remains, not strict preemption.
- Added group simulation and touch-dispatch regressions in existing colonist_v2_gameplay_test/controls_test; extended staged tunnel test to check read-only diagnostic and saved paused state. Registered suites unchanged. Current-head validation pending. No APK or API keys. General underground rescue, cutaway improvements, more detailed priority/reassignment, storage and progression remain open.


## 2026-12-02 — P0 access, traffic and safe position persistence
- Independently verified prior runtime 7cf1d22: focused terrain 46838823936 PASS and full Godot 46838824082 PASS. Descending tunnel and direct selection fixes validated; device NOT RUN.
- Owner-approved next sequence: scaffold/access → traffic → position persistence → work feedback → group controls → cutaway → storage → XP → equipment → housing/ecology. First source batch implements one automatic temporary access staircase at a time (3 rises, 6 ordinary Dirt blocks, supported unreachable targets 5–7 blocks above a Builder, flat reachable approach, normal placement/stock claims, no teleport). Conservative cleanup uses normal mining, no free refund; only when target done/cancelled, no above-base nearby worker, dependent order/solid/furniture support or adjacent wood. Idle Builder on access returns by normal route; uncertain geometry retains scaffold. A cancelled generated order suppresses repeat until original target disappears. Pending/generated ownership saved in optional build.scaffold. Does not yet handle general vertical shafts, arbitrary heights/geometry, or undelivered wood blueprints. No new assets.
- Traffic: one bounded detour at existing REPATH_DELAY for non-head-on moving blockers, preserving manual destination and job claims.
- Positions: optional worker_settings.position feet coordinates, valid/unique/safe against pending excavation and build footprint, restored after all orders and needs; bounded fallback near normal spawn; old saves unchanged; routes/assignments remain transient and recoverable, not persisted verbatim. If no safe fallback exists within budget report blocked; no fabricated platform.
- Regression: tests/scaffold_test.gd covers material budget, queued ownership JSON roundtrip, cancellation suppression, actual build/cleanup conservation and safe position JSON/invalid/duplicate/old saves. Added moving-blocker detour regression. Registered in focused terrain/colonist/all and full Godot. Current combined validation pending; no APK or physical device testing. Remaining P0 includes general underground rescue, more traffic stress, priorities/feedback, group commands and underground visibility. No API keys.

- Direct-control runs 46805974970 and 46805975183 failed on a55e273 at import because `open_profile` in world_view.gd lacked an inferable type. Explicit bool type correction included with descending tunnel validation. No previous failed tests removed. New runtime result pending.

## 2026-12-02 — owner clarification: Mine Stairs is a descending tunnel
- Stair and ramp modes now excavate only the tunnel body and jump headroom, NOT all material up to the surface. First corner is the entrance. Stair drops one block per cell, ramp one per two cells; selected depth caps descent and remaining line is level. Body clearance 2 voxels; ascending launch cells need 3 under existing Nav.can_step. Roof and floor outside exact bounds remain intact. Existing tree/furniture protection stays conservative; remove protected obstructions first. Depth limited to 8, max 64 columns; reject too-short line, missing floor, water and existing excavation instead of partial submission. Entrance-first stages reuse dig planner, persist optional stair sequence flag (old 4-field rows supported), cancel dependent unfinished suffix. No new assets or save version.
- Added real 8-depth 10-column regression (25 solid voxels in flat fixture, not open trench), per-step ascent/descent, preserved roof/floors, reverse direction, invalid water/floor/length, save/restore and cancellation; updated control geometry assertions. Focused terrain suite pending. Physical Android NOT RUN. No manual APK request.

## 2026-12-02 — direct colonist movement controls
- Baseline 670104a: gameplay 46802414520, full Godot 46802414521 and Android export 46804042467 PASS. Device NOT RUN.
- Tap a visible living worker in Pan/Camera OFF to select and arm movement; tap ground to route, redirect with another tap, tap another worker to switch without cancelling accepted movement. Green selected ring, gold destination ring, contextual Profile/Stop move/Deselect. Double tap retains profile. Deselect and work tools disarm without cancelling existing routes; Camera ON reserves taps for pivot. Profile navigation does not implicitly arm another worker. Existing request_move safety, cargo/rest protections and autonomous resumption preserved; one worker selected at a time. No new asset/model or save schema.
- Added tap dispatcher regression to controls_test.gd including movement, redirection, occupied/side face rejection, two-finger isolation, stopping selected worker only, deselection, profile and tool transitions. Registered in focused colonist-v2 (7 tests), full/all already include controls. Source committed; runtime/device validation pending.

## 2026-12-02 — Worldgen test runner repair
- Integrated run 46779644417 on b667892: 31/32 PASS. World Generation V2 itself passed all assertions, as did all colonist/mining/building/legacy-save cases. The sole failure was tree_batching_test: it requires actual MultiMesh storage and rejects headless dummy rendering before testing. Route that test through xvfb and software OpenGL, matching existing full Godot CI. Keep assertions unchanged and rerun the complete suite. New validation pending; Android NOT RUN.

## 2026-12-02 — owner-approved World Generation V2 first integrated milestone
- Prior gameplay all 23 suite 46776255439 PASS on b4eb5a5; latest visual 46776789748 PASS on 48defff. No physical Android measurement.
- World V2 preserves legacy V1 algorithm and IDs; optional generator_version and generation_settings in save v1; unknown generator rejected. New worlds explicitly V2, old saves V1 by default; immutable meshing snapshot carries both fields. 16x16x64, same streaming policy, existing texture/mesh library; no new GLB.
- V2 macro/relief/ridge fields, five terrain presets, shallow winding lowland channels and static water, shore sand, nine biome IDs (Jungle/Swamp/Autumn appended), differentiated tree species and bounded grass/forest vegetation. Existing Copper/Silver/Gold clustered noise with separate offsets and depth gates, cave tubes/chambers below soil, uneditable bottom Y=0 dark-stone foundation (existing ID). Fixed 16x16 level grass starter site with deterministic accessible west trees, east pond and north stone/copper outcrop for all presets. Starter region blends outside radius 20–40. Exact resource density and terrain values are provisional.
- New World (Backup) dialog seed (signed 32-bit integer), random seed, terrain, water/ore/tree abundance, explicit 49x49 sampled map preview; staged save before archive, rollback if activation fails. Fresh install default seed 123/V2, smoke fixture V1. No mutation of current world during preview.
- Bounded 2048-entry main-thread column cache; chunk generation computes each column once, snapshot cache disabled for thread safety. No claims of measured FPS improvement.
- New tests/world_generation_v2_test.gd: 15 starter scenarios across seeds and presets, actual Nav routes to starter trees/water/copper, immutable bottom, harvested-tree absence, negative chunk/query equivalence, settings and legacy/new saves, unknown version, snapshot and actual preview UI. Registered in full CI and focused worldgen (9) / all (32). Current runtime tests pending.
- Remaining: explicit connected hydrology/flow/waterfalls/springs, natural cave entrances/underground lakes, distinct ore IDs Coal/Iron/Diamond/Heavensteel (dependent on complete economy, tools, atlas and stock/recipe integration), clay/berries/fertility and broader wildlife, truly blended transitional texture tiles, vertical section meshes/LOD and real Android profiling. Existing water is static; proposed settings do not change chunk size or height. V2 starter accessibility only guaranteed for fresh generated terrain, not arbitrarily edited settlements.

## 2026-12-02 — owner-approved visual polish batch
- Prior visual-only CI 46773543693 PASS on 3cd9d84; actual logs show 0 failures. New visual source adds shared dawn/dusk lighting, optional bounded shadow/fog, progressive mining cracks from actual work progress, completion debris (one capped MultiMesh), vegetation wind on shared meshes, shoreline foam, custom graphics options and optional cosmetic rain/snow (64 instances). AO edits refresh touching diagonal chunks at corners. Source commits 25d464b, 8310b74, 57f0672, 8090fd5 and 3ac63c9; no simulation rules, model GLBs or persisted world IDs changed.
- Menu → Graphics settings supports Low/Medium/High/Custom; default Medium leaves shadows and fog off. Preferences separate from world save. Full renderer lab and frozen-world screenshot plus existing model/animation tests are in expanded Visual validation run 46776789748 on 48defff, queued at checkpoint; new PASS not confirmed. See docs/VISUAL_QA.md. Cross-run approved baselines, real Android FPS and actual appearance review NOT RUN. Clouds, specialized new clips, full art consistency and weather simulation remain outside this batch. No APK.

## 2026-12-02 — Colonist V2 P0 route recovery and work feedback
- Verified prior focused run 46773685303 on 78a2e16: 6/6 PASS, including move/repath/save zones, stock claims, delivery guard, movement, traffic and profile. Visual validation 46773543693 on 3cd9d84 PASS. Newest full Godot and Android export still 7eeab39; physical Android NOT RUN.
- Implemented worker-local failed job memory (maximum 8 entries, 4 simulated seconds or terrain revision invalidation) for mining, building and timber routes, including autonomous discovery. On invalidated path/traffic/retreat timeout release claims and preserve pending designations, let another worker take the target, clear stale manual moves/passages. Timber retains the order when stand becomes invalid. No teleport, new resource cost, automatic scaffold or saved transient route state.
- Added shared actual work-duration calculation, profile progress for mining/chopping/building, last interruption reason and amber blocked activity labels. Existing clips reused; distinct clips/impact sync/particles remain open.
- Added regression to colonist_v2_gameplay_test.gd for real blocked building path, stock claim release, second worker taking order, terrain-edit retry, timeout/cap, progress and completed-memory clearing. New source awaits gameplay validation. Automatic scaffolding remains pending; preserve manual access and safety. Next after validation: skill XP/stats then equipment, survival/social and population. No APK or secrets.

## 2026-12-02 — focused gameplay import failure repair
- Gameplay run 46769386205 failed at Import assets, before executing any gameplay case. Actual root errors in that revision: unsupported Vector3i.cross() in chunk_mesh.gd and PackedFloat32Array.min() in visual_only_test.gd. Concurrent visual-agent commits 0f54189 and aa4536c corrected these methods; verified current files use Vector3 cross conversion and explicit minimum loop. Visual run 46769541544 failed separately on VK_KHR_surface; visual workflow repair 3cd9d84 is already running (46773543693).
- Gameplay retry commit 78a2e16 retains import logs in uploaded test evidence, strict error detection and 900-second import timeout. New run 46773685303 status: in_progress. Current-head gameplay and physical Android QA not confirmed. No APK requested; no new features in repair.

## 2026-12-02 — owner-requested focused gameplay testing
- Dedicated `tests/colonist_v2_gameplay_test.gd` checks move/repath, zone save/load, ranked mining, builder claim release and cargo guard independently of the original movement regression. `tests/run_gameplay.sh` groups colonist-v2 (6), terrain (7), economy (7), all (23); each case retains its log and aggregate failure status. All script paths verified present; runtime not yet verified.
- `.github/workflows/gameplay-functions.yml` provides focused workflow with manual suite input and one initial push trigger, imports pinned Godot 4.5.1 and retains reports/logs, no APK/export or asset-lab smoke tests. First run triggered at 3edb01d. Full Godot suite includes new V2 test; full new-head validation NOT RUN. No production secrets used.

## 2026-12-02 — Colonist Development V2, first AI/control milestone
- Verified baseline 7eeab39: Godot validation 46761899183 PASS, Android APK build 46763363511 PASS. Physical Android QA remains NOT RUN.
- Owner approved sequential colonist V2 development. First source batch: profile Move to/Stop move, validated destination and path before releasing ordinary work, delivery protection, manual movement transient and safety interrupts retained; one bounded repath on invalid waypoint, automatic target-facing during work; live status reasons. No new AI service or API keys.
- Per-worker X/Z square work zones (unrestricted or ±8/16/32 around current worker via profile, max 32), saved optional worker_settings field; next assignments only, emergency movement and depot/rest travel exempt. Applied to mining, woodcutting, building, resource pickup/delivery, farm, water and workshop target selection and discovery. Old saves unrestricted. Recenter explicitly. 
- Mining prioritizes eligible explicit high columns then proximity inside rotating six-target window. Timber rotates eight-target window and prefers proximity; direct construction ranks priority and proximity in existing bounded window while preserving wood blueprint order. Existing one-role/one-job and resource claims preserved.
- New regression covers invalid manual move retaining assignment, valid move releases pending work, wall invalidates next route and alternate route reaches destination, stopping move, zone exclusion and save/restore. Existing tests retained. Offscreen view sync skipped with position re-sync on visibility (device performance NOT RUN). Existing Punch/Idle/Walk animations retained; target facing is not distinct new clips.
- Current scope partial: no global job scheduler replacement, autonomous scaffolding, persistent job-memory, independent animation clips, skill XP/stats, additional equipment slots, individual schedules, beds/medical care, social/traits or recruitment yet. Next gate: full Godot validation for this batch and physical Android test; then continue P0 anti-stuck/escape/animation, then stats/progression and survival/social/population stages. No APK requested and no new GLB.

## 2026-12-02 — follow-up validation repair
- Run 46759955947 on 502c05b PASS for prior house shell (62/62), wood delivery, wood ledger, mining depth and safety refinement, controls, camera, colony simulation/AI and movement/path avoidance; FAILED at mining_support_camera_test. Later tests did not execute due to fail-fast (including resource conservation).
- Commit 4b25397 updates obsolete protected-mining fixture: rejected direct mining preserves occupied floor, explicit area plan waits for clearance, worker leaves safely before either layer breaks, cancel retains depth protection and a fresh explicit order may reauthorize the block. Distinct worker positions avoid overlapping fixture spawns. No production safety rule removed. Commit 16f9afe collects all gameplay regression failures while retaining nonzero CI exit; no skipped tests or weakened assertions. Combined rerun required; Android NOT RUN.

## 2026-12-02 — failed validation repair
- Godot run 46650595101: mining refinement, dig depth, water, voxel and mesh tests passed; house shell failed at 60/62 (door/bed pending, 4 Wood remaining). Android export preflight run 46759142546 failed resource conservation mining reservation. No APK produced by that failed run.
- Work-route planning now permits transit through temporarily occupied cells, still rejects occupied/reserved final stands and retains runtime collision/yield guards. Added occupied entrance regression (434f167). Single-worker conservation fixture now disables the two co-spawned idle workers (8fac011); resource assertions unchanged. Source repair 731f2e8. Combined CI required; device NOT RUN.

## 2026-12-01 — mining and construction milestone (owner-approved sequence)
- Implemented source: authorized mining reach (4 blocks horizontally, open-shaft vertical reach up to 8), safe rim work, recoverable drops, bounded stand search, shared reservations, protected excavation floors, fair slot rotation, immediate next-work checks; remote building and one-block jumps remain.
- Construction: projected local escape check and worker clearance before closure; mining/support conflict detection; dependent order cancellation and refunds; area-wide bottom-up staging with saved groups. Scope is bounded local escape, not guaranteed global egress.
- Contextual rectangle/single/cardinal line/outline and editable cells; excavate/level/stairs/ramp/two-high staged tunnel/exact layer; fill/floor/wall/hollow/pillar/stair presets; bounded per-column previews with invalid colors. Work menu pauses/resumes/prefer/normal priority on selected excavation columns and build sites; optional save controls. Management shows actual session completed counts, remaining and waiting reasons.
- Menu → Underground layer view: slider applied explicitly; sliced chunk mesh and picking with exposed cut faces, no world edits; surface props and wildlife hidden in cutaway; full view restores. Rendering/Android behavior not measured.
- New regression source: 96-block (3x4x8) two-builder excavation, fair active-slot rotation, local closure escape, cancellation/refunds, mine/build conflicts, shape geometry, tunnel stage/pause persistence, bottom-up layer batches, cutaway generation.
- Run 46645212822 on d4acafb FAILED: mining refinement and dig depth passed; wood-delivery regression failed. Separated pickup from delivery, adjusted outdated remote-reach test and made fixture diagnostics explicit; repair not yet validated. Combined next Godot run must cover all current source; device QA NOT RUN.
- Not implemented: autonomous temporary scaffolding and cleanup, translucent-wall rendering (cutaway instead), persistent per-project completion history and strict priority preemption. Manual stair/ramp orders available. No APK or new GLBs. P0 acceptance gate stays open until actual passing CI and representative device QA.

## 2026-12-01 — owner-requested close-up terrain detail
- Original shared solid terrain shader uses footprint-faded texel-center sampling, subtle close-up contrast and procedural micrograin across all solid block IDs including oak. Existing atlas, UV layout, water pass and muted far palette retained; no new GLBs or IDs. Existing source textures are not higher-resolution replacements.
- Visual-only relief pass: maximum 16 four-triangle facets per chunk (64 triangles), deterministic on exposed natural solid faces, depth 0.018–0.038 blocks; hidden at zoom >20. No shadows, collision, navigation or gameplay edits. One additional draw call per visible relief chunk; device cost unmeasured. Oak uses shader detail only; water remains smooth by design.
- Source and atlas regression updated; Godot, rendered preview, and physical Android NOT RUN. Minor update [skip ci]; batch validation with P0 gate. No APK.

## 2026-12-01 — bounded remote block placement
- Prior run 46643815165 FAILED in mining_refinement_test: two occupied restore assertions reused a just-cancelled excavation whose protected floor intentionally rejects stale saved jobs. Commit d4acafb separates stale cancelled order rejection from explicitly authorized occupied restoration; combined validation triggered by this failed-run repair, result not yet verified.
- Owner-requested terrain building reach: maximum horizontal Manhattan distance 4 blocks and vertical offset 4 blocks, from a safe stand outside the target footprint. Existing adjacent work remains available; extended reach checks an open sampled voxel corridor, disallows directly overhead placement and revalidates at completion. Builder and Hauler share one bounded 256-cell work-stand search, with Builders preferring clear stands; furniture retains adjacent access. Support, occupancy, material claims and delivery requirements remain enforced. New regression covers stationary four-block placement, out-of-range, obstructed reach after reservation, and raised supported targets. This is a provisional reach value, not unlimited remote placement. No new Godot run for these incremental commits; physical Android NOT RUN. Prior run 46643815165 does not cover this change.
- Source commits 6df27fe, 949ced4, 7edf216; regression 39facce. P0 mining/building gate remains active.

## 2026-12-01 — owner-directed P0 focus
- Pause unrelated feature expansion; mining and terrain block placement are the active acceptance gate. See owner priority override in GAME_MASTER_PLAN.md and AGENTS.md. Existing gameplay remains intact.
- Verified run 46643815165 was in progress, asset import underway; no new validation started. After result: address any failures, then dependency cancellation/blocked feedback, deep excavation access, multi-worker stress and device QA. APK only on request.
- Source audit: cancelling a support order currently erases only that order and its own prerequisites, leaving dependent upper orders waiting indefinitely unless support is restored. Deep excavation still depends on reachable work faces; one-block jumping is not sufficient for vertical shafts. These are open items, not claimed fixes.

## 2026-12-01 — jump movement and occupied construction clearance
- One-block jumps now use shared navigation/headroom and landing validation during path search, clearance and movement execution; the existing model gets a procedural 0.25-second lift/landing (no new GLB or clip). Area terrain placement queues temporarily occupied base and upper cells instead of skipping them. Builders prefer work stands outside pending footprints; idle workers clear the footprint using bounded searches, including upward steps. Placement still requires actual empty space, support, material and valid occupancy at completion. New fixed-step regressions cover all 12 cells of a 3x4 fill, final-cell escape via one-block jump, and low-ceiling rejection. Two-block walls, gap jumping and fully enclosed sites without safe exits are not supported; blocked orders remain pending. Godot validation requested by combined test commit 87d6917; result unverified at checkpoint. Android NOT RUN; no APK.

## 2026-12-01 — enforce exact mining depth
- Final integration: retain existing adjacent work reach (no long-range shaft extraction); discard conflicting lower-layer designations on fresh/revised requests and restore, and keep the current floor protected when cancelling a pending plan. Adopt restored active jobs for cancellation. Consolidated regression uses actual mining completion at x1, autonomous discovery, stale reservation, persisted limit and explicit deeper reauthorization; tests authored but NOT RUN.
- Depth limit fix: a confirmed manual excavation stores the lowest allowed block Y per column, even after completion. Mining designation, reservation and final break reject deeper targets; previously queued deeper jobs are cancelled. The optional manual_bottoms field in dig state persists the limit through save/load. An explicit new selection can authorize another layer; reconfirming a pending column with a different depth replaces its bounds from the current surface. Default depth is 1. Old saves without completed limits cannot reconstruct historical intent. New depth-1, stale-job, autonomous ore, re-confirmation and reload regressions are authored; Godot and Android NOT RUN for this batch.
- No APK, new assets, chunk or role changes. Source/test commits c74daa2 through 351edda; CI deferred under owner policy.

## 2026-12-01 — minimal HUD and explicit area confirmation
- Owner approved simplified controls. Five primary controls: Colony, Stock, Select, Build, Menu. Area selection chooses Mine or Place before depth/height/material and explicit Confirm; success or Cancel preview returns to Pan, queued orders preserved on preview cancellation. Optional camera pivot, save, settings, stats and debug remain in Menu. Idle read-only worker/hare/block inspection and double-tap worker profile. Existing simulation, assets, save IDs and chunks unchanged.
- Updated controls regression for staged confirmation, visibility, cancel and successful placement return. New Godot/device QA NOT RUN at checkpoint; prior selection baseline PASS acda8d5. No APK or new assets. See docs/SELECTION_CONTROLS.md.

## 2026-12-01 — selection-first area work
- Primary work button is Select; after both corners, contextual Mine Area / Place Area, material, separate depth and build height appear. Area fill is bounded to available 64 build orders, uses a first-corner horizontal plane and support-gated stacked block orders; invalid cells are skipped and reported. Existing advanced actions and camera gestures retained. More detail in docs/SELECTION_CONTROLS.md.
- Controls, selection and builder regressions and full Godot CI PASS on acda8d5, run 46634312593; actual Android touch/layout NOT RUN. No APK or new model assets.

## 2026-12-01 — Haven Beacon first gameplay slice
- Owner requested a beacon-like colony structure. Initial source: one player-designated beacon for 4 Dressed Stone and 2 Copper Ingots; remove returns those materials. Within horizontal radius 8 and vertical range 8, mining/chopping/building work duration multiplier 0.5; existing fixed simulation tick still quantizes timing. Procedural non-colliding beam, no new GLB. Coordinates persisted in optional v1 beacon field. Not a copy of third-party art; no tiered bases or selectable effects.
- Initial run 46626661561 failed the controls catalog allowlist and was corrected; rerun 46628039583 passed controls but beacon_test returned FAIL without identifying the assertion. Expanded diagnostics and changed the raw save equality assertion to check restored position and effect; an early run failed because import is required, so the test stays post-import. Full Godot validation PASS on 102baad, run 46630091547, including beacon regression. Android NOT RUN.

## 2026-12-01 — Hauler bag capacity and rank initial source
- Added +0..+10 per-worker bag rank, 16 + 2 per rank ordinary drop-trip cap, two available Wood per upgrade, profile button, and optional worker_equipment save field. Starting cap is new; material tiers, visuals and glint remain pending. Water and blueprint transfers unchanged; existing claims stay unchanged across upgrade.
- Focused regression and full Godot validation PASS on b25a7cab, run 46624046372; physical Android NOT RUN. Inspect [Hauler bag](HAULER_BAG.md). No APK.

## 2026-12-01 — equipment work regression and external model IDs, CI deferred
- Concurrent branch commit f13712c implemented Wood/Stone/Copper equipment and wear; preserve its changes. Add actual-work regression for successful craft and placement wear, no wear while waiting, emergency fallback, repair and spent Stone tool fallback. Stable Tools.asset_id(effective_tool) names for nine tier/family pairs, no model files.
- [skip ci], Godot NOT RUN per owner policy. Last full PASS f82b39a. Next tier prerequisites and Iron ore/recipe audit; no APK/downloads, no models.

## 2026-12-01 — Wood/Stone tiers and durability source, CI deferred
- Wood IDs 7–9, Stone IDs 10–12, preserve prior IDs. Playable AUTO and legacy free selections use Wood efficiency; legacy standalone fixtures retain original AUTO unless opted in. Wood shared 40 wear, worn emergency tool 1.5 additional duration multiplier, repair 2 Wood. Stone 120 wear for 2 Dressed Stone; Copper 250 wear for 2 ingots. Equal-material exchange preserves wear, exit salvages floor(cost × remaining/max), break falls back to wood without refund. Consume wear on successful mine/chop/build/craft only. Optional worker_equipment save field, legacy defaults, profile wear/repair and regression tests.
- No new model or texture files; existing placeholders. Incremental [skip ci], Godot NOT RUN; last full PASS f82b39a. Need validate lifecycle and actual work cadence, add tier prerequisites and Iron ore/recipe, optional Gold and later tiers. No APK/downloads.

## 2026-12-01 — equipment model work delegated externally
- Owner explicitly requests no upgrade model creation by this agent. Continue Wood → Stone → Copper → Iron → optional Gold → Diamond → final alloy gameplay, wear, recipes and save compatibility. Existing visuals remain placeholders; new models supplied externally and integrated only when requested. Next Wood/Stone gameplay and durability, not model authoring. No Godot CI or APK for this documentation update.

## 2026-12-01 — owner-directed equipment progression and first Wood model audit
- Owner direction: Wood → Stone → Copper → Iron → optional Gold (maximum efficiency, low durability) → Diamond → final tier; Gold never mandatory. Working final name Havensteel, not cleared; avoid Minecraft-specific names. Detailed provisional balance, wear and migration criteria, source/asset audit and original Wood Pickaxe specification in docs/EQUIPMENT_PROGRESSION.md.
- Existing Cube World wood/stone/gold/diamond axe/pickaxe candidates have unverified provenance; KayKit and baked CL1 starters exist. No new GLB generated, original first asset planned only. Current copper source remains unchanged and NOT RUN. No APK or CI. Next original Wood Pickaxe after asset approval, then Wood/Stone durability and tier integration. Furnace/fuel still open.

## 2026-12-01 — copper tool family source; incremental CI deferred
- Last full Godot PASS `f82b39a` run 46615355884. Copper Pickaxe `23d9b3a` and this incremental Copper Axe/Mallet addition are NOT RUN per owner batched CI policy.
- Append stable tool IDs 5 Copper Axe and 6 Copper Mallet. All three copper tools cost two ingots; equal-cost copper exchange retains paid material without consuming stock. Free starter selection or role reset recovers two ingots. Restore paid tool IDs without charge. Central base-tool permission and .75 duration multiplier; axe chop, mallet dig/build/workshop and pickaxe mining retain existing role constraints and fixed-tick rounding. No new assets: existing pickaxe/axe/mallet visuals. Profile availability reflects stock and owned copper variant.
- Extend profile regression for unaffordable second upgrade, exchange, permissions, duration, reload and exact refunds. Provisional costs/speed, no durability, no new tool meshes. No APK/downloads. Device QA and batched Godot validation open. Next audit production/equipment acceptance criteria and finish remaining major milestone work before a single combined run.

## 2026-12-01 — copper processing full PASS; first equipment consumer, CI batched
- Full Godot [46615355884](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46615355884) PASS on `f82b39a`, including Dressed Stone construction, Copper Ingot processing and prior regressions.
- Small equipment slice: stable tool ID 4 Copper Pickaxe consumes two available Copper Ingots on equip; reclaim both on unequip/role change, no duplicate charge, no stock claim bypass, restore existing worker_tools ID without repayment/refund. Provisional mining duration multiplier .75 (fixed-step rounding applies; dig retains pickaxe penalty). Existing pickaxe visual variant, no new assets. Profile displays cost/available stock and disables unaffordable selection. Test paid equip, reservation exclusion, restore and reclaim.
- Owner reiterated no Godot tests on minor updates. AGENTS.md records explicit [skip ci] policy; this incremental change NOT RUN, batch with next major milestone. No APK/downloads. Next complete copper equipment family and production/progression design; furnace/fuel and physical QA open.

## 2026-12-01 — copper processing prototype; validation pending
- Stone construction CI 46615035687 still pending at audit; last full PASS e5ab606. Combined major validation covers both.
- 5.1: append stable recipe 3 SMELT_COPPER and resource 105 Copper Ingot. Provisional 1 Copper ore -> 1 Copper Ingot in 4 simulated seconds using existing Builder/mallet and Hauler workshop pipeline. No fuel, furnace geometry or distinct smelter profession yet; no Silver/Gold processing or tool upgrade mechanic in this slice. One recipe at a time, typed reservation/refund, repeat target 12, inventory/filter and Production command. Recipe restoration uses registry membership with strict numeric bounds, retaining old save default. Regression covers filtered output, recipe isolation, transit reload/cancel, actual output delivery, repeat cap and invalid recipe.
- Major CI pending. No new GLB, terrain IDs, APK/downloads. Copper consumer, furnace/fuel design and Android QA remain open. Next verify full CI, then meaningful metal consumer.

## 2026-12-01 — stone processing CI PASS; construction consumer pending
- Full Godot [46613611350](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46613611350) PASS on `e5ab606`, including stone processing, typed transit recovery, workshop and previous construction regressions.
- 5.1: Stone placement consumes one Dressed Stone via existing direct-stock Builder reservation/placement/refund path (as with Dirt), not raw Stone. Hauler brings processed output to stockpile first. Uses existing terrain ID 3 and texture; ordinary solid support, preview and cancellation, optional saved order with existing four-field row. Demolition yields one raw Stone (1:1 recipe, no profitable loop). No distinct dressed block texture or new GLB.
- Place selector and Construction command, status/inspect/material stock UI, integration regression for no raw-stock bypass, processing/hauling/build, exact reservation cancellation and save/reload. Major CI pending. Provisional 1:1 placement and existing stone appearance. Next verify, then metal processing and meaningful consumer. No APK/downloads; Android QA NOT RUN.

## 2026-12-01 — full workshop CI PASS; stone processing source pending
- [Full Godot validation 46611777274](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46611777274) PASS on `f9724c6`, including House Shell, raw Wood transactions, Plank construction, dedicated workshop, transit recovery and previous regressions.
- 5.1: append recipe ID 2 DRESS_STONE and item ID 104 Dressed Stone; provisional 1 Stone -> 1 Dressed Stone in 3 simulated seconds, Builder with mallet, Hauler delivery and output pickup via existing optional workshop. One selected recipe per station; enqueue another only after current queue/repeat/worker/buffer/transit are clear; cancel refunds exact input. Repeat target 12 applies to selected output. Snapshot recipe ID defaults to Saw Planks on old saves; restore typed input refund and reject invalid recipe IDs. Inventory/filter and Production UI include Dressed Stone; tests cover delivery, isolation, reload transit, exact refund and switch.
- Major CI pending. Dressed Stone construction consumer and metal processing remain open; no new terrain IDs, GLBs, APK or downloads. Device QA NOT RUN.

## 2026-12-01 — house test PASS; wood delivery status regression correction
- [Godot run 46609975362](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46609975362) on `ae492de` confirms House shell build and access PASS. Next World persistence subtest FAIL: wood_delivery_test.gd:75 dictionary key 1 absent. Old Wood-only shortage/status equality fails after intentional Planks wording change; short-circuit then skips reservation before indexing.
- Update both exact status expectations to the actual new player-facing strings; preserve material counts, exclusivity, cancellation and reload assertions. Add explicit guards/diagnostics before indexing reservations. Audit other relevant test files for stale exact Wood-only wording; existing substring tests remain compatible.
- Combined major rerun required; last full PASS 2cf8b84. Workshop simulation not reached by failed run. No APK/downloads.

## 2026-12-01 — workshop combined CI failed at house preview; correction pending
- [Godot run 46608512192](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46608512192) FAIL at World persistence test, House shell build and access. Log 0/62, no pending orders, all 124 Wood retained. The house UI regression expects "including door and bed", lost in the updated plank price copy. Its false result short-circuits subsequent fixture setup, so the log does not prove an actual construction/pathfinding failure.
- Restore the player-facing furniture disclosure while keeping 124 Wood / 248 Planks pricing. Preserve the original assertion, check both prices, and fail early with an explicit UI error instead of misleading empty construction output.
- Plank-only run 46607949617 was cancelled by the combined push. Full combined rerun required (including actual workshop tests that were not reached). Last full PASS 2cf8b84. No APK/downloads.

## 2026-12-01 — dedicated workshop source; combined CI pending
- Plank construction run 46607949617 was still running at audit. Last established full PASS 2cf8b84. Major workshop validation also covers that integration.
- 5.1: single optional noncolliding workshop ground designation via Production. Hauler reserves one Wood at depot, physically walks to workshop with tracked transit; input buffered, Builder processes using existing recipe, output ordinary drop/haul. One active craft worker; cancel/reassign/invalid site refunds transit and buffer to depot. Station coordinates, buffer and transit snapshot persisted; reload returns in-flight input to depot, queued work retained. Old saves use original stockpile fallback. Marker uses one primitive, no new GLB.
- Provisional one station/one input buffer; no constructed furniture model, input transport visual uses activity text, no specialized occupation. Placement checks terrain and existing farm/water/build orders, rechecks support at simulation cadence. Dedicated station test covers delivery, processing, active-job exclusivity, transit reload and cancel. Combined major CI pending; no APK/downloads. Next verify then stone processing and metal chain. Device QA NOT RUN.

## 2026-12-01 — crafting CI PASS; crafted plank construction source pending
- Full pinned Godot [run 46605442529](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46605442529) PASS on `2cf8b84`, including strict save boolean validation, wildlife observation, crafting and earlier regression.
- 5.1 construction consumer: Hauler prefers four Planks per wood component when enough stock, otherwise original two Wood. Each batch homogeneous, up to existing two nearby sites; no split item recipe. Delivery records actual item plus legacy equivalent units. Cancels/reset/invalid saved site refund exact type; completed jobs consume once. Optional seventh build row field for Planks, legacy raw Wood rows unchanged. Existing demolition yields two Wood, equal value of four Planks, preventing profitable build/demolish loops. Doors, beds and house retain same geometry and old raw stock compatibility.
- UI shows both recipe alternatives. New test exercises actual crafting, Hauler delivery, reload/cancel exact refund, Builder placement and raw fallback. Major CI pending. No new terrain IDs or GLBs; no APK/downloads. Dedicated workshop, stone/metal processing, more malformed/mid-transit cases and physical Android QA remain open. Next verify then add dedicated workstation.

## 2026-12-01 — crafting CI failure and save boolean validation fix
- [Godot validation 46603740771](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46603740771) FAIL on `dc26986` at Colony simulation and AI tests. Crafting assertions reached the success print, but malformed repeat string triggered SCRIPT ERROR at craft_jobs.gd:118 (String compared with bool); CI correctly rejected the log.
- Explicitly validate boolean type before applying restored repeat and worker resting flags. Added regression for null/numeric/array/dictionary repeat, invalid queued count, malformed resting and valid resting. Keep malformed-input test and CI error gate intact.
- Rerun combined major crafting validation via push despite small corrective diff; not a separate cosmetic CI. Last full PASS remains `9a12ed0`. No APK/downloads; next verify full CI before plank construction.

## 2026-12-01 — wildlife and HUD CI PASS; initial crafting source pending
- Full pinned Godot [run 46601867021](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46601867021) PASS on `9a12ed0`, including HUD alerts, wildlife and previous regressions. Peaceful observation `2de7dea` skipped minor CI; included in next major validation.
- 5.1 initial production: recipe registry, append item ID 103 Planks (not terrain ID 11); 1 Wood -> 2 Planks in 2 simulated seconds. Existing stockpile is temporary workstation; Builder with auto/mallet routes to legal adjacent stand, reserves input, processes and atomically creates ordinary output drop for Hauler. Capacity/filter rechecked, failed output refunds input, cancellation/role/tool/death/route interruption release claims without losing materials. One active processor, queue up to 16, optional repeat until 12 physical Planks including drops and cargo; manual orders may exceed target. Queue/repeat optional v1 save, claims rebuilt; old world defaults empty.
- Production management commands queue/toggle repeat/cancel with live status, Planks inventory/filter. Regression covers shortage, filter/full stock, cancellation, actual delivery, repeat target, save and malformed rows. Major CI pending; no new assets or APK. Provisional recipe and stock target, no dedicated workshop geometry or delivery to separate station yet. Planks are not yet a construction input; preserve existing wood house chain. Next validate then make crafted planks usable in construction and complete workstation/stone chain. Physical Android QA remains open.

## 2026-12-01 — peaceful wildlife observation source; small UI CI skipped
- Combined wildlife and HUD CI 46601867021 pending at audit; do not claim PASS.
- 4W-02 baseline: existing Inspect mode selects a rendered hare using bounded read-only ray/sphere check before terrain occlusion; reports species, passive disposition, activity and cell. No colliders or interaction with mining, camera or orders. Farming & animals lists loaded hare IDs/activities/positions and reuses existing Inspect command. Ray miss/behind/hit regression added. No new assets, resource production, enclosure, capture or hunting; those remain design-gated.
- Minor observation update intentionally skips CI per owner; combined test at next major feature. Physical device and actual visual QA remain open. Next inspect Phase 5 production dependencies after confirming wildlife CI.

## 2026-12-01 — schedule CI PASS; passive wildlife source pending
- Full pinned Godot [run 46599992675](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46599992675) PASS on `484c5d1`, including scheduling and prior survival regression. Small HUD alert commit `e131aba` intentionally skipped CI; included in next major validation.
- 4W-01 source: original meadow hare prototype, nine shared box meshes, four shared materials, 108 triangles before import/render optimizations, no physics collision, shadows, external texture, new GLB or animal resource production. Catalogued Cube World sheep exists with Idle/Walk but its bundled license is absent, so do not activate it until provenance verified. Manifest: ID meadow_hare; source world/wildlife_view.gd, simulation colony/wildlife.gd; generated original in-engine geometry for VOXHAVEN, author project AI implementation, repository license policy; status source / CI pending.
- Up to six active animals, at most one per loaded home chunk, deterministic seed/chunk ID and spawn candidates, 12 nearby chunks / eight spawn attempts each at existing HUD cadence, on grass with safe stand, flee within 3 cells of living colonists; bounded local neighbor movement every 0.5 simulation second, no routes, no population growth, no interference with jobs. Unload despawns; local position transient, deterministic fresh spawn, not saved. Avoid farm, shoreline, construction sites. Visual interpolation only; no rig animation, no hunting, feeding, breeding or permanent loss.
- New deterministic spawn/cap/pause/flee/unload/mesh regression and previous HUD tests included in full major CI. Actual visuals, Android FPS, asset preview/device QA NOT RUN. Next verify full CI, then peaceful observation 4W-02. No APK/downloads.

## 2026-12-01 — compact actionable HUD alerts; batched validation requested
- Owner requests no CI for small changes. Use [skip ci] for small UI-only commits (docs-only changes already filtered); keep tests in the same change and validate at the next major gameplay milestone. Do not cancel the already-running schedule run 46599992675. Check its outcome before new major changes.
- 4D-03 source: one compact Alerts count beside the existing clock, opens Events & alerts; read-only snapshot at existing HUD cadence for low water/food, full/filtered storage, missing available producer and urgent wellbeing. Stable bounded messages disappear when resolved; no persistent history or notifications. Existing Profile/Storage/Farm/Collect Water actions available on that page. Added controls regression for warning priority, stable snapshots, resolution and filter.
- This small UI commit intentionally skips CI; no claim of PASS. Existing schedule validation running at audit. Full combined validation required at next major gameplay change. Device readability, editable shifts, event history and actual Android QA remain open. Next 4W-01 passive wildlife after checking schedule result and existing approved model inventory. No new GLB, APK or downloads.

## 2026-12-01 — world clock CI PASS; schedule preference source pending
- Full pinned Godot [run 46597602122](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46597602122) PASS on `c849675`, including calendar rollover/save, bounded frame gap, pause/speed and prior regressions. Physical lighting readability NOT RUN.
- 4D-02 source: work preferred 06:00–21:00; rest preferred 21:00–06:00. At a free job boundary the normal stamina start/end 25/85 becomes 70/95 overnight, with safe ground/adjacent bed fallback. Current job completes before preference; critical fatigue and eating/drinking still have existing priority. Farmer/Hauler ignore night preference when food or water is below one unit per living worker. No mandatory sleep/curfew, night danger, asset or new persistent field. Fully rested workers can continue work.
- Schedule page shows live worker activities, preference and shortage rule; clock HUD includes pause/speed. Existing rest flag restore accepts overnight target. New regression covers job completion, night rest, dawn resume and shortage override; full CI pending, including sustained food/water regression. Provisional schedule and recovery thresholds; Android, user-editable individual shifts and actual sleeping animation remain open. No APK/downloads. Next verify schedule CI, then 4D-03 remaining alerts/readability before wildlife.

## 2026-12-01 — balance CI PASS; fixed-step world clock and lighting source pending
- Full pinned Godot [run 46596110957](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46596110957) PASS on `d747fd0`. Actual 600s three-worker low-stock benchmark delivered 12 food/23 water, consumed 3 food/6 water, stored 10/18. After 120s with third worker unavailable, same totals; peak hunger 54.99, thirst 55.215, no urgent warning (75); physical maxima 10/18. Flat fixture only; no procedural seed/device guarantee. Starvation remains nonlethal.
- 4D-01 and 4D-03 baseline source: 2400 fixed 0.25s ticks/day (600s at 1x), day 1 08:00 default, persisted optional v1 clock_ticks, day/hour/period label, dawn/dusk smooth intensity and sky/ambient colors on the existing light/environment at HUD cadence. Preserve existing terrain, light direction, camera and chunk policy. Pause/speed use the same simulation steps; accumulator capped at 16 ticks to discard excessive frame gaps. No offline progression. No new assets.
- Regression covers midnight, fractional step/pause, 3x input, bounded long frame, dawn/noon, optional save and invalid clock values. New CI pending. Calendar duration and light colors provisional; work/rest schedules 4D-02, alerts and physical daylight readability remain open. No APK/downloads.

## 2026-12-01 — rest and needs CI PASS; supply balance source pending
- Full pinned Godot [run 46594602109](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46594602109) PASS on `2ced81a`, including rest, health, interruption/resume and needs persistence.
- 4N-05 source: centralize unchanged hunger/thirst rates 0.12/0.18 per second, warning 75, food target 12, water target 18 and low-stock threshold one unit per living worker. Count physical stock, carried and dropped items once; do not count reservations as additional water. Keep ripe crops intact when food target/filter/free storage blocks harvest; no unlimited food backlog. Low water collection gets priority before new ordinary Hauler tasks; existing jobs finish first. Needs UI shows approximate stock endurance at 1x and earlier low-stock warnings. No new death, damage, IDs or assets.
- Analytical reference only: for three workers, fresh warning after 625s hunger and 416.7s thirst without recovery; 45-point meals/drinks imply average demand 4.8 food and 7.2 water per 600s, not measured gameplay. Added actual fixed-step 600s three-worker +120s two-worker low-stock benchmark with delivery/consumption, peak needs, first warning, max physical supply and nonlethal unavailable-producer checks. CI pending; record actual metrics from logs before 4D-01. 600s is a comparison window, not yet a calendar day. Procedural world/device balance, medical care and visual QA remain pending. No APK/downloads.

## 2026-12-01 — water CI PASS; bed rest and needs persistence source pending
- Full pinned Godot [run 46592141846](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46592141846) PASS on `ccfb828`. Shore collection, capacity, consumption, save and earlier suites verified; earlier detached commit is superseded, do not apply it again.
- 4N-04 source: recovery-enabled colonists start rest at stamina <=25, finish at >=85; safe ground +4 stamina/s, reachable adjacent bed stand +8/s. Nourished workers beside a bed regain 1 health/s up to 100. Critical stamina <=5 interrupts non-logistics assignments via normal releases, retaining queued work; cargo/delivery finishes first. At most eight bed route attempts every two simulated seconds per resting worker; ground fallback. No bed occupancy teleport or new animation/asset. Hunger/thirst damage still paused pending balance. Rest occurs beside beds rather than lying down; no medicine item or medical job yet.
- Optional version-1 worker_needs by stable ID saves hunger, thirst, stamina, health, happiness and safe rest flag; finite values clamped, health floor 1 to avoid persisting lethal state, old fields retain defaults; no position/route/reservation persistence. New regression covers interruption/resume, bed/ground recovery and valid/malformed save rows. Full CI pending. 4N-05 balance, medical supplies, actual sleep visuals and physical Android QA remain open. No APK or downloads.

## 2026-12-01 — farming CI PASS; renewable water source pending
- Full Godot [run 46590401734](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46590401734) PASS on `c3527c2` (docs-only HEAD `caa75f9`): controls, farm lifecycle, hauling, persistence and earlier regressions.
- 4N-03 source: up to four dry shore stands next to static water at foot level or one below. Haulers finish existing jobs first, gather for 1 simulated second, collect up to three units into existing carried/delivery claims, deliver to stockpile and consume via recovery. Target 18 includes stock, incoming and dropped water; no production if filtered/full. Source terrain unchanged. Validated sites save in optional v1 rows; transient claims release on cancellation, invalid terrain, role/death/path failure. UI command, marker and warnings added, explicit allowlist extended. No new block/item IDs or GLBs.
- New CI pending; regression exercises filtering, capacity, delivery, drinking, cap, source removal and save. Tuning provisional, simple marker only; no irrigation/container models, health persistence or device QA. Next verify CI then 4N-04 rest and health. No APK or downloads.

## 2026-12-01 — Farm controls allowlist correction
- [Godot CI 46589082216](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46589082216) FAIL on `25b8da1` at Controls regression: "Management action is allowlisted: farm". Earlier import, world persistence/house, and model stages passed; farming simulation test not reached.
- `c3527c2` registers the implemented farm command in the test's explicit allowlist and adds assertions for real management dispatch exiting camera pivot, active Farm HUD mode and single-touch work action. No production change or disabled assertion.
- New CI pending. Verify farm lifecycle, hauling, persistence and remaining suites before moving to water collection. Physical Android and APK NOT RUN.

## 2026-12-01 — recovery CI PASS; farm source pending
- Full pinned Godot [run 46587578600](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46587578600) PASS on `945f9bd`: starter recovery, consumption, migration and earlier regressions.
- 4N-02 source: new exclusive Farmer role; Tools > Farm or Colony > Farming & animals designates reachable clear grass/dirt plots, with up to eight reusable starter seed allotments (one per plot; cancellation returns allotment). No new terrain IDs, GLBs or separate seed inventory. Fixed-step prepare/sow (0.5s each), grow (30s), harvest (0.5s, three Food drops), replant; ordinary Hauler and stockpile consumption. Plot states and remaining growth persist in optional v1 farm rows; claims transient. Terrain mutation invalidates plot; cancellation/role/tool/death/route failure release assignments. Ripe crop retained if drop capacity blocks harvest. Markers are lightweight primitive meshes; actual visuals/device not tested.
- Added lifecycle/haul/save/cancel/invalidation regression to existing CI. New full CI pending. Starter values and marker colors are provisional. Seed production, irrigation, actual crop models, water collection, needs persistence, balance and physical Android QA remain pending. No APK, new GLB or downloads.

## 2026-12-01 — hardness CI PASS; recovery-first bootstrap source pending
- Full pinned Godot [run 46586296628](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46586296628) PASS on `33cbb94`, including hardness work ticks, house, equipment and render suites. Advanced tool upgrades remain deferred to production.
- 4N-01 source: append item IDs Food 101, Drinking water 102 (not terrain water 10). Playable world seeds 12 meals and 18 water once per new/legacy save; uses the existing stockpile inventory and optional v1 recovery_started marker. Existing full stock may exceed capacity by starter provisions rather than lose old resources. A hungry/thirsty idle worker walks to a legal depot stand, atomically consumes one available unit and reduces need by 45 at threshold 55. Retry path at most once per 2 simulated seconds; active work/delivery is not interrupted; no refill on reload. Existing rest behavior retained. Hunger/thirst damage paused in playable recovery mode until renewable supply is proven; legacy simulation fixture unchanged. Needs values themselves remain nonpersistent pending 4N-04.
- Inventory/filter and Needs & health show finite supplies. Regression exercises actual movement, eating/drinking, conservation, exhaustion grace and marker round trip. New full CI pending. Food production, water collection, warning balance, bed/health recovery, persistent needs and Android QA remain pending. No APK, GLB or downloads.

## 2026-12-01 — equipment visuals CI PASS; resource hardness source pending
- Full Godot 4.5.1 [run 46584845765](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46584845765) PASS on `038bb31`, including CL1 equipment selection/attachment and existing animation tests; exact grip and physical Android remain NOT RUN.
- 4T-01 hardness source: centralized additive adjustments in tool_registry.gd, based on the existing 0.25s tick. Soft grass/dirt/sand/snow -0.25s; ordinary stone/copper/planks/furniture baseline; dark stone/silver +0.25s; gold +0.50s. Existing explicit pickaxe 1.5x ordinary-dig multiplier applies after hardness. Builder stone 0.50s and Miner copper 0.75s preserved, starter tools can still mine all existing ores; no new durability, recipes, asset or save IDs. Inspect shows hardness and baseline role duration. Work-tick regressions check actual execution, wrong tool and unchanged one-unit drops.
- New CI pending. Values are provisional balance choices, not device measurements. 4T-02 improved tools deferred until production chain exists per roadmap; next eligible recovery-first 4N-01 after hardness CI. No APK/device testing, no GLB or downloads.

## 2026-12-01 — equipment gameplay PASS; existing tool presentation pending CI
- Full Godot 4.5.1 [run 46583540935](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46583540935) PASS on `ec144cf`, including equipment gate, profile/save and house regressions.
- 4T-01 visual source: explicit primary-tool selection drives existing CL1 pickaxe/axe variants, hides baked gear for empty hands, preserves cargo while carrying, and attaches cataloged KayKit mallet to the animated right-hand socket for Builder automatic or explicit mallet. Provisional 0.45 scale; exact grip/appearance not visually verified. Alternate role-incompatible tool may use a generic male/female appearance. No new GLBs or asset modification, no simulation or save changes. Added CL1 view regressions and provenance notes.
- New full CI pending; physical Android, preview and APK NOT RUN. Next: verify this revision then implement resource hardness/progression without blocking bootstrap. Existing license and device gates remain open.

## 2026-12-01 — house CI PASS; 4T-01 starter equipment source pending
- Verified full Godot 4.5.1 [run 46582274020](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46582274020) PASS on `9596540`, including all 62 house components, door/bed, access, 4,000-step bound and later colony/rendering suites. No new APK or device check.
- Next eligible slice 4T-01: stable primary-tool IDs -1 automatic, 0 hands, 1 pickaxe, 2 axe, 3 mallet. Free bootstrap starter tools, no stock consumption or durability. Auto retains existing behavior and timing; explicit pickaxe digging uses a provisional 1.5x duration, other correct tools preserve baseline. Explicit incompatible tools cannot reserve or complete work. Changing equipment releases claims through existing APIs; role changes restore automatic starter. Profile selection saves optional v1 worker_tools by stable worker ID, invalid IDs fall back to automatic. No new GLB or changes to terrain, camera or chunk policy.
- Regression coverage added to existing CI tests for empty/wrong/correct tools, assignment release, timing, profile selection and saved IDs. New source CI pending. Resource hardness, approved visual attachment, progression and device acceptance remain open; no claim of completion. Next: verify exact commit CI before further work.

## 2026-12-01 furniture work-stand handoff — pending CI
- Confirmed Godot 4.5.1 [run 46581117607](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46581117607) FAIL on `778cb51`: house reached 61/62, door installed, bed at (5,51,0) pending. Hauler idle at (4,51,0), Builder idle outside at (4,50,-2), stock and drops empty. This matches a delivered bed with its only legal work stand occupied by the Hauler; exact escrow not printed in that run. Prior buried-material failure no longer appeared.
- Runtime `d0e224e`: after the final furniture delivery in a batch, Hauler takes the ordinary route back toward the depot instead of remaining on the furniture work stand. No teleportation, recipe, save ID, footprint or test-bound change; if no depot route exists, the normal idle recovery remains.
- Test `9596540`: isolated two-wide enclosed room, open doorway, last bed material delivered from its sole legal stand; checks that the Hauler begins leaving and Builder completes the bed with no stranded resources. Original 62-part / 4,000-step house integration remains unchanged.
- New exact-head Godot validation pending; local Godot, APK and physical device NOT RUN. Do not mark house complete before full CI PASS. No files or APK downloaded.

## 2026-12-01 construction drop recovery — pending CI
- Godot 4.5.1 [run 46579873181](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46579873181) FAIL on `91286ff`: house reached 60/62, only door and bed pending, both workers idle on roof, no stock, four Wood in a drop at (6,52,-1), a completed wall cell. Import, mining/excavation, registry, voxel and chunk mesh checks passed; later colony regressions skipped.
- Commits `251a898`, `7c9b325`: construction plans bounded local relocation of footprint drops to a compatible standable work cell before placement; applies moves only after successful construction, preserving counts and the existing claim revalidation. Same-cell resource pickup is now supported. If no safe compatible cell exists, the build stays queued. No save format changes.
- Test commit `778cb51` checks wall construction with four Wood at the build site, conservation and pickup from the relocated stand. Original house test remains 62 components / 4,000 ticks; no weakening. Existing already-buried drops in old saves are not migrated by this change.
- Exact-head Godot CI pending verification; local Godot, Android APK and device QA NOT RUN. Next: check full CI and confirm 62/62, zero Wood left in drops, door/bed and access. No APK or file downloads.

## 2026-12-01 staircase idle-blocker recovery — pending CI
- Confirmed Godot 4.5.1 [run 46578721258](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46578721258) FAIL on `371031f` in World persistence / house shell, not compilation. Progress improved from 43 to 45 of 62; Hauler at (1,52,0) yielding to idle Builder at (2,53,0), stock empty with 34 Wood in three drops. Later colony tests skipped.
- Runtime `7952432` adds bounded idle-worker clearance when no alternate occupied-cell route exists: only unassigned stationary workers move, use the existing 96-cell safe-step search, exclude the approaching worker's destination and wait up to two simulated seconds before taking new work. Existing no-refuge timeout and resource release remain unchanged.
- Test `91286ff` adds a single-access stair landing with an idle blocker, requiring the blocker to step aside and approaching worker to reach the destination without overlap. Original house test, 62 components, 4,000 steps, and resource accounting are unchanged.
- New push-triggered validation must pass before advancing. Local Godot, Android APK, physical device NOT RUN; no files or APK downloaded.

## 2026-12-01 narrow staircase passage handoff — pending CI
- Base branch head `3cfb060`; prior full Godot CI FAIL on runtime `31e5f7f` (run 46576309969, house stalled at 43/62). Confirmed the failure in the validation job log.
- Runtime commit `d6cdf82`: head-on workers negotiate a single detour (higher worker ID first, other side as fallback), reset the counterpart's timeout, and stop at a refuge before resuming the original destination. Refuge retry interval is 0.5 simulated seconds, with a bounded 4-second recovery timeout and existing conservation-aware job release. Existing stationary blocker timeout remains unchanged. No teleportation, save-format change or new assets.
- Regression commit `371031f`: added a deterministic single-width staircase with a lower refuge, requiring both workers to reach their original goals without overlap. Existing 62-component house test and 4,000-step bound remain unchanged.
- Validation: source inspection only; exact-head Godot 4.5.1 CI NOT VERIFIED (connector returned no commit statuses or pull-request workflow runs for `371031f`); local Godot NOT RUN (owner requested no downloads; no checkout). APK and physical Android NOT RUN. Do not mark Phase 4B-04 complete.
- Next: inspect push-triggered Godot validation for `371031f`; diagnose any compile, staircase, house, or full-suite failures. Only advance after 62/62 and complete pinned CI PASS. No APK generated or downloaded.

## 2026-12-01 roadmap reconciliation — Builder pace
- Audit 2026-12-01: source `0be57c5`, latest runtime `31e5f7f`. [Latest Godot validation 46576309969](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46576309969): focused mining refinement and excavation depth PASS, full CI FAIL in World persistence test group because the house integration stalls at 43/62 components (Hauler and Builder both yielding on narrow stairs, 32 Wood remains). Later colony regression group skipped. Last full PASS: `b675fd4`, [46570407772](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46570407772), including the 60-component shell within 4,000 simulation steps. Latest [Android APK run 46551120058](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46551120058) PASS on `dd55236`; [artifact 15440378422](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46551120058/artifacts/15440378422) present/unexpired at audit. APK predates construction preview, house/furniture and Builder pace changes. Latest-runtime APK and physical Android QA: NOT RUN.
- Builder non-ore breaking now takes 0.5 simulated seconds instead of 0.75, costs 1 stamina instead of 4, and clears the idle-search cooldown after successful breaks. Failed searches remain throttled; Miner timing/cost and existing protection rules unchanged. Focused low-stamina two-block regression (at most six 0.25s ticks between nearby completions) PASS on 31e5f7f; actual Android responsiveness NOT RUN.
- Next priority: resolve the existing 4B-04 narrow staircase deadlock (19 components outstanding in test), preserve resource conservation and original 4,000-step bound; rerun complete pinned suite before newest-runtime APK. Do not repeat completed mining tuning or advance to equipment before the regression gate. Documentation-only sync; no downloads, new assets or APK.

## 2026-12-01 Builder block-breaking pace — focused CI PASS
- Base `de82433`; current task: reduce Builder pauses between breaking blocks. Builder breaks non-ore blocks in 0.5 s instead of 0.75 s; each costs 1 stamina instead of 4. Successful breaks clear the idle-search cooldown, while failed job searches remain throttled. Miner timing and cost are unchanged. Existing occupancy, tree and drop-capacity guards remain in force.
- Added a low-stamina two-block regression to mining_refinement_test. Pinned Godot 4.5.1 run 46576309969: mining refinement (including new low-stamina pace regression), mining clearance and excavation depth PASS; full CI FAIL in the pre-existing 62-part house staircase deadlock (43/62), and later colony regression group was skipped. Local Godot, Android and physical device NOT RUN.
- Next: inspect the mining regression and complete pinned CI, fix confirmed regressions, then investigate the documented house passage blocker. No APK generated or downloaded.

## 2026-12-01 verified roadmap sync — house passage blocker
- Audit 2026-12-01: source `3330a25`, latest runtime `2d605ad`. [Latest Godot validation 46573765507](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46573765507) FAIL: house integration test stalls at 43/62 components; Hauler and Builder both yield on narrow staircase, 32 Wood remains. Furniture unit test passes but subsequent suite steps are not verified for this revision. Last full PASS: `b675fd4`, [46570407772](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46570407772), including 60-component shell within 4,000 simulation steps. Latest [Android APK run 46551120058](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46551120058) PASS on `dd55236`; [artifact 15440378422](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46551120058/artifacts/15440378422) present/unexpired at audit, signature/package/ARM64 verification passed. APK includes wooden construction, redesigned HUD and colony management shell, but predates subsequent preview/house/furniture changes. Physical device, newest-runtime APK: NOT RUN.
- Since previous sync: wood delivery, escrow/progress persistence, placement preview, Inspect feedback, anchored roof and site clearance implemented and passed earlier CI. New Frontier HUD and 17-section Colony management shell expose existing actions/live summaries; planned screens are disabled, not implemented gameplay.
- House 4×4 / 60 components / 120 Wood passed on b675fd4. Latest variant adds door and bed (62 components, 124 Wood); furniture unit PASS, integrated house FAIL. Actual CI log: Hauler (1,52,0) and Builder (0,51,0) both `Yielding path`, 43/62, stock Wood 32, no drops. Failure occurs during World persistence test group; later tests on this revision not established.
- Next exact action: Resolve the narrow staircase deadlock: inspect both workers' routes, yield timers and reservations; implement a deterministic passage handoff without teleportation, resource loss, or weakening the 4,000-step test. Verify 62 components, door/bed persistence, entrance/roof access and full pinned CI, then Android QA when requested.
- Documentation-only sync; no downloads, new APK, GLB or gameplay changes. Older entries retained as historical evidence. Offline policy unchanged.

## 2026-12-01 door and bed — pending CI
- Latest verified commit `b675fd4`: pinned Godot 4.5.1 run 46570407772 PASS, including the full 60-block house within the original 4,000-step bound and two-order delivery conservation.
- Current task 4B-04: added buildable door and bed using existing models, saved open/closed state and furniture, bounded navigation blocking, and Builder removal with Wood recovery; house now queues both. Rest integration remains scheduled for 4.7. Pinned run 46571612352 FAIL: furniture unit test passed, but house construction stalled at 44/62. Follow-up run 46572691019 FAIL at 43/62: workers faced each other on the narrow stairs while both yielded. Furniture is gated until the shell is complete; a bounded temporary passing-route attempt was added but run 46573765507 also FAILS at 43/62 with both workers yielding on the stairs. The unit test for furniture passes but the full house and the new passing-route regression are not verified. Next: instrument both workers' routes, timers and reservations in the house test to identify the repeated yield and implement a deterministic passage handoff; then rerun all tests before claiming completion; Android/device and local Godot NOT RUN. No file or APK downloaded.

## 2026-12-01 bounded construction delivery batches — pending CI
- Pinned run 46568727333 failed the unchanged 4,000-step house test at 44/60 blocks. Stair access was available and workers were still moving, indicating delivery throughput remained insufficient. Haulers can now reserve at most two nearby Wood orders, claim their combined stock once and deliver two Wood to each. Cancellation, role changes and route failure release all remaining claims and preserve carried Wood.
- Added coverage for two-order reservation, partial delivery, save/reload and cancellation conservation. The original house test's completion and 4,000-step bound remain unchanged. Local Godot NOT RUN because the owner requested no file downloads and no checkout exists. Exact-revision pinned CI pending; Android and physical device NOT RUN.
- Next: verify the full house test and regressions, fix failures, then implement functional door and bed. No files or APK downloaded.

## 2026-12-01 house staircase dependency fix — CI failed
- Initial house run 46567384118 failed at 41/60: a missing staircase segment left the upper work sites inaccessible. The house blueprint now gates staircase pieces on prior steps and gates every roof component on the completed staircase; dependencies persist with queued orders in version-1 saves. Existing orders without dependencies remain compatible.
- The end-to-end house test retains its full completion and navigation requirements and now also checks dependency persistence. Local Godot NOT RUN because the owner requested no file downloads and no checkout exists. Pinned Godot run 46568727333 FAIL: staircase access improved, but only 44/60 shell blocks completed within the unchanged 4,000-step integration test. Android and physical device NOT RUN.
- Next: verify the two-order delivery batch against the unchanged 4,000-step house test, then implement functional door and bed. No file or APK downloaded.

## 2026-12-01 first house shell — initial CI failed
- Base `e9c35e3` passed pinned Godot 4.5.1 run 46566114654. Place offers a 4x4 wood house shell with a two-high open doorway, floor, walls, flat roof and removable exterior block staircase. The 60 component orders cost 120 Wood and use existing Hauler/Builder delivery, persistence and cancellation. Preview is batched; build markers share one MultiMesh. No new GLB or save version.
- The shell intentionally has no functional door or bed; it is not a completed inhabitable house. Added focused tests for atomic validation, capacity, preview, save/reload, real worker construction and navigation through the doorway and onto the roof. Local Godot NOT RUN because the owner requested no file downloads and no checkout exists. Initial pinned run 46567384118 FAIL: only 41/60 blocks completed because side attachments allowed roof construction before the exterior staircase was connected, trapping access and stranding deliveries. Physical Android touch and performance NOT RUN.
- Next: verify the staircase-dependency fix and end-to-end house test; then complete functional door/bed and house acceptance. No files or APK downloaded.

## 2026-12-01 idle build-site clearance — CI PASS
- Base `a14f50b` passed pinned Godot 4.5.1 run 46564671223. Idle colonists blocking pending construction feet/head cells take one bounded safe step away; active jobs and carried materials are not interrupted. If no safe escape exists, the order remains queued and the search retries with a cooldown.
- Added regression cases for two blocked sites and an isolated worker. Local Godot NOT RUN because the owner requested no file downloads and the workspace has no checkout. Pinned Godot 4.5.1 run 46566114654 PASS on `e9c35e3`; Android performance and device NOT RUN.
- Next: validate the first house shell; then implement a functional door, a bed and the remaining house acceptance. No files or APK downloaded.

## 2026-12-01 construction access and anchored wood — CI PASS
- Base `0c427ea`. Place preview now performs bounded Builder access checks on explicit taps and warns when roles or routes are unavailable; a bounded search miss does not prohibit queuing. Wood can attach to a solid horizontal neighbor to support anchored roof blocks; Dirt retains support-below rules. Supports are rechecked before delivery and completion; no automatic collapse mechanic.
- Added coverage for blocked/open routes, side-supported Wood delivery and construction, unsupported Dirt/isolated Wood, and removed/restored support. Local Godot NOT RUN because the owner requested no file downloads and the workspace has no checkout. Pinned Godot 4.5.1 run 46564671223 PASS on `a14f50b`; Android touch, performance and physical device NOT RUN.
- Next: validate building-site clearance, then continue the 4B-04 house slice (functional door, stairs, bed and rest connection remain unimplemented). Do not mark the house complete or download files.

## 2026-12-01 clear preview on mode changes — CI PASS
- Base `477002e` passed pinned Godot 4.5.1 CI run 46561026449. Mine and other mode switches clear an unsubmitted build preview even when an unfinished area selection takes an early return; submitted orders remain unchanged.
- Added a focused regression for this interaction. Local Godot NOT RUN: the owner requested no file downloads and no checkout is present. Pinned Godot 4.5.1 CI run 46562286505 PASS on `3b448b4`; physical Android touch, layout and FPS NOT RUN.
- Next: continue remaining 4B-01/02/03 acceptance and physical feedback before starting 4B-04. No file or APK downloaded.

## 2026-12-01 construction order feedback — CI PASS
- Base `b43df2e` passed Godot 4.5.1 CI run 46559962001. Inspect can now show the status of a queued Dirt or Wood order, including changed site, occupancy, assigned worker, material delivery and insufficient stock; it does not run pathfinding or mutate jobs.
- Focused coverage exercises queued-order inspection, missing Wood and Hauler assignment. Local Godot NOT RUN: the owner requested no file downloads and no checkout is present. Pinned Godot 4.5.1 CI run 46561026449 PASS on `477002e`; physical touch, layout and FPS NOT RUN.
- Next: verify the preview-clearing follow-up, then cover remaining construction lifecycle cases and device feedback. No APK downloaded.

## 2026-12-01 construction placement preview — CI PASS
- Base branch commit `dd552362e2066bff7f262a64ad21cef73fb5d524`. Place now previews the target before a second tap queues it. Valid/blocked colors, site-specific reasons, resource availability, cancellation, material changes, camera mode and focus loss are handled without cancelling existing orders; conditions are rechecked before queuing.
- Added focused coverage to wood_delivery_test for confirm, blocked support, cancel, changing materials and camera mode. Local Godot NOT RUN because the owner requested no file downloads and the workspace has no checkout. Pinned Godot 4.5.1 CI run 46559962001 PASS on `b43df2e`. Physical Android layout, touch and FPS NOT RUN.
- Next: validate Inspect feedback on queued orders and continue construction lifecycle acceptance before the house slice. No APK requested or downloaded.

## 2026-12-01 wooden construction QA export
- Latest gameplay revision `a533037` passed pinned Godot 4.5.1 validation run 46465115931, including wood delivery, Builder progress, saves and existing regression suite. Android QA export run 46466925906 PASS on `e380c7b`, including wood voxel, blueprint and delivery gates. Debug APK artifact 15401281964 is ARM64 and SHA-256 de67106e6bde0ef28fc769d906cff5f68a19c549fad694cef455af9be4acb367. Physical Android install, upgrade, touch and FPS remain NOT RUN.
- Next: share the verified debug ARM64 APK, record device feedback, and close remaining construction edge cases and preview feedback.

## 2026-12-01 4B-01 wood progress and route recovery — partial
- Base gameplay commit `b8193ac` passed pinned Godot 4.5.1 run 46463209086. Wooden Builder progress now persists in quarter-second ticks with version-1 save compatibility; saved five-field wood orders and four-field dirt orders remain valid. A reassigned Builder resumes saved progress after travelling to the work stand.
- Local Godot 4.7.2: mid-work restore and travel, old wood save, blocked route before and after pickup, depot relocation, two Haulers and one Builder completing four orders, end-to-end delivery, cancellation, full-drop recovery, role change, building, demolition and existing gameplay regressions PASS. Pinned Godot 4.5.1 run 46465115931 PASS; Android APK and physical device NOT RUN.
- Next: verify exact-head pinned CI; test remaining invalid-target and cancellation cases, visual/mobile controls and physical performance. Wood placement remains a prototype, not the complete construction milestone.

## 2026-12-01 4B-01 wood delivery and Place prototype — partial
- Baseline `a0a9025` passed pinned Godot 4.5.1 run 46457899181. A bounded Hauler reservation now claims 2 stored Wood, routes via depot to a wooden order, deposits to its existing escrow, and lets a Builder complete the block. Cancellation or role/path failure releases claims and preserves carried material in drops or on the worker. Reload recovers in-flight materials to stock; delivered materials remain with the order. Builders avoid work stands occupied by other colonists; depot itself is protected from placement.
- Place tool now offers Dirt (1) or Wood (2) and displays available materials and required roles. Test covers insufficient stock, real Hauler→Builder work, competing claims, cancellation before/after pickup, full drop registry, reload, role change, selector and build/mine accounting. Local Godot 4.7.2 regressions PASS; pinned Godot 4.5.1 run 46463209086 PASS; Android export, physical controls, gameplay and FPS NOT RUN.
- Remaining at this historical checkpoint included device validation, persistent build progress, richer waiting/blocked feedback and lifecycle coverage; see the newer checkpoint above. Exact next action: check new pinned CI, fix any failure, then add focused unreachable-route, depot relocation and mid-work save tests; do not mark the construction milestone complete.

## 2026-11-30 4B-01 wood Builder work — partial
- After material delivery, Builder can reserve and complete one OAK_PLANK order using 1.5 s at 1x; completion consumes only delivered Wood, while interruption releases the worker and leaves the delivered material available. Existing dirt stock claims and 0.75 s remain unchanged. Blueprint escrow is cleared before depot reset so reinitializing a world cannot grant old materials to the new colony. The player still cannot create a wooden order; Hauler transport and the Place material selector remain pending.
- Local Godot 4.7.2: wood ledger, Builder timing and contention, build-to-mine conservation, old dirt, wood voxel, logistics, hauling, save, controls, selection and worker regressions PASS. Pinned Godot 4.5.1 CI on this change, Android export and device NOT RUN; inspect the latest run for this branch.
- Next exact action: extend ResourceLogistics to reserve stock once, route a Hauler through depot pickup and delivery to a pending blueprint, and reconcile cancellation, role changes, route failure and in-flight save. Integrate Place selector only after that loop is tested.

## 2026-11-30 4B-01 wood material ledger — partial
- Base branch commit `9f09418c6432eaca37147089da2dbd2fe6686b8a`; prior Godot 4.5.1 run 46367187417 PASS. Added hidden wooden order ledger and a Hauler-only deposit API requiring exactly 2 carried Wood at a valid unoccupied site. Deposit removes carried material exactly once. Cancel refunds delivered Wood to depot even over capacity; save version 1 persists delivered amounts and restores old four-field dirt rows. Wood orders are deliberately excluded from Builder dispatch until real delivery/work is wired.
- Local Godot 4.7.2: focused ledger/save/refund and existing wood voxel, builder, logistics, hauling, conservation, world save, controls and selection tests PASS. New pinned CI pending; Android build/device NOT RUN. This is not a playable wood blueprint: Place still offers dirt only, Hauler transport and Builder wood work are not implemented.
- Next exact action: integrate a bounded Hauler depot-to-blueprint reservation/pickup/route into existing ResourceLogistics, preserving material across route failure, role change, cancellation and reload. Then enable Builder work at 1.5 s, connect Place material selection, and test end-to-end conservation and contention before declaring 4B-01 done.

## 2026-11-30 verified roadmap sync — wooden voxel foundation
- Source audited at `b65cdaf`; latest gameplay revision `8d5a320` passed [Godot 4.5.1 validation 46367187417](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46367187417), including wooden voxel/save/demolition tests and the full existing regression suite. Prior [46355933180](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46355933180) attempt 2 passed on `8687137` (controls, mining clearance, stock claims, capacity and filters). [Android export 46357699568](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46357699568) PASS on `6002621`; [APK artifact 15349425931](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46357699568/artifacts/15349425931) present/unexpired at audit. This APK predates wooden voxel foundation. Latest wooden runtime Android export and physical install, upgrade, controls and FPS: NOT RUN.
- Latest code adds OAK_PLANK ID 11, existing oak texture copied to padded tile 84, save roundtrip and demolition returning exactly 2 Wood; full drop registry preserves the block. `wood_voxel_test.gd` runs in passing pinned CI. BuilderJobs still accepts only DIRT; wooden construction not yet available in Place.
- Current phase 4.5 partial; single depot capacity/filter/space claims and dirt material reservations CI PASS. Editable names, debug sandbox and mining floor clearance covered by passing CI. Multiple storage zones, full ledger, physical QA remain open.
- Next: tracked wood delivery and cancellation/refunds, 1.5s Builder work, material selector and save compatibility; reuse existing voxel ID and atlas, no GLBs. No new APK or gameplay changes in this sync.
- Owner reported API keys added to secrets; not independently verified; no gateway/runtime integration, offline policy unchanged. Historical pending entries below superseded by verified CI results above.

## 2026-11-30 4B-01 wooden voxel foundation — partial
- Latest locally verified runtime commit: `8d5a320595fd6e2dcfdc3d3af43a233d4f78bb8e`; pinned Godot 4.5.1 run 46367187417 PASS. Prior pinned run 46355933180 PASS.
- Appended persisted OAK_PLANK terrain ID 11; derives one padded atlas tile from the existing R7 oak texture, without changing the original atlas or existing IDs. Builder demolition returns two Wood; when no drop cell is available the voxel is preserved. The block is not yet exposed for construction.
- Local Godot 4.7.2: wooden voxel/save/demolition/drop-capacity, mining, builder, hauling, persistence, voxel, water, chunk meshing, asset audit and headless atlas tests PASS. Pinned 4.5.1 CI including display/render smoke PASS; Android export and physical device NOT RUN for this change. Additional resource conservation/logistics, excavation, controls, camera, selection concurrency and profile tests PASS locally.
- Remaining: complete tracked Wood delivery, multiple blueprint orders, cancellation/refunds, persistence and Place UI; verify build/demolition conservation before marking 4B-01 complete. Next exact action: check run 46367187417, then extend BuilderJobs and ResourceLogistics for tracked Hauler delivery of 2 Wood and 1.5s Builder work, with cancellation, interruption/reload, refund and contention tests; avoid duplicating dirt placement.

## 2026-11-30 Phase 4.5 first blueprint — design handoff
- Current runtime 8687137; pinned Godot run [46355933180](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46355933180) still in progress (asset import at last observation), earlier 46355559187 and 46355230578 cancelled. Do not trigger another source push until current validation is resolved; docs-only preparation does not match workflow path triggers.
- Prepared first wooden building-block specification under 4B-01 in GAME_MASTER_PLAN.md: reuse oak_plank_block appearance, provisional 2 Wood / 1.5s, append new block ID, tracked delivery, cancellation/refunds, version-1 save compatibility and build/mine conservation. No new GLB or runtime changes. Construction implementation remains pending.
- Next exact action: inspect current CI; resolve failures if any, then implement first wooden building block across terrain/atlas, BuilderJobs, ResourceLogistics, save/load and existing Place tool; add focused regressions. Local Godot and physical Android NOT RUN; no APK requested.

## 2026-11-30 4L-02 / 4L-03 single depot capacity and filters
- Implemented provisional 1024-unit stockpile capacity, delivery claims held from assignment through haul, partial pickup of oversized stacks, filter for new claims (all or individual item), existing-claim grandfathering, and free +512 capacity expansion through Tools > Storage Settings. Stored/claimed/free totals exposed; HUD shows capacity. No automatic destruction of existing stock. Version-1 snapshot optional capacity/filter fields; in-flight goods recover to stock as before, even if over capacity. No new assets or save version.
- Regression extends hauling queue test for full depot, two workers, partial pickup, filter change while carrying, expansion, release and snapshot. Previous material-claim CI 46355559187 in progress at start; current revision validation pending. No APK or physical QA. Free expansion is provisional to avoid a soft lock before storage construction; multiple depots, paid expansion, full ledger UI and blueprint delivery still pending.
- Next verify pinned CI including mining clearance, builder claims and storage; extend existing BuilderJobs to first construction blueprint only after validation.

## 2026-11-30 4L-01 / 4B-02 material claims
- Added centralized transient stock claims in resource_logistics.gd; Builder claims one dirt only after finding a reachable stand, consumes the matching claim at completion, and releases on cancellation, role change, failed work or reset. Inventory totals include reserved units; available units exclude claims. Failed terrain writes refund consumed stock. Old version-1 saves retain inventory and queued orders; claims are rebuilt after load, not serialized.
- Extended builder regression to cover one unit contested by two builders, wrong-worker consumption, cancellation, role change, snapshot/reload and single consumption. Runtime validation pending on the new commit; no APK requested or generated. Earlier mining-deadlock CI run 46355230578 was still in progress at implementation start. Physical Android NOT RUN.
- Next: verify pinned CI including P0 mining clearance and the new claim tests; then implement safe stockpile capacity/filter recovery and material delivery to a complete wood/stone blueprint. Full ledger, construction and capacity remain partial. No online AI policy change.

## 2026-11-30 occupied final mining block / excavation deadlock
- Owner reports multiple workers leave a colonist standing on the last block, blocking completion. `234a76d`, `7ac7c47`, `af891c4`, `f68b3e9`, `4803714`, `b90f630`: highest-layer planner clearance targets, bounded 96-cell safe-floor BFS, priority step-away for all living occupations, normal reservation release, safe work-position preference and retry cooldown for failed paths. Existing direct-designation protection and last-moment mining protection remain unchanged; no safe exit leaves the order pending. No save schema, chunk or camera changes.
- Added regression cases to existing mining refinement test: two blockers, occupied next layer without designation, safe completion, isolated pedestal. Source pushed; Godot/Android runtime NOT RUN locally, CI connector returned no workflow or status for test commit. Next: verify exact revision CI, then export QA APK and reproduce multi-worker excavation on device.

## 2026-11-30 developer sandbox
- `0a34389`, `ecb0579`, `eace380`: debug-build-only panel, explicit normal-save checkpoint, temporary sandbox with save/autosave/archive guards, role-selected extra colonists (16 total cap), bounded loaded-cell spawning, resource grants, stress/restore needs, pause/resume, 0.25 s step, stats and discard/reload. Existing save schema intentionally unchanged; debug population/resources do not survive reload. No new GLBs or production gameplay progression changes.
- Existing controls regression extended for spawn validity, cap, worker registration, stock/needs and save lock. Godot binary not available locally; CI connector returned no runs/status on test commit; runtime validation, APK and Android stress profiling NOT RUN/NOT VERIFIED. Next: verify pinned Godot CI and device sandbox lifecycle; profile before increasing cap.

## 2026-11-30 editable colonist names
- Added 120 unique curated names in `colony/colonist_names.gd`; seeded sampling without replacement at initialization. Profile supports editing, random suggestions and explicit Rename, with blank/overlength/control-character validation. Draft input is not overwritten by periodic refresh; navigation resets the unsubmitted draft. Manual duplicate names are allowed; numeric worker IDs remain authoritative.
- Optional `worker_names` dictionary keyed by ID in version-1 save; absent or invalid entries use defaults. Rename invokes existing save path and reports failure, with no change to job assignment, camera or terrain. Tests updated in `19a0a63` for seeded names, suggestions, input validation, draft retention and save restoration. Godot executable not installed in this session; runtime CI results not returned by connector, Android APK/device QA NOT RUN. Next: verify exact-revision CI and Android keyboard/profile behavior.

## 2026-11-30 Frontier UI follow-up
- Commits `d9c796e`, `700aa00` and `0bc78b5`: shared-atlas profile navigation, occupation icons, wellbeing bars with urgency values, scrollable content, themed close/cancel, gameplay summary and optional Stats diagnostic panel. No gameplay, gestures, save schema or terrain changes.
- Added assertions to the existing colonist profile regression for five bars, live values and four job icons. Source pushed; Godot executable unavailable in this session; CI result not yet returned by available connector. Godot runtime, Android APK and physical layout/performance NOT RUN/NOT VERIFIED. Next: verify pinned CI and inspect profile scroll/HUD at Android aspect ratios. Do not mark device QA complete.

## 2026-11-30 P0 owner-reported mobile controls
- Owner reports camera and selection unusable; explicitly requests one-finger pan, two-finger rotation and a Select disable function. Runtime commit `93bafda`: default Pan, Select toggle clears preview only, two-tap touch selection, visible side-face selection, one-finger pan and two-finger orbit/pinch in both camera modes, stale-gesture and camera transform guards. Desktop drag remains. Regression source updated at `a5d14cb`; README/master plan/gameplay skill aligned. Prior CI PASS does not validate this revision.
- Verification: source changes committed; Godot local NOT RUN (no executable or direct clone access); pinned CI result unverified; APK and physical Android NOT RUN. Next: inspect exact gameplay revision CI and test on Android, including toolbar crossing, pinch versus rotation, tap/drag, select toggle, existing work orders, uneven terrain preview and FPS. Do not mark this usability issue closed until device feedback. Preserve 16x16 chunks and existing saves.

## 2026-11-30 current roadmap reconciliation — worker discovery and Builder
- Source audited at `e7ed59b`; gameplay revision `f40fc81` is its direct parent (AI configuration documentation only added afterward). [Godot validation 46345322963](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46345322963) and [Android export 46345322975](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46345322975) both PASS on `f40fc81`, including the new profile, discovery, Builder, hauling fairness and conservation regressions; APK signature/package/ARM64 verification passed. [Debug APK artifact 15342994498](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46345322975/artifacts/15342994498) is present and not expired at audit. Physical Android install, old-save upgrade, controls and FPS remain NOT RUN.
- New source: resource_discovery.gd, builder_jobs.gd, colonist_profile.gd; Miner nearby ore and Timber nearby tree searches, four-role Profile, Builder dirt placement costing one stored dirt, cancellation and queued order persistence. Fair hauling scan/mixed drop conservation/occupied stand avoidance verified in CI. Phase 4J-01 implemented baseline; 4J-02/03, 4.3/4.4 and 4.5 partial. No full house blueprints or stock capacity yet.
- Next: install current APK preserving saves, test all four occupations and performance; close 4.4 capacity/filter/ledger, then extend existing BuilderJobs to material reservations and wood/stone blueprint. Do not reimplement roles or discovery; no new GLB or main merge. Optional AI setup documented only; credentials/gateway/runtime NOT RUN; offline policy unchanged.
- This documentation audit supersedes older pending CI/APK notes below; historical checkpoints retained.

## 2026-11-30 worker jobs testable prototype
- Miner searches nearby for reachable copper/silver/gold; Timber searches nearby for trees; scans are incremental and bounded. Builder is assignable, digs designated non-ore terrain and executes queued dirt placements using one stored dirt. Haulers avoid occupied pickup/delivery stand cells.
- Place queues a persistent dirt order; no material is consumed until completion. Orders wait without stock, respect occupancy/support, can be cancelled, and revalidate before placement. Save version remains 1 with an optional build section. Full construction, long-range discovery and device testing remain pending.
- Local tests: automated worker discovery, Builder gather→haul→place, contention, cancellation, role change, pending save, controls and regressions. Pinned CI and Android QA build must be checked on the exact commit. Next: verify APK/device; continue blueprint and storage roadmap after feedback.

## 2026-11-30 colonist profiles and job direction
- Profile dialog browses colonists, displays activity and needs, and changes the existing Miner, Timber (`Woodcutter`) and Hauler roles. The duplicated toolbar job menu is removed. Builder is displayed as unavailable pending functional construction/demolition.
- Historical note: owner-directed job definitions were added before automatic resource search and the Builder prototype. See the newer worker-jobs checkpoint above and roadmap 4J-01 through 4J-03.
- Local Godot 4.7.2: profile, controls, selection, roles, mining, logistics and save regressions plus headless world startup PASS. Exact-revision Godot 4.5.1 CI pending; Android layout/touch NOT RUN. Next: implement bounded resource discovery and then Builder work in the roadmap's approved dependency order.

## 2026-11-30 Phase 4.4 logistics integrity
- Latest locally verified gameplay commit: `e77a16c8488cbdae7f77bf1714edb5c7e5085191`. Hauling searches rotate through the bounded drop queue. Mining and carrier release keep different resource types separate; if the 512-cell drop registry is full, mining leaves the block intact and a carrier retains its load.
- Local Godot 4.7.2: 16 logistics, resource conservation, mining, movement and save tests PASS. Exact-revision Godot 4.5.1 CI [run 46342531459](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46342531459) PASS; physical Android NOT RUN.
- Phase 4.4 remains partial. Source inspection found no stock consumption/withdrawal, and the existing stockpile action relocates one depot without increasing capacity. A hard stock cap without an available recovery path could stall hauling and eventually mining. Next: design and implement reversible capacity expansion or a resource consumer consistent with the approved construction roadmap, accounting for existing stock, reservations, full-capacity recovery and old saves; do not silently discard resources.

## 2026-11-30 Frontier UI V1 integration
- Owner-approved original 172-asset atlas integrated with reusable Godot theme and current HUD. Source atlas checksum verified; current gameplay signals preserved. Future-screen assets are present but future gameplay is not implemented.
- Added atlas/theme and touch-target checks to controls regression. Godot 4.5.1 CI and Android device QA pending; no APK verified for this revision.


## 2026-11-30 colonist path avoidance
- After a short yield, workers can replan around occupied cells using the existing bounded A* search. A stable worker-ID tie-break prevents both workers choosing the same detour in a head-on encounter; reservations are retained when a detour succeeds.
- If no route exists the existing timeout releases the reservation while leaving the job pending. Physical Android behavior and performance remain NOT RUN; no guarantee of resolving an impassable one-cell corridor.

## 2026-11-30 camera control improvements
- Added Tools → Center Colony and a persisted three-level camera speed control for pan/orbit. Centering preserves camera mode; Reset Camera still returns to the starting view.
- App pause or window focus loss clears transient gesture state and unfinished selection drags without cancelling submitted orders. A stale release cannot tap the world.
- Camera and existing control/colony tests run locally with Godot 4.7.2; pinned CI and real Android interruption, layout, touch and performance are pending.

## 2026-11-30 selection during active colony work
- Selection remains a preview while workers continue. Overlapping submissions do not alter the depth of already planned columns; new columns are added subject to the existing queue cap. Higher layers take priority for new assignments while already assigned mining work can finish.
- Paused lower, unassigned planner jobs remove their stale markers and retain their column plans. Mining, chopping and hauling notifications no longer overwrite selection guidance.
- Local Godot 4.7.2 headless concurrency, controls, mining, save and colony tests passed. Pinned Godot CI and physical Android testing remain pending.

## 2026-11-30 mining refinement
- Mining job scans rotate across pending work while retaining the existing scan cap; unreachable jobs no longer permanently starve later reachable ones. Cancelling a reserved mining job clears that worker's route and work progress.
- Tapping an existing excavation column again cancels its planner-owned jobs and markers; other columns and independent orders remain. Restoring a valid mining order temporarily blocked by a living worker keeps it pending until it is safe.
- Local Godot 4.7.2 headless tests cover scan fairness, cancel behavior, protected save restoration and existing mining/colony regressions. Godot 4.5.1 CI and physical Android testing remain pending.

## 2026-11-30 controls usability follow-up
- Clear Selection discards only the pending area preview, retaining submitted work orders. Selection status now shows depth and size and warns when the 64-column limit is exceeded.
- After multi-touch, a remaining finger continues camera pan or orbit according to camera mode, without creating a selection or work order.
- Local Godot 4.7.2 headless regression tests run on this change; actual Android touch, layout, FPS and Godot 4.5.1 CI remain pending validation.

## 2026-11-30 Mine, Select and camera controls
- Mine and Select now exit camera mode and show the active work tool. An area requires two corners or a completed drag before Mine can submit it.
- Touch and mouse share selection-drag behavior. Starting a multi-touch gesture or receiving a canceled touch clears an unfinished drag; a third finger leaving resets the pinch reference.
- Local Godot 4.7.2 headless controls and colony regression tests passed. Godot 4.5.1 CI and physical Android interaction/performance are pending; verify before claiming device behavior.

**Owner-designated development branch:** `game/colony-foundation`. Do not redirect development to `development` or `game/asset-integration` without a newer explicit instruction. Preserve `main`, do not merge or release without approval.

## 2026-11-28 current checkpoint

- Verified the `game/colony-foundation` Git tree already contains 107 Quaternius Cube World GLTF models and `Atlas.png` / `Blocks_PixelArt.png`. This is the complete original Cube World asset pack subset in this branch.
- Commit `81fd63e9d7d5564dabb9262e503cf6ce3f93b91d`: render four existing Cube World colonist variants rather than a single character. The GLTF files embed `Idle` and `Walk` clips (source JSON inspection).
- Commit `29e72e6d73b4a389a10d53fcdafd273a20bce54c`: procedural terrain lookup and runtime material use Cube World Pixel Blocks and `Blocks_PixelArt.png`; reuses tinted pixels for missing sand/deep-stone/mineral tiles; strengthens atlas source file test.
- At the initial asset integration checkpoint, validation was pending. Later Godot and Android CI runs passed; see the verified November 28 checkpoint at the end of this file.
- Historical baseline before Phase 4 job features. Block designation, autonomous mining, woodcutting and hauling were subsequently implemented on this same branch; see later checkpoints.
- Historical integration note: later test runs verified these features. Continue on the owner-designated branch and verify physical Android behavior separately.

## 2026-11-28 Phase 4.1/4.2 implementation (pending CI)
- Branch: game/colony-foundation. New colony/mining_jobs.gd: solid-block mining designations, exclusive colonist reservations, bounded path-to-adjacent-work-cell selection, cancellation, completion, basic unhauled drops.
- Integrated jobs into colony fixed-step simulator and world_view: mining targets are highlighted, tapped again to cancel, completed jobs trigger chunk remeshing via a simulation signal.
- World save version 1 remains backward-compatible; optional mining_designations records persist queued work, restored on game load. Added tests/mining_jobs_test.gd and validation workflow step.
- Scope: this is a first autonomous mining vertical slice, not woodcutting, hauling, physical resource entities, or construction. No Godot runtime/Android build success claim until CI verifies the commit. Previously-running CI for 8e4de7d does not validate these changes.

## Autonomous agent continuity policy
- Owner reiterated game/colony-foundation as the sole active development branch. The mandatory development skill has been installed here from the previous reference branch and updated for Phase 4 continuation. The separately scheduled hourly VOXHAVEN development task now targets game/colony-foundation and Phase 4.0–4.9, preserving its schedule.

## 2026-11-28 Phase 4.3/4.4 logistics implementation — pending validation
- Added `colony/resource_logistics.gd`: bounded hauling reservations from mining drops, pathfinding to available pickup/depot stand positions, carried state, depot inventory, recoverable dropped items on worker failure, and resource delivery signals. Gameplay and inventory state remain offline and independent of renderer.
- Integrated logistics after mining in fixed-step colony simulation and UI; in-world status displays pending drops and stored units. Saves now optionally include pending drops, inventory, depot and recovery of carried items into stock while retaining world save format version 1 compatibility.
- Added `tests/resource_logistics_test.gd` to the Godot CI workflow, covering mining→pickup→delivery, persisted stock and unhauled drops, and dropped inventory when a worker is released. CI is pending; no claim of successful Godot or Android runtime tests.
- This first storage vertical slice has no visual warehouse building, physical pickup animation, crafting or construction, and does not finish Phase 4.4.

## 2026-11-28 visual cohesion update — pending CI / Android rebuild
- Owner supplied a screenshot showing noisy pixel-art terrain beside low-poly Cube World humanoids and oversized flat-canopy trees.
- Root cause in code: terrain used `Pixel Blocks/` and the `Blocks_PixelArt.png` (80×80) while character and environment GLTFs use the regular `Atlas.png` 32×32 color palette.
- `world/terrain_atlas.gd` now samples regular Cube World `Blocks/Block_*.gltf` face colors using one source triangle UV per face (prevents gradients between palette swatches). All ten terrain block IDs remain mapped; sand/ores use tinted low-poly placeholder variants.
- `world/terrain_decor.gd` now scales three approved tree models to 0.56× so canopies are less oversized relative to characters. Source model/texture files are untouched.
- Atlas/decor regression tests verify style asset paths, swatch sampling and scale bounds. CI and physical Android appearance are not yet validated for this commit; compare screenshots after a new debug APK build.

## 2026-11-28 owner-directed softer pixel terrain — pending CI
- Owner prefers the original textured Cube World terrain but reports eye strain from overly sharp/high-contrast grass and dirt; regular flat-color blocks from prior commit were not the desired direction.
- Restored `Pixel Blocks/` + `Blocks_PixelArt.png` UV extraction and texture while retaining previously scaled Quaternius trees. Added a lightweight Godot spatial shader with bilinear/mipmap sampling, mild saturation reduction (0.76) and contrast reduction (0.78), without touching source atlases/characters.
- The shader's uniforms are adjustable without reauthoring terrain meshes. Updated atlas regression test to enforce the intended pixel-texture source rather than low-poly palette swatches.
- Visual improvement is provisional until Godot CI and a new physical-device APK screenshot confirm readability, texture filtering and terrain/tree/character cohesion. No claim of an Android build or passing validation for this change.

## 2026-11-28 continuous colonist locomotion and work (pending CI)
- Root cause of stop-start walking: the simulation previously advanced one grid cell per 1.0-second tick while the renderer moved 3 cells/s and reached the next waypoint in about 0.33 seconds, then idled for the remaining tick.
- Shortened the deterministic step to 0.25 s with the same maximum 4 seconds per advance call (MAX_STEPS=16). Visual interpolation now matches 4 cells/s and honors the 1x/2x/3x simulation speed multiplier. Logical navigation, collision checks and offline simulation remain grid-based.
- Mining takes a continuous 0.75-second work phase with the existing Punch animation; hauling uses existing Walk_Hold when carrying. Workers briefly yield for occupied path tiles rather than immediately canceling their job; stamina movement cost is normalized per simulated second.
- Added deterministic movement/work test and updated existing fixed-step test and test workflow. Models/terrain assets and mining/resource ownership remain unchanged. CI and Android-device motion quality still need validation.

## 2026-11-28 Phase 4.2 woodcutting + Phase 4.4 visible storage — pending CI
- Implemented `colony/woodcut_jobs.gd`: deterministically checks existing Quaternius forest tree positions, player designations with cancellation, exclusive worker reservations, path to adjacent standable tree cells, 1.5 s chopping action and chopped signal. Woodcutting permanently records harvested trees and yields 3 units of dedicated wood item ID 100 into the existing hauling drop registry; terrain block IDs are unchanged.
- Extended `world/terrain_decor.gd` to suppress felled trees during deterministic chunk population; the world refreshes affected chunks after chopping. Existing glTF models and atlas art remain untouched.
- Added physically visible `world/stockpile_view.gd` with original Cube World crate and highlighted ground pad; new Stockpile mode places/relocates the depot on reachable walkable ground and displays aggregate stock/wood. Existing hauling routes now deliver to the stockpile location, and stored resources survive relocation. This is a single stockpile prototype, not a constructed warehouse or multi-zone logistics system.
- Retained backwards-compatible world-save version 1: optional woodcut harvesting/designations and existing logistics depot/inventory (including wood item) persist. Existing saves without the new section still load.
- Added deterministic end-to-end woodcut/hauling/relocation/persistence test plus visual stockpile scene test, updated terrain decoration regression and CI workflow. PENDING CI: do not claim feature validated or APK built until new commit runs pass. Check physical device tap targeting and actual movement separately.

## 2026-11-28 verified Phase 4.2 + 4.4 implementation
- **GitHub branch:** `game/colony-foundation`; no merge to `main`. The final source/test commit `3215bccda3793ab53344943c711e94e42bdf9838` passed Godot validation: https://github.com/joparoxxx/VOXHAVEN/actions/runs/46147714951
- CI **PASS**: full asset import, terrain decoration and UV tests, Cube World character import/animation checks, colony simulation, navigation, continuous movement, mining, resource logistics, deterministic woodcut→wood drop→haul→stockpile round trip, persisted felled trees/designations, relocated stockpile, and stockpile display test. World rendering smoke test also **PASS**.
- Android debug APK export, archive integrity, signing and package verification **PASS** in https://github.com/joparoxxx/VOXHAVEN/actions/runs/46147531755 at `4ec5f069d0e3f08bcf790ab22ac6e54fd50199ec`. Later change `3215bcc` only corrected a headless test lifecycle issue, not runtime gameplay. The artifact is `voxhaven-android-debug`.
- Remaining limitations: physical-device install, touch designation and forest selection usability, smooth work/haul animation, stockpile label visibility, actual framerate/memory and old-save compatibility on a device are NOT YET VERIFIED. Stockpile is a single relocatable marked storage area, not a constructed warehouse or capacity-limited logistics network. Phase 4.5 construction is still pending.

## 2026-11-28 area Select + Dig Depth toolset — awaiting new CI
- Added `colony/dig_planner.gd`: up to 64 selected terrain columns, configurable 1–8 layers, 12 active mining designations, shallow-first staged scheduling, owner-managed job cancellation and persistence using optional `dig` in version-1 saves.
- WorldView now exposes Pan / Select (two taps or touch-drag) / Dig / Chop Area / Mine / Chop / Stockpile / Place / Inspect / Cancel / Save tools with translucent rectangular selection preview and 1–8 depth controls. Existing direct mining, woodcutting, hauling and visual models remain intact.
- `tests/dig_depth_test.gd` covers bounded requests, successive layers, varying surface height, and save/load. CI workflow includes the new test. The planner only queues reachable work under existing navigation rules; vertical shafts may remain blocked until stairs/ramp pathing is added.
- Latest changes are committed to `game/colony-foundation`, with no merge to main. Godot CI and Android APK must be verified separately for this specific revision.

## 2026-11-28 unified Mine, protected trees and exclusive colonist roles — CI PASSED
- Owner requested removal of the separate Dig, Mine and Chop/Chop Area toolbar buttons. Reorganized WorldView into compact main toolbar, Tools dropdown for secondary actions, Camera dropdown, Worker cycle and Job role menu; kept depth/zoom/speed accessible.
- Added `colony/work_orders.gd` for the unified Mine dispatcher: a single tap on ground beneath a living Cube World tree designates woodcutting, a block tap mines/excavates according to Dig Depth, and a selected area dispatches both work categories automatically.
- `MiningJobs.is_tree_base` uses the deterministic Cube World tree positions and live harvested set. Living trees' supporting blocks are rejected by manual mining, reserved jobs and staged excavation; after chopping, mining needs a newly placed order.
- Default **playable** worker occupations: Miner, Woodcutter, Hauler (one job per worker). `Colony.set_role` releases old reservations/carried items before assigning the new occupation. Legacy GDScript-only tests continue to use Generalist role for backward compatibility. Roles are saved as optional worker_roles under save format 1.
- Added `tests/role_and_mine_tool_test.gd` covering dispatcher, root protection, chopping/ground integrity, mutually exclusive active jobs and role persistence. Existing mining, woodcutting, save and render tests remain in CI. No changes to 3D models or main.
- **Verified** Godot validation [#46152304537](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46152304537) succeeded on gameplay commit `83cc5789`: import, terrain, simulation/AI tests (including new unified Mine/root/role tests), model checks and world rendering smoke. **Verified** Android debug APK export/signature checks [#46152358440](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46152358440) succeeded on workflow-only follow-up `caf5396`. Android physical-device install, touch UI responsiveness, visual polish, navigation and framerate remain untested; do not infer those from CI. No merge to main.

## 2026-11-28 top-down excavation + support gravity + camera full control (pending CI)
- Owner supplied Android screenshot with a colonist stuck in an excavated pit and requested highest blocks first, visible falls after ground removal, and full camera control using a switch instead of rotate buttons.
- `colony/dig_planner.gd`: strict **highest remaining world Y** mining barrier across all selected excavation columns, bounded to 12 live mining orders. Earlier shallow-first queue permitted deeper work while other upper-layer jobs remained unfinished.
- `colony/colony_simulation.gd`: support check before each worker's action and after each simulation tick; falling colonist drops to first valid lower air cell with solid support; old routes, reservations and work progress reset. `colony/colonist_view.gd` interpolates fall at accelerated speed.
- `world/world_view.gd`: removed fixed Rotate L/Rotate R camera menu; new Follow ON/OFF switch with one-finger orbit/yaw/pitch and selected-colonist tracking while on; tap follows colonist/terrain; while off single drag pans. Both modes allow two-finger pan and pinch zoom. Desktop mouse supports right-drag orbit and wheel zoom. Reset Camera moved into Tools menu. Added `world/camera_rig.gd` for bounded orbital math.
- Regression tests: `tests/dig_depth_test.gd` now requires all upper-layer blocks cleared before lower layers; new `tests/colonist_fall_camera_test.gd` checks void drop, visual interpolation, route invalidation and camera clamps. CI workflow includes both. Approved models/terrain textures remain untouched.
- CI + Android APK on this exact commit pending. Do not merge to main.

## 2026-11-28 3D-object-viewer camera and mobile frame budget
- Removed automatic colonist follow and the Follow button. The one toggle now says Camera ON/OFF; ON gives one-finger orbit, tap-to-set fixed pivot, pinch zoom and two-finger pan. OFF is normal command selection and free panning. All camera motion is user-driven, and the mine/select controls remain available with camera OFF.
- Performance investigation: `world_view.gd` loaded as many as 81 chunks at 4-chunk radius on widescreen mobile and rebuilt HUD strings each frame. Capped mobile at 2-chunk radius (25 chunks), desktop at 3 (49), throttled info to 0.25 seconds, and removed all per-frame follow/camera/chunk calls.
- Fixed `tests/colonist_fall_camera_test.gd` parse error (Variant from `set_block` was used as a bool); CI had failed importing that test. Actual runtime FPS and visual/camera input quality are still unverified on Android.

## 2026-11-28 owner correction — original 16x16 chunk streaming restored
- Owner explicitly rejected altering chunk loading/unloading for FPS. The real `World.CHUNK_SIZE` always remained **16×16 horizontal blocks**. Previous optimization changed loaded *radius* to 2 on mobile / 3 desktop, not the per-chunk dimensions.
- Restored `world/world_view.gd` to the original zoom-dependent shared radius: MIN_RADIUS=2, MAX_RADIUS=4, UNLOAD_BUFFER=1, and the exact prior desired-radius calculation for all platforms. No edits to mesh generation, per-chunk collision, terrain coordinates or block data.
- Kept unrelated optimizations: 4 Hz HUD info and no automatic follow/per-frame camera chunk updates. Future FPS improvements should be profiled and must not silently change the approved chunk streaming/unloading policy.
- Strengthened voxel-world and mesh regression tests with chunk size 16, boundary mapping and mesh local bounds. CI and on-device performance for this correction pending.

## 2026-11-28 performance regression audit after camera feature
- Git compare from pre-camera `50aac699` to `30bfacb4` showed camera zoom grew from `12..48` to `8..65` and per-touch camera/streaming update calls were introduced. The chunk footprint remained **16×16 blocks**, and the owner rejected altering radius policy, so the restored `MIN_RADIUS=2 / MAX_RADIUS=4 / UNLOAD_BUFFER=1` zoom-based streaming is preserved byte-for-byte.
- Commit `2ff07e5`: camera pan, pinch and orbit gestures now mark dirty state so camera transforms and chunk window checks run once per rendered frame, rather than for every high-frequency touch event. Pinch tracks two-finger baseline distance and absolute zoom, not repeated incremental ratios. The original 12–48 zoom range is restored; Camera ON/OFF controls are retained.
- Commit `e246bdb`: excavation planner's potentially expensive 64-column scans are no longer repeated every 0.25 s; completed mining immediately triggers scheduling, with a 1-second fallback for external changes. Existing mining movement and jobs still advance at 0.25 s. The previously failing falling test now emits names of failing assertions for diagnosis.
- Added pure camera pinch math regression tests for no-drift and original zoom limits. The actual Android FPS, draw call cost and sustained phone load remain **unmeasured**, so these are source-backed workload reductions, not a verified FPS gain.

## 2026-11-28 idle FPS report: drops to 4 FPS without touching screen — gravity investigation
- Owner reports the last camera-lag APK fluctuates as low as **4 FPS while idle**. Treat this as a real device finding; no FPS gain may be claimed without a new on-device test.
- Gravity audit: prior `_settle_unsupported` ran before and after every colony tick, and `execute()` rechecked `Nav.standable`; up to 3 ground checks × 3 workers × 4 ticks/s even when workers/terrain do not change. Ground support now caches the worker cell + `World.edit_revision` and invalidates automatically on movement or a `set_block` edit. Unresolved falls are not rescanned until something changes. Added regression test for idle cache reuse and a second drop after terrain editing.
- A second potential idle cause: specialist colonists previously ran repeated idle wandering A* paths and reserved unreachable jobs every 0.25s. Idle specialists now observe/rest instead of wandering without work and repeat job discovery no faster than once per second, while active jobs/movement retain the 0.25s update cycle.
- Terrain chunk generation was also profiled from source: the old 16×16×64 `generate_chunk` called procedural `block_at` for each voxel, recomputing height/biome per block. Reworked it to memoize height/biome per horizontal column without changing voxel data, and added an equivalence test against `block_at` across two entire chunks including edits.
- HUD now shows chunk backlog/worker status and gravity/job-search probes per second alongside FPS. Use this to distinguish pending chunk-mesh/collision work from gravity/AI and GPU cost on Android.
- **No changes** to the 16×16 chunk dimension, original zoom-based radius 2–4, original chunk loading/unloading behavior, camera gesture controls, or approved 3D models. Godot tests and APK export on this exact revision remain pending at this checkpoint.

## 2026-11-29 owner-directed removal of gravity and mining support protection — CI PASSED
- Owner prefers removing gravity/falling entirely after idle FPS declines; workers must not mine any block with a colonist **or a standing Cube World tree above it**. This supersedes all earlier gravitational-falling behavior and documentation.
- `colony/colony_simulation.gd`: removed all per-tick ground support probes, cache and fall scans. Kept existing 0.25 s walking/jobs, specialized Miner/Woodcutter/Hauler roles and staggered job discovery.
- `colony/mining_jobs.gd`: keeps a live reference to the three colonists; any living colonist above the same x,z column protects the full vertical column. The deterministic unharvested tree decorations similarly protect their supporting grass and all underlying blocks. Guard runs at manual designation, worker job reservation and **immediately before block removal**; last-second changes preserve the queued work order for retry.
- `colony/dig_planner.gd`: skips protected surface columns on area designation; existing queued plans block/await occupants during scheduling without mining below them. The unified Mine tool returns a clear message when a worker or tree protects the target.
- `colony/colonist_view.gd`: removed the Falling animation branch and fast-fall interpolation. `world/world_view.gd` retains camera gesture controls and 16×16 chunk streaming, removes the obsolete Gravity/s HUD counter, and blocks manual air-edit deletion of protected voxels. Removed `World.edit_revision` introduced solely for support checking.
- Replaced outdated falling regression with `tests/mining_support_camera_test.gd`: verifies worker/tree protection at multiple depths, pre-existing queued job behavior when a worker steps onto a target, ability to mine after clearing the blocker, no automatic gravity, and unchanged camera orbit math. CI workflow updated.
- This is a gameplay behavior change requested by the owner. It does not promise a particular FPS increase; verify Godot tests, Android APK and actual idle-device FPS separately. Do not merge into main.

### Verification of no-gravity mining protection
- **Godot validation PASS:** https://github.com/joparoxxx/VOXHAVEN/actions/runs/46164625692 at gameplay/test commit `19997b7121a8f117439d7469dbb738fa0a33c5b6`. Colony AI/test loop now includes `mining_support_camera_test.gd` and is passing, as are voxel data, terrain and world rendering smoke tests. Deleted obsolete falling test.
- **Android debug APK PASS:** https://github.com/joparoxxx/VOXHAVEN/actions/runs/46164683226 at `891e17dfd5bc2652569571ac6ca27a00b72b55c2`; import, signed ARM64 export, archive integrity and artifact upload completed successfully. This is the same gameplay code as the passing Godot run.
- User-observed previous build fell to 4 FPS when idle. Eliminating support/gravity probes may reduce CPU work, but **no measured improvement may be claimed** until the user tests this APK on the same phone/world with matching conditions.

## 2026-11-29 owner evidence: fresh data removed idle lag — gravity restored, save perf addressed (CI pending)
- Physical Android observation from owner: last no-gravity APK still lagged on **existing app data**; after clearing app data the lag disappeared. This supports a saved-state / accumulated-edit hypothesis but is not yet a proven root cause.
- Restored cached grid gravity and visual falling from known previous implementation `c77172d`; retained live protected mining checks for all living colonists and standing trees from `19997b7`. World edit_revision is restored to invalidate cached ground support correctly when blocks change.
- Identified another source-backed performance risk: `world/world_view.gd` previously duplicated all `world.edits` for **every background chunk mesh job**; older saved worlds can contain many edits. Introduced an immutable mesh snapshot cached per (world object, edit_revision). New edits replace the snapshot; running worker jobs keep their old read-only copy. Streaming rules, 16×16 chunks and camera controls are unchanged.
- Added non-destructive **Tools → New World (Backup)** confirmation; `Save.archive` atomically renames existing `user://world.json` with a timestamp. Failed/invalid saves do not get overwritten automatically, and saved-state subsections are restored only after a valid `Save.restore`.
- Added `tests/saved_world_cache_test.gd`: version-1 save compatibility, snapshot reuse, edit invalidation, world-swap invalidation and recovery of archived file. Updated `tests/mining_support_camera_test.gd` to verify protected mining **plus** actual falling after an unsafe direct terrain edit. Pending exact-revision Godot CI and Android build; no FPS improvement is claimed without device comparison.

### Android artifact verified for gravity restore and saved-world fix
- [Android debug APK run #46166843218](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46166843218) on workflow-only HEAD `2d60299179cbeefe618940f02c818eb764865e19` completed **success**. Import project / Export debug APK / Verify APK passed. Artifact `voxhaven-android-debug` ID `15271623113` (59,645,335-byte ZIP); extracted APK was integrity-checked separately.
- Source/behavior and save-compatibility tests committed at `9feff01744208e57384d497139a020bc5c2a4a5b`; [Godot validation #46166814959](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46166814959) pending final result when checkpoint written. Do not call the new tests passing until runner completes.
- User should compare this APK using the same **existing saved world first**, then optionally Tools → New World (Backup). Never ask for Clear Storage to compare, since it removes other app data.

## 2026-11-29 static water foundation (CI pending)
- User observed water was absent. New `World.Block.WATER=10` appended to existing block enum to preserve all prior IDs; `World.WATER_LEVEL=22`, naturally fills exposed low basins through `block_at` and cached `generate_chunk`, with edit overrides winning.
- `chunk_mesh.gd`: one terrain generation pass creates solid surface arrays plus distinct water arrays. Opaque ground faces remain visible against water. Water is semi-transparent, drawn as separate shadow-free child `MeshInstance3D`; only opaque mesh creates collision. Water-to-water internal faces are culled. `world_view.gd` exposes Tools → Place Water.
- `colony/navigation.gd`: colonists cannot use WATER as solid footing or move into occupied water cells. `colony/mining_jobs.gd`: cannot designate/reserve/mine water blocks; no drops/hauling of water.
- Existing version-1 world saves can load because old enum IDs and file shape remain intact; water edits persist through existing records. Water is intentionally static: **no fluid simulation** to avoid worsening reported Android FPS.
- Tests extended for underwater generator equivalence, boundary/ID preservation, water rendering separation and water placement. Pending Godot validation + Android physical screenshot and performance check. 16×16 chunks/loading radius/approved models unchanged.

## 2026-11-29 CL1 character integration candidate — pending CI
- Owner approved integration of the offline-refined CL1 character assets. Added 11 original mobile-optimized GLBs, presentation-only registry and loader, and role/activity-specific equipment visuals. The four Cube World assets remain available as fallback. All prior catalog entries, save schema, jobs, camera, terrain and 16×16 chunk streaming remain intact.
- Existing five animation clips and measured gait-speed mapping are used. The world view passes unscaled frame delta to presentation; simulation speed and 4 cells/s movement baseline are unchanged.
- Offline package evidence: 11 GLBs reimported with trimesh, 55 clip endpoints verified, 44 sockets, 276–456 triangles per model, 1 material, 518072 GLB bytes total; 2745 sampled equipment poses had zero approximate screening flags. This does not establish exact collision, Godot import or Android performance.
- New tests/cl1_models_test.gd is included in Godot validation; require all existing tests and smoke scenes to pass before Android debug export. Verify actual tool contact, role transitions, walking motion, and FPS/memory on an existing save and a fresh world without clearing storage. Original procedural source is retained in the delivered CL1 authoring archives. License selection remains pending owner review; do not release until approved.

## 2026-11-29 BL-R3 runtime texture integration candidate
- Owner selected option A: integrate the current refined atlas, not a full block catalog expansion. The 256×256 shared atlas packs delivered BL-R3 BL1 tiles and existing BL3 copper, silver and gold tiles. The 30 cells represent top/side/bottom of persisted IDs 1–10; 32px interiors and 4px extruded padding. Source archives and hashes are identified in the manifest; packer is retained.
- Offline: all 30 cells/padding checked, ore GLB UV tile selection checked for three models, repeat generation byte-identical for PNG and JSON. No new GLBs. Removed legacy texture tints only; retained fallback flat colors, soft shader and water opacity/geometry. Water now uses atlas UVs on the existing transparent mesh. No terrain generation, save schema, navigation, chunk size, streaming radius, camera or job changes.
- CL1 Godot validation on 01ecc9f37f855ab8c45bafaa57881ba3bcd751ca passed: https://github.com/joparoxxx/VOXHAVEN/actions/runs/46274178737.
- New atlas test validates 60 UV faces, unchanged solid/water geometry and water UV assignment. CI world smoke captures terrain_preview.png using actual Godot rendering under Xvfb. New revision CI and device appearance/performance pending. First-pass art: visible repeat patterns and unfinished water/vegetation refinement remain; no new block IDs or lava simulation. Original procedural art license owner review pending.

## 2026-11-29 BL-R4 seamless terrain candidate
- BL-R3 Godot and Block Factory CI passed at ab4d1569782518bad38edab6e7f6b95303fc8590 (runs 46279589009 and 46279589006).
- BL-R4 replaces diagonal texture artifacts in grass, dirt, stone, sand, snow and deep stone with four low-contrast original variations per material. Effective 16px terrain art is packed in existing 32px face slots; 84 padded cells in a single 512×512 atlas. Original BL-R3 atlas, 12 ore/water tiles and all existing assets retained.
- Offline validation: 84 cell padding checks, 560 exact same-material edge pair checks, 12 unchanged ore/water cells, deterministic PNG/manifest/preview rebuild. Shared soil color and matching grass-side bottom/dirt edge. 16,384 global-coordinate selections yield counts [4054,4060,4196,4074].
- Renderer picks a variant once per exposed voxel with a global integer coordinate mix; no new geometry, draw passes, IDs or simulation changes. Tests check 168 face mappings, exact distribution, unchanged mesh topology, water UVs and reproducibility across negative and positive chunk boundaries. Same-material seams tested offline; arbitrary biome blends and deep mip bleeding are not solved. Atlas area increases fourfold; CPU meshing/Android performance not measured. Exact-revision Godot CI and physical-device review pending; license owner review pending.

## BL-R5 water visual candidate
- Replace the repeated water atlas sampling at runtime with one shared Compatibility spatial shader, two broad world-coordinate ripples, muted blue/teal and a shoreline tint from existing vertex color storage. No screen/depth textures, vertex displacement, new meshes, GLBs, or simulation. Old water atlas cells and prior assets remain unchanged.
- Shore masks use the four adjacent cells at each corner, including neighboring chunks, and are generated only for exposed top faces. Submerged stacked side quads now meet at full block height; exposed water top stays lowered by 0.12. No changes to water ID, level, terrain generation, collision exclusion, navigation, save data, streaming or camera. Alpha sorting limitations remain.
- Expanded water_blocks_test.gd with negative chunk corner matching, interior mask, emitted vertex colors, stacked-side continuity and shader resource checks. Exact-revision Godot import/test/smoke and device visual/performance checks pending. No runtime lava or flowing water added. License owner review pending.

### BL-R4/R5 CI recovery
- Godot validation run 46281996970 on 65822fc failed asset import due to GDScript type inference for `lower_water` (world/chunk_mesh.gd:94) and `gx` (tests/terrain_atlas_test.gd:71). Fixed with explicit bool and int declarations; unchanged expressions, shader, geometry, tests and gameplay. New exact-revision CI pending; no tests disabled.

## 2026-11-30 BL-R6 first tree refinement candidate
- Exact revision f4bff43 Godot validation passed (https://github.com/joparoxxx/VOXHAVEN/actions/runs/46301507596), including BL-R4/R5, CL1 and world smoke.
- Reused the existing BL2 medium tree source designs for oak, birch and spruce, inspected old runtime GLTF bounds and triangle counts. New procedural ArrayMesh geometry is authored on a 1/16-unit grid with exposed merged cuboid faces and one 128×128 padded atlas. No GLB generated. Heights 3.4375, 3.75, 4.3125 blocks approximately preserve previous slot heights (3.405, 3.725, 4.315). Canopies intentionally narrower for four-block spacing.
- Previous slot triangles 1090/778/1136, new 140/92/92; cached one-surface meshes share a material. One visual MeshInstance per tree; no added physics or nodes per foliage cuboid. Old trees and assets retained. Tree positions, species hash index, harvest filtering, mining protection, world seeds, saves, camera and chunk streaming untouched.
- Offline PASS: grid bounds, face uniqueness, clockwise outward winding, <=200 triangles, 9 extruded atlas cells, byte-identical rebuild of texture, manifest, GDScript data and preview. Generator tools/block_factory/generate_trees.py requires prior BL2 Remastered source archive, numpy and Pillow. Manifest retains original source hashes and pending owner license selection.
- Tests check cached mesh identity, shared material, one surface, triangle counts, bounds, UVs and winding; existing placement/harvest checks retained. Exact revision Godot CI and physical Android performance/visual review pending. Full per-face atlas mapping has approximate texel density. Remaining seven tree species and other vegetation assets are not yet integrated. No new gameplay block types.

## BL-R6.2 complete medium-tree library candidate
- BL-R6.1 exact revision 3ecb1b3 Godot validation and Block Factory BL1 passed (runs 46303004425 and 46303004470).
- Ten original BL2-derived medium tree species: oak, birch, spruce, dark oak, jungle, acacia, cherry blossom, mangrove, willow and palm. 76–140 triangles, 3.4375–5 block heights, one padded 256x256 atlas and one shared material. First three meshes and tile pixels preserved. No new GLBs. Source generator and compact encoder retained; source archive hash and license review status in registry.
- Offline exact round-trip verified all 518 quads (positions, outward normals, tile index and UVs); compact mesh payload is 10,518-byte GDScript source instead of 123,442 bytes of literal geometry. All transferred Git blobs verified by SHA. Ten lazy cached meshes share one material.
- Forest visual pool now includes oak, birch, spruce, dark oak, cherry blossom and willow; jungle, acacia, mangrove and palm are available via TreeVisual.mesh_for but reserved for future biome placement. This changes species appearance at some existing tree positions only, not placement, harvest keys, terrain generation, save format, mining protection, collisions, camera or chunk size. Tests extended to all ten meshes and forest choices. Exact revision CI pending; Android rendering/FPS not measured. Other vegetation and non-medium tree states remain pending.

## BL-R6.3 small vegetation candidate
- BL-R6.2 exact revision e079016 passed Godot validation and Block Factory BL1 (runs 46305752738 and 46305752790).
- 19 small procedural visuals: ten BL2-derived saplings (original source hashes retained), two bushes, four wildflowers, a forest fern and two grasses. 36–100 triangles, 0.5–1 block high, exposed faces only, one 128x128 atlas with 19 padded 16px tiles. No new GLB. Offline PASS: geometry bounds, winding, nonduplicate faces, padding, position and UV encoding, byte-identical regeneration and ZIP integrity. All transferred blobs hash-verified. Original procedural license remains owner review pending.
- world/small_vegetation.gd uses a visual-only deterministic grid offset from tree roots; max six plants per forest/grassland chunk, grass support and AIR occupancy required. One combined shadowless mesh and shared material per populated chunk. No new collision, physics, tree/harvest keys, blocks, saved state, world generation, camera or chunk policy changes. Tropical/dry saplings remain available but not spawned. These are decorative, not farming, growth or harvest features.
- Extended terrain_decor_test with all 19 decoded meshes, normals/winding/UV/bounds/material checks, deterministic negative/positive chunk placements, no root overlap and bounded batch index counts. Godot CI on exact revision pending, actual Android appearance/FPS NOT RUN; added draw surface and CPU/GPU costs require profiling. Existing non-medium tree states, construction and gameplay plants remain outside this visual milestone.

## BL-R7.1 architecture visual library candidate
- BL-R6.3 passed Godot and Block Factory CI on 13b19a8 (46308403223 and 46308403186).
- 160 existing source GLBs re-read: 100 construction assets (20 materials x five shapes) and 60 structures (10 materials x six shapes). Eleven equivalent source templates; original IDs, bounds and surface area preserved. Refined 20 original 32px/block tiles with matching opposite edges and four-pixel extruded padding in one 256x256 atlas. Large exposed faces split at block UV boundaries; partial faces cropped. Structure triangle counts increase to 92–184 vs 28–132, within 200; building shapes remain 12–20.
- Offline PASS: source archives/models, geometry equivalence, exact packed position/UV roundtrip, padding, normals, bounds/area, no duplicate faces, deterministic rebuild and ZIP integrity. Generator retains original source hashes; license owner review pending. No new GLBs.
- Visual library, registry fallback and asset lab --architecture mode added; original catalog count unchanged. Tests all 160 IDs and 11 sample shapes; exact revision CI pending. No placement, recipes, collision, navigation, save, camera, terrain or chunk policy changes. Android FPS/visual checks NOT RUN. Offline previews only; deep mip bleed possible. Remaining 150 functional/decoration prototypes are next.

### BL-R7.1 clean import recovery
- Godot CI 46310835016 at 6d9808e failed import because architecture_visual_library.gd preloaded an as-yet-unimported PNG through the autoload registry. Block Factory BL1 passed (46310834996). Replaced parse-time texture preload with guarded lazy runtime Texture2D loading before constructing the shared material; extended architecture test to assert atlas dimensions and material binding. No tests disabled, no asset or gameplay changes. New exact-revision Godot CI pending.

## BL-R7.2 functional and decorative visuals candidate
- BL-R7.1 clean-import recovery passed Godot validation on 1fed93d (run 46311770382).
- Reused 150 original BL6/BL7 GLBs from VOXHAVEN_BL5_BL7.zip (80 functional, 70 decorative); 14 distinct templates, bounds and surface area preserved. Split UVs on block boundaries for consistent texel density; 56–160 triangles per prop, higher than source meshes but under 200. New 256x256 atlas has 26 padded cells; the first 20 match BL-R7.1 pixel-for-pixel, with six accents for fabric, pillow, brass, hearth, soil and amber. Accent materials are visual only; lanterns do not emit light.
- Offline PASS: archive CRC, 150 unique IDs and source hashes, geometry equivalence, bounds, area, no duplicate quads, exact 22-byte quad encoding/decoding, atlas padding and repeat edges, deterministic rebuild and ZIP integrity. No new GLB; license owner review pending. Offline preview inspected.
- Added lazy-loaded shared material and cached meshes, registry exact ID fallback, --props asset lab and CI mesh/UV/material tests. Original catalog unchanged. No placement, recipes, collision, interactions, navigation, terrain or save changes. Engine CI on exact revision pending; Android performance NOT RUN. Next: BL-R8 measured mobile optimization, then final integration and physical device testing.

## BL-R8.1 per-chunk tree instancing candidate
- BL-R7.2 passed both Godot and Block Factory CI on d3912b0 (46328095256 and 46328095275).
- Inspected runtime: all trees shared mesh/material but had one MeshInstance3D each; small plants already batched. Group repeated tree species into one MultiMeshInstance3D per species per chunk with exact prior transforms and explicit union AABB. Singleton and old Cube World fallback remain individual. Same mesh, normals, texture, shadow setting, placement and harvested keys. Chunk rebuilding still removes harvested trees; no change to save/gameplay/camera/16x16 or streaming policy. Optional --individual-trees CLI restores previous presentation for comparison.
- New tree_batching_test compares actual node counts, exact mesh identity and transforms, bounds, and harvested rebuild on the same seed 123 / 17x17 chunk sample. CI pending; no actual draw call, FPS or memory improvement claimed. MultiMesh culls a whole species group together, so offscreen geometry may increase near frustum edges. Device comparison required on same seed/save/camera, old save first and fresh world via backup. BL-R8 performance gate remains open.

### BL-R8.1 renderer-backed regression recovery
- Godot run 46329159096 on 777e748 failed the new tree instancing regression after prior steps passed. Sample counts: 380 individual nodes, 270 batched nodes, 48 chunks with batching (110 fewer nodes, not a measured FPS gain). Verified upstream Godot 4.5.1-stable servers/rendering/dummy/storage/mesh_storage.h: dummy MultiMesh setters for transforms/AABBs are no-ops and getters return defaults. The previous headless test could not validate renderer state.
- Run the full existing regression under Xvfb with gl_compatibility, matching the world smoke backend. Add explicit headless rejection, transform/AABB backend probe and mismatch diagnostics. Keep all mesh identity, transform, culling, count and harvested rebuild assertions; runtime rendering unchanged. New CI pending. Android profiling NOT RUN.

## BL-R8.2 shared atlas and lazy plant template candidate
- BL-R8.1 verified PASS on 7656146 (Godot run 46330416729). Exact 380 trees, 270 render nodes, 48 batched chunks in seed 123 test; no claim of measured FPS.
- Verified actual source PNG git blob hashes f3f7c70c8706cefa308b15ef6a7da2561240d3a5 and ccc6d1727046c18c0ce45df2a36b7eea4bb30ae1 against local original files: all 20 full 40x40 padded architecture cells match RGBA pixel-for-pixel. Shared lazy StandardMaterial3D and expanded props atlas now serve both BL-R7 libraries. Old atlas remains available for provenance and regression. When both libraries are loaded, one fewer 256x256 texture and one fewer material are needed. This is not a measured VRAM saving; extreme mip levels may differ because additional atlas cells are filled.
- Small vegetation decodes up to 19 immutable CPU-side templates lazily, once per asset ID; chunk batches still have exact placement, normals, UVs, indices, shared material and shadow setting. Additional bounded CPU cache trades memory for less repeated decoding; no retained chunk meshes or world-dependent cache. Added independent old decoder comparison for all 19 assets, negative coordinates and mixed/repeated plants, cache bounds, padded-cell equality and shared material identity in renderer-backed CI.
- Existing 4 Hz HUD now includes draw calls, rendered primitives, engine frame processing time, texture memory and engine static memory (n/a for unavailable memory counters). Not GPU timing or Android process RSS. No changed chunk size/radius, camera, simulation, save format or block IDs. Godot CI on exact revision pending; Android profiling NOT RUN. Next eligible step: BL-R9 integration audit after automated validation; physical-device profiling remains required to close BL-R8.

## BL-R9 final visual integration audit candidate
- BL-R8.2 Godot validation passed on cf6c5f8 (46331501817). Audited current catalog, generator manifests, runtime references and Android preset. Catalog contains 1183 unique legacy model paths (471 GLB, 712 glTF), not 1183 unique designs. Separate 310 architecture/prop IDs are visual resources, not persisted blocks. Registry now exposes visual_asset_ids() without changing legacy paths.
- Existing stockpile display now uses functional_oak_plank_crate (96 triangles), keeping Cube World fallback, 0.64-block footprint, bottom at 0.04 above original pad, and unchanged depot, label, resource/hauling logic. Refined crate is 0.56 blocks tall vs legacy 0.64. Stockpile test asserts actual refined mesh, scale and pivot.
- Added cross-library integration audit: exact ID sets/counts, collisions, runtime atlas face mapping (10 non-air IDs, 84 tiles), 10 tree species, 19 plants, 11 CL1 model paths/imports/source SHA256, legacy count, shared atlas and Android export preset. CI pending on new revision; no tests weakened. Source manifests kept as historical offline-validation records.
- Six trees and 15 plant IDs appear in current forest/grassland pools; four trees and four saplings remain reserved. Architecture and props are available via visual registry/lab; only the refined crate is used by existing gameplay. No construction, farming or new interactions implemented. Remaining offline BL1/BL2/BL3 variants are not all integrated. License approval for procedural originals, Cube World provenance and Holiday Bits still pending before release. Android debug export and actual device checks NOT RUN. Next: verify exact CI and dispatch QA APK, then device profiling and save upgrade test.

## BL-R10 Android QA export
- BL-R9 exact revision c208616 passed all Godot validation steps, including cross-library audit and world smoke (run 46332779065). No game source changes for this QA build checkpoint.
- Android workflow dispatch unavailable through current GitHub connection. Use existing workflow-file push trigger with meaningful QA improvements: fail-fast ZIP/signature verification, exact package/ARM64 checks, APK SHA-256, byte size and commit identity in qa-build.json alongside the APK. Existing debug signing cache, package ID, version, export preset and gameplay unchanged. Android workflow result pending on this revision.
- Physical-device tests NOT RUN. Install as upgrade without clearing data; if signing incompatible, preserve old app/save and stop before uninstall. Test old save first, then Tools > New World (Backup), same seed/camera and simulation conditions. Record stationary FPS, frame processing, draw calls, primitives, memory, movement, zoom, chunk streaming, harvesting, stockpile and save/resume. Release/license blockers remain as documented.

## 2026-11-30 roadmap reconciliation
- Verified BL-R9 Godot run 46332779065 PASS on c208616 and Android QA run 46333766427 PASS on 0e3572c. Artifact 15339231592 exists (not expired); APK 60,082,517 bytes, SHA256 a06e8735415cbc5469b81f813937f537f90099eac8f4aca3b5c6f66d92945bf2. Package com.urfavxbf.voxhaven, ARM64, signature and ZIP verified in CI. Physical device NOT RUN.
- Actual branch advanced independently to 628101a (selection feedback and camera gesture continuity), after the APK revision. Godot run 46335653047 observed completed / success; do not treat the prior APK as containing later controls changes. Preserve those changes.
- Updated master plan progress and separate BL-R refinement table; Phase 4.1–4.4 baseline delivered, storage vertical slice partial, Phase 4.5 construction next after control QA. BL-R10 remains open for current APK/device performance and save upgrade tests. License/release gates remain pending. No game source or workflow changes in this documentation checkpoint.

## 2026-11-30 owner-requested roadmap audit and handoff
- Audited branch source baseline 0d600d691bd22d9bebd2ac85e21dbab622914913; comparison with 628101a shows six documentation files changed, no runtime changes in that comparison. Re-queried GitHub Actions jobs: 46335653047 Godot controls/colony/persistence/rendering validation PASS; 46332779065 BL-R9 Godot PASS; 46333766427 Android export and APK identity verification PASS on earlier 0e3572c. Debug artifact 15339231592 was present and unexpired. No newer controls-inclusive APK verified; exact documentation revision CI not rerun.
- Gameplay: 4.0–4.2 implemented/automated baseline; 4.3 prototype logical inventory; 4.4 partial, single visible stockpile with hauling, capacity/storage building still pending; 4.5 construction/blueprints NEXT; 4.6–4.9 pending. Asset refinement BL-R1–R9 visual scope delivered, BL-R8 device performance and BL-R10 Android QA open. Do not count visual assets as gameplay.
- Verified source still contains hunger/thirst damage in colony/colonist_state.gd; recovery loop not established in this audit; world_save.gd save signature lacks explicit needs/health fields. Inspect callers/recovery before changing mechanics. No gameplay or save changes authorized in this roadmap audit.
- Next: verify controls-inclusive APK, preserve old save and run Android gesture/FPS/save-upgrade QA; compare fresh world only via New World (Backup). Reconcile remaining 4.4 acceptance, then design and implement first 4.5 blueprint using gameplay-design and voxhaven-development skills. Routine implementation remains on game/colony-foundation; no main merge, release, new GLB, chunk policy change or roadmap reordering.
- Updated README and master plan status; existing BLOCK_LIBRARY BL-R table remains accurate and unchanged. Documentation read-back and comparison are the validation for this task; device tests NOT RUN.


## 2026-11-30 expansion roadmap status reconciliation
- Source audited at `6db8a79`; latest gameplay/UI/test revision `24d5eca` differs only by master-plan documentation. [Godot validation 46340384247](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46340384247) completed successfully on `24d5eca`, including import, assets, colony/controls regression and world rendering smoke. Earlier [46338822406](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46338822406) passed on `b4cf4fb`; superseded cancelled runs are not failures or passes. [Android export 46333766427](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46333766427) PASS on `0e3572c`; APK artifact 15339231592 was present and unexpired at audit. No newer Android APK found in branch workflow history; physical device QA NOT RUN.
- Compared 628101a to audited HEAD; actual later changes include mining refinement, selection concurrency, camera recovery, alternate-path avoidance and Frontier UI. Inspected colony/world directories, source APIs, regression assertions and pinned CI. Latest CI job and all listed steps PASS. No new gameplay implementation in this audit.
- Master plan now includes a current implementation/acceptance matrix. Phase 4.0–4.2 baseline exists; 4.3 logical inventory and 4.4 single-depot hauling partial; 4.5 next after logistics prerequisites. Needs prototype lacks full recovery/persistence. Phase 4.6, 4.8–4.9 and Phase 5–8 full systems pending. Existing simulation speed is not a world clock; static water is not drinking; architecture visuals are not construction.
- Next: obtain controls/UI-inclusive APK for current runtime; preserve old save and test actual device gestures, FPS, save upgrade and backup fresh world. Close storage capacity/resource conservation, then first material-consuming blueprint. No change to roadmap ordering, 16×16 chunks, assets, save formats, main or release policy.

## 2026-12-01 Frontier HUD usability pass
- Applied an adapted team-ui solo workflow: UX context, visual hierarchy, implementation and source review. Split HUD into top colony summary and bottom contextual action toolbar; direct Pan/Place, explicit active mode, conditional depth/clear-preview/material controls. Reused Frontier atlas, no new assets. Preserved terrain, save format and simulation.
- Added controls regression assertions; local Godot and physical Android NOT RUN. Pinned CI is required on the exact runtime revision. No APK requested. Accessibility tier and formal pattern library were absent before this pass; see docs/UI_FRONTIER_HUD.md for assumed baseline and remaining review gates.

## 2026-12-01 colony management interface shell
- Owner requested full colony UI before backend completion. Added 17 scrollable management sections, existing action dispatch, live read-only summaries and explicitly disabled Planned actions. Shared Frontier assets, no gameplay/save changes. Prior HUD run 46544378773 PASS; new runtime requires exact-commit validation. Added catalog regression to existing controls test. Local Godot, device layout/input, accessibility and APK NOT RUN; no APK requested. See docs/UI_COLONY_MANAGEMENT.md. Next: exact CI, visual touch QA, integrate future backend per roadmap without claiming planned UI as gameplay.

## 2026-12-05 approved mobile navigation redesign

- Added a persistent five-destination dock and a contextual side sheet. Mine and area building select their intent before the map gesture. Shortcuts use existing commands and validation. Added explicit building confirmation, preview-discard protection, and side placement for the long-form windows.
- Added deterministic navigation and selection regressions to the existing UI and control suites. Full Godot validation is required on the development push.

## Block-face placement shortcut

- Build offers separate Place block and Place area tools. Place block starts with Wood and uses existing adjacent face preview, support validation, and material-consuming build orders.
- Local Godot 4.5.1 UI and controls tests passed. Wood-delivery regression passed with all four side hits, explicit confirmation, and support removal/recovery.

## Ordered construction and visible work targets

- Grouped terrain builds prefer adjacent rows within each existing layer, with high priority and bounded fallback searches retained. Active construction markers show work progress using the existing batch.
- Builders and miners check voxel visibility when choosing a work stand and at completion. Blocked jobs remain pending without spending materials or creating drops. Haulers clear elevated work approaches after their final delivery.
- Local Godot 4.5.1 builder, mining, deep excavation, house shell, wood delivery and blueprint regressions passed. Physical Android performance and controls were not tested.

## Miner terrain work and optional farm animals

- Miners accept explicit ordinary terrain orders with compatible tools. The shared work visibility rule rejects occluded targets at reservation and again before breaking.
- Added the opt-in farm animal task. Crop jobs take precedence; one Farmer at a time can bring an existing meadow hare to free space beside a crop plot. Up to four settled hares and the toggle are saved. Hunter, breeding and meat production are outside this batch.
- Local Godot 4.5.1 worker jobs, controls, farm animal retrieval and saves, builder visibility, mining, depth, colony simulation, persistence and UI regressions passed.
