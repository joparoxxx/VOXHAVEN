# Hauler bags — material progression

Phase 2 first slice: Wood → Stone → Copper → Iron → Diamond → Heavensteel. The base capacity is 16/24/32/40/48/56 units; each +1 rank adds 2 units up to +10, plus the existing Strength bonus (0–4). Gold is not a required bag tier. Tuning is provisional. Each next material tier consumes 4 units of its corresponding processed material; each rank consumes 2 units of the current material. Both use unreserved main-depot stock. Only living Haulers can purchase; already-earned rank and tier persist across roles and no refunds or downgrades are offered. Current claims/cargo are unchanged. Ordinary drop trips and satellite export use the same capacity; blueprint and drinking-water delivery remain unchanged.

Profile shows current tier, rank and capacity, separate material and enhancement buttons, costs and refusal tooltips. Version-1 worker_equipment adds optional bag_tier (stable 0–5; invalid or absent defaults to Wood). Old bag_rank and legacy capacity are preserved. Gameplay slice added no assets, glint, new item IDs or save-version changes. Tests: existing hauling_queue_test and colonist_profile_test extended; focused progression CI requested, results pending. Physical Android NOT RUN.

Previous initial Wood bag validation PASS: commit b25a7cab, run 46624046372. Phase 1 integrated baseline PASS: commit 20dd832, run 47028439225.

## Hauler visual prototypes — 2026-12-03

Owner approved a visual progression from hand carry to shoulder sack, carrier frame, wheelbarrow, cart and Haven Sled. Six original prototype GLBs and ten reusable rank badges are documented in `assets/block_library/equipment/hauler/README.md`. None is wired to the Hauler; animations, path clearance, glint and device acceptance remain open. Gameplay tier and rank behavior is unchanged. Local isolated Godot 4.7.2 import and focused structural test PASS; Godot 4.5.1 visual CI PASS on 0574a7e (run 47096947146).
