extends AcceptDialog
const MobileScroll = preload("res://world/mobile_scroll.gd")
## Job selection uses existing stable save IDs; unfinished roles stay disabled.
const Colony = preload("res://colony/colony_simulation.gd")
const Names = preload("res://colony/colonist_names.gd")
const Tools = preload("res://colony/tool_registry.gd")
const Colonist = preload("res://colony/colonist_state.gd")
const Defenders = preload("res://colony/defender_loadout.gd")
const Resources = preload("res://colony/resource_types.gd")
const Frontier = preload("res://assets/ui/frontier/frontier_theme.gd")
const NEEDS := ["health", "stamina", "hunger", "thirst", "happiness"]
# Explicit literal for Godot 4.5.1 constant-expression compatibility.
const ROLE_IDS := ["Miner","Woodcutter","Hauler","Builder","Farmer","Shield Guard","Sword Guard","Lookout Archer","Medic"]
signal colonist_selected(index: int)
signal job_changed(index: int)
signal name_changed(index: int)
signal tool_changed(index: int)
signal move_requested(index: int)
signal locate_requested(index: int)
signal settings_changed(index: int)

var colony: Colony
var selected_index := 0
var name_label: Label
var status_label: Label
var work_bar: ProgressBar
var interruption_label: Label
var locate_button: Button
var move_button: Button
var cancel_move_button: Button
var zone_selector: OptionButton
var shift_selector: OptionButton
var zone_label: Label
var role_selector: OptionButton
var role_description: Label
var tool_selector: OptionButton
var tool_description: Label
var repair_wood_button: Button
var enhance_tool_button: Button
var enhancement_status: Label
var mastery_label: Label
var attributes_label: Label
var maintenance_toggle: CheckButton
var bag_upgrade_button: Button
var bag_material_button: Button
var bag_status: Label
var defender_tier_button: Button
var needs_bars: Dictionary = {}
var needs_values: Dictionary = {}
var portrait: TextureRect
var name_edit: LineEdit
var name_feedback: Label
var profile_tabs: TabContainer

