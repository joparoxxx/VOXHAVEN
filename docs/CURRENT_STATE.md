# VOXHAVEN — Current state

Last reconciled: 2026-12-04 · source baseline `7f58c6c419f113a7ea726ae0d34ba0179f155ace`.
This is the active checkpoint. Historical phases 1–9 and older owner directions are evidence, not authorization to expand.
Read [AGENTS](../AGENTS.md), [README](../README.md), and the [development skill](../.agents/skills/voxhaven-development/SKILL.md) first.

## Target and rules
- Godot **4.5.1** (pinned Android CI); Godot 4.5 APIs only; no engine upgrade.
- GDScript, Compatibility renderer, Android ARM64, fully offline, persistent seeded voxel world.
- Base: `game/colony-foundation`. One separate `polish/phase-*` branch/session from that base; owner approval before large edits; no merge to main.
- FEATURE FREEZE until A–G are finished AND owner tests on a real phone. No new gameplay phases, RTS/zombies/combat, research, events, trade, or AI intents. Preserve existing features.
- No new GLBs/textures, save-breaking changes, online features, APK builds without explicit request, or asset deletions. Phase E CC0/public-domain audio and new scenes/scripts for approved menu/tutorial/refactoring are allowed.
- Gameplay batches: Gameplay function tests; UI/visual: Visual validation; full Godot only on explicit approval. Small docs-only changes: static checks, [skip ci]. Actual PASS/FAIL/NOT RUN only.
- After each phase: record changes/files, test results and links, phone checklist, phase status; stop for owner review.

## Implemented baseline (source and historical evidence, not current device acceptance)
- Deterministic streamed 16×16 voxel chunks, terrain edits and persistence; V2 seeded worlds, terrain presets, biomes, ore/tree/water distributions; old V1 saves supported.
- Selection-first Mine/Place, depths/layers, stairs/ramps, camera pan/rotate/pinch, direct/group worker controls and limited rescue.
- Miner, Timber, Builder, Hauler; roles/profiles, bounded pathfinding, work queues, reservations, drops, storage filters/transfers, typed material ledger and delivery.
- Construction recipes, scaffolds, multi-level house/doors/beds, room and supply readiness, safe demolition, queued-blueprint copy; material conservation.
- Workshop/Furnace queues, fuel, repeat orders, equipment tiers, repair/enhance, Hauler bag capacity; farming, water collection, rest, needs, day/night shifts and nonlethal recovery.
- Passive wildlife, deterministic climate/seasons and irrigation; bounded existing events, nearby survey, local barter and two research unlocks.
- Offline Haven Intelligence: Wood stock target, preview/confirm, pause/resume/cancel and bounded real jobs. No additional intents authorized.
- Frontier HUD, 17 management sections grouped into five groups, currently paginated actions; five profile tabs and contextual menus. Latest UI source has no recorded visual acceptance.
- CL1 character visuals, existing terrain atlas and asset library; Hauler prototype models are not fully integrated. No new visuals authorized.

## Latest documented verification (historical, not rerun for Phase A)
- [Full Godot 47328459613](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47328459613): recorded PASS on `9a19a26`, before latest UI edits.
- [Gameplay economy 47326780858](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47326780858): recorded PASS 15/15 on `d8ad4fa`; earlier [47325155959](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47325155959) FAIL 14/15, signed quantity parser corrected.
- [Android QA export 47105020474](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47105020474): recorded PASS on `2baf971`; historical artifact, not current build. Latest exact-source Android export/device acceptance NOT RUN.
- Current UI visual validation: NOT RUN in Phase A; historical checkpoint lists pending.
- Do not infer a new PASS from older successful runs or documentation-only changes.

## Known risks and open acceptance gates
- Owner-reported low-stamina stutter: bounded bed-search fix implemented; real-phone reproduction and profiling remain open.
- Terrain mining/placement remains P0: loaded chunk rebuild/collision across camera movement, protected cells, competing workers, blocked corridors, cancellation/reload and scaffold access require physical/integrated acceptance. Do not assert an unresolved source bug where only device evidence is missing.
- Touch accuracy, UI clipping/safe areas, back navigation, keyboard, readability and actual FPS/memory on Android unverified. Current UI is paginated, not the requested scrolling cards.
- Main scene still boots directly into world; no dedicated main menu, audio/onboarding systems requested in D–F are not accepted.
- Save compatibility, backup behavior, interrupted deliveries and exact-once inventory accounting must remain intact; old-save Android test open.
- Existing survey, climate, events, trade/research and Wood intent need physical acceptance; expansion frozen.
- Release blocked by asset license/provenance (procedural originals, Cube World, Holiday Bits), unused export assessment, exact-commit Android QA and owner art/device approval.
- Hauler equipment models have prototype coverage; runtime attachment and device visual acceptance remain open. Do not add assets now.

## Active polish roadmap
| Phase | Scope | Status |
| --- | --- | --- |
| A | Documentation and archive cleanup | Complete (static PASS); awaiting owner review |
| B | world_view modular refactor | Pending owner approval |
| C | Touch-first mobile UI | Pending |
| D | Main menu/Continue/New World | Pending |
| E | Licensed audio and settings | Pending |
| F | Tutorial, milestones, bounded feedback | Pending |
| G | Runtime asset license audit | Pending |

Detailed acceptance: [current master plan](GAME_MASTER_PLAN.md).
Old histories: [agent checkpoint](archive/AGENT_STATE_HISTORY.md), [master plan](archive/MASTER_PLAN_HISTORY.md), [README history](archive/README_HISTORY.md).
Archives preserve the original bytes; relative links and superseded decisions are interpreted at the [original snapshot](https://github.com/joparoxxx/VOXHAVEN/tree/7f58c6c419f113a7ea726ae0d34ba0179f155ace).

## Phase A handoff
- Archive exact original AGENT_STATE, GAME_MASTER_PLAN and README blobs; replace active long state with this checkpoint and leave an AGENT_STATE redirect for compatibility.
- Update README, master plan, AGENTS and development skill; no runtime, assets, save, CI or engine changes.
- Phase A static PASS: three archive blobs exactly match originals; current state/master plan line limits met; active Markdown file links resolve; changed paths documentation-only; Android workflow and project.godot unchanged; no 4.4.1 in updated active docs. Full-repository version sweep NOT RUN (connector code search covers default branch only). Gameplay, Visual, full Godot, APK and physical Android NOT RUN by design. No new workflow run.
- Phone checklist: no new APK; on existing build note startup, selection/mining, UI readability and low-stamina lag as baseline only. Record device and build SHA if known.
- Next: stop for owner review. Before Phase B, ensure the owner-approved Phase A checkpoint is available on the selected base; do not merge/rebase or start B independently.
