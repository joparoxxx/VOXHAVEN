extends AcceptDialog
const MobileScroll = preload("res://world/mobile_scroll.gd")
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
	["Game & settings","settings"], ["Help","help"], ["Quest Journal","checklist"]
]
# Row format: title, description, existing Frontier icon, command (empty = planned).
const PAGES := {
	"Overview": [
		["Haven Intelligence","Chat with the offline colony command interpreter; preview, confirm and monitor Wood objectives.","help","haven_chat"],
		["Center settlement","Return the camera to the colony.","house","center"],
		["Quest Journal","Check main, daily and exploration missions.","checklist","quest_journal"]],
	"Quest Journal": [
		["Claim mission reward","Collect a completed reward from the selected mission category.","checklist","quest_claim"],
		["Cancel night watch","Leave the active watch and try again at the next nightfall.","close","quest_cancel_watch"],
		["Toggle quest tracker","Show or hide mission progress below the clock.","checklist","quest_tracker"],
		["Promote colony","Check missing requirements in Main missions. For Workshop methods, finish a survey, designate a farm plot and workshop, then research Irrigation methods followed by Workshop methods.","research","colony_promote"]],
	"Colonists": [
		["Profiles & occupations","Miner, Timber, Hauler and Builder; wellbeing and names.","job","profile"],
		["Work priorities","Per-colonist task priority matrix.","sort",""],
		["Skills & experience","Skill levels, training and progress.","skills",""],
		["Relationships & traits","Profile shows bounded familiarity from nearby idle/resting contacts; existing traits and shift preferences.","happiness","profile"],
		["Recruit / population","Recruitment and family management.","population",""]],
	"Work orders": [
		["Mine / harvest","Designate digging, ore and tree work using the unified tool.","mine","mine"],
		["Select area","Drag to select an area; choose Mine or Place, then confirm.","select","select"],
		["Cancel order","Select a designation to cancel it.","cancel_order","cancel"],
		["Cancel remaining area batches","Keep orders already in the queue.","cancel_order","cancel_pending_area"],
		["Clear preview","Clear selection only; queued jobs remain.","clear_selection","clear"],
		["Priorities & assignments","Reorder queued work and inspect blocked reasons.","sort",""]],
	"Inventory": [
		["Resource targets","Desired stock, shortages and production limits.","filter",""],
		["Live inventory ledger","Main and satellite stock, reservations, drops, cargo and escrow are shown in the summary. Daily committed production/consumption and previous-day summary also shown; equipment/utility spending excluded.","checklist",""]],
	"Storage": [
		["Place stockpile","Move the main depot to walkable ground.","stockpile","stockpile"],
		["Storage settings","Capacity expansion, delivery filters, satellite depots and transfers.","filter","storage"],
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
		["Collect drinking water","Designate dry shoreline; Haulers collect renewable water up to the stock target.","water","collect_water"],
		["Rest & shelter","Tired workers rest on safe ground or near reachable beds; nourished workers recover health near beds.","rest","profile"],
		["Medical care","Injuries, treatments and recovery assignments.","health",""]],
	"Farming & animals": [
		["Farm plots","Tap grass or dirt to designate up to eight plots; assign a Farmer in Profile.","farm","farm"],
		["Harvest / irrigation","Farmers harvest ripe plots; existing nearby still water boosts growth. Inspect moisture and growth in the summary.","water",""],
		["Observe wildlife","Use Inspect to view a hare and its activity.","grass","inspect"],
		["Toggle find farm animals","Idle Farmers bring nearby hares to a farm with free space beside its plots.","farm","toggle_husbandry"],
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
		["Inspect colonists","Review current wellbeing and activity.","health","profile"],
		["Designate farm","Set food production plots.","farm","farm"],
		["Designate water source","Set dry shoreline collection sites.","water","collect_water"],
		["Accept opportunity","Activate offered growth or collection boost.","checklist","event_accept"],
		["Decline opportunity","Decline without resource loss; starts cooldown.","close","event_decline"],
		["Acknowledge notice","Hide the event notification; history remains.","checklist","event_ack"],
		["Calm / Normal events","Calm: opportunities only. Normal adds reversible environmental challenges. Combat remains disabled.","settings","event_mode"],
		["Pause to prepare","Stop simulation time while reviewing forecasts.","pause","pause"]],
	"Game & settings": [
		["Return to world","Close management and resume interaction.","back","close"],
		["Save world","Manual local save.","save","save"],
		["New world (backup)","Existing confirmation and archive flow.","new_world","new_world"],
		["Reset camera","Restore default camera orientation and zoom.","refresh","reset_camera"],
		["Camera sensitivity","Cycle the existing persisted sensitivity setting.","settings","camera_speed"],
		["Performance statistics","Toggle the existing HUD counters.","info","stats"],
		["Graphics / audio","Quality, resolution, volume and mute settings.","volume",""],
		["Accessibility / language","Text scale, reduced motion, localization and remapping.","settings",""],
		["Save slots / load","Multiple saved settlements and load menu.","load",""]],
	"Help": [
		["Pan mode","One finger drags; two fingers orbit and pinch to zoom.","pan","pan"],
		["Mine mode","Tap exposed terrain or a tree; adjust depth in the HUD.","mine","mine"],
		["Select mode","Drag an area, choose Mine or Place, then confirm. Back exits the mode.","select","select"],
		["Camera pivot","Camera ON reserves taps for pivot, OFF permits work.","camera","camera"],
		["Colonist profiles","Open roles and wellbeing; colonists perform orders.","colonist","profile"]]
}
# Stable section indexes from SECTIONS; every section belongs to one group.
const GROUPS := [
	["Home",[0,2,14,17]],
	["People",[1,7,11]],
	["Build",[5,6,8]],
	["Economy",[3,4,9,10,12,13]],
	["More",[15,16]]
]
var group_buttons: Array[Button] = []
var section_buttons: HFlowContainer
const Quests = preload("res://colony/quest_progress.gd")
var quest_filter: OptionButton
var summary: Label
var cards: VBoxContainer
var action_scroll: ScrollContainer
var scroll: ScrollContainer
var guide: Label
var tabs: TabContainer
var current_section := 0
var current_group := 0
var active_rows: Array = []

