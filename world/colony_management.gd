extends AcceptDialog
## Presentation-only colony management shell. Future commands are disabled.
## All available actions are routed through WorldView; never mutate colony state here.
const Frontier = preload("res://assets/ui/frontier/frontier_theme.gd")
signal command_requested(command: String)
signal section_changed
const SECTIONS := [
	["Overview","house"], ["Colonists","population"], ["Work orders","checklist"],
	["Inventory","inventory"], ["Storage","stockpile"], ["Construction","build"],
	["Zones","map"], ["Needs & health","health"], ["Farming & animals","farm"],
	["Production","crafting"], ["Equipment","equipment"], ["Schedule","clock"],
	["Research","research"], ["Exploration & trade","map"], ["Events & alerts","warning"],
	["Game & settings","settings"], ["Help","help"]
]
# Row format: title, description, existing Frontier icon, command (empty = planned).
const PAGES := {
	"Overview": [
		["Haven Intelligence","Chat with the offline colony command interpreter; preview, confirm and monitor Wood objectives.","help","haven_chat"],
		["Colonist profiles","Browse workers, rename and assign occupations.","colonist","profile"],
		["Center settlement","Return the camera to the colony.","house","center"],
		["Storage settings","View capacity and delivery filters.","stockpile","storage"],
		["Save settlement","Save locally; sandbox restrictions still apply.","save","save"]],
	"Colonists": [
		["Profiles & occupations","Miner, Timber, Hauler and Builder; wellbeing and names.","job","profile"],
		["Work priorities","Per-colonist task priority matrix.","sort",""],
		["Skills & experience","Skill levels, training and progress.","skills",""],
		["Relationships & traits","Profile shows bounded familiarity from nearby idle/resting contacts; existing traits and shift preferences.","happiness","profile"],
		["Recruit / population","Recruitment and family management.","population",""]],
	"Work orders": [
		["Mine / harvest","Designate digging, ore and tree work using the unified tool.","mine","mine"],
		["Select area","Tap two corners; press Mine to apply.","select","select"],
		["Cancel order","Select a designation to cancel it.","cancel_order","cancel"],
		["Clear preview","Clear selection only; queued jobs remain.","clear_selection","clear"],
		["Priorities & assignments","Reorder queued work and inspect blocked reasons.","sort",""]],
	"Inventory": [
		["Storage settings","Configure the main depot and satellite storage.","stockpile","storage"],
		["Resource targets","Desired stock, shortages and production limits.","filter",""],
		["Live inventory ledger","Main and satellite stock, reservations, drops, cargo and escrow are shown in the summary. Daily committed production/consumption and previous-day summary also shown; equipment/utility spending excluded.","checklist",""]],
	"Storage": [
		["Place stockpile","Move the main depot to walkable ground.","stockpile","stockpile"],
		["Capacity & filters","Existing capacity expansion and delivery acceptance.","filter","storage"],
		["Multiple depots","Add satellites, set priority and transfer stock.","inventory","storage"],
		["Containers & shelves","Dedicated furniture storage.","slot_empty",""]],
	"Construction": [
		["Dirt block","Queue one Dirt per block; Builder required.","dirt","build_dirt"],
		["Wood block","Queue two Wood or four Planks; Hauler delivery and Builder required.","wood","build_wood"],
		["Stone block","Queue one Dressed Stone; Builder places existing Stone terrain.","dirt","build_stone"],
		["Walls / floors / roofs","Multi-material building catalog.","house",""],
		["Access · Door","Queue an openable two-cell door; 2 Wood or 4 Planks.","build","build_door"],
		["Furniture · Bed","Queue a two-cell bed for resting; 2 Wood or 4 Planks.","rest","build_bed"],
		["Blueprint · House","Preview the 62-component house, including door, bed and stairs.","blueprint","build_house"],
		["Inspect blueprint","Tap a queued component to see its state, recipe and priority.","inspect","inspect"],
		["Housing and rooms","Live summary counts supported roofed rooms with beds, doors and bounded depot access. Workshop/furnace enclosure and access are classified; additional utilities remain planned.","rest",""],
		["Copy blueprint","Select an area with queued orders; Work orders → Copy queued blueprints or Stone foundation. Preview and confirm at a new site.","blueprint","select"],
		["Cancel construction","Cancel a designated site via the existing Cancel tool.","cancel_order","cancel"]],
	"Zones": [
		["Inspect terrain","Read block information by tapping a block.","inspect","inspect"],
		["Place still water","Existing prototype placement tool.","water","water"],
		["Gathering zones","Mining, timber and resource search areas.","mine",""],
		["Farming / grazing zones","Crop plots, pens and pastures.","farm",""],
		["Residential / restricted zones","Rooms, access rules and safe areas.","house",""]],
	"Needs & health": [
		["Wellbeing profiles","Live health, stamina, hunger, thirst and happiness.","health","profile"],
		["Meals & drinking","Workers consume available stockpile food and water between jobs.","food","storage"],
		["Collect drinking water","Designate dry shoreline; Haulers collect renewable water up to the stock target.","water","collect_water"],
		["Rest & shelter","Tired workers rest on safe ground or near reachable beds; nourished workers recover health near beds.","rest","profile"],
		["Medical care","Injuries, treatments and recovery assignments.","health",""]],
	"Farming & animals": [
		["Farm plots","Tap grass or dirt to designate up to eight plots; assign a Farmer in Profile.","farm","farm"],
		["Harvest / irrigation","Farmers harvest ripe plots; existing nearby still water boosts growth. Inspect moisture and growth in the summary.","water",""],
		["Observe wildlife","Use Inspect to tap a visible hare and view its activity. No capture or harm.","grass","inspect"],
		["Animal management","Pens, feeding and animal products require a later approved design.","grass",""]],
	"Production": [
		["Haven Beacon","Place one beacon: 4 Dressed Stone and 2 Copper Ingots; nearby workers mine, chop and build faster.","sun","beacon_site"],
		["Designate workshop","Choose a reachable ground cell away from the depot. Tap again to remove.","crafting","craft_site"],
		["Designate furnace","Separate smelting site. Hauler delivers ore and Wood fuel.","crafting","furnace_site"],
		["Queue planks","1 Wood → 2 Planks; Hauler delivers, Builder processes, Hauler collects output.","crafting","craft_planks"],
		["Queue dressed stone","1 Stone → 1 Dressed Stone in 3 seconds. Mixed recipes are processed in queue order.","crafting","craft_stone"],
		["Queue copper ingot","1 Copper ore → 1 Copper Ingot in 4 seconds. Requires a furnace and 1 Wood fuel.","crafting","craft_copper"],
		["Refine iron","1 Iron Ore → 1 Iron Ingot","crafting","craft_iron"],
		["Refine gold","1 Gold → 1 Gold Ingot","crafting","craft_gold"],
		["Cut diamond","1 Diamond Ore → 1 Diamond","crafting","craft_diamond"],
		["Refine Heavensteel","1 Heavensteel Ore → 1 Heavensteel Ingot","crafting","craft_heavensteel"],
		["Toggle repeat to stock target","Maintain the current recipe at a selectable stock target after queued batches.","inventory","craft_repeat"],
		["Cancel crafting","Clear queued batches and release unconsumed input reservations.","checklist","craft_cancel"],
		["Toggle furnace repeat","Maintain stock target independently of workshop.","inventory","furnace_repeat"],
		["Cancel furnace","Return unused ore and Wood fuel.","checklist","furnace_cancel"],
		["Pause / resume workshop","Finish committed batch; hold new work.","clock","craft_pause"],
		["Defer workshop recipe","Move unstarted current recipe batches to the tail.","checklist","craft_defer"],
		["Remove workshop batch","Remove one unstarted batch without disturbing cargo.","checklist","craft_remove_next"],
		["Workshop stock target","Cycle 4, 8, 12 or 24 output units.","inventory","craft_target"],
		["Pause / resume furnace","Finish committed batch; hold new work.","clock","furnace_pause"],
		["Defer furnace recipe","Move unstarted current recipe batches to the tail.","checklist","furnace_defer"],
		["Remove furnace batch","Remove one unstarted batch without disturbing ore or fuel.","checklist","furnace_remove_next"],
		["Furnace stock target","Cycle 4, 8, 12 or 24 output units.","inventory","furnace_target"],
		["Supply chains","Planks are preferred for wood construction; raw Wood remains a fallback. Workshop is optional for non-metal recipes; metal smelting requires a furnace and fuel.","haul",""]],
	"Equipment": [
		["Tools & weapons","Equipment catalog; weapon systems are not approved gameplay.","equipment",""],
		["Clothing & armor","Outfit and protection slots.","slot_empty",""],
		["Loadouts","Per-worker equipment preferences.","colonist",""],
		["Repair / upgrades","Durability and improvement interface.","build",""]],
	"Schedule": [
		["Pause simulation","Stop colony time; the world remains visible.","pause","pause"],
		["Normal speed","Run at 1x.","play","speed1"],
		["Fast speed","Run at 2x.","fast_forward","speed2"],
		["Maximum prototype speed","Run at 3x.","fast_forward","speed3"],
		["Day / night calendar","Current day and time appear above and in the HUD. One day lasts ten simulation minutes. Four-day seasons and deterministic weather forecasts appear in the schedule.","sun",""],
		["Work / rest timetable","Choose day or night preference in each colonist profile. Current jobs finish first; scarce supplies take priority.","clock","profile"]],
	"Research": [
		["Irrigation methods","Spend 4 Planks once after a returned survey and farm designation; improves wet plots.","research","research_irrigation"],
		["Workshop methods","Spend 4 Dressed Stone once after irrigation research and workshop designation; faster workshop batches.","research","research_workshop"],
		["Milestones","See technology requirements and unlock status above.","lock",""]],
	"Exploration & trade": [
		["Center colony","Return to the settlement.","map","center"],
		["Survey ledger","Completed nearby surveys and biome records above; no map reset.","map",""],
		["Start nearby survey","Selected healthy idle colonist leaves from near depot and returns; discover a reachable point.","colonist","survey_start"],
		["Resume expedition","Revalidate a saved or blocked return route.","colonist","survey_resume"],
		["Cancel expedition","Cancel only the expedition; no reward.","close","survey_cancel"],
		["Accept local barter","Exchange 4 unreserved Wood for 2 Dressed Stone once per day after a returned survey.","inventory","trade_accept"],
		["Diplomacy","Faction relations; future design subject to approval.","job",""]],
	"Events & alerts": [
		["Inspect colonists","Review current wellbeing and activity.","health","profile"],
		["Review storage","Check supply filters and capacity.","stockpile","storage"],
		["Designate farm","Set food production plots.","farm","farm"],
		["Designate water source","Set dry shoreline collection sites.","water","collect_water"],
		["Accept opportunity","Activate offered growth or collection boost.","checklist","event_accept"],
		["Decline opportunity","Decline without resource loss; starts cooldown.","close","event_decline"],
		["Acknowledge notice","Hide the event notification; history remains.","checklist","event_ack"],
		["Calm / Normal events","Calm: opportunities only. Normal adds reversible environmental challenges. Combat remains disabled.","settings","event_mode"],
		["Pause to prepare","Stop simulation time while reviewing forecasts.","pause","pause"],
		["Locate settlement","Center on existing colony without changing selection.","map","center"]],
	"Game & settings": [
		["Return to world","Close management and resume interaction.","back","close"],
		["Save world","Manual local save.","save","save"],
		["New world (backup)","Existing confirmation and archive flow.","new_world","new_world"],
		["Reset camera","Restore default camera orientation and zoom.","refresh","reset_camera"],
		["Center colony","Return to settlement.","camera","center"],
		["Camera sensitivity","Cycle the existing persisted sensitivity setting.","settings","camera_speed"],
		["Performance statistics","Toggle the existing HUD counters.","info","stats"],
		["Graphics / audio","Quality, resolution, volume and mute settings.","volume",""],
		["Accessibility / language","Text scale, reduced motion, localization and remapping.","settings",""],
		["Save slots / load","Multiple saved settlements and load menu.","load",""]],
	"Help": [
		["Pan mode","One finger drags; two fingers orbit and pinch to zoom.","pan","pan"],
		["Mine mode","Tap exposed terrain or a tree; adjust depth in the HUD.","mine","mine"],
		["Select mode","Tap two corners, then Mine. Select again disables it.","select","select"],
		["Camera pivot","Camera ON reserves taps for pivot, OFF permits work.","camera","camera"],
		["Colonist profiles","Open roles and wellbeing; colonists perform orders.","colonist","profile"]]
}
var section_picker: OptionButton
var summary: Label
var cards: VBoxContainer
var scroll: ScrollContainer
var current_section := 0

