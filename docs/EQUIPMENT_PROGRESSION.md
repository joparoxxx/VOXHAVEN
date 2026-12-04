# Equipment material progression — owner direction, 2026-12-01

Status: approved progression order and optional Gold rule from owner; provisional balance and final name; model production NOT STARTED. Owner explicitly assigns all upgrade model production to another agent. This development agent must not create equipment models, GLBs, model source files, or textures. Use existing placeholder visuals and provide stable integration IDs only. Last full Godot PASS f82b39a. Copper tool family source 4baff4d pending batched CI.

## Progression

Main path: Wood → Stone → Copper → Iron → Diamond → Havensteel (working name).
Optional speed branch: Iron → Gold; return to Iron path or upgrade to Diamond without ever owning Gold. Gold must never be a prerequisite for Diamond or final tier. Gold has the shortest nominal work duration and low durability, final tier has highest durability. Havensteel is an original proposed fictional alloy name, not a legally cleared trademark. Do not use Minecraft-specific material names, models, textures, sounds or branding; no tracing. Reference: https://www.minecraft.net/en-us/usage-guidelines (branding/assets); https://www.minecraft.net/en-us/article/minecraft-snapshot-20w06a (Minecraft-specific material).

| Material | Work duration multiplier (Stone = 1) | Durability (completed actions) | Color direction | Status |
|---|---:|---:|---|---|
| Wood | 1.25 | 40 | warm brown, carved head | gameplay source implemented; external visual pending |
| Stone | 1.00 | 120 | cool grey, chipped head | gameplay source implemented; external visual pending |
| Copper | 0.75 | 250 | muted copper orange, riveted head | equipment and durability source implemented; external visual pending |
| Iron | 0.65 | 550 | slate silver, reinforced head | ore/recipe/tool planned |
| Gold | 0.40 | 60 | warm gold, compact head | optional; existing raw gold terrain, processed recipe planned |
| Diamond | 0.60 | 1400 | muted teal crystal, socketed head | ore/recipe/tool planned |
| Havensteel | 0.50 | 2400 | graphite with muted teal inlay, layered alloy head | working name; source and recipe planned |

Quantities and multipliers remain provisional. Wood/Stone/Copper stats now have source implementations pending batched validation; later tiers remain planned. Fixed 0.25s simulation step can collapse nominal differences; benchmark actual completed actions and refine within budget to ensure Gold retains fastest effective work where measurable. Apply tool-family permissions (pickaxe ore/dig, axe chop, mallet dig/build/craft); not a universal tool. Existing role starter tools remain compatible with old saves during migration.

## Implementation order

- 5.1-T01: Asset audit and integration contract only. Owner delegates all upgrade model production externally. Continue gameplay first; integrate supplied assets when separately requested.
- 5.1-T02: Wood and Stone primary tools (pickaxe, axe, mallet); material-aware tool registry, starter migration, durability and UI. Consume wear only after a successful completed work action, never on movement, cancellation or failed output. Warn at low durability; fallback to safe starter/repair on exhaustion so colony cannot be permanently stuck. No free reset exploit: switching role/tool or saving/loading must preserve wear and cannot refund more material than paid. Preserve original starter/paid tool IDs and append new IDs; migrate legacy wear defaults deterministically.
- 5.1-T03: Copper visual family and material-aware recipes; fuel and furnace prototype. Existing copper ID 4/5/6 and ingot ID 105 unchanged. Current copper full refunds are provisional and require durability-aware transition.
- 5.1-T04: Iron ore, ingot, tools; append terrain IDs only after auditing atlas/drop/save dependencies. Gold optional tools and fuel balance.
- 5.1-T05: Diamond resource, tools, independent Iron→Diamond path; final alloy resource chain and tools with owner-confirmed name.
- 5.1-T06: Test full progression/optional branch, depletion/recovery, resource conservation, role swaps, save reload, animated grip and Android performance. Batch full Godot validation at major milestone per AGENTS.md; do not run for incremental updates.

Avoid generating all 21 variants as baked character GLBs. Reuse existing character rig and animations, shared tool meshes/materials where possible; original tier silhouettes and colors must be distinguishable even when zoomed out. Limit new props to 200 triangles, target 1 material per tool, 16–64 pixel texture or shared atlas. No per-frame material allocations. No new block IDs or runtime changes in this checkpoint.

