# Hauler bag upgrades — initial implementation

Provisional gameplay: Hauler profile exposes a bag with rank +0 to +10. Each upgrade consumes 2 available, unreserved Wood. Rank is owned by the colonist across role changes; only a living Hauler may upgrade it. A basic bag claims at most 16 units from one resource drop per ordinary stockpile trip, with +2 per rank (maximum 36). This introduces a carrying limit where ordinary drops previously had none. Blueprint deliveries and water collection keep their existing flows and are not affected. Storage capacity is separate. Active claims remain unchanged if a bag is upgraded during transit.

Persistence extends the existing optional worker_equipment dictionary with bag_rank; old saves default to zero, and restored numeric ranks are clamped to 0–10. Existing logistics reservation, split-drop and release paths handle normal collection. No material tiers, model, glint integration, gameplay animations, or bag durability are included. These remain future work; this first slice is not a complete equipment progression.

Validation: focused hauling and upgrade regressions and full Godot validation PASS on commit b25a7cab (Actions run 46624046372); Android device NOT RUN. No APK.