func _ready() -> void:
	title = "Colonist Profile"
	ok_button_text = "Back to map"
	if theme == null:
		theme = Frontier.make_theme()
	Frontier.decorate(get_ok_button(), "close")
	exclusive = true
	var body := VBoxContainer.new()
	body.custom_minimum_size = Vector2(300,220)
	add_child(body)
	var navigation := HBoxContainer.new()
	body.add_child(navigation)
	var previous := Button.new()
	previous.tooltip_text = "Previous colonist"
	Frontier.decorate(previous, "chevron_left", "FrontierUtility")
	previous.custom_minimum_size = Vector2(56,56)
	navigation.add_child(previous)
	previous.pressed.connect(change_colonist.bind(-1))
	portrait = TextureRect.new()
	portrait.texture = Frontier.icon("colonist")
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	portrait.custom_minimum_size = Vector2(32,32)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	navigation.add_child(portrait)
	name_label = Label.new()
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	navigation.add_child(name_label)
	var next := Button.new()
	next.tooltip_text = "Next colonist"
	Frontier.decorate(next, "chevron_right", "FrontierUtility")
	next.custom_minimum_size = Vector2(56,56)
	navigation.add_child(next)
	next.pressed.connect(change_colonist.bind(1))
	profile_tabs = TabContainer.new()
	profile_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(profile_tabs)
	var status_page := _profile_page("Status")
	var work_page := _profile_page("Work")
	var tools_page := _profile_page("Tools")
	var bag_page := _profile_page("Bag")
	var identity_page := _profile_page("Profile")
	var contents := identity_page
	var name_row := HBoxContainer.new()
	contents.add_child(name_row)
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Colonist name"
	name_edit.max_length = Names.MAX_LENGTH
	name_edit.custom_minimum_size.y = 56
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_submitted.connect(_submit_name)
	name_row.add_child(name_edit)
	var random_button := Button.new()
	random_button.tooltip_text = "Suggest a random name"
	Frontier.decorate(random_button, "refresh", "FrontierUtility")
	random_button.custom_minimum_size = Vector2(48,56)
	name_row.add_child(random_button)
	random_button.pressed.connect(suggest_name)
	var rename_button := Button.new()
	rename_button.text = "Rename"
	Frontier.decorate(rename_button, "confirm", "FrontierPrimary")
	name_row.add_child(rename_button)
	rename_button.pressed.connect(_apply_name)
	name_feedback = Label.new()
	name_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_feedback.add_theme_color_override("font_color", Frontier.MUTED)
	name_feedback.hide()
	contents.add_child(name_feedback)
	contents = status_page
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", Frontier.MUTED)
	contents.add_child(status_label)
	work_bar = ProgressBar.new()
	work_bar.max_value = 100.0
	work_bar.custom_minimum_size.y = 22
	work_bar.show_percentage = true
	work_bar.hide()
	contents.add_child(work_bar)
	interruption_label = Label.new()
	interruption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	interruption_label.add_theme_color_override("font_color",Color("efb47b"))
	interruption_label.hide()
	contents.add_child(interruption_label)
	var move_row := HBoxContainer.new()
	contents.add_child(move_row)
	move_button = Button.new()
	move_button.text = "Move to…"
	move_button.custom_minimum_size.y = 56
	move_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	Frontier.decorate(move_button,"select","FrontierUtility")
	move_button.pressed.connect(func():
		move_requested.emit(selected_index))
	move_row.add_child(move_button)
	cancel_move_button = Button.new()
	cancel_move_button.text = "Stop move"
	cancel_move_button.custom_minimum_size.y = 56
	cancel_move_button.pressed.connect(func():
		if colony != null and selected_index < colony.colonists.size():
			colony.cancel_move(colony.colonists[selected_index].id)
			refresh())
	move_row.add_child(cancel_move_button)
	locate_button = Button.new()
	locate_button.text = "Locate colonist"
	locate_button.custom_minimum_size.y = 56
	Frontier.decorate(locate_button,"colonist","FrontierUtility")
	locate_button.pressed.connect(func(): locate_requested.emit(selected_index))
	contents.add_child(locate_button)
	var needs_panel := PanelContainer.new()
	needs_panel.add_theme_stylebox_override("panel", Frontier.skin("panel_inset"))
	contents.add_child(needs_panel)
	var needs := VBoxContainer.new()
	needs_panel.add_child(needs)
	var needs_title := Label.new()
	needs_title.text = "WELLBEING"
	needs_title.add_theme_font_size_override("font_size", 16)
	needs_title.add_theme_color_override("font_color", Frontier.MUTED)
	needs.add_child(needs_title)
	for key in NEEDS:
		_add_need(needs, key)
	contents = work_page
	var job_label := Label.new()
	job_label.text = "ASSIGNED JOB"
	job_label.add_theme_color_override("font_color", Frontier.MUTED)
	job_label.add_theme_font_size_override("font_size", 16)
	contents.add_child(job_label)
	role_selector = OptionButton.new()
	role_selector.custom_minimum_size.y = 56
	role_selector.add_theme_stylebox_override("normal", Frontier.skin("dropdown_normal"))
	role_selector.add_theme_stylebox_override("hover", Frontier.skin("button_neutral_hover"))
	role_selector.add_theme_stylebox_override("pressed", Frontier.skin("dropdown_open"))
	role_selector.add_theme_stylebox_override("disabled", Frontier.skin("button_neutral_disabled"))
	role_selector.add_theme_stylebox_override("focus", Frontier.skin("focus_overlay", Vector4.ZERO))
	role_selector.add_theme_icon_override("arrow", Frontier.COMPACT_ARROW)
	role_selector.add_theme_constant_override("icon_max_width", 24)
	role_selector.add_theme_color_override("font_color", Frontier.CREAM)
	role_selector.add_theme_color_override("font_hover_color", Frontier.INK)
	role_selector.add_theme_color_override("font_pressed_color", Frontier.CREAM)
	role_selector.get_popup().theme = theme
	role_selector.add_icon_item(Frontier.icon("mine"), "Miner",0)
	role_selector.add_icon_item(Frontier.icon("woodcut"), "Timber (Woodcutter)",1)
	role_selector.add_icon_item(Frontier.icon("haul"), "Hauler",2)
	role_selector.add_icon_item(Frontier.icon("build"), "Builder",3)
	role_selector.add_icon_item(Frontier.icon("farm"), "Farmer",4)
	for role in Defenders.ROLES:
		role_selector.add_item(role)
	role_selector.add_item("Medic")
	role_selector.item_selected.connect(select_role)
	contents.add_child(role_selector)
	role_description = Label.new()
	role_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	role_description.add_theme_color_override("font_color", Frontier.MUTED)
	contents.add_child(role_description)
	zone_label = Label.new()
	zone_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contents.add_child(zone_label)
	zone_selector = OptionButton.new()
	zone_selector.custom_minimum_size.y = 56
	for radius in [0,8,16,32]:
		zone_selector.add_item("Unrestricted" if radius == 0 else "Set zone ±%d blocks here" % radius,radius)
	zone_selector.item_selected.connect(func(index: int):
		if colony != null and selected_index < colony.colonists.size():
			if colony.set_worker_zone(colony.colonists[selected_index].id,zone_selector.get_item_id(index)):
				settings_changed.emit(selected_index)
			refresh())
	contents.add_child(zone_selector)
	var recenter := Button.new()
	recenter.text = "Recenter zone at colonist"
	recenter.custom_minimum_size.y = 56
	recenter.pressed.connect(func():
		if colony != null and selected_index < colony.colonists.size():
			var worker = colony.colonists[selected_index]
			if worker.work_zone_radius > 0 and colony.set_worker_zone(worker.id,worker.work_zone_radius):
				settings_changed.emit(selected_index)
			refresh())
	contents.add_child(recenter)
	shift_selector = OptionButton.new()
	shift_selector.custom_minimum_size.y = 56
	shift_selector.add_item("Day work / night rest",0)
	shift_selector.add_item("Night work / day rest",1)
	shift_selector.item_selected.connect(func(index: int):
		if colony != null and selected_index < colony.colonists.size():
			var worker = colony.colonists[selected_index]
			if colony.set_worker_shift(worker.id,"night" if index == 1 else "day"):
				settings_changed.emit(selected_index)
			refresh())
	contents.add_child(shift_selector)
	contents = tools_page
	var tool_label := Label.new()
	tool_label.text = "PRIMARY TOOL"
	tool_label.add_theme_color_override("font_color", Frontier.MUTED)
	contents.add_child(tool_label)
	tool_selector = OptionButton.new()
	tool_selector.custom_minimum_size.y = 56
	for tool in Tools.IDS: tool_selector.add_item(Tools.label(tool),tool+1)
	tool_selector.item_selected.connect(select_tool)
	contents.add_child(tool_selector)
	tool_description = Label.new()
	tool_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tool_description.add_theme_color_override("font_color", Frontier.MUTED)
	contents.add_child(tool_description)
	repair_wood_button = Button.new()
	repair_wood_button.text = "Repair Wood tool (2 Wood)"
	repair_wood_button.custom_minimum_size.y = 56
	Frontier.decorate(repair_wood_button,"build","FrontierUtility")
	repair_wood_button.pressed.connect(_repair_wood_tool)
	contents.add_child(repair_wood_button)
	enhancement_status = Label.new()
	enhancement_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contents.add_child(enhancement_status)
	enhance_tool_button = Button.new()
	enhance_tool_button.custom_minimum_size.y = 56
	Frontier.decorate(enhance_tool_button,"build","FrontierUtility")
	enhance_tool_button.pressed.connect(_enhance_tool)
	contents.add_child(enhance_tool_button)
	defender_tier_button = Button.new()
	defender_tier_button.custom_minimum_size.y = 56
	Frontier.decorate(defender_tier_button,"build","FrontierUtility")
	defender_tier_button.pressed.connect(_upgrade_defender_tier)
	contents.add_child(defender_tier_button)
	maintenance_toggle = CheckButton.new()
	maintenance_toggle.text = "Auto repair / replace tools"
	maintenance_toggle.custom_minimum_size.y = 56
	maintenance_toggle.toggled.connect(func(enabled: bool):
		if colony == null or selected_index >= colony.colonists.size(): return
		colony.colonists[selected_index].auto_maintain = enabled
		settings_changed.emit(selected_index))
	contents.add_child(maintenance_toggle)
	contents = identity_page
	var progression_title := Label.new()
	progression_title.text = "Skills & attributes"
	progression_title.add_theme_font_size_override("font_size",20)
	contents.add_child(progression_title)
	mastery_label = Label.new()
	mastery_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contents.add_child(mastery_label)
	attributes_label = Label.new()
	attributes_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contents.add_child(attributes_label)
	contents = bag_page
	bag_status = Label.new()
	bag_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contents.add_child(bag_status)
	bag_upgrade_button = Button.new()
	bag_upgrade_button.custom_minimum_size.y = 56
	Frontier.decorate(bag_upgrade_button,"build","FrontierUtility")
	bag_upgrade_button.pressed.connect(_upgrade_bag)
	contents.add_child(bag_upgrade_button)
	bag_material_button = Button.new()
	bag_material_button.custom_minimum_size.y = 56
	Frontier.decorate(bag_material_button,"build","FrontierUtility")
	bag_material_button.pressed.connect(_upgrade_bag_material)
	contents.add_child(bag_material_button)
	MobileScroll.allow_swipe_from_rows(profile_tabs)
	Frontier.Feedback.bind_tree(self)
	refresh()

