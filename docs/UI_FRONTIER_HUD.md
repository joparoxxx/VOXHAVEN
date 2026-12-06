# Frontier HUD — mobile usability V2

Branch: ui/mobile-usability-v2. Godot 4.5.1, Compatibility, offline. UI presentation only; owner-approved new icon art; no simulation changes.

- 960×540 canvas_items base, expand aspect, landscape orientation; docked top/bottom use safe-area offsets on mobile. HUD root and transparent dock containers ignore empty-space input; individual buttons keep their touch targets and skins.
- Tap feedback: shared press tint, warm release pulse (165ms), native active/disabled states, tab fade (140ms); no geometry change, no extra gameplay callbacks, no persistent animation loops. HUD, management, profile, chat, settings and storage controls use the same feedback.
- Owner update: remove all gameplay HUD backing panels (including resource and status backplates) and on-screen zoom buttons; retain text outlines, button skins, pinch zoom and desktop wheel zoom. Dialog backgrounds remain for readability.
- Original vector voxel icons: 128px imported regions from editable SVG, 32px button icons and 28px resource icons with linear filtering. Existing panel atlas and unmapped icon IDs retained. No crop of the concept image, no Hugeicons dependency.
- Resource indicators: population, wood, stone, food, water chips; short clock/weather row; text updated on value changes. Decorated buttons target 56×56 logical pixels and normal type 18 px. Physical millimetres and cutout fit require phone validation.
- Default Pan: Colony opens Overview; People opens individual profiles; Stock opens Inventory; Select enters work selection; Build opens construction catalog; Haven opens offline chat. Existing Menu retains secondary commands.
- Select: one finger drag draws rectangle, release finalizes preview. Two-finger orbit/pinch takes precedence and cancels in-progress drag. Two-corner taps remain a fallback; desktop drag retained. Mine or Place then Confirm; new drag resets depth and height to 1. Cutaway layer mining retains the existing safety behavior.
- Shape, mine/build presets, cell editing, work orders and cancellation are available under More options; default collapsed, session-only. Cancel preview clears preview without removing orders; Back exits mode. Layer down/up retain numeric Y. Existing order limits, materials and validation remain unchanged.
- Existing profile tabs and Haven remain; larger controls. No APK.

Validation: visual workflow and physical Android testing pending. Do not mark PASS until exact-commit results exist. Adjustable corner handles and complete UI animation polish are not implemented by this batch.

## Approved navigation redesign

The mobile test branch uses a persistent **Work · Build · Colony · Stock · Menu**
dock. Work → Mine and Build → Place area choose the command before map
selection. Build → Place block opens the face placement tool, with Wood
selected initially. Tap a top or side face, inspect the adjacent preview,
and confirm. Wood can use solid side support; Dirt and Stone need ground
or a solid block below the destination. The side sheet shows the actual selection, confirmation and
optional settings. Preview cancellation leaves queued work intact. The
existing order cancellation command remains separate.

Management, profile, storage, Haven and developer tools open at the right
edge. They keep their live tabs and scrollable content. Android Back and
Escape close the active window, then return to the map or open Menu.
Leaving an unsubmitted preview asks for confirmation.

The same native gameplay validators receive orders from the new controls.

The compact clock shows day and time with a simulation speed control. The
top-row alerts shortcut appears when there is an alert. Dock buttons use
48 logical pixel targets and reduced icon and text padding.
