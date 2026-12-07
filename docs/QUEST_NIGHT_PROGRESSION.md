# Quest and night progression implementation specification

**Status — Q3 starter ranks implemented.** The owner reported the Android test was okay with much less lag and requested the next step. Device metrics and individual P0 scenarios were not provided. Implemented quests track committed tree harvests, Stone mining and the first completed nearby survey. The [persistent RTS dependencies](GAME_MASTER_PLAN.md#owner-approved-future-direction--persistent-rts--night-zombie-survival-2026-12-04) still govern combat. Keep the same offline world, stable IDs, existing jobs and Godot 4.5.1.

| Phase | Implementation and exit condition |
| --- | --- |
| Q1 — Quest foundation | Define shared quest and objective Resources. Subscribe to committed gameplay events. Verify eligibility, lifecycle, event filtering and actual completion using real jobs. |
| Q2 — Quest UI | The HUD Quests button opens the Journal directly. A collapsible single-line tracker shows a claimable mission first, then one in progress. Daily filtering and reward notifications remain pending. Update from state changes. Reuse mobile layout and theme. Enable only after save and reward tests pass. |
| Q3 — Colony progression | Add one XP ledger and data-defined rank requirements. Generate bounded daily offers from eligible templates at morning. Verify cross-requirement gates and deterministic daily offers. |
| Q4 — Night foundation | Migrate the clock explicitly, expose night number and difficulty, and persist deterministic sunset snapshots. Ship peaceful timing and forecasts first when authorized. |
| Q5 — Combat integration | After RTS recovery, housing, combat and device gates, implement one enemy and one bounded night wave using registered threat costs. Gate defeat and protection objectives on the corresponding committed events. |
| Q6 — Advanced nights | Extend verified wave lifecycle to reinforcements, special events, bosses and endless difficulty. Activate only definitions with available enemy, terrain, effect and reward handlers. |
| Q7 — Persistence | Finalize migration, invalid reference handling and idempotence. Introduce each feature's optional fields and round-trip tests with its first playable slice. |
| Q8 — Optimization | Run integrated Godot validation after major milestones. Profile on representative ARM64 hardware and record scene, seed, settings, frame-time percentiles, peak memory and enemy/pathfinding load. |

## Q1 vertical slice

Use one quest catalog and one manager. A definition carries stable ID, title, description, category, prerequisite IDs, minimum level and night, unlock predicates, objectives, optional expiry ticks, failure predicates, repeatability and rewards. Instance records carry a unique ID, lifecycle state, deadlines, per-objective counters, and claim receipt. Validate catalog IDs, prerequisite cycles, rewards, objective keys and numeric bounds at load. Category templates cover main, daily, night, exploration, milestone and emergency missions. Optional objectives do not block completion.

Use `LOCKED → AVAILABLE → ACTIVE → COMPLETED → REWARDED`, with terminal `FAILED`, `EXPIRED` and `CANCELLED` transitions. Repeatable templates create new instances. A daily instance key includes its day and template ID. Expire unfinished dailies at their configured boundary, preserve completed claims until redeemed, and preserve mains unless their own predicates explicitly invalidate them. Start with one main gather milestone and one daily from implemented jobs. Keep the first offers observational and let players use their existing designations, job restrictions, priorities and reservations.

| Objective | Commit source or dependency |
| --- | --- |
| Gather, mine specific ore, chop | Use validated resource harvest, `mining.mined` or `woodcut.chopped`. Match item or block ID. Count the designated action once. |
| Transport | First Haul counts 3 freshly chopped Wood across main and satellite deposits. The gathered_delivered signal reports eligible units after the stock ledger is credited. Stored goods, stock transfers, refunds and automatic recovery of in-flight cargo on load do not count. |
| Place blocks | First Foundations uses the existing `builder.built` signal. Count a completed Dirt, Stone or Oak Plank voxel after checking the committed cell and temporary scaffold ownership. Three placements earn 2 Dressed Stone and 5 Colony XP. |
| Construct buildings | Require verified structure identity and completion. Individual placements cannot complete this objective on their own. |
| Craft equipment | Audit equipment acquisition separately from `batch_committed` for workshop outputs. Activate equipment objectives only when equipment crafting emits its own commit. |
| Explore territory | First Survey completes when a returning colonist adds a new site to the settlement ledger. Existing worlds with a validated survey qualify on load. The Journal pays 2 Wood and 10 Colony XP once. |
| Recruit, claim land | Require authoritative recruitment and claim commit events on the target branch. |
| Defeat, protect, survive | Require resolved encounter events, damage or structure-state checks, and one sunrise event after the matching night. |
| Previous quest | Check the authoritative quest state and subscribe to the relevant completion transition. |

Subscribe once to commit points around `colony_simulation.gd` and index active objectives by event and subject. Use `daily_economy.gd` as a reference for event wiring, and keep the existing Haven Wood target in `ai/objective_manager.gd` compatible. Maintain bounded active missions and a bounded archive. Test valid and invalid sources, duplicate signals, reservation/arrival versus commit, cancelled jobs and reload. Select daily candidates only when progression, resource source, equipment, job eligibility and reachable capability are established with existing bounded checks. Skip or defer an offer when feasibility cannot be established.

## Colony rank, cycle and encounters

The playable starter ranks are Survivor, Camp, Settlement and Outpost. Quest claims grant XP alongside stockpile rewards. Camp requires 20 XP, First Timber claimed, two living colonists and an accessible bed. Settlement requires 35 XP, three living colonists, accessible housing, a satellite stockpile and four unreserved Planks. Outpost requires 45 XP, the Settlement infrastructure and supply checks, six unreserved Dressed Stone, and Workshop methods research. Promotion checks these requirements without spending stock. Later ranks remain planned.


- Define the 12 ranks from Survivor through Empire as data rows with XP, population, completed mains, infrastructure, available stock and technology predicates. Count completed structures and applicable research from the simulation. Keep progression independent of night. Gate unlocks on actual assets and gameplay handlers. Keep late ranks pending where recruitment, infrastructure or technology is unavailable. Preserve supported Wood/Stone/Copper/Iron/Diamond/final-tier equipment and optional Gold where supported.
- `world_clock.gd` currently uses 2,400 ticks per day, 0.25 seconds per tick and an 08:00 day-one start. The proposed Morning/Daytime/Sunset/Night duration is 240/1,920/240/1,200 ticks, totaling 3,600 at default speed. Use configurable durations in a versioned calendar and preserve day and intra-day position when migrating older saves. Audit climate, shifts, event deadlines and UI before changing the calendar. Persist the simulation tick and phase cursor, process every crossed boundary exactly once, and avoid wall-clock catch-up. Derive one night number at sunset and use it through sunrise.
- Keep the requested encounter bands through Night 100 and the endless profile in data. Interpolate the requested base curve from 1.0× to 20.0×, then apply configured mode (0.7/1.0/1.4/1.8), bounded readiness and event factors. Readiness uses population, equipment, combat capability, structures and recent outcomes. Cap positive adaptation so gear upgrades still help. Freeze inputs, seed, wave budget and roster policy at sunset. Night 1 always overrides the budget to zero. Define recovery triggers from measured casualties or structure losses, and verify the reduced budget survives reload.
- Budget each enemy by cost. Plan waves from supported compositions, then execute spawn attempts under a per-tick attempt quota and simultaneous live cap. Validate standability, access, occupancy and building exclusion with existing voxel queries. Keep unspent budget when placement fails and apply bounded retries. Persist wave cursor, pending budget, live enemy identities and encounter receipts. Test retreat, reinforcement and sunrise cleanup before enabling bosses. Drive the sunset preview, wave counter, boss bar and night summary from lifecycle events.
- Use deterministic event selection from world seed, night and independent event salt. Registry entries hold unlock predicates, probabilities, cooldowns, modifiers, compatible enemy IDs, effects, rewards and conflicts. Include peaceful, weather, raid, meteor, elite, Blood Moon and siege definitions only as their dependencies become available. Keep existing weather and nonlethal event systems authoritative.

## Rewards, save and debug

Reuse the existing versioned JSON save in `world/world_save.gd`. Add an optional progression record for instance state, receipts, XP/rank, unlock IDs, clock configuration, event, seed, threat snapshot and wave state. Defaults must preserve old saves. Validate IDs, enum values, counts and bounds before restoring. Reconcile missing definitions and unsupported roster entries without granting rewards. Save claimed receipts and resulting resource/XP changes in the same snapshot. Check stock capacity and reward compatibility before a claim. Enable equipment, blueprint, territory or technology rewards only after the respective grant handlers exist. Test double taps, duplicate events, failed saves, reload before and after claim, and unknown IDs.

Extend the existing `developer_tools.gd` debug-build gate for clock jumps, night number, colony XP/level, test mission lifecycle, and state/performance inspection as their subsystems land. Enable enemy, wave, event and threat controls only after those systems exist. Keep debug state out of normal saves and release UI.

Record scope-appropriate test results in `AGENT_STATE.md`. Q1 starter uses the Colony Overview Live data tab for progress and the existing action list for reward claims. The full lifecycle and Journal remain follow-up work. A completed daily remains claimable until paid.
