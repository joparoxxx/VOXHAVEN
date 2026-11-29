# VOXHAVEN agent checkpoint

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
