# VOXHAVEN

**Build a world. Grow a civilization.**

VOXHAVEN is a work-in-progress, fully offline 3D voxel colony simulator for Android. Manage humanoid colonists in a persistent, seeded voxel world: mine, harvest, haul, construct, craft and meet their needs.

**Development preview, not a release candidate.** Existing features are being polished before any gameplay expansion. Physical Android usability and performance are not accepted. See [current state](docs/CURRENT_STATE.md) for actual evidence and open gates.

## Technology
| Component | Target |
| --- | --- |
| Engine | Godot **4.5.1**, APIs from Godot 4.5 only |
| Language | GDScript |
| Renderer | Compatibility |
| Platform | Android ARM64 |
| Runtime | Fully offline |
| Base branch | `game/colony-foundation` |

## Getting started

```bash
git clone --branch game/colony-foundation https://github.com/joparoxxx/VOXHAVEN.git
cd VOXHAVEN
```

Open `project.godot` with Godot **4.5.1** and allow imports to finish. Run the project; the current main scene is `world/world_view.tscn`. A dedicated main menu is planned in Phase D. To work on a polish phase, use the owner-approved separate branch from the base; do not commit directly to main or merge without authorization.

## Current game
- Seeded streamed terrain, editable blocks, mining, woodcutting, construction, stockpiles and local save/backup.
- Miner, Timber, Builder and Hauler roles; colonist profiles, needs, equipment, day/night, work orders and material accounting.
- Workshops, furnace, farming, storage logistics, housing, climate, passive wildlife and initial local progression/events.
- Frontier HUD, selection and camera tools, group control; initial offline Haven Wood objective.
- Current source is a prototype. Automated baseline evidence does not establish phone playability.

## Development and testing
Start with [AGENTS.md](AGENTS.md), [development skill](.agents/skills/voxhaven-development/SKILL.md) and [CURRENT_STATE.md](docs/CURRENT_STATE.md). Consult the [active A–G plan](docs/GAME_MASTER_PLAN.md) for acceptance details. Existing expansion is frozen until A–G and owner real-phone testing are complete.

- Gameplay batches: **Gameplay function tests**, e.g. `bash tests/run_gameplay.sh terrain` after Godot import (Linux, bash and timeout).
- UI/visual batches: **Visual validation**; full **Godot validation** only if explicitly approved.
- Docs-only batches: static checks and `[skip ci]`; no APK unless owner requests it.
- [GitHub Actions](https://github.com/joparoxxx/VOXHAVEN/actions) · [Android export workflow](https://github.com/joparoxxx/VOXHAVEN/actions/workflows/android-build.yml).
- Latest documented integrated baseline: [full Godot 47328459613](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47328459613) recorded PASS on `9a19a26`, before latest UI edits. Current UI/device acceptance remains open.
- Prior [Android export 47105020474](https://github.com/joparoxxx/VOXHAVEN/actions/runs/47105020474) recorded PASS on `2baf971`; not an exact current-source build.

## Assets and historical documentation
See [asset catalog](assets/ASSET_CATALOG.txt), [credits](assets/CREDITS.md) and bundled licenses. License/provenance approval is a release blocker. No new GLBs or textures during the polish freeze. Do not delete assets or alter saves.
Detailed previous feature descriptions and test history remain in [README_HISTORY](docs/archive/README_HISTORY.md), [AGENT_STATE_HISTORY](docs/archive/AGENT_STATE_HISTORY.md) and [MASTER_PLAN_HISTORY](docs/archive/MASTER_PLAN_HISTORY.md). Historical links and decisions refer to the [original snapshot](https://github.com/joparoxxx/VOXHAVEN/tree/7f58c6c419f113a7ea726ae0d34ba0179f155ace), not current instructions.
