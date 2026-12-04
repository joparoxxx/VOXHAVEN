# VOXHAVEN — Master game plan

Active plan since 2026-12-04. Owner's polish decisions supersede the former numbered roadmap.
Read [CURRENT_STATE](CURRENT_STATE.md) for implementation evidence and [AGENTS](../AGENTS.md) for execution policy.
The complete former master plan is preserved verbatim in [MASTER_PLAN_HISTORY](archive/MASTER_PLAN_HISTORY.md).

## Vision
Build a world. Grow a civilization.
A fully offline, Android-first 3D voxel colony simulator. Autonomous humanoid workers gather, haul, excavate, build, craft and care for their needs in a seeded persistent world. The player manages a living settlement through clear touch controls, readable progress and meaningful goals.
Godot 4.5.1, GDScript, Compatibility renderer, Android ARM64. Use only Godot 4.5 APIs.
Preserve original assets, stable block IDs, versioned local saves and existing gameplay; no legacy robot mechanics.
Keep chunk streaming, simulation and persistence separate; use bounded navigation, job scanning and chunk updates. Keep 16×16 horizontal chunks and established streaming policy.

## Feature freeze and sequencing
Polish existing systems only until A–G are completed and owner has tested on a real Android phone. No new gameplay phases, RTS/zombies/combat, research, events, trade, AI intents or online features. Existing implementations remain intact.
One phase/session, separate branch off `game/colony-foundation`, short plan and owner approval before large changes. No main merge or APK without explicit request. No new GLBs/textures or save-breaking changes; Phase E licensed audio and new approved menu/tutorial/refactor scripts/scenes are allowed.
Prior numbered phases 1–9, persistent RTS/zombie direction, further industry, recruitment, exploration, trade, research, events, online AI and expanded intents remain historical/deferred, not current work.

## A — Documentation cleanup
- Move full historical checkpoint and master plan into docs/archive without losing content; keep redirect for old checkpoint references.
- Current state ~150 lines or fewer; master plan ~200 or fewer; README accurate on version, branch and status.
- Update AGENTS and development skill to use current state and feature freeze.
- Acceptance: exact historical content preserved, no contradictory active engine target; static documentation checks only.

## B — Modularize world/world_view.gd
- Extract HUD (world/ui/hud.gd), dialogs (world/ui/dialogs.gd), selection (world/input/selection_controller.gd), camera input (world/input/camera_input.gd), keeping a thin coordinator.
- Pure refactor: preserve signals, commands, strings, behavior, saved data and established scene interfaces; update tests for moved functions.
- Acceptance: coordinator under ~1,200 lines; Gameplay function tests and Visual validation PASS; inventory of moved functions.

## C — Mobile UI usability
- Stretch aspect expand, landscape orientation, touch targets ~7 mm minimum on 6.5-inch phone, font ~16–18 minimum, safe-area/cutout-aware docked panels.
- Basic Mine/Place within five taps: Select → corner → corner → Mine/Place → Confirm; advanced presets under More options.
- Colony groups as tabs and scrolling cards, visible descriptions, no paging or duplicate entries; Production grouped by Workshop/Furnace/Beacon.
- Consistent Back vs Cancel preview, Layer up/down, compact top resource chips. Preserve command behavior and existing assets.
- Update UI_FRONTIER_HUD.md, UI_COLONY_MANAGEMENT.md and relevant tests. Follow owner's more detailed UI prompt if supplied.
- Acceptance: scoped visual validation and applicable gameplay tests for behavior changes; physical layout/touch check separately.

## D — Main menu
- scenes/main_menu.tscn and script as run/main_scene; existing Frontier theme/atlas.
- Continue disabled without save; New World reuses world/world_setup_dialog.gd and backup behavior; Settings reuse graphics/camera/audio settings; Credits from assets/CREDITS.md; Quit.
- In-game Save & return to main menu; Android back opens in-game pause/menu or asks to quit on main menu.
- Preserve existing save path/format. Audio sliders become functional with E; no new audio system in D.
- Acceptance: Continue states, old save loads, New World backup created, no silent data loss.

## E — Audio
- ~15–25 small CC0/public-domain .ogg sound effects under assets/audio; record source/license in assets/CREDITS.md. If files unavailable, implement clearly named placeholders and exact download manifest; no missing-file crashes.
- Master, Music, SFX, UI buses in default_bus_layout.tres; persisted Settings volume controls outside world saves.
- AudioManager autoload with play_ui(id), play_at(id, position); bounded pooled AudioStreamPlayer3D, attenuation, no per-frame allocation, no overlapping spam.
- Hook existing UI click/confirm/cancel, mining hit/break, tree chop/fall, placement, stock delivery, building completion, alerts, day/night; optional quiet ambience.
- Acceptance: no missing-file errors, bounded playback, settings persist, AudioManager tests.

## F — Onboarding, goals and feedback
- First new world tutorial, skippable and replayable via Settings: move camera → select ground/Mine → chop tree → wood stock delivery → build block → profile → house blueprint.
- One short highlighted instruction at a time; real event auto-advance; tutorial progress in user settings or safe optional field, no save break.
- 8–12 goals based on existing systems (20 Wood, first house, beds for all, copper ingot, survey, etc.), progress and completion banner/sound; no balance-changing rewards without approval.
- Pool bounded Label3D resource delivery text and Compatibility-safe particles for breaking/placing; completion banner; blocked order reason and icon.
- Acceptance: simulated event tutorial end-to-end; milestone detection; bounded/mobile-safe effect tests and documented cost.

## G — Asset license audit (release blocker)
- docs/LICENSE_AUDIT.md: every runtime asset pack/folder, source/license, commercial use and Android redistribution, attribution, OK/NEEDS OWNER CHECK/REMOVE.
- Flag unclear provenance (especially Cube World), procedural originals and Holiday Bits; identify dependent game features.
- Identify runtime references vs unused assets; estimate export-filter-only APK savings without deleting files or building APK.
- Replacement plan for risky assets; no removal, new GLBs/textures or unsupported license claims.

## Cross-phase gates
- Preserve existing core loop: designate → gather → haul → build → eat/drink/rest → produce → save/resume.
- P0 mining and placement: collision/mesh freshness after streaming, protection, safe access, competing workers and reservations, cancel/reload and no resource duplication.
- Performance: bounded workload and reusable pools; baseline 30 FPS target, 60 stretch, not a measured result. Record device, SHA, seed/save, population, frame times, memory and workload; compare idle, camera, mining, construction, streaming and low-stamina behavior.
- Keep old save loading and backup behavior; no destructive reset. Validate real device separately from automated checks.
- Gameplay batches → Gameplay function tests; UI/visual → Visual validation; both for B; full Godot only explicitly approved; APK only requested.
- After each phase: summary, files, actual PASS/FAIL/NOT RUN and workflow links if any, Android checklist, update CURRENT_STATE, stop.
- Release requires license clearance, exact-revision verified build and physical acceptance; no release claim from historical CI.

## Historical records
The previous numbered plan, detailed specs and evidence are retained in [MASTER_PLAN_HISTORY](archive/MASTER_PLAN_HISTORY.md), [AGENT_STATE_HISTORY](archive/AGENT_STATE_HISTORY.md) and [README_HISTORY](archive/README_HISTORY.md). These are not active instructions. Original relative links are available in the [source snapshot](https://github.com/joparoxxx/VOXHAVEN/tree/7f58c6c419f113a7ea726ae0d34ba0179f155ace).