func _ready() -> void:
	title = tr("Colony Management")
	ok_button_text = tr("Back to world")
	Frontier.decorate(get_ok_button(), "back")
	var body := VBoxContainer.new()
	body.custom_minimum_size = Vector2(320, 240)
	body.add_theme_constant_override("separation", 8)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(body)
	section_picker = OptionButton.new()
	section_picker.custom_minimum_size.y = 48
	section_picker.add_theme_stylebox_override("normal", Frontier.skin("dropdown_normal"))
	section_picker.add_theme_stylebox_override("hover", Frontier.skin("button_neutral_hover"))
	section_picker.add_theme_stylebox_override("pressed", Frontier.skin("dropdown_open"))
	section_picker.add_theme_stylebox_override("focus", Frontier.skin("focus_overlay", Vector4.ZERO))
	section_picker.add_theme_color_override("font_color", Frontier.CREAM)
	section_picker.add_theme_color_override("font_hover_color", Frontier.INK)
	section_picker.add_theme_icon_override("arrow", Frontier.icon("chevron_down"))
	section_picker.get_popup().theme = theme
	for i in SECTIONS.size():
		section_picker.add_icon_item(Frontier.icon(SECTIONS[i][1]), tr(SECTIONS[i][0]), i)
	body.add_child(section_picker)
	section_picker.item_selected.connect(show_section)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 160
	body.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	scroll.add_child(content)
	var inset := PanelContainer.new()
	inset.add_theme_stylebox_override("panel", Frontier.skin("panel_inset"))
	content.add_child(inset)
	summary = Label.new()
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inset.add_child(summary)
	var legend := Label.new()
	legend.text = tr("Available actions work now. Planned actions are disabled until their gameplay systems exist.")
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legend.add_theme_color_override("font_color", Frontier.MUTED)
	content.add_child(legend)
	cards = VBoxContainer.new()
	cards.add_theme_constant_override("separation", 6)
	content.add_child(cards)
	show_section(0)