func _ready() -> void:
	title = tr("Colony management")
	ok_button_text = tr("Back to map")
	Frontier.decorate(get_ok_button(), "back")
	exclusive = true
	var body := VBoxContainer.new()
	body.custom_minimum_size = Vector2(300,220)
	body.add_theme_constant_override("separation",6)
	body.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(body)
	var nav := HBoxContainer.new()
	body.add_child(nav)
	for index in GROUPS.size():
		var button := Button.new()
		button.text = tr(GROUPS[index][0])
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Frontier.decorate(button,["house","colonist","build","inventory","settings"][index],"FrontierTool")
		button.pressed.connect(_choose_group.bind(index))
		nav.add_child(button)
		group_buttons.append(button)
	section_buttons = HFlowContainer.new()
	body.add_child(section_buttons)
	quest_filter = OptionButton.new()
	quest_filter.custom_minimum_size.y = 44
	for category in Quests.CATEGORIES: quest_filter.add_item(category+" missions")
	quest_filter.item_selected.connect(_change_quest_filter)
	body.add_child(quest_filter)
	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_constant_override("side_margin",0)
	body.add_child(tabs)
	action_scroll = MobileScroll.new()
	action_scroll.name = "Actions"
	tabs.add_child(action_scroll)
	cards = VBoxContainer.new()
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.mouse_filter = Control.MOUSE_FILTER_PASS
	cards.add_theme_constant_override("separation",8)
	action_scroll.add_child(cards)
	scroll = MobileScroll.new()
	scroll.name = "Live data"
	tabs.add_child(scroll)
	summary = Label.new()
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.add_child(summary)
	var help_scroll := MobileScroll.new()
	help_scroll.name = "Guide"
	tabs.add_child(help_scroll)
	guide = Label.new()
	guide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_scroll.add_child(guide)
	Frontier.Feedback.bind_tree(self)
	show_section(0)

func _change_quest_filter(_index: int) -> void:
	scroll.scroll_vertical = 0
	section_changed.emit()

