# Colony management interface shell — 2026-12-01

Owner scope: build the colony simulation interface even before all gameplay backends exist. Adapt team-ui to the existing Godot 4.5.1 Frontier UI; preserve autonomous-development rules and roadmap approval gates.

## UX
The HUD remains compact. Colony opens a scrollable modal management menu; section selector exposes 17 categories. Live values use existing simulation read APIs. Buttons with implemented commands route back to WorldView and close the modal. Unimplemented systems are explicitly marked Planned and disabled (no fake stock, costs, unlocks, mutations or success messages). Profile, storage, confirmation and tool systems are reused. Existing 48 logical-pixel targets, text labels and shared atlas; no new art, animations, save format, network or gameplay rules.

## Sections
Overview, Colonists, Work orders, Inventory, Storage, Construction, Zones, Needs & health, Farming & animals, Production, Equipment, Schedule, Research, Exploration & trade, Events & alerts, Game & settings, Help.

Live data: population and worker names/roles/activity; queue counts; item stored/reserved/available ledger; depot capacity, incoming and filter; construction material availability; selection; urgent need thresholds; elapsed simulation, speed and diagnostics. No persistent event log or full item transaction history yet. Existing actions include profile, storage, work tools, dirt/wood placement, camera and speed, save and confirmed new world.

## Review gates
Team UI context and source review performed as solo adaptation; independent agents unavailable. Prior HUD pinned CI 46544378773 PASS. This change requires exact-commit CI, visual/layout review, Android device testing, modal gesture isolation, keyboard/gamepad and cutout/safe-area checks. Accessibility: NOT ASSESSED — no committed tier. Baseline assumes labels, focus and 48 logical-pixel controls; no claim of physical dp or WCAG compliance. Localization wrappers on new static strings; no complete translation catalog. Future features are UI placeholders only and do not complete gameplay milestones. Main menu startup flow and custom art for future dedicated screens remain outside this modal shell. No APK requested.
