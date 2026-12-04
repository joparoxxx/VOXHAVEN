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
		["Save settlement","Save locally; sandbox restrictions still apply.","save","save"]],
	"Colonists": [
		["Profiles & occupations","Jobs, shifts, tools, wellbeing, skills and names.","job","profile"],
		["Work priorities","Per-colonist task priority matrix.","sort",""],
		["Skills & experience","Skill levels, training and progress.","skills",""],
		["Recruit / population","Recruitment and family management.","population",""]],
	"Work orders": [
		["Mine / harvest","Designate digging, ore and tree work using the unified tool.","mine","mine"],
		["Select area","Tap two corners; press Mine to apply.","select","select"],
		["Cancel order","Select a designation to cancel it.","cancel_order","cancel"],
		["Cancel preview","Discard selection only; queued jobs remain.","clear_selection","clear"],
		["Priorities & assignments","Reorder queued work and inspect blocked reasons.","sort",""]],
	"Inventory": [
		["Resource targets","Desired stock, shortages and production limits.","filter",""],
		["Live inventory ledger","Main and satellite stock, reservations, drops, cargo and escrow are shown in Live data.","checklist",""]],
	"Storage": [
		["Place stockpile","Move the main depot to walkable ground.","stockpile","stockpile"],
		["Storage settings","Capacity, delivery filters, satellite depots and transfers.","stockpile","storage"],
		["Containers & shelves","Dedicated furniture storage.","slot_empty",""]],
	"Construction": [
		["Dirt block","Queue one Dirt per block; Builder required.","dirt","build_dirt"],
		["Wood block","Queue two Wood or four Planks; Hauler delivery and Builder required.","wood","build_wood"],
		["Stone block","Queue one Dressed Stone; Builder places existing Stone terrain.","dirt","build_stone"],
		["Walls / floors / roofs","Multi-material building catalog.","house",""],
		["Access · Door","Queue an openable two-cell door; 2 Wood or 4 Planks.","build","build_door"],
		["Furniture · Bed","Queue a two-cell bed for resting; 2 Wood or 4 Planks.","rest","build_bed"],
		["Blueprint · House","Preview the 62-component house, including door, bed and stairs.","blueprint","build_house"],
		["Housing and rooms","Live summary counts supported roofed rooms with beds, doors and bounded depot access. Workshop/furnace enclosure and access are classified; additional utilities remain planned.","rest",""],
		["Cancel construction","Cancel a designated site via the existing Cancel tool.","cancel_order","cancel"]],
	"Zones": [
		["Inspect terrain","Read block information by tapping a block.","inspect","inspect"],
		["Place still water","Existing prototype placement tool.","water","water"],
		["Gathering zones","Mining, timber and resource search areas.","mine",""],
		["Farming / grazing zones","Crop plots, pens and pastures.","farm",""],
		["Residential / restricted zones","Rooms, access rules and safe areas.","house",""]],
	"Needs & health": [
		["Collect drinking water","Designate dry shoreline; Haulers collect renewable water up to the stock target.","water","collect_water"],
		["Medical care","Injuries, treatments and recovery assignments.","health",""]],
	"Farming & animals": [
		["Farm plots","Tap grass or dirt to designate up to eight plots; assign a Farmer in Profile.","farm","farm"],
		["Harvest / irrigation","Farmers harvest ripe plots; existing nearby still water boosts growth. Inspect moisture and growth in the summary.","water",""],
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
		["Survey ledger","Completed nearby surveys and biome records above; no map reset.","map",""],
		["Start nearby survey","Selected healthy idle colonist leaves from near depot and returns; discover a reachable point.","colonist","survey_start"],
		["Resume expedition","Revalidate a saved or blocked return route.","colonist","survey_resume"],
		["Cancel expedition","Cancel only the expedition; no reward.","close","survey_cancel"],
		["Accept local barter","Exchange 4 unreserved Wood for 2 Dressed Stone once per day after a returned survey.","inventory","trade_accept"],
		["Diplomacy","Faction relations; future design subject to approval.","job",""]],
	"Events & alerts": [
		["Accept opportunity","Activate offered growth or collection boost.","checklist","event_accept"],
		["Decline opportunity","Decline without resource loss; starts cooldown.","close","event_decline"],
		["Acknowledge notice","Hide the event notification; history remains.","checklist","event_ack"],
		["Calm / Normal events","Calm: opportunities only. Normal adds reversible environmental challenges. Combat remains disabled.","settings","event_mode"],
		["Locate settlement","Center on existing colony without changing selection.","map","center"]],
	"Game & settings": [
		["Save world","Manual local save.","save","save"],
		["New world (backup)","Existing confirmation and archive flow.","new_world","new_world"],
		["Reset camera","Restore default camera orientation and zoom.","refresh","reset_camera"],
		["Center colony","Return to settlement.","camera","center"],
		["Camera sensitivity","Cycle the existing persisted sensitivity setting.","settings","camera_speed"],
		["Performance statistics","Toggle the existing HUD counters.","info","stats"],
		["Graphics settings","Adjust existing render quality and weather visuals.","settings","graphics"],
		["Camera pivot","Toggle camera pivot mode; Back exits the mode.","camera","camera"],
		["Underground layers","Choose a visible Y layer without editing terrain.","depth","layer"],
		["Developer sandbox","Debug-only tools; available in development builds.","settings","debug"],
		["Accessibility / language","Text scale, reduced motion, localization and remapping.","settings",""],
		["Save slots / load","Multiple saved settlements and load menu.","load",""]],
	"Help": [
		["Pan mode","One finger drags; two fingers orbit and pinch to zoom.","pan","pan"],
		["Selection basics","Select two corners, choose Mine or Place, then Confirm. Advanced presets are in More options.","select",""],
		["Colonist profiles","Open roles and wellbeing; colonists perform orders.","colonist","profile"]]
}

