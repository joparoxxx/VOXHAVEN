extends AcceptDialog
## Job selection uses existing stable save IDs; unfinished roles stay disabled.
const Colony = preload("res://colony/colony_simulation.gd")
const Frontier = preload("res://assets/ui/frontier/frontier_theme.gd")
const NEEDS := ["health", "stamina", "hunger", "thirst", "happiness"]
const ROLE_IDS := ["Miner","Woodcutter","Hauler","Builder"]
signal colonist_selected(index: int)
signal job_changed(index: int)

var colony: Colony
var selected_index := 0
var name_label: Label
var status_label: Label
var role_selector: OptionButton
var role_description: Label
var needs_bars: Dictionary = {}
var needs_values: Dictionary = {}
var portrait: TextureRect

func _ready() -> void:
	title = "Colonist Profile"
	ok_button_text = "Close"
	if theme == null:
		theme = Frontier.make_theme()
	Frontier.decorate(get_ok_button(), "close")
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(350,310)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var contents := VBoxContainer.new()
	contents.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	contents.add_theme_constant_override("separation", 8)
	contents.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scroll.add_child(contents)
	var navigation := HBoxContainer.new()
	contents.add_child(navigation)
	var previous := Button.new()
	previous.tooltip_text = "Previous colonist"
	Frontier.decorate(previous, "chevron_left", "FrontierUtility")
	previous.custom_minimum_size = Vector2(52,48)
	navigation.add_child(previous)
	previous.pressed.connect(change_colonist.bind(-1))
	portrait = TextureRect.new()
	portrait.texture = Frontier.icon("colonist")
	portrait.custom_minimum_size = Vector2(32,32)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	navigation.add_child(portrait)
	name_label = Label.new()
	name_label.add_theme_font_size_override("font_size", 22)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	navigation.add_child(name_label)
	var next := Button.new()
	next.tooltip_text = "Next colonist"
	Frontier.decorate(next, "chevron_right", "FrontierUtility")
	next.custom_minimum_size = Vector2(52,48)
	navigation.add_child(next)
	next.pressed.connect(change_colonist.bind(1))
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", Frontier.MUTED)
	contents.add_child(status_label)
	var needs_panel := PanelContainer.new()
	needs_panel.add_theme_stylebox_override("panel", Frontier.skin("panel_inset"))
	contents.add_child(needs_panel)
	var needs := VBoxContainer.new()
	needs_panel.add_child(needs)
	var needs_title := Label.new()
	needs_title.text = "WELLBEING"
	needs_title.add_theme_font_size_override("font_size", 15)
	needs_title.add_theme_color_override("font_color", Frontier.MUTED)
	needs.add_child(needs_title)
	for key in NEEDS:
		_add_need(needs, key)
	var job_label := Label.new()
	job_label.text = "ASSIGNED JOB"
	job_label.add_theme_color_override("font_color", Frontier.MUTED)
	job_label.add_theme_font_size_override("font_size", 15)
	contents.add_child(job_label)
	role_selector = OptionButton.new()
	role_selector.custom_minimum_size.y = 48
	role_selector.add_theme_stylebox_override("normal", Frontier.skin("dropdown_normal"))
	role_selector.add_theme_stylebox_override("hover", Frontier.skin("button_neutral_hover"))
	role_selector.add_theme_stylebox_override("pressed", Frontier.skin("dropdown_open"))
	role_selector.add_theme_stylebox_override("disabled", Frontier.skin("button_neutral_disabled"))
	role_selector.add_theme_stylebox_override("focus", Frontier.skin("focus_overlay", Vector4.ZERO))
	role_selector.add_theme_icon_override("arrow", Frontier.icon("chevron_down"))
	role_selector.add_theme_constant_override("icon_max_width", 24)
	role_selector.add_theme_color_override("font_color", Frontier.CREAM)
	role_selector.add_theme_color_override("font_hover_color", Frontier.INK)
	role_selector.add_theme_color_override("font_pressed_color", Frontier.CREAM)
	role_selector.get_popup().theme = theme
	role_selector.add_icon_item(Frontier.icon("mine"), "Miner",0)
	role_selector.add_icon_item(Frontier.icon("woodcut"), "Timber (Woodcutter)",1)
	role_selector.add_icon_item(Frontier.icon("haul"), "Hauler",2)
	role_selector.add_icon_item(Frontier.icon("build"), "Builder",3)
	role_selector.item_selected.connect(select_role)
	contents.add_child(role_selector)
	role_description = Label.new()
	role_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	role_description.add_theme_color_override("font_color", Frontier.MUTED)
	contents.add_child(role_description)
	refresh()

func _add_need(parent: VBoxContainer, key: String) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	var symbol := TextureRect.new()
	var icon_id: String = {"hunger": "food", "thirst": "water"}.get(key, key)
	symbol.texture = Frontier.icon(icon_id)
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
	refresh()

func change_colonist(delta: int) -> void:
	if colony == null or colony.colonists.is_empty():
		return
	selected_index = posmod(selected_index+delta,colony.colonists.size())
	refresh()
	colonist_selected.emit(selected_index)

func select_role(index: int) -> void:
	if colony == null or selected_index >= colony.colonists.size() or index < 0 or index >= ROLE_IDS.size():
		refresh()
		return
	var worker = colony.colonists[selected_index]
	if colony.set_role(worker.id,ROLE_IDS[index]):
		job_changed.emit(selected_index)
	refresh()

func refresh() -> void:
	if name_label == null or colony == null or colony.colonists.is_empty() or selected_index >= colony.colonists.size():
		return
	var worker = colony.colonists[selected_index]
	name_label.text = worker.display_name
	status_label.text = "%s  •  %d / %d" % [worker.activity, selected_index+1, colony.colonists.size()]
	for key in NEEDS:
		var value := clampf(float(worker.get(key)),0.0,100.0)
		needs_bars[key].value = value
		needs_values[key].text = "%d%%" % roundi(value)
		var urgent := value >= 75.0 if key in ["hunger","thirst"] else value <= 25.0
		needs_values[key].add_theme_color_override("font_color", Color("ef9b77") if urgent else Frontier.CREAM)
	var index := ROLE_IDS.find(worker.job_role)
	if index >= 0 and role_selector.selected != index:
		role_selector.select(index)
	match worker.job_role:
		"Miner": role_description.text = "Searches nearby for reachable copper, silver and gold."
		"Woodcutter": role_description.text = "Searches nearby for trees and cuts them for wood."
		"Hauler": role_description.text = "Collects and delivers reachable resource drops."
		"Builder": role_description.text = "Digs marked terrain and builds queued dirt blocks using stored dirt."
		_: role_description.text = "Job is not available in this profile yet."
