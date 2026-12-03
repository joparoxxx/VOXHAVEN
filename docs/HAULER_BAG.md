# Hauler bags — material progression

Phase 2 first slice: Wood → Stone → Copper → Iron → Diamond → Heavensteel. The base capacity is 16/24/32/40/48/56 units; each +1 rank adds 2 units up to +10, plus the existing Strength bonus (0–4). Gold is not a required bag tier. Tuning is provisional. Each next material tier consumes 4 units of its corresponding processed material; each rank consumes 2 units of the current material. Both use unreserved main-depot stock. Only living Haulers can purchase; already-earned rank and tier persist across roles and no refunds or downgrades are offered. Current claims/cargo are unchanged. Ordinary drop trips and satellite export use the same capacity; blueprint and drinking-water delivery remain unchanged.

Profile shows current tier, rank and capacity, separate material and enhancement buttons, costs and refusal tooltips. Version-1 worker_equipment adds optional bag_tier (stable 0–5; invalid or absent defaults to Wood). Old bag_rank and legacy capacity are preserved. No assets, glint, new item IDs or save-version changes. Tests: existing hauling_queue_test and colonist_profile_test extended; focused progression CI requested, results pending. Physical Android NOT RUN.

Previous initial Wood bag validation PASS: commit b25a7cab, run 46624046372. Phase 1 integrated baseline PASS: commit 20dd832, run 47028439225.
