# VOXHAVEN visual-only QA

## Run and evidence

The dedicated [Visual validation](https://github.com/joparoxxx/VOXHAVEN/actions/workflows/visual-validation.yml) workflow uses Godot 4.5.1, Xvfb/Mesa and Compatibility rendering. It does not execute gameplay-function suites or export APKs. Local equivalent from the repository root (a real display is required):

```sh
godot --editor --path . --import
godot --path . --rendering-method gl_compatibility --script res://tests/visual_only_test.gd
godot --path . --rendering-method gl_compatibility -- --world-smoke --terrain-preview --visual-static
```

The isolated fixture checks the actual 85-tile atlas, extruded padding, mipmaps, AO, cutaway, deterministic vertex shading, collision mesh preservation, and relief triangle budget. The expanded fixture checks runtime light presets, warm twilight, particle cap/retirement, mining crack removal, wind parameters and bound textures, rain/snow cap, custom graphics settings round trip, visible camera focus and rendered day/night differences. It creates material/day, repeated static, close, night, twilight, work effects, asset consistency, rain and snow PNGs. The frozen-world render loads a fresh scene without loading/saving a real world or advancing simulation; it captures the actual terrain and HUD.

Existing terrain decoration, tree batching, asset cache, CL1 models and legacy colonist model tests are included separately. They check model import, material presence, existing clip availability and looping, geometry and cached material reuse. They do not prove all animation endpoints visually seamless.

## Regression comparisons and budgets

Same-run repeated static image mean RGB difference must stay within 0.025; day/night images must differ by more than 0.03. For cross-run comparisons, supply a directory of human-approved reference PNGs via the `VOXHAVEN_VISUAL_BASELINE` environment variable; matching filenames use mean RGB difference <=0.06. Without a baseline, this gate is explicitly NOT RUN. The thresholds are initial choices, not calibrated against every device. Review screenshots manually for style and z-fighting; the static repeat check is not an exhaustive temporal flicker detector.

The fixture checks available engine counters against provisional ceilings (256 draw calls, 1 million primitives, 512 MiB texture memory); unavailable zero counters are reported NOT RUN. These are fixture guards, not physical Android budgets. Use Menu → Performance stats on the same device/world/camera to measure actual FPS, frame pacing, draw calls and memory.

## Verification

- Prior baseline: [run 46773543693](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46773543693), commit 3cd9d84, PASS, 0 failures. Three screenshot PNGs retained.
- Expanded source batch: commit 48defff, [run 46776789748](https://github.com/joparoxxx/VOXHAVEN/actions/runs/46776789748) queued when recorded. New results NOT CONFIRMED.
- Physical Android, visual reference approval and measured performance: NOT RUN. No new APK.

## Graphics settings

Menu → Graphics settings → Low, Medium (default), High or Custom. Low disables relief/wind/shadows/foam/fog, cap 12 debris. Medium enables relief/wind/foam, cap 32; shadows and fog off. High also enables bounded directional shadow distance and fog, cap 64. Custom permits separate switches, 0–64 debris and clear/rain/snow preview. All weather is visual only; rain/snow do not affect terrain, farming or needs. User preferences are in a separate user://visual_settings.cfg. Relief remains capped at 64 triangles per chunk and only appears at zoom <=20. Cracks capped at 16 overlays; particles use one MultiMesh, weather one fixed 64-instance batch. Water has a shoreline mask, not real depth sampling or fluid simulation.

Pending: human screenshot review, cloud/sky art, specialized new colonist animation clips and expression art, true bathymetric depth, measured Android quality calibration. No new GLBs or equipment models.

## V9 World Atmosphere

Original procedural sky backdrop: gradient, square sun, crescent moon, pixel stars, animated stepped cloud layer, overcast palette and optional gentle single lightning pulse. It occupies background pixels only, designed for the orthographic colony camera (screen-space art, not astronomical simulation). Low uses a solid background; Medium and High enable sky/clouds; High enables dawn mist and distance fog. Custom adds independent sky/cloud toggles, clear/rain/snow/storm, fog and optional lightning. Lightning is off by default and has a single low-intensity pulse every 14 seconds when enabled; no thunder audio in this milestone.

Existing weather MultiMesh remains capped at 64 falling instances. A second batch has at most 16 ground splash or snow patch instances. Ground sampling runs once per second or when moving over four blocks, checks only loaded chunks and actual edited voxel surfaces; snow excludes water. Snow cover grows visually and disappears when weather changes. No world edits, collisions, farming/needs effects or persistent snow. Underground cutaway disables atmosphere. New options remain in separate graphics preferences, and the dialog scrolls on mobile.

`tests/atmosphere_visual_test.gd` renders day, moving clouds, dawn mist, sunset, moon/stars, rain, snow and storm fixtures (09–16 PNGs); checks settings, phase, image differences, sample bounds, snow progression, pulse and cutaway. Added to Visual validation only. Physical Android and approved art review NOT RUN.

V9 repair: visual run 46884004272 passed import, material/geometry, existing model/animation and frozen-world tests, but failed the cloud screenshot pixel assertion (one atmosphere failure). Godot 4.5.1 GLES3 `drivers/gles3/shaders/sky.glsl` uses raw gl_FragCoord.xy for SCREEN_UV (upstream #121522). Normalize by actual render-target size and flip Y only for Compatibility; keep shader phase and real pixel assertion, add cloud toggle pixel assertion and two-frame capture settling. Retry required, not yet PASS. Review this version-specific workaround on Godot upgrade.

### V9 follow-up: background canvas

Run 46887056871 FAILED: both cloud movement and toggle produced zero screenshot RGB delta. The earlier sky UV workaround did not resolve the rendered output. Replace that rendering path with an original full-rect CanvasItem shader on a dedicated negative CanvasLayer, using Environment.BG_CANVAS and a matching maximum background layer. The 3D terrain and HUD remain in front; the backdrop is hidden for Low/cutaway. The shader uses local normalized UV and actual viewport aspect, no cubemap or renderer-specific SCREEN_UV workaround. Keep existing real-pixel thresholds; add orthographic cloud motion and foreground preservation checks. Fresh Visual validation required. Android and approved screenshot review NOT RUN.

## Furnace animation

Reuse existing functional_stone_brick_furnace atlas mesh (68 triangles), add hollow chimney geometry and 3 animated emissive-looking unshaded cuboids. Body and fire geometry total 200 triangles, two mesh draws, optional shadowless point light with High/Custom shadows. Actual work assignment, ore/fuel escrow, worker location, route and processing progress gate ignition. Idle/hauling/cancelled/completed work has no flame. Pause freezes phase. Presentation only, no new GLB or collision. Runtime compact rear-edge display preserves the designated work stand; visual intersection with workers still requires art/device review. Fixture checks state gates, triangle budget, ignition/flicker/extinguished actual rendered pixels, pause and glow; saves screenshots 17–20. CI pending; device NOT RUN.

### Furnace mesh repair

Visual run 47086829363 FAILED in furnace assembly: the retrieved mesh arrays contained a tangent channel sized for the original geometry, while the appended chimney expanded the vertex count. Renderer rejected the surface. All other visual steps, including V9 atmosphere, passed. Rebuild from only the maintained vertex/normal/UV/index arrays, validate counts and retain the original mesh if assembly fails (with an error). Regression requires 328 vertices, 492 body indices, valid optional tangent channel, 200 total body/flame triangles, correct bounds and a nonblank opaque idle body before ignition. Require all four rendered furnace evidence PNGs. New visual run required, not yet PASS. No gameplay changes or APK.
