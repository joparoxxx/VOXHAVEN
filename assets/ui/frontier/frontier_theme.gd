extends RefCounted
## Frontier: preserved panel atlas plus original high-resolution vector icon atlas.
const Feedback = preload("res://assets/ui/frontier/tap_feedback.gd")
const ATLAS = preload("res://assets/ui/frontier/ui_atlas.png")
const ICON_ATLAS = preload("res://assets/ui/frontier/voxel_icons.svg")
const COMPACT_ARROW = preload("res://assets/ui/frontier/voxel_dropdown.svg")
const ICON_REGIONS := {
	"house": Rect2(0, 0, 128, 128),
	"colonist": Rect2(128, 0, 128, 128),
	"stockpile": Rect2(256, 0, 128, 128),
	"select": Rect2(384, 0, 128, 128),
	"build": Rect2(512, 0, 128, 128),
	"haven": Rect2(640, 0, 128, 128),
	"mine": Rect2(768, 0, 128, 128),
	"place": Rect2(896, 0, 128, 128),
	"confirm": Rect2(0, 128, 128, 128),
	"checklist": Rect2(128, 128, 128, 128),
	"close": Rect2(256, 128, 128, 128),
	"cancel_order": Rect2(384, 128, 128, 128),
	"clear_selection": Rect2(512, 128, 128, 128),
	"back": Rect2(640, 128, 128, 128),
	"settings": Rect2(768, 128, 128, 128),
	"options": Rect2(896, 128, 128, 128),
	"layer": Rect2(0, 256, 128, 128),
	"depth": Rect2(128, 256, 128, 128),
	"height": Rect2(256, 256, 128, 128),
	"population": Rect2(384, 256, 128, 128),
	"wood": Rect2(512, 256, 128, 128),
	"stone": Rect2(640, 256, 128, 128),
	"water": Rect2(768, 256, 128, 128),
	"food": Rect2(896, 256, 128, 128),
	"crafting": Rect2(0, 384, 128, 128),
	"job": Rect2(128, 384, 128, 128),
	"production": Rect2(256, 384, 128, 128),
	"workshop": Rect2(384, 384, 128, 128),
	"furnace": Rect2(512, 384, 128, 128),
	"beacon": Rect2(640, 384, 128, 128),
	"research": Rect2(768, 384, 128, 128),
	"map": Rect2(896, 384, 128, 128),
	"trade": Rect2(0, 512, 128, 128),
	"inventory": Rect2(128, 512, 128, 128),
	"storage": Rect2(256, 512, 128, 128),
	"farm": Rect2(384, 512, 128, 128),
	"animals": Rect2(512, 512, 128, 128),
	"blueprint": Rect2(640, 512, 128, 128),
	"warning": Rect2(768, 512, 128, 128),
	"events": Rect2(896, 512, 128, 128),
	"help": Rect2(0, 640, 128, 128),
	"guide": Rect2(128, 640, 128, 128),
	"save": Rect2(256, 640, 128, 128),
	"clock": Rect2(384, 640, 128, 128),
	"sun": Rect2(512, 640, 128, 128),
	"cloud": Rect2(640, 640, 128, 128),
	"rain": Rect2(768, 640, 128, 128),
	"snow": Rect2(896, 640, 128, 128),
	"wind": Rect2(0, 768, 128, 128),
	"night": Rect2(128, 768, 128, 128),
	"menu": Rect2(256, 768, 128, 128),
	"plus": Rect2(384, 768, 128, 128),
	"minus": Rect2(512, 768, 128, 128),
	"play": Rect2(640, 768, 128, 128),
	"pause": Rect2(768, 768, 128, 128),
	"fast_forward": Rect2(896, 768, 128, 128),
	"chevron_left": Rect2(0, 896, 128, 128),
	"chevron_right": Rect2(128, 896, 128, 128),
	"chevron_down": Rect2(256, 896, 128, 128),
	"info": Rect2(384, 896, 128, 128),
	"health": Rect2(512, 896, 128, 128),
	"stamina": Rect2(640, 896, 128, 128),
	"rest": Rect2(768, 896, 128, 128),
	"happiness": Rect2(896, 896, 128, 128),
	"ore": Rect2(0, 1024, 128, 128),
	"coal": Rect2(128, 1024, 128, 128),
	"grass": Rect2(256, 1024, 128, 128),
	"dirt": Rect2(384, 1024, 128, 128),
	"tree": Rect2(512, 1024, 128, 128),
	"woodcut": Rect2(640, 1024, 128, 128),
	"dig": Rect2(768, 1024, 128, 128),
	"lock": Rect2(896, 1024, 128, 128),
}
const REGIONS := {
	"button_neutral_normal": Rect2(2, 2, 80, 32),
	"square_neutral_normal": Rect2(86, 2, 32, 32),
	"button_neutral_hover": Rect2(122, 2, 80, 32),
	"square_neutral_hover": Rect2(206, 2, 32, 32),
	"button_neutral_pressed": Rect2(242, 2, 80, 32),
	"square_neutral_pressed": Rect2(326, 2, 32, 32),
	"button_neutral_selected": Rect2(362, 2, 80, 32),
	"square_neutral_selected": Rect2(446, 2, 32, 32),
	"button_neutral_disabled": Rect2(2, 38, 80, 32),
	"square_neutral_disabled": Rect2(86, 38, 32, 32),
	"button_neutral_focus": Rect2(122, 38, 80, 32),
	"square_neutral_focus": Rect2(206, 38, 32, 32),
	"button_primary_normal": Rect2(242, 38, 80, 32),
	"square_primary_normal": Rect2(326, 38, 32, 32),
	"button_primary_hover": Rect2(362, 38, 80, 32),
	"square_primary_hover": Rect2(446, 38, 32, 32),
	"button_primary_pressed": Rect2(2, 74, 80, 32),
	"square_primary_pressed": Rect2(86, 74, 32, 32),
	"button_primary_selected": Rect2(122, 74, 80, 32),
	"square_primary_selected": Rect2(206, 74, 32, 32),
	"button_primary_disabled": Rect2(242, 74, 80, 32),
	"square_primary_disabled": Rect2(326, 74, 32, 32),
	"button_primary_focus": Rect2(362, 74, 80, 32),
	"square_primary_focus": Rect2(446, 74, 32, 32),
	"button_danger_normal": Rect2(2, 110, 80, 32),
	"square_danger_normal": Rect2(86, 110, 32, 32),
	"button_danger_hover": Rect2(122, 110, 80, 32),
	"square_danger_hover": Rect2(206, 110, 32, 32),
	"button_danger_pressed": Rect2(242, 110, 80, 32),
	"square_danger_pressed": Rect2(326, 110, 32, 32),
	"button_danger_selected": Rect2(362, 110, 80, 32),
	"square_danger_selected": Rect2(446, 110, 32, 32),
	"button_danger_disabled": Rect2(2, 146, 80, 32),
	"square_danger_disabled": Rect2(86, 146, 32, 32),
	"button_danger_focus": Rect2(122, 146, 80, 32),
	"square_danger_focus": Rect2(206, 146, 32, 32),
	"button_utility_normal": Rect2(242, 146, 80, 32),
	"square_utility_normal": Rect2(326, 146, 32, 32),
	"button_utility_hover": Rect2(362, 146, 80, 32),
	"square_utility_hover": Rect2(446, 146, 32, 32),
	"button_utility_pressed": Rect2(2, 182, 80, 32),
	"square_utility_pressed": Rect2(86, 182, 32, 32),
	"button_utility_selected": Rect2(122, 182, 80, 32),
	"square_utility_selected": Rect2(206, 182, 32, 32),
	"button_utility_disabled": Rect2(242, 182, 80, 32),
	"square_utility_disabled": Rect2(326, 182, 32, 32),
	"button_utility_focus": Rect2(362, 182, 80, 32),
	"square_utility_focus": Rect2(446, 182, 32, 32),
	"panel": Rect2(2, 218, 64, 48),
	"panel_inset": Rect2(70, 218, 64, 48),
	"panel_header": Rect2(138, 218, 64, 48),
	"tooltip": Rect2(206, 218, 64, 48),
	"dialog": Rect2(274, 218, 64, 48),
	"toast": Rect2(342, 218, 64, 48),
	"panel_warning": Rect2(410, 218, 64, 48),
	"panel_error": Rect2(2, 270, 64, 48),
	"border_selection": Rect2(70, 270, 32, 32),
	"border_valid": Rect2(106, 270, 32, 32),
	"border_invalid": Rect2(142, 270, 32, 32),
	"border_focus": Rect2(178, 270, 32, 32),
	"border_queued": Rect2(214, 270, 32, 32),
	"slot_empty": Rect2(250, 270, 40, 40),
	"slot_hover": Rect2(294, 270, 40, 40),
	"slot_selected": Rect2(338, 270, 40, 40),
	"slot_locked": Rect2(382, 270, 40, 40),
	"slot_invalid": Rect2(426, 270, 40, 40),
	"slot_occupied": Rect2(470, 270, 40, 40),
	"fill_health": Rect2(2, 322, 24, 8),
	"fill_hunger": Rect2(30, 322, 24, 8),
	"fill_thirst": Rect2(58, 322, 24, 8),
	"fill_stamina": Rect2(86, 322, 24, 8),
	"fill_experience": Rect2(114, 322, 24, 8),
	"fill_progress": Rect2(142, 322, 24, 8),
	"fill_capacity": Rect2(170, 322, 24, 8),
	"bar_track": Rect2(198, 322, 64, 12),
	"slider_track": Rect2(266, 322, 64, 8),
	"scroll_track": Rect2(334, 322, 8, 64),
	"scroll_thumb": Rect2(346, 322, 8, 24),
	"slider_thumb": Rect2(358, 322, 14, 20),
	"tab_normal": Rect2(376, 322, 48, 24),
	"tab_selected": Rect2(428, 322, 48, 24),
	"badge": Rect2(480, 322, 24, 18),
	"separator": Rect2(2, 390, 32, 3),
	"toggle_on": Rect2(38, 390, 40, 20),
	"toggle_off": Rect2(82, 390, 40, 20),
	"check_off": Rect2(126, 390, 20, 20),
	"check_on": Rect2(150, 390, 20, 20),
	"radio_off": Rect2(174, 390, 20, 20),
	"radio_on": Rect2(198, 390, 20, 20),
	"input_normal": Rect2(222, 390, 64, 32),
	"input_focus": Rect2(290, 390, 64, 32),
	"dropdown_normal": Rect2(358, 390, 64, 32),
	"dropdown_open": Rect2(426, 390, 64, 32),
	"list_item_normal": Rect2(2, 426, 64, 32),
	"list_item_selected": Rect2(70, 426, 64, 32),
	"menu_background": Rect2(138, 426, 64, 32),
	"focus_overlay": Rect2(206, 426, 32, 32),
	"mine": Rect2(242, 426, 32, 32),
	"woodcut": Rect2(278, 426, 32, 32),
	"dig": Rect2(314, 426, 32, 32),
	"select": Rect2(350, 426, 32, 32),
	"clear_selection": Rect2(386, 426, 32, 32),
	"cancel_order": Rect2(422, 426, 32, 32),
	"confirm": Rect2(458, 426, 32, 32),
	"close": Rect2(2, 462, 32, 32),
	"plus": Rect2(38, 462, 32, 32),
	"minus": Rect2(74, 462, 32, 32),
	"depth": Rect2(110, 462, 32, 32),
	"camera": Rect2(146, 462, 32, 32),
	"orbit": Rect2(182, 462, 32, 32),
	"pan": Rect2(218, 462, 32, 32),
	"zoom_in": Rect2(254, 462, 32, 32),
	"zoom_out": Rect2(290, 462, 32, 32),
	"inspect": Rect2(326, 462, 32, 32),
	"place": Rect2(362, 462, 32, 32),
	"water": Rect2(398, 462, 32, 32),
	"stockpile": Rect2(434, 462, 32, 32),
	"colonist": Rect2(470, 462, 32, 32),
	"job": Rect2(2, 498, 32, 32),
	"save": Rect2(38, 498, 32, 32),
	"load": Rect2(74, 498, 32, 32),
	"new_world": Rect2(110, 498, 32, 32),
	"pause": Rect2(146, 498, 32, 32),
	"play": Rect2(182, 498, 32, 32),
	"fast_forward": Rect2(218, 498, 32, 32),
	"settings": Rect2(254, 498, 32, 32),
	"menu": Rect2(290, 498, 32, 32),
	"chevron_down": Rect2(326, 498, 32, 32),
	"chevron_left": Rect2(362, 498, 32, 32),
	"chevron_right": Rect2(398, 498, 32, 32),
	"info": Rect2(434, 498, 32, 32),
	"warning": Rect2(470, 498, 32, 32),
	"lock": Rect2(2, 534, 32, 32),
	"build": Rect2(38, 534, 32, 32),
	"blueprint": Rect2(74, 534, 32, 32),
	"house": Rect2(110, 534, 32, 32),
	"inventory": Rect2(146, 534, 32, 32),
	"crafting": Rect2(182, 534, 32, 32),
	"farm": Rect2(218, 534, 32, 32),
	"food": Rect2(254, 534, 32, 32),
	"health": Rect2(290, 534, 32, 32),
	"stamina": Rect2(326, 534, 32, 32),
	"happiness": Rect2(362, 534, 32, 32),
	"rest": Rect2(398, 534, 32, 32),
	"equipment": Rect2(434, 534, 32, 32),
	"skills": Rect2(470, 534, 32, 32),
	"research": Rect2(2, 570, 32, 32),
	"map": Rect2(38, 570, 32, 32),
	"wood": Rect2(74, 570, 32, 32),
	"stone": Rect2(110, 570, 32, 32),
	"ore": Rect2(146, 570, 32, 32),
	"coal": Rect2(182, 570, 32, 32),
	"grass": Rect2(218, 570, 32, 32),
	"dirt": Rect2(254, 570, 32, 32),
	"population": Rect2(290, 570, 32, 32),
	"clock": Rect2(326, 570, 32, 32),
	"sun": Rect2(362, 570, 32, 32),
	"volume": Rect2(398, 570, 32, 32),
	"mute": Rect2(434, 570, 32, 32),
	"back": Rect2(470, 570, 32, 32),
	"help": Rect2(2, 606, 32, 32),
	"refresh": Rect2(38, 606, 32, 32),
	"delete": Rect2(74, 606, 32, 32),
	"filter": Rect2(110, 606, 32, 32),
	"search": Rect2(146, 606, 32, 32),
	"checklist": Rect2(182, 606, 32, 32),
	"copper": Rect2(218, 606, 32, 32),
	"silver": Rect2(254, 606, 32, 32),
	"gold": Rect2(290, 606, 32, 32),
	"haul": Rect2(326, 606, 32, 32),
	"tree": Rect2(362, 606, 32, 32),
	"sort": Rect2(398, 606, 32, 32),
}
const MARGINS := {
	"button_neutral_normal": Vector4(7, 7, 7, 7),
	"square_neutral_normal": Vector4(7, 7, 7, 7),
	"button_neutral_hover": Vector4(7, 7, 7, 7),
	"square_neutral_hover": Vector4(7, 7, 7, 7),
	"button_neutral_pressed": Vector4(7, 7, 7, 7),
	"square_neutral_pressed": Vector4(7, 7, 7, 7),
	"button_neutral_selected": Vector4(7, 7, 7, 7),
	"square_neutral_selected": Vector4(7, 7, 7, 7),
	"button_neutral_disabled": Vector4(7, 7, 7, 7),
	"square_neutral_disabled": Vector4(7, 7, 7, 7),
	"button_neutral_focus": Vector4(7, 7, 7, 7),
	"square_neutral_focus": Vector4(7, 7, 7, 7),
	"button_primary_normal": Vector4(7, 7, 7, 7),
	"square_primary_normal": Vector4(7, 7, 7, 7),
	"button_primary_hover": Vector4(7, 7, 7, 7),
	"square_primary_hover": Vector4(7, 7, 7, 7),
	"button_primary_pressed": Vector4(7, 7, 7, 7),
	"square_primary_pressed": Vector4(7, 7, 7, 7),
	"button_primary_selected": Vector4(7, 7, 7, 7),
	"square_primary_selected": Vector4(7, 7, 7, 7),
	"button_primary_disabled": Vector4(7, 7, 7, 7),
	"square_primary_disabled": Vector4(7, 7, 7, 7),
	"button_primary_focus": Vector4(7, 7, 7, 7),
	"square_primary_focus": Vector4(7, 7, 7, 7),
	"button_danger_normal": Vector4(7, 7, 7, 7),
	"square_danger_normal": Vector4(7, 7, 7, 7),
	"button_danger_hover": Vector4(7, 7, 7, 7),
	"square_danger_hover": Vector4(7, 7, 7, 7),
	"button_danger_pressed": Vector4(7, 7, 7, 7),
	"square_danger_pressed": Vector4(7, 7, 7, 7),
	"button_danger_selected": Vector4(7, 7, 7, 7),
	"square_danger_selected": Vector4(7, 7, 7, 7),
	"button_danger_disabled": Vector4(7, 7, 7, 7),
	"square_danger_disabled": Vector4(7, 7, 7, 7),
	"button_danger_focus": Vector4(7, 7, 7, 7),
	"square_danger_focus": Vector4(7, 7, 7, 7),
	"button_utility_normal": Vector4(7, 7, 7, 7),
	"square_utility_normal": Vector4(7, 7, 7, 7),
	"button_utility_hover": Vector4(7, 7, 7, 7),
	"square_utility_hover": Vector4(7, 7, 7, 7),
	"button_utility_pressed": Vector4(7, 7, 7, 7),
	"square_utility_pressed": Vector4(7, 7, 7, 7),
	"button_utility_selected": Vector4(7, 7, 7, 7),
	"square_utility_selected": Vector4(7, 7, 7, 7),
	"button_utility_disabled": Vector4(7, 7, 7, 7),
	"square_utility_disabled": Vector4(7, 7, 7, 7),
	"button_utility_focus": Vector4(7, 7, 7, 7),
	"square_utility_focus": Vector4(7, 7, 7, 7),
	"panel": Vector4(8, 8, 8, 8),
	"panel_inset": Vector4(8, 8, 8, 8),
	"panel_header": Vector4(8, 8, 8, 8),
	"tooltip": Vector4(8, 8, 8, 8),
	"dialog": Vector4(8, 8, 8, 8),
	"toast": Vector4(8, 8, 8, 8),
	"panel_warning": Vector4(8, 8, 8, 8),
	"panel_error": Vector4(8, 8, 8, 8),
	"border_selection": Vector4(12, 12, 12, 12),
	"border_valid": Vector4(12, 12, 12, 12),
	"border_invalid": Vector4(12, 12, 12, 12),
	"border_focus": Vector4(12, 12, 12, 12),
	"border_queued": Vector4(12, 12, 12, 12),
	"slot_empty": Vector4(7, 7, 7, 7),
	"slot_hover": Vector4(7, 7, 7, 7),
	"slot_selected": Vector4(7, 7, 7, 7),
	"slot_locked": Vector4(7, 7, 7, 7),
	"slot_invalid": Vector4(7, 7, 7, 7),
	"slot_occupied": Vector4(7, 7, 7, 7),
	"fill_health": Vector4(3, 2, 3, 2),
	"fill_hunger": Vector4(3, 2, 3, 2),
	"fill_thirst": Vector4(3, 2, 3, 2),
	"fill_stamina": Vector4(3, 2, 3, 2),
	"fill_experience": Vector4(3, 2, 3, 2),
	"fill_progress": Vector4(3, 2, 3, 2),
	"fill_capacity": Vector4(3, 2, 3, 2),
	"bar_track": Vector4(5, 4, 5, 4),
	"slider_track": Vector4(5, 2, 5, 2),
	"scroll_track": Vector4(2, 5, 2, 5),
	"scroll_thumb": Vector4(2, 5, 2, 5),
	"slider_thumb": Vector4(4, 5, 4, 5),
	"tab_normal": Vector4(5, 5, 5, 5),
	"tab_selected": Vector4(5, 5, 5, 5),
	"badge": Vector4(5, 5, 5, 5),
	"separator": Vector4(5, 1, 5, 1),
	"input_normal": Vector4(7, 7, 7, 7),
	"input_focus": Vector4(7, 7, 7, 7),
	"dropdown_normal": Vector4(7, 7, 7, 7),
	"dropdown_open": Vector4(7, 7, 7, 7),
	"list_item_normal": Vector4(7, 7, 7, 7),
	"list_item_selected": Vector4(7, 7, 7, 7),
	"menu_background": Vector4(7, 7, 7, 7),
	"focus_overlay": Vector4(7, 7, 7, 7),
}
const CREAM := Color("e6dfc7")
const INK := Color("202a29")
const MUTED := Color("a6b09e")