func _profile_page(page_name: String) -> VBoxContainer:
	var scroll := MobileScroll.new()
	scroll.name = page_name
	profile_tabs.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation",6)
	scroll.add_child(content)
	return content

func _add_need(parent: VBoxContainer, key: String) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var symbol := TextureRect.new()
	var icon_id: String = {"hunger": "food", "thirst": "water"}.get(key, key)
	symbol.texture = Frontier.icon(icon_id)
	symbol.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	symbol.custom_minimum_size = Vector2(24,24)
	symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(symbol)
	var label := Label.new()
	label.text = key.capitalize()
	label.custom_minimum_size.x = 88
	row.add_child(label)
	var bar := ProgressBar.new()
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(80,14)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", Frontier.skin("bar_track", Vector4.ZERO))
	var fill_id := "fill_progress" if key == "happiness" else "fill_" + key
	bar.add_theme_stylebox_override("fill", Frontier.skin(fill_id, Vector4.ZERO))
	row.add_child(bar)
	var number := Label.new()
	number.custom_minimum_size.x = 46
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(number)
	needs_bars[key] = bar
	needs_values[key] = number

func bind_colony(value: Colony, index: int) -> void:
	colony = value
	selected_index = clampi(index,0,maxi(0,colony.colonists.size()-1))
	_sync_name_editor()
	refresh()

