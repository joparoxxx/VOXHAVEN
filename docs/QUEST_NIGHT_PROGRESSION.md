# Quest and night progression implementation specification

**Playable quest catalog on game/colony-foundation.** Six categories have 19 authored player missions. The existing world clock, jobs, terrain and stock ledger drive progress. Recruitment, enemy defeat and structure defense await the [RTS dependencies](GAME_MASTER_PLAN.md#owner-approved-future-direction--persistent-rts--night-zombie-survival-2026-12-04). The broader Night Director and encounter rollout are separate milestones.

| Journal category | Playable missions |
| --- | --- |
| Main | First Timber, A Place to Call Home, Camp Stores, Settled In, Found a Camp, Establish a Settlement, Establish an Outpost |
| Daily | Stone Supply, Timber Supply |
| Exploration | First Survey, Stake a Claim |
| Milestone | First Haul, First Foundations, First Harvest, Copper Vein, Workshop Order, Toolmaker |
| Night | First Watch |
| Emergency | First Aid |

First Watch opens at 19:00 and resolves at the following 05:00 with a living colonist. Collecting drinking water during that watch adds 3 XP. Cancellation or a failed watch permits a fresh attempt on a later night. First Aid opens when a Medic reserves a reachable patient and completes when treatment commits. Both pay once. The Journal category selector filters objectives and reward claims. Daily history retains the eight most recent expired offers.

| Phase | Implementation and exit condition |
| --- | --- |
| Q1 — Quest foundation | Define shared quest and objective Resources. Subscribe to committed gameplay events. Verify eligibility, lifecycle, event filtering and actual completion using real jobs. |
| Q2 — Quest UI | The HUD Quests button opens the Journal directly. A collapsible single-line tracker shows a claimable mission first, then one in progress. Category filters, scoped claims and completion notifications are implemented. Update from state changes. Reuse mobile layout and theme. Enable only after save and reward tests pass. |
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
| Construct buildings | Match the existing 62-component House Shell footprint at the committed site, including the correct door and bed anchors. No world scan. |
| Craft equipment | Toolmaker observes a successful material-paid tool change. Restores and same-material exchanges do not count. Workshop Order separately counts committed Planks. |
| Explore territory | First Survey completes when a returning colonist adds a new site to the settlement ledger. Existing worlds with a validated survey qualify on load. The Journal pays 2 Wood and 10 Colony XP once. |
| Recruit, claim land | Stake a Claim observes the land ledger growing or an existing owned chunk on load. Release recruitment remains gated. |
| Defeat, protect, survive | First Watch verifies a matching nightfall and sunrise. Enemy defeat and structure defense await committed encounters and structural damage. |
| Previous quest | Settled In derives its three objectives from completed First Timber, First Haul and First Foundations. Camp Stores also checks First Haul, colony rank and night number. |

Subscribe once to commit points around `colony_simulation.gd` and index active objectives by event and subject. Use `daily_economy.gd` as a reference for event wiring, and keep the existing Haven Wood target in `ai/objective_manager.gd` compatible. Maintain bounded active missions and a bounded archive. Test valid and invalid sources, duplicate signals, reservation/arrival versus commit, cancelled jobs and reload. Select daily candidates only when progression, resource source, equipment, job eligibility and reachable capability are established with existing bounded checks. Skip or defer an offer when feasibility cannot be established.

## Colony rank, cycle and encounters

The playable starter ranks are Survivor, Camp, Settlement and Outpost. Quest claims grant XP alongside stockpile rewards. Camp requires 20 XP, First Timber claimed, two living colonists and an accessible bed. Settlement requires 35 XP, three living colonists, accessible housing, a satellite stockpile and four unreserved Planks. Outpost requires 45 XP, the Settlement infrastructure and supply checks, six unreserved Dressed Stone, and Workshop methods research. Promotion checks these requirements without spending stock. The Journal lists missing requirements under All and Main. Each of the three promotions finishes a main quest and pays 5 XP on claim. Camp also pays 2 Planks. Settlement and Outpost each pay 2 Dressed Stone. Earlier saves qualify using their validated permanent rank and retain any prior claim receipts. Level 4 closes this questline.


- Define the 12 ranks from Survivor through Empire as data rows with XP, population, completed mains, infrastructure, available stock and technology predicates. Count completed structures and applicable research from the simulation. Keep progression independent of night. Gate unlocks on actual assets and gameplay handlers. Keep late ranks pending where recruitment, infrastructure or technology is unavailable. Preserve supported Wood/Stone/Copper/Iron/Diamond/final-tier equipment and optional Gold where supported.
- `world_clock.gd` currently uses 2,400 ticks per day, 0.25 seconds per tick and an 08:00 day-one start. The proposed Morning/Daytime/Sunset/Night duration is 240/1,920/240/1,200 ticks, totaling 3,600 at default speed. Use configurable durations in a versioned calendar and preserve day and intra-day position when migrating older saves. Audit climate, shifts, event deadlines and UI before changing the calendar. Persist the simulation tick and phase cursor, process every crossed boundary exactly once, and avoid wall-clock catch-up. Derive one night number at sunset and use it through sunrise.
- Keep the requested encounter bands through Night 100 and the endless profile in data. Interpolate the requested base curve from 1.0× to 20.0×, then apply configured mode (0.7/1.0/1.4/1.8), bounded readiness and event factors. Readiness uses population, equipment, combat capability, structures and recent outcomes. Cap positive adaptation so gear upgrades still help. Freeze inputs, seed, wave budget and roster policy at sunset. Night 1 always overrides the budget to zero. Define recovery triggers from measured casualties or structure losses, and verify the reduced budget survives reload.
- Budget each enemy by cost. Plan waves from supported compositions, then execute spawn attempts under a per-tick attempt quota and simultaneous live cap. Validate standability, access, occupancy and building exclusion with existing voxel queries. Keep unspent budget when placement fails and apply bounded retries. Persist wave cursor, pending budget, live enemy identities and encounter receipts. Test retreat, reinforcement and sunrise cleanup before enabling bosses. Drive the sunset preview, wave counter, boss bar and night summary from lifecycle events.
- Use deterministic event selection from world seed, night and independent event salt. Registry entries hold unlock predicates, probabilities, cooldowns, modifiers, compatible enemy IDs, effects, rewards and conflicts. Include peaceful, weather, raid, meteor, elite, Blood Moon and siege definitions only as their dependencies become available. Keep existing weather and nonlethal event systems authoritative.

## Rewards, save and debug

Reuse the existing versioned JSON save in `world/world_save.gd`. Add an optional progression record for instance state, receipts, XP/rank, unlock IDs, clock configuration, event, seed, threat snapshot and wave state. Defaults must preserve old saves. Validate IDs, enum values, counts and bounds before restoring. Reconcile missing definitions and unsupported roster entries without granting rewards. Save claimed receipts and resulting resource/XP changes in the same snapshot. Check stock capacity and reward compatibility before a claim. Enable equipment, blueprint, territory or technology rewards only after the respective grant handlers exist. Test double taps, duplicate events, failed saves, reload before and after claim, and unknown IDs.

Extend the existing `developer_tools.gd` debug-build gate for clock jumps, night number, colony XP/level, test mission lifecycle, and state/performance inspection as their subsystems land. Enable enemy, wave, event and threat controls only after those systems exist. Keep debug state out of normal saves and release UI.

The debug sandbox can generate, complete, fail and inspect test missions. Test instances are excluded from saved quest rows. Record validation results in `AGENT_STATE.md`. A completed daily remains claimable until paid.