static func icon(id: String) -> AtlasTexture:
	var result := AtlasTexture.new()
	result.atlas = ICON_ATLAS if ICON_REGIONS.has(id) else ATLAS
	result.region = ICON_REGIONS[id] if ICON_REGIONS.has(id) else REGIONS[id]
	result.filter_clip = true
	return result

static func skin(id: String, padding := Vector4(10, 6, 10, 6)) -> StyleBoxTexture:
	var result := StyleBoxTexture.new()
	result.texture = ATLAS
	result.region_rect = REGIONS[id]
	var margin: Vector4 = MARGINS.get(id, Vector4.ZERO)
	result.set_texture_margin(SIDE_LEFT, margin.x)
	result.set_texture_margin(SIDE_TOP, margin.y)
	result.set_texture_margin(SIDE_RIGHT, margin.z)
	result.set_texture_margin(SIDE_BOTTOM, margin.w)
	result.set_content_margin(SIDE_LEFT, padding.x)
	result.set_content_margin(SIDE_TOP, padding.y)
	result.set_content_margin(SIDE_RIGHT, padding.z)
	result.set_content_margin(SIDE_BOTTOM, padding.w)
	return result

static func button_skin(theme: Theme, type: String, style: String, toggle: bool = false) -> void:
	var prefix := "button_" + style + "_"
	theme.set_stylebox("normal", type, skin(prefix + "normal"))
	theme.set_stylebox("hover", type, skin(prefix + "hover"))
	theme.set_stylebox("pressed", type, skin(prefix + ("selected" if toggle else "pressed")))
	theme.set_stylebox("hover_pressed", type, skin(prefix + ("selected" if toggle else "pressed")))
	theme.set_stylebox("disabled", type, skin(prefix + "disabled"))
	theme.set_stylebox("focus", type, skin("focus_overlay", Vector4.ZERO))
	for key in ["font_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		theme.set_color(key, type, CREAM)
	theme.set_color("font_hover_color", type, INK)
	theme.set_color("font_disabled_color", type, MUTED)
	theme.set_constant("h_separation", type, 5)
	theme.set_constant("icon_max_width", type, 32)
	theme.set_font_size("font_size", type, 18)

static func make_theme() -> Theme:
	var result := Theme.new()
	result.default_font_size = 18
	button_skin(result, "Button", "neutral")
	button_skin(result, "MenuButton", "neutral")
	for variation in ["FrontierTool", "FrontierCamera", "FrontierDanger", "FrontierUtility", "FrontierPrimary"]:
		result.set_type_variation(variation, "Button")
	button_skin(result, "FrontierTool", "primary", true)
	button_skin(result, "FrontierCamera", "utility", true)
	button_skin(result, "FrontierDanger", "danger")
	button_skin(result, "FrontierUtility", "utility")
	button_skin(result, "FrontierPrimary", "primary")
	result.set_stylebox("panel", "PanelContainer", skin("panel", Vector4(10, 10, 10, 10)))
	result.set_stylebox("panel", "Panel", skin("panel"))
	result.set_stylebox("panel", "PopupMenu", skin("menu_background"))
	result.set_stylebox("hover", "PopupMenu", skin("list_item_selected"))
	result.set_color("font_color", "PopupMenu", CREAM)
	result.set_color("font_hover_color", "PopupMenu", CREAM)
	result.set_color("font_disabled_color", "PopupMenu", MUTED)
	result.set_constant("v_separation", "PopupMenu", 18)
	result.set_constant("icon_max_width", "PopupMenu", 24)
	result.set_stylebox("panel", "AcceptDialog", skin("dialog", Vector4(12, 12, 12, 12)))
	result.set_stylebox("panel", "TooltipPanel", skin("tooltip"))
	result.set_color("font_color", "TooltipLabel", CREAM)
	result.set_color("font_color", "Label", CREAM)
	result.set_constant("separation", "VBoxContainer", 5)
	result.set_constant("h_separation", "HFlowContainer", 5)
	result.set_constant("v_separation", "HFlowContainer", 5)
	result.set_stylebox("normal", "LineEdit", skin("input_normal"))
	result.set_stylebox("focus", "LineEdit", skin("input_focus"))
	result.set_color("font_color", "LineEdit", CREAM)
	result.set_stylebox("background", "ProgressBar", skin("bar_track", Vector4.ZERO))
	result.set_stylebox("fill", "ProgressBar", skin("fill_progress", Vector4.ZERO))
	return result

static func decorate(button: Button, id: String, variation: String = "") -> void:
	if not variation.is_empty():
		button.theme_type_variation = variation
	button.icon = icon(id)
	button.expand_icon = true
	button.custom_minimum_size = button.custom_minimum_size.max(Vector2(56,56))
	button.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	Feedback.bind_button(button)