# Stable section IDs remain compatible with WorldView shortcuts.
const Developer = preload("res://world/developer_tools.gd")
const GROUPS := [
	["Home",[0,14,11]],["People",[1,7,10]],["Build",[2,5,6]],
	["Economy",[3,4,8,9]],["More",[12,13,15,16]]
]
const SECTION_LABELS := ["Overview","Colonists","Orders","Inventory","Storage","Construction","Zones","Needs","Farming","Production","Equipment","Schedule","Research","Explore / trade","Events","Settings","Help"]
var summary: Label
var cards: VBoxContainer
var scroll: ScrollContainer
var data_scroll: ScrollContainer
var tabs: TabContainer
var groups: HBoxContainer
var sections: HFlowContainer
var action_buttons: Array[Button] = []
var group_buttons: Array[Button] = []
var current_section := 0
var current_group := 0

func _ready() -> void:
	title = tr("Colony")
	ok_button_text = tr("Back")
	Frontier.decorate(get_ok_button(),"back")
	exclusive = true
	var body := VBoxContainer.new()
	body.custom_minimum_size = Vector2(480,270)
	body.add_theme_constant_override("separation",6)
	add_child(body)
	groups = HBoxContainer.new()
	body.add_child(groups)
	for index in GROUPS.size():
		var button := _navigation_button(tr(GROUPS[index][0]))
		button.pressed.connect(_choose_group.bind(index))
		group_buttons.append(button)
		groups.add_child(button)
	sections = HFlowContainer.new()
	body.add_child(sections)
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_constant_override("side_margin",0)
	body.add_child(tabs)
	scroll = ScrollContainer.new()
	scroll.name = tr("Actions")
	Frontier.touch_scroll(scroll)
	tabs.add_child(scroll)
	cards = VBoxContainer.new()
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.mouse_filter = Control.MOUSE_FILTER_PASS
	cards.add_theme_constant_override("separation",8)
	scroll.add_child(cards)
	data_scroll = ScrollContainer.new()
	data_scroll.name = tr("Live data")
	Frontier.touch_scroll(data_scroll)
	tabs.add_child(data_scroll)
	summary = Label.new()
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	data_scroll.add_child(summary)
	show_section(0)

