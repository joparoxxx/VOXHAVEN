# Voxhaven development instructions

Read docs/GAME_MASTER_PLAN.md before changing gameplay. The current humanoid colony design is authoritative.

- Use fresh Godot 4 / GDScript code; never reuse legacy project code or robot mechanics.
- Owner delegates equipment upgrade models to another agent. Do not create upgrade models, GLBs, model source files or textures; implement gameplay and stable integration hooks using existing placeholders.
- Preserve existing asset files, catalog and bundled licenses. Do not generate new GLBs without owner approval.
- Keep gameplay fully offline; no external AI, API keys or mandatory servers.
- Separate simulation, presentation and persistence. Bound planning, navigation and chunk workloads.
- Target Android ARM64 and Compatibility rendering; profile before claiming performance.
- Use development branches for gameplay. Do not merge or release without owner approval.
- Owner CI policy (2026-12-04, supersedes prior scope-only policy): run the complete Godot validation workflow on every development change batch, including small fixes, UI, gameplay and asset changes. No additional approval is required. Do not skip CI on finished change batches. Focused Gameplay function tests and Visual validation remain optional supplementary manual checks, not substitutes. Record actual PASS / FAIL / NOT RUN; never build an APK without owner request.
- Owner visual approval workflow (2026-12-04): stage original visual design locally and show a preview before committing unapproved character, model, texture, UI or other visual design changes. After owner approval integrate the approved design and run full Godot validation. Preview generation is not a full CI run. Gameplay and bug-fix batches retain mandatory validation.
- Run applicable tests under this CI policy and report actual outcomes; never hide errors or claim unverified builds.
- Owner requests an independent gameplay-function test suite: add deterministic regressions for changed functions to `tests/` and register them in `tests/run_gameplay.sh` and the full Godot suite. Use full Godot validation for each change; focused tests may supplement diagnosis but do not replace it. Report exact results.
- Keep README and current documentation accurate. Preserve historical branches.

## Active owner priority — 2026-12-01
Mining and terrain block placement reliability is the current P0 acceptance gate. Read the owner priority override in docs/GAME_MASTER_PLAN.md; fix its outstanding regressions and access/clearance/order lifecycle before starting unrelated equipment tiers, wildlife, combat, research or other expansion. Preserve existing systems and the longer roadmap. This priority supersedes older next-task notes until the owner changes it.

## Mandatory autonomous development continuity
Read .agents/skills/voxhaven-development/SKILL.md, docs/AGENT_STATE.md, README.md and docs/GAME_MASTER_PLAN.md at the start of every implementation task. Owner-designated live branch: game/colony-foundation. Commit actual verified progress, run applicable CI, record results, avoid unsupported claims and continue the next eligible roadmap item without asking for routine approval. Do not merge to main or publish a release without explicit authorization.

## Gameplay design routing
For gameplay rules, colonist AI/jobs, economy, construction, survival, progression, balance, or player command/gesture changes, also read `.agents/skills/gameplay-design/SKILL.md` before implementation. Use its concise feature spec and acceptance criteria, then execute through `voxhaven-development` in the same authorized task. The master plan remains authoritative; routine fixes do not require separate design approval. Do not introduce unapproved mechanics or change the roadmap merely because a skill describes a proposal.

## Owner-approved future direction — 2026-12-04
Additive RTS and night-only zombie survival direction: preserve existing procedural world, save identity, systems and roadmap. No stages, map switching, forced reset or fixed building slots. Existing core dependencies and physical acceptance first. See Phase 7.6. No combat runtime authorized in this Phase 4 batch; Phase 9 remains deferred.
