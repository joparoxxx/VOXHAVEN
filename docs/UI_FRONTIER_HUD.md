# Frontier HUD — mobile usability V2

Branch: ui/mobile-usability-v2. Godot 4.5.1, Compatibility, offline. UI presentation only; no new textures or simulation changes.

- 960×540 canvas_items base, expand aspect, landscape orientation; docked top/bottom use safe-area offsets on mobile. HUD root ignores input; docked panels stop it.
- Existing Frontier atlas: population, wood, stone, food, water chips; short clock/weather row; text updated on value changes. Decorated buttons target 56×56 logical pixels and normal type 18 px. Physical millimetres and cutout fit require phone validation.
- Default Pan: Colony opens Overview; People opens individual profiles; Stock opens Inventory; Select enters work selection; Build opens construction catalog; Haven opens offline chat. Existing Menu retains secondary commands.
- Select: one finger drag draws rectangle, release finalizes preview. Two-finger orbit/pinch takes precedence and cancels in-progress drag. Two-corner taps remain a fallback; desktop drag retained. Mine or Place then Confirm; new drag resets depth and height to 1. Cutaway layer mining retains the existing safety behavior.
- Shape, mine/build presets, cell editing, work orders and cancellation are available under More options; default collapsed, session-only. Cancel preview clears preview without removing orders; Back exits mode. Layer down/up retain numeric Y. Existing order limits, materials and validation remain unchanged.
- Existing profile tabs and Haven remain; larger controls. No APK.

Validation: visual workflow and physical Android testing pending. Do not mark PASS until exact-commit results exist. Adjustable corner handles and complete UI animation polish are not implemented by this batch.
