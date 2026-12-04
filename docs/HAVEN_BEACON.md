# Haven Beacon — initial gameplay slice

One optional colony beacon, designated from Production → Haven Beacon. Tap clear reachable ground to place; tap it again to remove. Placement spends 4 available Dressed Stone and 2 available Copper Ingots, respecting stock reservations; removal returns them. Existing in-flight resources are untouched. The prototype is a non-colliding procedural marker and light column, without a new model or third-party art.

Colonists within a horizontal radius of 8 and vertical distance of 8 receive a 0.5 work-duration multiplier for mining, chopping and construction. Existing simulation step quantization applies, so actual timing depends on job and fixed-step rounding. The multiplier applies to work at the worker's position, not delivery, crafting or movement. Only one beacon is allowed; if its site is no longer standable it stops providing the effect until removed. Version-1 saves have an optional beacon field; old saves default to no beacon.

This is an initial, provisional and original design, not a reproduction of another game's assets or values. Tiered bases, configurable effects, UI for effect choice, armor effects, animations and balance tuning are not implemented. Beam visibility is chunk-limited and visuals are not device tested. Focused beacon test and full Godot validation PASS on 102baad, run 46630091547; Android device NOT RUN.
