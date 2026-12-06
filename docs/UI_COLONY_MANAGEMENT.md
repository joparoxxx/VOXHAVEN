# Colony management — mobile usability V2

All 17 section IDs preserved. Existing command routing remains in WorldView. Group buttons: Home (Overview, Work orders, Events & alerts), People (Colonists, Needs & health, Schedule), Build (Construction, Zones, Farming & animals), Economy (Inventory, Storage, Production, Equipment, Research, Exploration & trade), More (Game & settings, Help).

Actions are a vertical ScrollContainer with title buttons and wrapped descriptions, no Prev/Next pages. Production groups Workshop, Furnace, Beacon. Planned items remain disabled beneath Coming later. Live data and Guide tabs retained. Action buttons and intermediate containers pass input to the scroll container; release activation and scroll deadzone used. Actual Android touch drag still needs testing.

Canonical management destinations: Overview → Center settlement; Storage → Storage settings (capacity, filters, satellites and transfers); People → Colonists → Profiles & occupations; More → Game & settings → Save world. Removed redundant management shortcuts for storage, center and save; context-specific profile shortcuts retained. Existing HUD shortcuts remain available. No action implementation, state or save changes.

Validation pending: exact-commit Visual validation, physical touch/scroll, landscape aspect and cutout QA. No APK.