func _navigation_button(caption: String) -> Button:
	var button := Button.new()
	button.text = caption
	button.toggle_mode = true
	button.theme_type_variation = "FrontierTool"
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Frontier.touch_target(button)
	return button

func section_name() -> String:
	return SECTIONS[current_section][0]

func _choose_group(index: int) -> void:
	if index >= 0 and index < GROUPS.size(): show_section(int(GROUPS[index][1][0]))

func show_section(index: int) -> void:
	if index < 0 or index >= SECTIONS.size() or cards == null: return
	current_section = index
	for group_index in GROUPS.size():
		if index in GROUPS[group_index][1]:
			current_group = group_index
			break
	for n in group_buttons.size(): group_buttons[n].set_pressed_no_signal(n == current_group)
	_clear_children(sections)
	for section_index in GROUPS[current_group][1]:
		var button := _navigation_button(tr(SECTION_LABELS[section_index]))
		button.custom_minimum_size.x = 112
		button.set_pressed_no_signal(section_index == index)
		button.pressed.connect(show_section.bind(int(section_index)))
		sections.add_child(button)
	_render_actions()
	tabs.current_tab = 1 if action_buttons.is_empty() else 0
	scroll.set_deferred("scroll_vertical",0)
	data_scroll.set_deferred("scroll_vertical",0)
	summary.text = tr("Current colony status")
	section_changed.emit()

func _clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _production_group(command: String) -> String:
	if command == "beacon_site": return "Beacon"
	if command.begins_with("furnace_") or command in ["craft_copper","craft_iron","craft_gold","craft_heavensteel"]: return "Furnace"
	return "Workshop"

func _render_actions() -> void:
	_clear_children(cards)
	action_buttons.clear()
	var later: Array = []
	var active: Array = []
	for row in PAGES[section_name()]:
		if row[3] == "debug" and not Developer.available(): continue
		if str(row[3]).is_empty(): later.append(row)
		else: active.append(row)
	if section_name() == "Production":
		for heading in ["Workshop","Furnace","Beacon"]:
			_heading(tr(heading))
			for row in active:
				if _production_group(str(row[3])) == heading: _action_card(row)
	else:
		for row in active: _action_card(row)
	if not later.is_empty():
		_heading(tr("Information / coming later"))
		for row in later: _info_card(row)
	if active.is_empty() and later.is_empty(): _heading(tr("See Live data."))

func _heading(caption: String) -> void:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size",20)
	label.add_theme_color_override("font_color",Frontier.MUTED)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards.add_child(label)

func _action_card(row: Array) -> void:
	# Title and description are visible on the same release-activated button.
	# The 4.5 ScrollContainer receives drag events through PASS and cancels
	# button presses on scroll begin. No overlay intercepts touches.
	var action := Button.new()
	action.text = tr(row[0])+"\n"+tr(row[1])
	action.set_meta("command",str(row[3]))
	action.set_meta("title",str(row[0]))
	action.alignment = HORIZONTAL_ALIGNMENT_LEFT
	action.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	action.custom_minimum_size.y = 100
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action.mouse_filter = Control.MOUSE_FILTER_PASS
	action.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	Frontier.decorate(action,str(row[2]),"FrontierPrimary")
	action.pressed.connect(_request.bind(str(row[3])))
	action_buttons.append(action)
	cards.add_child(action)

func _info_card(row: Array) -> void:
	var label := Label.new()
	label.text = tr(row[0])+"\n"+tr(row[1])
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color",Frontier.MUTED)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards.add_child(label)

func set_live_summary(value: String) -> void:
	if summary != null and summary.text != value: summary.text = value

func _request(command: String) -> void:
	hide()
	command_requested.emit(command)