func change_colonist(delta: int) -> void:
	if colony == null or colony.colonists.is_empty():
		return
	selected_index = posmod(selected_index+delta,colony.colonists.size())
	_sync_name_editor()
	refresh()
	colonist_selected.emit(selected_index)

func _sync_name_editor() -> void:
	if name_edit == null or colony == null or colony.colonists.is_empty():
		return
	name_edit.text = colony.colonists[selected_index].display_name
	name_feedback.hide()

func suggest_name() -> void:
	if colony == null or colony.colonists.is_empty():
		return
	var excluded: Array[String] = []
	for c in colony.colonists:
		excluded.append(c.display_name)
	excluded.append(name_edit.text)
	var suggestion := Names.suggestion(excluded)
	if not suggestion.is_empty():
		name_edit.text = suggestion
		set_name_feedback("Tap Rename to apply.")

func set_name_feedback(message: String) -> void:
	name_feedback.text = message
	name_feedback.show()

func _submit_name(_text: String) -> void:
	_apply_name()

func _apply_name() -> void:
	rename_selected(name_edit.text)

func rename_selected(proposed: String) -> bool:
	if colony == null or selected_index < 0 or selected_index >= colony.colonists.size():
		return false
	if not colony.rename_colonist(colony.colonists[selected_index].id,proposed):
		set_name_feedback("Enter a valid name (1–24 characters).")
		return false
	name_edit.text = colony.colonists[selected_index].display_name
	set_name_feedback("Name updated.")
	refresh()
	name_changed.emit(selected_index)
	return true

func select_role(index: int) -> void:
	if colony == null or selected_index >= colony.colonists.size() or index < 0 or index >= ROLE_IDS.size():
		refresh()
		return
	var worker = colony.colonists[selected_index]
	if colony.set_role(worker.id,ROLE_IDS[index]):
		job_changed.emit(selected_index)
	refresh()

func _upgrade_bag() -> void:
	if colony == null or selected_index >= colony.colonists.size(): return
	if colony.upgrade_hauling_bag(colony.colonists[selected_index].id):
		tool_changed.emit(selected_index)
	refresh()

func _upgrade_bag_material() -> void:
	if colony == null or selected_index >= colony.colonists.size(): return
	if colony.upgrade_bag_material(colony.colonists[selected_index].id):
		tool_changed.emit(selected_index)
	refresh()

