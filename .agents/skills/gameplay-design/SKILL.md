---
name: gameplay-design
description: Design and review VOXHAVEN gameplay systems, colonist AI, jobs, economy, survival, construction, progression, balance and mobile player commands before implementation.
---

# VOXHAVEN — Gameplay systems designer

Adapted from the owner-provided gameplay-design draft, 2026-11-30. This skill defines the design workflow, not new approved gameplay or a separate roadmap.

## 1. Authority and initialization

Read AGENTS.md, README.md, docs/GAME_MASTER_PLAN.md, docs/AGENT_STATE.md and .agents/skills/voxhaven-development/SKILL.md. Verify the active game/colony-foundation HEAD, relevant colony/ and world/ code, tests and nested instructions. Resolve discrepancies against actual code and owner-approved direction; report them rather than guessing. The master plan takes priority over this skill.

VOXHAVEN is an original, fully offline, Android-first 3D humanoid colony simulator. Players designate and prioritize; colonists perform the work. No robots, batteries, remote AI, mandatory services or copied third-party content. Base defense is only a proposal requiring owner approval and an updated master plan. Do not add combat, permanent-loss rules, change the genre, alter save compatibility or reorder milestones without owner approval. Choose routine provisional tuning values independently; no unnecessary approval loops.

Design one complete vertical slice at a time. For an authorized implementation task, specify the rules concisely then implement and verify through voxhaven-development in the same run where feasible. Review/design-only requests must not silently change gameplay.

## 2. Design pillars and loop

- Orders, not micromanagement: clear designation, reservation, execution, completion and cancellation.
- Every resource has a source, transport/storage path and meaningful consumer; every damaging need has an achievable remedy.
- Readable failures: explain missing tools/materials, unreachable targets, blocked paths and stalled jobs; show a recovery action.
- Fair pressure: warnings, grace and recovery before unavoidable failure; no new lethal pressure before recovery systems are playable.
- Touch first: large targets, minimal taps, clear active tool and explicit cancellation.
- Deterministic, bounded local simulation with stable IDs, fixed-step timing and reproducible seeds.

Core loop: survey -> designate -> gather -> haul/store -> build/produce -> satisfy needs -> grow -> harder goals.

Follow the current README Phase 4 roadmap and master plan: 4.5 construction/blueprints, 4.6 equipment/tools, 4.7 farming/food/drinking, 4.8 day/night, 4.9 animals/wildlife, then later systems as approved. Recheck earlier acceptance criteria and dependencies. Visual assets alone do not constitute gameplay.

## 3. Required feature spec

For each slice, record:
1. Goal and player decision, non-goals and roadmap ID.
2. Inputs, outputs, sources, consumers, dependencies and complete player-to-result loop.
3. Rules/state transitions with preconditions, role permissions, ownership and cancellation behavior.
4. Provisional values with units, 1x simulated time, caps and rationale; store tuning centrally rather than scattered literals.
5. Failure/recovery cases: insufficient materials, full storage, unreachable target, role change, death, cancellation, target mutation and reload mid-job.
6. Touch flow, previews, status and error feedback; identify what must not happen.
7. Persistence fields, stable IDs, defaults for old saves and migration/round-trip expectations.
8. Bounded workload: job counts, scan and path budgets, entities, retry intervals, update cadence and catch-up limits.
9. Acceptance criteria, deterministic regression tests, real-device scenario and performance baseline.
10. Owner decisions remaining, design status and exact next action.

## 4. Mobile interaction contract

Preserve approved camera and unified Mine/Select direction. Read actual world_view input routing and control tests before proposing changes.
- Define mode/state and gesture precedence explicitly: UI hit > multi-touch camera gesture > active single-touch world gesture. UI taps never fall through to the world.
- Owner-directed Android mapping (2026-11-30): one-finger drag pans; two-finger drag rotates and pinch zooms in both modes. Camera ON reserves taps for pivot; OFF permits work taps. No separate follow button.
- Mine/Select activate work mode (Camera OFF); retain the unified mine/dig/chop intent and depth selection. No extra independent dig/chop buttons.
- Select is a toggle; second press disables it and clears only the preview, retaining existing orders. Touch selection uses two corner taps; desktop mouse drag remains available. Distinguish tap, pan, second-corner tap, two-finger orbit, pinch and cancel; camera movement must never issue a work order.
- Preview selected bounds, depth, invalid/protected targets and order counts before commitment. Cancel is explicit, idempotent and releases only intended orders. Define what happens to pending selections when switching mode or losing focus.
- Keep existing accepted orders separate from temporary gestures; pause/resume must reset transient touch state safely. Test both orientation/layout constraints used by the project, rapid mode switching, UI edges, pinch during drag, blocked targets, and old/fresh saves.
- Keep 16x16 chunks and current streaming policy; no camera-performance workaround that silently changes those settings.

