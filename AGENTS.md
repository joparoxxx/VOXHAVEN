# VOXHAVEN development instructions

Before each phase read README.md, this file and .agents/skills/voxhaven-development/SKILL.md; read docs/CURRENT_STATE.md for active status and docs/GAME_MASTER_PLAN.md for concise acceptance. Do not load long archive files routinely; use only for targeted historical evidence. Inspect relevant nested instructions and actual source/CI.

## Owner decisions — 2026-12-04 (authoritative)
- Godot 4.5.1; Godot 4.5 APIs only. No engine upgrade. GDScript, offline, Android ARM64, Compatibility renderer.
- FEATURE FREEZE until Phases A–G and owner real-phone test are complete: no new gameplay phases/systems, RTS/zombies/combat, research, events, trade or AI intents. Preserve existing systems; mining/terrain reliability remains a core acceptance gate, not license to expand.
- One phase/session on its own branch from `game/colony-foundation` (e.g. `polish/phase-a-docs`). Start with a short plan; wait for owner OK before large changes. Stop after delivering each phase. Never merge to main or release without explicit authorization.
- No new GLBs/textures, save-breaking changes, online features, asset deletions or APK builds without explicit request. Phase E CC0/public-domain audio and new scenes/scripts for approved menu, tutorial and refactoring are permitted. Preserve asset filenames, catalog, credits and bundled licenses.
- Use fresh Godot/GDScript; never reuse legacy robot mechanics. Separate simulation, presentation and persistence; bound planning, navigation and chunk workloads; profile before performance claims.
- CI: gameplay batches run Gameplay function tests; visual/UI batches run Visual validation; Phase B requires both. Full Godot validation manual-only and explicitly approved. Small incremental/docs commits use [skip ci] as applicable. No workflow trigger modification to bypass this policy.
- Add deterministic regressions for changed gameplay functions to tests/ and register in tests/run_gameplay.sh and full suite. Registration does not authorize full CI. Never hide failures, weaken tests or claim unverified builds/device tests.
- For approved gameplay behavior/input changes also read .agents/skills/gameplay-design/SKILL.md; do not treat proposals or archived numbered phases as authorization.
- After every phase: summary, files changed/moved/added, real PASS/FAIL/NOT RUN results and workflow links, short phone checklist, update CURRENT_STATE; stop for owner review.

Active roadmap A–G is in docs/GAME_MASTER_PLAN.md. Earlier autonomous continuation and RTS/night zombie directions are superseded by this freeze; full historical records retained under docs/archive/.