func _upgrade_defender_tier() -> void:
	if colony == null or selected_index >= colony.colonists.size(): return
	if colony.upgrade_defender(colony.colonists[selected_index].id,true):
		tool_changed.emit(selected_index)
	refresh()

func _enhance_tool() -> void:
	if colony == null or selected_index >= colony.colonists.size(): return
	var worker = colony.colonists[selected_index]
	var changed := colony.upgrade_defender(worker.id,false) if worker.job_role in Defenders.ROLES else colony.enhance_tool(worker.id)
	if changed:
		tool_changed.emit(selected_index)
	refresh()

func _repair_wood_tool() -> void:
	if colony == null or selected_index >= colony.colonists.size(): return
	if colony.repair_wood_tool(colony.colonists[selected_index].id):
		tool_changed.emit(selected_index)
	refresh()

func select_tool(index: int) -> void:
	if colony == null or selected_index >= colony.colonists.size() or index < 0 or index >= Tools.IDS.size(): return
	if colony.set_tool(colony.colonists[selected_index].id,Tools.IDS[index]):
		tool_changed.emit(selected_index)
	refresh()

func refresh() -> void:
	if name_label == null or colony == null or colony.colonists.is_empty() or selected_index >= colony.colonists.size():
		return
	var worker = colony.colonists[selected_index]
	name_label.text = worker.display_name
	status_label.text = "%s  •  %d / %d\nPosition: %s" % [colony.worker_status(worker), selected_index+1, colony.colonists.size(),str(worker.position)]
	locate_button.disabled = worker.health <= 0.0
	var progress: float = colony.worker_progress(worker)
	work_bar.visible = progress >= 0.0
	work_bar.value = maxf(0.0,progress)*100.0
	interruption_label.visible = not worker.last_interrupted.is_empty()
	if interruption_label.visible:
		interruption_label.text = "Last interrupted: %s %s — %s. Pending jobs can be retried." % [str(worker.last_interrupted.get("kind","")),str(worker.last_interrupted.get("target","")),str(worker.last_interrupted.get("reason",""))]
	move_button.disabled = worker.health <= 0.0 or colony.logistics.has_job(worker.id) or colony.logistics.carried.has(worker.id)
	cancel_move_button.visible = colony.manual_moves.has(worker.id)
	zone_label.text = "Work zone: unrestricted" if worker.work_zone_radius == 0 else "Work zone: %s ±%d blocks (next jobs)" % [str(worker.work_zone_center),worker.work_zone_radius]
	var zone_index: int = zone_selector.get_item_index(worker.work_zone_radius)
	if zone_index >= 0: zone_selector.select(zone_index)
	zone_selector.disabled = worker.health <= 0.0
	shift_selector.select(1 if worker.work_shift == "night" else 0)
	shift_selector.disabled = worker.health <= 0.0
	for key in NEEDS:
		var value := clampf(float(worker.get(key)),0.0,100.0)
		needs_bars[key].value = value
		needs_values[key].text = "%d%%" % roundi(value)
		var urgent := value >= 75.0 if key in ["hunger","thirst"] else value <= 25.0
		needs_values[key].add_theme_color_override("font_color", Color("ef9b77") if urgent else Frontier.CREAM)
	var index := ROLE_IDS.find(worker.job_role)
	if index >= 0 and role_selector.selected != index:
		role_selector.select(index)
	var tool_index := Tools.IDS.find(worker.tool_id)
	if tool_index >= 0 and tool_selector.selected != tool_index: tool_selector.select(tool_index)
	for paid_id in Tools.PAID_IDS:
		var paid_index := Tools.IDS.find(paid_id)
		var item := Tools.material(paid_id)
		var stock := colony.logistics.available_units(item)
		var owned: bool = Tools.material(worker.tool_id) == item
		tool_selector.set_item_disabled(paid_index,worker.tool_id != paid_id and (worker.health <= 0.0 or (not owned and stock < Tools.cost(paid_id))))
		tool_selector.set_item_text(paid_index,Tools.label(paid_id) + (" — owned" if owned else " — %d available" % stock))
	bag_status.visible = worker.job_role == "Hauler"
	bag_upgrade_button.visible = bag_status.visible
	bag_material_button.visible = bag_status.visible
	bag_status.text = "%s bag +%d / +%d • %d units per material trip" % [Colonist.BAG_LABELS[worker.bag_tier],worker.bag_rank,Colonist.BAG_MAX_RANK,worker.hauling_capacity()]
	bag_upgrade_button.text = "Enhance bag (%d %s)" % [Colonist.BAG_RANK_COST_WOOD,Resources.display_name(worker.bag_material())] if worker.bag_rank < Colonist.BAG_MAX_RANK else "Bag fully enhanced"
	var rank_issue: String = colony.bag_upgrade_issue(worker)
	bag_upgrade_button.disabled = not rank_issue.is_empty()
	bag_upgrade_button.tooltip_text = rank_issue
	var tier_issue: String = colony.bag_upgrade_issue(worker,true)
	bag_material_button.disabled = not tier_issue.is_empty()
	bag_material_button.tooltip_text = tier_issue
	bag_material_button.text = "Upgrade to %s (%d %s)" % [Colonist.BAG_LABELS[worker.bag_tier+1],Colonist.BAG_TIER_COST,Resources.display_name(worker.next_bag_material())] if worker.bag_tier < Colonist.BAG_MAX_TIER else "Highest bag material tier"
	var skills := PackedStringArray()
	for skill in Colonist.SKILLS:
		var level: int = worker.skill_level(skill)
		var xp: int = int(worker.skill_xp.get(skill,0))
		skills.append("%s  Lv %d · %s · %d jobs" % [skill,level,"MAX" if level >= Colonist.MAX_LEVEL else "%d/%d XP" % [xp%Colonist.XP_PER_LEVEL,Colonist.XP_PER_LEVEL],int(worker.completed_jobs.get(skill,0))])
	mastery_label.text = "\n".join(skills)
	var stats := PackedStringArray(["Trait: "+Colonist.TRAITS[worker.trait_index()]])
	for key in Colonist.ATTRIBUTES: stats.append("%s %d" % [key,worker.attribute(key)])
	attributes_label.text = " | ".join(stats)+"\nMaintenance uses available materials at main depot."
	var contacts := PackedStringArray()
	for other in colony.colonists:
		if other.id != worker.id and worker.familiarity_with(other.id) > 0:
			contacts.append("%s %d/100" % [other.display_name,worker.familiarity_with(other.id)])
	attributes_label.text += "\nFamiliarity (nearby rest/idle): "+(" | ".join(contacts) if not contacts.is_empty() else "No recorded contacts")
	maintenance_toggle.set_pressed_no_signal(worker.auto_maintain)
	maintenance_toggle.disabled = not worker.progression_enabled or worker.health <= 0.0
	var effective: int = worker.effective_tool()
	var maximum := Tools.max_durability(effective)
	var enhancement: int = worker.enhancement_rank()
	var enhance_material := Tools.enhancement_material(effective)
	var issue := colony.tool_enhancement_issue(worker)
	enhancement_status.visible = enhance_material != 0
	enhance_tool_button.visible = enhancement_status.visible
	enhancement_status.text = "Enhancement +%d / +%d • %.1f%% shorter work time" % [enhancement,Tools.MAX_ENHANCEMENT,100.0*(1.0-Tools.enhancement_multiplier(enhancement))]
	if worker.durability() <= 0: enhancement_status.text += " (inactive while worn)"
	if not issue.is_empty(): enhancement_status.text += "\n"+issue
	enhance_tool_button.disabled = not issue.is_empty()
	enhance_tool_button.text = "Enhance +%d (%d %s)" % [enhancement+1,Tools.enhancement_cost(enhancement),Resources.display_name(enhance_material)] if enhancement < Tools.MAX_ENHANCEMENT else "Fully enhanced"
	repair_wood_button.visible = Tools.is_wood(effective)
	repair_wood_button.disabled = worker.health <= 0.0 or worker.wood_remaining >= Tools.WOOD_DURABILITY or colony.logistics.available_units(Resources.WOOD) < Tools.WOOD_REPAIR_COST
	if worker.tool_id == Tools.AUTO:
		tool_description.text = "Role starter: " + Tools.label(effective if worker.tiered_equipment else Tools.default_for_role(worker.job_role)) + ". Free starter equipment."
	else:
		match worker.tool_id:
			Tools.PICKAXE: tool_description.text = "Mines ore; digs ordinary terrain more slowly. Cannot build or chop."
			Tools.WOOD_PICKAXE, Tools.WOOD_AXE, Tools.WOOD_MALLET: tool_description.text = "Wood starter tier. Repair with 2 Wood; worn tools work more slowly."
			Tools.STONE_PICKAXE, Tools.STONE_AXE, Tools.STONE_MALLET: tool_description.text = "Stone tier: 1.0 base work duration. Paid variants retain wear on exchange."
			Tools.COPPER_PICKAXE: tool_description.text = "Copper mining tier: 0.75 base work duration. Exchange retains wear; salvage is proportional."
			Tools.COPPER_AXE: tool_description.text = "25% shorter tree-cutting duration. Cannot mine or build. Copper variants exchange freely; salvage depends on remaining wear."
			Tools.COPPER_MALLET: tool_description.text = "25% shorter building, digging and workshop work duration. Cannot mine ore or chop. Copper variants exchange freely; salvage depends on remaining wear."
			Tools.AXE: tool_description.text = "Cuts trees. Cannot mine or build."
			Tools.MALLET: tool_description.text = "Builds and clears common blocks. Cannot mine ore or chop."
			_: tool_description.text = "Hauling needs no tool. Equip a suitable tool for other jobs."
	if effective in Tools.ADVANCED_IDS:
		tool_description.text = "%s • %.0f%% base work time. Paid replacement; salvage depends on wear." % [Tools.asset_id(effective).replace("_"," ").capitalize(),Tools.duration_multiplier(effective,"ore" if Tools.base_tool(effective) == Tools.PICKAXE else ("chop" if Tools.base_tool(effective) == Tools.AXE else "build"))*100.0]
	if maximum > 0:
		tool_description.text += "\nDurability: %d / %d" % [worker.durability(),maximum]
		if worker.durability() <= maximum*0.2: tool_description.text += " — low durability"
	var defender: bool = worker.job_role in Defenders.ROLES
	tool_selector.visible = not defender and worker.job_role != "Medic"
	tool_description.visible = tool_selector.visible
	maintenance_toggle.visible = tool_selector.visible
	defender_tier_button.visible = defender
	enhance_tool_button.tooltip_text = ""
	if defender:
		repair_wood_button.hide()
		enhancement_status.show()
		enhance_tool_button.show()
		var tier: int = worker.defender_tier
		var rank: int = worker.defender_rank
		role_description.text = ["Carries a sword and shield.","Carries a sword.","Carries a bow."][Defenders.ROLES.find(worker.job_role)]
		enhancement_status.text = "%s loadout +%d / +%d" % [Defenders.TIERS[tier],rank,Tools.MAX_ENHANCEMENT]
		var rank_issue_text := colony.defender_upgrade_issue(worker,false)
		enhance_tool_button.disabled = not rank_issue_text.is_empty()
		enhance_tool_button.tooltip_text = rank_issue_text
		enhance_tool_button.text = "Enhance +%d (%d %s)" % [rank+1,Defenders.purchase_cost(rank,false),Resources.display_name(Defenders.purchase_material(tier,false))] if rank < Tools.MAX_ENHANCEMENT else "Fully enhanced"
		var tier_issue_text := colony.defender_upgrade_issue(worker,true)
		defender_tier_button.disabled = not tier_issue_text.is_empty()
		defender_tier_button.tooltip_text = tier_issue_text
		if rank_issue_text == "Insufficient available materials" or tier_issue_text == "Insufficient available materials":
			enhancement_status.text += "\nCheck available stockpile materials for upgrades."
		defender_tier_button.text = "Upgrade to %s (%d %s)" % [Defenders.TIERS[tier+1],Defenders.TIER_COST,Resources.display_name(Defenders.purchase_material(tier,true))] if tier+1 < Defenders.TIERS.size() else "Highest equipment tier"
		return
	if worker.job_role == "Medic":
		repair_wood_button.hide()
		enhancement_status.hide()
		enhance_tool_button.hide()
		role_description.text = "Treats nearby injured colonists when they are within reach."
		return
	match worker.job_role:
		"Miner": role_description.text = "Breaks marked terrain and searches nearby for reachable ore."
		"Woodcutter": role_description.text = "Searches nearby for trees and cuts them for wood."
		"Hauler": role_description.text = "Collects and delivers reachable resource drops."
		"Builder": role_description.text = "Digs marked terrain and builds queued dirt blocks using stored dirt."
		"Farmer": role_description.text = "Tends crops first. When enabled, idle Farmers bring nearby hares to the farm."
		_: role_description.text = "Job is not available in this profile yet."