## Primary tool enhancement +1–10 (implementation)
- Deterministic +1 per transaction, no random failure. Costs 1 same-material unit for +1–3, 2 for +4–6, 3 for +7–9, 4 for +10 (22 total). Wood uses Wood; paid tools use the corresponding processed material. Main available stock excludes reserved units.
- Each rank reduces nominal work duration by 2.5 percentage points, max 25%; fixed ticks can quantize gains. Durability and ore eligibility unchanged. Worn Wood loses bonus until repaired; rank remains on its shared Wood pool. Paid rank stays with same-material variant exchange, resets on break, material change or role reset. No refund of enhancement material.
- Profile uses an idle-only Enhance button and actual cost/refusal feedback; optional version-1 save fields default +0. External renderer can read equipment_glint_rank(); no glint shader, models or textures produced here. Values provisional; focused progression CI pending.

## Existing asset audit

Catalog lists Quaternius Cube World Tools/Axe_Wood.gltf, Pickaxe_Wood.gltf, matching Stone, Gold, Diamond pairs. No matching copper/iron/final-tier pair found in catalog tree; no matching mallet family. Cube World provenance/license unverified in repo (assets/CREDITS.md, asset-validation skill); candidates only, do not integrate or trace pending provenance verification. KayKit RPG Tools Bits axe.gltf, pickaxe.gltf, mallet.gltf exist with bundled License.txt; existing CL1 character GLBs include baked pickaxe/axe variants, runtime mallet attachment uses KayKit. Existing copper variants reuse these visual models; not material-specific. Do not replace or edit third-party meshes in the original design workflow.

## External model handoff reference (not an authoring task)

Asset ID: wood_pickaxe; type: prop/equipment; use: starter Miner; proposed width 0.50 block (8 source px), height 0.75 block (12 px), depth 0.1875 block (3 px); Y up, bottom-center source pivot, explicit hand-grip offset verified in Godot. Original carved straight handle, asymmetric two-ended wooden head with squared/stepped end, restrained dark binding strip; silhouette distinct from Minecraft tools. Warm walnut shaft, lighter head and muted binding, 2–3 shades; 16×16 or 32×32 texture. No standalone animation; colonist uses existing five clips. Target ≤100 triangles, one material. Editable source .bbmodel or deterministic generator, texture, preview, source/license manifest and Godot/Android check statuses. Proposed canonical equipment subcategory needs registration/layout update before export; do not create binary until approved. Asset manifest status: EXTERNAL HANDOFF; source/model/texture/preview not yet created; import, animation grip and device QA NOT RUN.

No new GLB, APK, downloads, gameplay implementation, Godot CI, or catalog changes in this checkpoint.

## Wood/Stone gameplay checkpoint
Append tool IDs 7–9 Wood and 10–12 Stone (Pickaxe/Axe/Mallet order); preserve 0–6. Playable worlds enable role-based Wood AUTO and map legacy free explicit starters to Wood behavior without changing saved IDs. Headless legacy fixtures retain baseline until opted in. Shared Wood wear per worker persists across role/tool changes; zero wear is a slower emergency tool (extra 1.5 duration multiplier), repair 2 Wood. Stone costs 2 Dressed Stone, Copper costs 2 Copper Ingots; same-material variant exchange preserves remaining wear; salvage floor(cost × remaining/max) on exit; depleted paid gear falls back to corresponding Wood without refund. Successful mine/chop/build/craft consumes one wear; movement/failed tasks do not. Optional worker_equipment v1 dictionary; legacy paid tools default full wear. Existing visuals unchanged. Godot tests NOT RUN per owner incremental policy. Tier prerequisite gates and later metals remain open.

Actual-work regression added (NOT RUN): raw stone cannot bypass Dressed Stone construction, successful craft + placement use exactly two Wood wear, emergency Wood still usable at zero wear, repair consumes Wood, and final Stone wear on successful Dirt placement returns to Wood without refund. `Tools.asset_id(effective_tool)` exposes stable external IDs for all nine material tools; no model creation or loading change.
