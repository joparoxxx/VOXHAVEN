extends PanelContainer
const MobileScroll = preload("res://world/mobile_scroll.gd")
## In-world navigation and order review share the same edge sheet.
const Frontier = preload("res://assets/ui/frontier/frontier_theme.gd")

signal command_requested(command: String)
signal back_requested

const PAGES := {
	"Work": [
		["Mine", "mine", "mine_area"], ["Chop trees", "wood", "timber"],
		["Farm", "farm", "farm"], ["Collect water", "water", "water"],
		["Inspect", "inspect", "inspect"], ["Work orders", "checklist", "orders"],
		["Cancel an order", "cancel_order", "cancel"], ["Select area", "select", "select"],
	],
	"Build": [
		["Shelter", "house", "shelter"], ["Place block on a face", "place", "place_block"],
		["Place area", "select", "place_area"],
		["Building catalog", "build", "catalog"], ["Stockpile", "stockpile", "stockpile"],
		["Workshop", "crafting", "production"], ["Place water", "water", "place_water"],
	],
	"Colony": [
		["People", "colonist", "people"], ["Needs", "health", "needs"],
		["Work orders", "checklist", "orders"], ["Haven", "haven", "haven"],
		["Overview", "house", "overview"], ["Quest Journal", "checklist", "quest_journal"],
		["Schedule", "clock", "schedule"],
		["Events & alerts", "warning", "alerts"], ["Farming & animals", "farm", "farm_animals"],
	],
	"Stock": [
		["Inventory", "inventory", "inventory"], ["Storage settings", "settings", "storage"],
		["Workshop", "crafting", "production"], ["Equipment", "equipment", "equipment"],
		["Research", "research", "research"], ["Exploration & trade", "map", "trade"],
	],
	"Menu": [
		["Save world", "save", "save"], ["Camera", "camera", "Camera"],
		["Graphics settings", "settings", "graphics"], ["Performance stats", "info", "stats"],
		["How to play", "help", "help"], ["Land claims", "map", "Land claims"],
		["New world (backup)", "new_world", "new"],
	],
	"Camera": [
		["Reset camera", "camera", "camera_reset"], ["Center on colony", "house", "center"],
		["Camera speed", "fast_forward", "camera_speed"], ["Set camera pivot", "select", "pivot"],
		["Underground layer", "depth", "layer"],
		["First person", "colonist", "observer_start"], ["Exit first person", "back", "observer_stop"],
	],
	"Land claims": [
		["Claim current chunk", "map", "claim"], ["Unclaim current chunk", "map", "unclaim"],
		["Toggle claim borders", "options", "claim_borders"],
	],
}

const PROMPTS := {
	"Work": "Choose a task, then select its location on the map.",
	"Build": "Choose what to build, then review the placement on the map.",
}

var page := ""
var context: VBoxContainer
var detail: Label
var _title: Label
var _hint: Label
var _items: GridContainer
var _scroll: ScrollContainer

static func surface(fill: Color, inset: float = 8.0) -> StyleBoxFlat:
	var skin := StyleBoxFlat.new()
	skin.bg_color = fill
	skin.border_color = Color("#48594b")
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(9)
	skin.content_margin_left = inset
	skin.content_margin_right = inset
	skin.content_margin_top = inset
	skin.content_margin_bottom = inset
	return skin

static func compact_button(button: Button, minimum: Vector2) -> void:
	button.custom_minimum_size = minimum
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_constant_override("icon_max_width", 22)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var base := button.get_theme_stylebox(state)
		if base == null: continue
		var skin := base.duplicate() as StyleBox
		skin.content_margin_left = 5.0
		skin.content_margin_right = 5.0
		skin.content_margin_top = 3.0
		skin.content_margin_bottom = 3.0
		button.add_theme_stylebox_override(state, skin)

static func apply_theme(skin: Theme) -> void:
	var dark := Color("#202823")
	var well := Color("#2a342c")
	var active := Color("#c9e0aa")
	var ink := Color("#202719")
	for type in ["Button", "MenuButton", "FrontierTool", "FrontierCamera", "FrontierUtility", "FrontierPrimary"]:
		skin.set_stylebox("normal", type, surface(active if type == "FrontierPrimary" else well))
		skin.set_stylebox("hover", type, surface(Color("#d6e9bb") if type == "FrontierPrimary" else Color("#3b4b3e")))
		skin.set_stylebox("pressed", type, surface(active))
		skin.set_color("font_pressed_color", type, ink)
		if type == "FrontierPrimary":
			skin.set_color("font_color", type, ink)
			skin.set_color("font_hover_color", type, ink)
	skin.set_stylebox("panel", "AcceptDialog", surface(dark,12.0))
	skin.set_stylebox("panel", "PopupMenu", surface(dark))
	skin.set_stylebox("panel", "PanelContainer", surface(dark))
	skin.set_color("font_color", "Label", Color("#f3f5eb"))

func _ready() -> void:
	add_theme_stylebox_override("panel", surface(Color("#202823")))
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	add_child(layout)
	var header := HBoxContainer.new()
	layout.add_child(header)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 23)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	var back := Button.new()
	back.text = "Back to map"
	back.custom_minimum_size.y = 48
	back.pressed.connect(func(): back_requested.emit())
	header.add_child(back)

	_scroll = MobileScroll.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.follow_focus = true
	layout.add_child(_scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(body)
	_hint = Label.new()
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_hint)
	_items = GridContainer.new()
	_items.columns = 2
	body.add_child(_items)
	context = VBoxContainer.new()
	body.add_child(context)
	detail = Label.new()
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	context.add_child(detail)
	hide()

func fit(bounds: Vector2, margins: Vector4) -> void:
	var width := minf(392.0, bounds.x - margins.x - margins.z)
	var top := margins.y + 70.0
	var height := maxf(112.0, bounds.y - top - margins.w - 78.0)
	# Clear the content-driven minimum after switches between toolbar pages and reviews.
	size = Vector2(width, height)
	position = Vector2(bounds.x - margins.z - width, top)

func open_page(destination: String, debug_available: bool) -> void:
	page = destination
	_title.text = destination
	_hint.text = PROMPTS.get(destination, "")
	_hint.visible = not _hint.text.is_empty()
	for item in _items.get_children():
		_items.remove_child(item)
		item.queue_free()
	var commands: Array = PAGES[destination].duplicate()
	if destination == "Menu" and debug_available:
		commands.append(["Debug sandbox", "settings", "debug"])
	for row in commands:
		var button := Button.new()
		button.text = row[0]
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.tooltip_text = row[0]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		Frontier.decorate(button, row[1])
		MobileScroll.allow_swipe_from(button)
		button.pressed.connect(func(): command_requested.emit(row[2]))
		_items.add_child(button)
	context.hide()
	_items.show()
	_scroll.scroll_vertical = 0
	show()

func review(caption: String, message: String) -> void:
	if page != "Review":
		_scroll.scroll_vertical = 0
	page = "Review"
	_title.text = caption
	if detail.text != message: detail.text = message
	_items.hide()
	_hint.hide()
	context.show()
	show()

func close() -> void:
	page = ""
	hide()
