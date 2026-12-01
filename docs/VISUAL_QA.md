# VOXHAVEN visual-only QA

Run from repository root with Godot 4.5.1 and a display (Linux CI uses Xvfb):

```sh
godot --editor --path . --import
godot --path . --rendering-method gl_compatibility --script res://tests/visual_only_test.gd
```

The isolated lab uses the actual runtime atlas, mesher, relief and solid/water shaders. It does not create WorldView, advance simulation, touch saves or build APKs. Checks: all 85 padded tiles, nonuniform texture detail, mipmap availability, AO corner and cutaway behavior, geometry preservation, deterministic shading, relief budget, nonblank PNG output. Screenshots: daytime material sampler, close-up and night sampler. Night fixture uses a controlled light preset, not a test of the simulation clock.

The separate Visual validation workflow uploads screenshots and logs. A nonblank screenshot is not proof of art quality; inspect images manually. Software-rendered tests do not prove Android FPS. Additional VFX, vegetation/character animation, weather, consistency and device quality presets remain pending. Current atlas and AO are source-integrated candidates; do not mark accepted until checks pass.