func section_name() -> String:
	return SECTIONS[current_section][0]

func show_section(index: int) -> void:
	if index < 0 or index >= SECTIONS.size() or cards == null:
		return
	current_section = index
	section_picker.select(index)
	for child in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	for row in PAGES[section_name()]:
		_add_card(row)
	scroll.scroll_vertical = 0
	summary.text = tr("No live data for this section yet.")
	section_changed.emit()

func _add_card(row: Array) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Frontier.skin("panel_inset"))
	cards.add_child(panel)
	var content := VBoxContainer.new()
	panel.add_child(content)
	var action := Button.new()
	var command: String = row[3]
	action.text = tr(row[0]) if not command.is_empty() else tr(row[0]) + " — " + tr("Planned")
	Frontier.decorate(action, row[2], "FrontierPrimary" if not command.is_empty() else "")
	action.disabled = command.is_empty()
	action.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	action.alignment = HORIZONTAL_ALIGNMENT_LEFT
	content.add_child(action)
	if not command.is_empty():
		action.pressed.connect(_request.bind(command))
	var description := Label.new()
	description.text = tr(row[1])
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_color_override("font_color", Frontier.MUTED)
	content.add_child(description)

func set_live_summary(value: String) -> void:
	if summary != null and summary.text != value:
		summary.text = value

func _request(command: String) -> void:
	hide()
	command_requested.emit(command)