func section_name() -> String:
	return SECTIONS[current_section][0]

func _choose_group(index: int) -> void:
	if index >= 0 and index < GROUPS.size(): show_section(int(GROUPS[index][1][0]))

func show_section(index: int) -> void:
	if index < 0 or index >= SECTIONS.size() or cards == null: return
	current_section = index
	title = tr(section_name())
	for group_index in GROUPS.size():
		if index in GROUPS[group_index][1]:
			current_group = group_index
			break
	for i in group_buttons.size():
		group_buttons[i].set_pressed_no_signal(i == current_group)
	for child in section_buttons.get_children():
		section_buttons.remove_child(child)
		child.queue_free()
	for section_index in GROUPS[current_group][1]:
		var button := Button.new()
		button.text = tr(SECTIONS[section_index][0])
		button.toggle_mode = true
		button.set_pressed_no_signal(section_index == index)
		Frontier.decorate(button,SECTIONS[section_index][1],"FrontierTool")
		button.pressed.connect(show_section.bind(section_index))
		section_buttons.add_child(button)
	quest_filter.visible = section_name() == "Quest Journal"
	section_buttons.visible = not quest_filter.visible
	active_rows.clear()
	var descriptions := PackedStringArray()
	for row in PAGES[section_name()]:
		if not str(row[3]).is_empty(): active_rows.append(row)
		descriptions.append(tr(row[0])+(" ("+tr("Planned")+")" if str(row[3]).is_empty() else "")+"\n"+tr(row[1]))
	guide.text = "\n\n".join(descriptions)
	_render_actions()
	tabs.current_tab = 1 if active_rows.is_empty() or section_name() == "Quest Journal" else 0
	action_scroll.set_deferred("scroll_vertical",0)
	scroll.set_deferred("scroll_vertical",0)
	summary.text = tr("Select Live data to inspect current colony status.")
	section_changed.emit()

func _production_group(command: String) -> String:
	if command == "beacon_site": return "Beacon"
	if command.begins_with("furnace_") or command in ["craft_copper","craft_iron","craft_gold","craft_heavensteel"]: return "Furnace"
	return "Workshop"

func _heading(text_value: String) -> void:
	var label := Label.new()
	label.text = tr(text_value)
	label.add_theme_font_size_override("font_size",22)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cards.add_child(label)

func _add_card(row: Array) -> void:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_theme_stylebox_override("panel",Frontier.skin("panel_inset"))
	cards.add_child(panel)
	var box := VBoxContainer.new()
	box.name = "CardBody"
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	panel.add_child(box)
	var action := Button.new()
	action.name = "Action"
	action.text = tr(row[0])
	action.alignment = HORIZONTAL_ALIGNMENT_LEFT
	action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	MobileScroll.allow_swipe_from(action)
	action.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	action.disabled = str(row[3]).is_empty()
	Frontier.decorate(action,row[2],"FrontierPrimary")
	if action.disabled:
		action.text += " · "+tr("Planned")
	else:
		action.pressed.connect(_request.bind(str(row[3])))
	box.add_child(action)
	var description := Label.new()
	description.text = tr(row[1])
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size",16)
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(description)
	panel.set_meta("command",str(row[3]))
	panel.set_meta("action_title",str(row[0]))

func _render_actions() -> void:
	for child in cards.get_children():
		cards.remove_child(child)
		child.queue_free()
	if section_name() == "Production":
		for heading in ["Workshop","Furnace","Beacon"]:
			_heading(heading)
			for row in active_rows:
				if _production_group(str(row[3])) == heading: _add_card(row)
	else:
		for row in active_rows: _add_card(row)
	var planned: Array = []
	for row in PAGES[section_name()]:
		if str(row[3]).is_empty(): planned.append(row)
	if not planned.is_empty():
		_heading("Coming later")
		for row in planned: _add_card(row)

func set_live_summary(value: String) -> void:
	if summary != null and summary.text != value: summary.text = value

func _request(command: String) -> void:
	if command not in ["quest_claim","quest_tracker","colony_promote","quest_cancel_watch"]: hide()
	command_requested.emit(command)