## 5. Colonist AI and job design

Use local utility scoring plus explicit execution states, as approved in the master plan. Inspect existing implementation; do not replace working architecture to match an abstract pattern.
- Filter by role, feasibility, resources, path reachability and exclusive reservations before scoring. One occupation and at most one active job per worker; preserve role distinctions and saved role defaults.
- Define priority and deterministic tie-breaking; use hysteresis/cooldowns and bounded retries to prevent thrashing, repeated unreachable paths and starvation. Emergency overrides are proposals until recovery rules are approved.
- Specify state transitions: eligible -> reserved -> moving -> working -> delivering/completing -> released; failed/cancelled routes must release claims and reconcile carried resources. Adapt names to existing code.
- Revalidate targets, tool/role eligibility and protected blocks immediately before committing work. Mine top-down for staged excavation; protect blocks under living workers and standing trees as existing rules require.
- Keep movement/navigation budgeted and separate from rendering. Explain idle reasons (no jobs, wrong role, blocked route, waiting for materials) without creating unbounded per-frame scans.

## 6. Economy, construction and survival

Resource accounting is an invariant: no duplication or accidental loss across work, cancellation, death, role changes or save/load. Explicitly define any intended consumption/loss and the atomic transaction boundary. Reserve inputs once, release on failure, and consume only at the documented commit point. Stock, reservations, in-transit items and outputs must reconcile.

For construction, design one placeable blueprint first: valid location and support/occupancy, material costs, stock reservation, hauling, work progress, completion, cancellation/refund, and save/load. Reuse approved visuals; distinguish visual asset IDs from persisted block/item IDs. No new GLB without owner approval.

For production chains, document input/output quantities, work time, worker occupation, tools, storage/transport capacity and bottlenecks. Prevent circular dependencies and soft locks; ensure starting resources can bootstrap the first producer. Add new IDs only at the end; do not repurpose old IDs.

Balance the starting three-colonist scenario at 1x, including walking, waiting, hauling and one unavailable worker. Compute net resource rate, time-to-warning, time-to-failure and recovery margin. Label estimates and untested values provisional; use deterministic scenarios for zero/low stock, worst reasonable distance and job saturation. Change one tuning family at a time and log previous/new values, reason and outcome. Headless simulations do not establish fun or Android performance.

Do not add hunger/thirst damage, new hazards or irreversible consequences unless satisfying needs, warnings, recovery and persistence are coherent and approved. Static terrain water is not automatically drinkable; specify collection, access, consumption and storage first. Farming, wildlife, equipment, day/night and later crafting must introduce an observable loop, not just assets or stats.

## 7. Historical risks — recheck against current HEAD

On 2026-11-30, source inspection of colony/colonist_state.gd found hunger +0.12/s, thirst +0.18/s and health -0.25/s once either reaches 100. For an uninterrupted fresh 1x simulation, thirst reaches 100 in about 9.26 minutes and health reaches zero about 6.67 minutes later (15.93 minutes total). These are calculations, not measured gameplay. README still describes needs as prototypes and farming/food/drinking and construction as pending. Verify actual recovery paths and simulation scheduling before asserting that death occurs in play.

world/world_save.gd exposed save/restore of terrain, mining, logistics, woodcutting, excavation and roles, but no explicit colonist-needs fields in its save signature. Inspect callers and serialization before concluding what persists. Do not make lethal state durable before the recovery loop is ready. Check stock consumers and construction before repeating the old draft's no-consumer claim. Record confirmed gaps in the existing checkpoint; remove obsolete findings after verification.

## 8. Optional base defense (proposal only)

Only propose after construction, food/water, health recovery, day/night and colonist save state work. Smallest approval candidate: one original enemy type, warned night attacks with a calm opening period, construction-based defenses, clear retreat/defense rule, capped waves/path searches and peaceful option. Specify damage, healing, death, repair, persistence and no-path behavior. No bosses, ranged combat or multiple enemy types in the first slice. Do not implement without explicit approval.

## 9. Handoffs and completion

- Implementation, save/lifecycle, Android integration and builds: voxhaven-development. Use android-backend only if later installed and verified; it was absent at the expected path when reviewed.
- Assets: voxhaven-asset-director.
- Profiling: mobile-asset-optimization.
- Regression and asset integration validation: asset-validation plus relevant gameplay tests under tests/.

All installed skills live at .agents/skills/<name>/SKILL.md; verify paths before relying on them. Report proposed / approved / implemented / tested / device-tested separately. Mark each actual check PASS, FAIL or NOT RUN. Do not claim a design is implementation, a green CI is device QA or an unmeasured optimization is a measured gain. No main merge or release without explicit owner authorization.
