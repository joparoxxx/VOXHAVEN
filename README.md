# Voxhaven

**Build a world. Grow a civilization.**

Voxhaven is an in-development, offline-first 3D colony simulator for Android, built with Godot 4. Explore a Minecraft-inspired procedural voxel world and grow a settlement of autonomous humanoid colonists.

> Early development: the asset library and initial Godot foundation are available. Gameplay, Android builds and runtime performance are not yet verified.

## Game vision

- Seed-based voxel worlds with six biome types, caves and mineral deposits.
- Mining, woodcutting, hauling, storage, construction, farming and crafting.
- Colonists with biological needs, personalities, memories, skills and relationships.
- Offline equipment crafting, rarity, enhancement and technology progression.
- Touch-friendly 3D camera and mobile-oriented rendering.

These are planned features, not a list of completed gameplay systems.

## Living Colony Engine

The planned local AI architecture combines bounded perception and memory, Utility AI goal selection, GOAP planning, behavior trees and state machines, chunk-aware navigation and procedural dialogue. Simulation work will be staggered and bounded for mobile performance.

No cloud AI, Gemini, external LLM, API key or mandatory network connection is required by the game design.

## Technology

| Component | Direction |
| --- | --- |
| Engine | Godot 4.5.1 (initial validation version) |
| Language | GDScript |
| Rendering | Compatibility |
| Platform | Android ARM64 |
| World | Deterministic 16×16 horizontal voxel chunks |
| Performance | Initial 30 FPS target; optional 60 FPS after profiling |
| Application ID | com.urfavxbf.voxhaven |

## Development status

| Milestone | Status |
| --- | --- |
| Asset library | 1,076 GLB/glTF files across 14 packs uploaded |
| Clean Godot project and asset registry | Implemented on development branch; validation pending |
| Asset lab and smoke tests | Implemented; validation pending |
| Android export preset | Configured; APK build unverified |
| Procedural world and colony simulation | Planned |
| Gameplay and device profiling | Pending |

The asset count includes animation files and does not represent unique meshes. See the [asset catalog](assets/ASSET_CATALOG.txt) and [credits](assets/CREDITS.md) for inventory and attribution. Preserve bundled third-party licenses; the asset licenses do not establish a license for the entire game.

## Getting started

The playable foundation is not yet merged into main. To inspect the current development project:

```bash
git clone --branch game/colony-foundation https://github.com/joparoxxx/VOXHAVEN.git
cd VOXHAVEN
```

Open project.godot in Godot 4.5.1 and allow asset imports to finish. The initial scene is an asset lab, not a complete game.

See the [foundation notes](https://github.com/joparoxxx/VOXHAVEN/blob/game/colony-foundation/docs/FOUNDATION.md) for test commands and [GitHub Actions](https://github.com/joparoxxx/VOXHAVEN/actions) for validation results.

## Developer Test Mode

Run the project with **Play Project** in Godot 4.5.1, or open an Android debug
export. Select **Developer Test** in the world toolbar and confirm. Select
**Test Tools** to reopen the panel after hiding it.

- Use the block picker and **Remove block** to test terrain edits. Use **Mine**
  to test adding and cancelling designations.
- Use **Colonist** and **Focus** to inspect each colonist. **Step 1 second**
  pauses the simulation and advances it by one tick. **Stress colonist** and
  **Restore colonist** exercise the selected colonist's needs.
- Use **Save** and **Reload test save** to test terrain persistence. The test
  world has its own save. Save terrain changes before reloading or visiting
  the Asset Lab. Reloading recreates the colonists and clears designations.
- Open **Asset Lab** to inspect sample models, then return to the test world.
  Use **Exit to normal world** to return to the regular save.

Mining designations are available for testing. Autonomous mining, hauling,
construction, and other roadmap systems require gameplay implementation.

## Roadmap

1. Validate assets, rigs, materials and Android export.
2. Implement procedural terrain, chunk streaming, block edits and persistence.
3. Implement autonomous colonists, job reservations, gathering and storage.
4. Add construction, needs, farming and crafting.
5. Expand equipment, relationships, exploration and technology.
6. Profile and polish on physical Android devices.

## Repository organization

- **main** — approved design documentation and asset library.
- **game/colony-foundation** — fresh Godot implementation and tests.
- Historical branches — preserved for reference; legacy game code is not reused.

Read the [Game Master Plan](docs/GAME_MASTER_PLAN.md) before contributing. Its latest approved humanoid direction and clean-slate decision supersede historical robot-specific sections.

## Development agent entry point

All development agents must start with [AGENTS.md](AGENTS.md), follow the [mandatory autonomous development skill](.agents/skills/voxhaven-development/SKILL.md), and read the [persistent checkpoint](docs/AGENT_STATE.md) and [master plan](docs/GAME_MASTER_PLAN.md). Inspect the active development branch before work; resume from verified repository state, not chat history.
