extends SceneTree
## UI layout and navigation regression, not gameplay changes.
const MobileHud = preload("res://world/mobile_hud_panel.gd")
const WorldView = preload("res://world/world_view.gd")
const Management = preload("res://world/colony_management.gd")
const Profile = preload("res://world/colonist_profile.gd")
const Chat = preload("res://world/haven_chat_panel.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Frontier = preload("res://assets/ui/frontier/frontier_theme.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool,message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _run() -> void:
	root.size = Vector2i(960,540)
	# Exercise the actual dock helper twice on the same parent, as WorldView does.
	var view := WorldView.new()
	var hud := Control.new()
	root.add_child(hud)
	hud.size = Vector2(960,540)
	var theme := Frontier.make_theme()
	for id in Frontier.ICON_REGIONS:
		var tex := Frontier.icon(id)
		check(tex.atlas == Frontier.ICON_ATLAS and tex.get_width() == 128 and tex.get_height() == 128,"vector icon region "+id)
	check(Frontier.ICON_REGIONS.has("haven") and Frontier.ICON_REGIONS.has("mine") and Frontier.ICON_REGIONS.has("population"),"primary icon IDs present")
	check(theme.get_constant("icon_max_width","Button") == 32,"mobile icon display size")
	check(Frontier.COMPACT_ARROW.get_width() == 24 and Frontier.COMPACT_ARROW.get_height() == 24,"dropdown arrow uses compact native size")

	# Test the real feedback bindings without invoking gameplay commands.
	var tap := Button.new()
	tap.custom_minimum_size = Vector2(56,56)
	hud.add_child(tap)
	Frontier.decorate(tap,"mine")
	Frontier.Feedback.bind_button(tap)
	check(tap.button_down.get_connections().size() == 1,"tap feedback attaches once")
	var original_size := tap.size
	var original_color := tap.self_modulate
	tap.button_down.emit()
	check(tap.self_modulate != original_color,"touch down immediately darkens button")
	var down := tap.get_meta(Frontier.Feedback.TWEEN) as Tween
	tap.button_up.emit()
	check(not down.is_valid(),"release replaces press tween")
	var release := tap.get_meta(Frontier.Feedback.TWEEN) as Tween
	release.custom_step(0.25)
	check(tap.self_modulate.is_equal_approx(original_color),"release restores original color")
	check(tap.size == original_size and tap.scale == Vector2.ONE,"tap preserves touch geometry")
	tap.button_down.emit()
	tap.hide()
	check(tap.self_modulate.is_equal_approx(original_color) and not tap.has_meta(Frontier.Feedback.TWEEN),"hidden button cancels feedback")
	tap.show()
	tap.disabled = true
	tap.button_down.emit()
	check(not tap.has_meta(Frontier.Feedback.TWEEN),"disabled buttons do not animate")
	tap.free()
	var top := view._dock_hud_panel(hud,theme,false)
	var bottom := view._dock_hud_panel(hud,theme,true)
	check(hud.resized.get_connections().size() == 2,"both HUD docks own distinct resize callbacks")
	check(top.get_theme_stylebox("panel") is StyleBoxEmpty and bottom.get_theme_stylebox("panel") is StyleBoxEmpty,"HUD dock backgrounds are transparent")
	check(top.mouse_filter == Control.MOUSE_FILTER_IGNORE and bottom.mouse_filter == Control.MOUSE_FILTER_IGNORE,"empty HUD space passes world gestures")
	top.offset_left = 0
	bottom.offset_left = 0
	hud.size = Vector2(1000,540)
	await process_frame
	check(top.offset_left == 12 and bottom.offset_left == 12,"resize updates both dock margins")
	var navigation := MobileHud.new()
	navigation.theme = theme
	MobileHud.apply_theme(theme)
	hud.add_child(navigation)
	var compact := Button.new()
	compact.theme = theme
	Frontier.decorate(compact,"clock")
	MobileHud.compact_button(compact, Vector2(82,48))
	hud.add_child(compact)
	check(compact.custom_minimum_size == Vector2(82,48) and compact.get_theme_stylebox("normal").content_margin_top == 3.0,"compact dock keeps the 48px touch target with smaller padding")
	compact.free()
	var commands: Array[String] = []
	navigation.command_requested.connect(func(command: String): commands.append(command))
	navigation.open_page("Work",false)
	navigation.fit(Vector2(960,540),Vector4(12,12,12,12))
	await process_frame
	check(navigation.get_rect().end.x <= 948 and navigation.get_rect().end.y <= 528,"work panel fits the safe bounds")
	var mine_button: Button
	for child in navigation.find_children("*","Button",true,false):
		if child.text == "Mine": mine_button = child
	check(mine_button != null,"work page routes Mine directly")
	if mine_button != null: mine_button.pressed.emit()
	check(commands == ["mine_area"],"Mine opens the selection-first route")
	navigation.open_page("Build",false)
	for child in navigation.find_children("*","Button",true,false):
		if child.text in ["Place block","Place area"]: child.pressed.emit()
	check(commands == ["mine_area","place_block","place_area"],"Build exposes separate face and area tools")
	navigation.open_page("Menu",false)
	check(not navigation.find_children("*","Button",true,false).any(func(button: Button): return button.text == "Debug sandbox"),"release navigation omits debug entry")
	navigation.open_page("Menu",true)
	check(navigation.find_children("*","Button",true,false).any(func(button: Button): return button.text == "Debug sandbox"),"debug navigation exposes sandbox")
	navigation.review("Mine","Four blocks selected")
	check(navigation.context.visible and navigation.detail.text == "Four blocks selected","review presents live selection details")
	navigation.close()
	check(not navigation.visible and navigation.page.is_empty(),"closing returns to the map")
	view.status = Label.new()
	hud.add_child(view.status)
	view.world.set_block(Vector3i(0,25,0),1)
	view._begin_hud_area("Mine")
	view._record_selection(Vector3i(0,25,0))
	check(view.selection_stage == 1 and view.area_intent.is_empty(),"first corner cannot queue work")
	view._record_selection(Vector3i(1,25,1))
	check(view.action_mode == "Select" and view.area_intent == "Mine" and view.selection_count() == 4,"second corner opens Mine review")
	view._begin_hud_area("Place")
	view._record_selection(Vector3i(0,25,0))
	view._record_selection(Vector3i(0,25,0))
	check(view.area_intent == "Place","Build opens placement review")
	view.select_action("Pan")
	check(view.selection_stage == 0 and view.preferred_area_intent.is_empty(),"return to map clears unsubmitted intent")
	hud.free()
	view.free()
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	var menu := Management.new()
	menu.theme = Frontier.make_theme()
	root.add_child(menu)
	var seen := {}
	for group in Management.GROUPS:
		for index in group[1]:
			check(not seen.has(index),"section is not duplicated")
			seen[index] = true
	check(seen.size() == Management.SECTIONS.size(),"all management sections reachable")
	for index in Management.SECTIONS.size():
		menu.show_section(index)
		var expected := []
		for row in Management.PAGES[menu.section_name()]:
			if not str(row[3]).is_empty(): expected.append(row[0])
		var shown := []
		for card in menu.cards.get_children():
			if not card.has_meta("command") or str(card.get_meta("command")).is_empty(): continue
			shown.append(str(card.get_meta("action_title")))
			var button := card.get_node("CardBody/Action") as Button
			check(button.custom_minimum_size.y >= 56,"large action target")
			check(button.mouse_filter == Control.MOUSE_FILTER_PASS,"action permits scrolling")
		expected.sort()
		shown.sort()
		check(shown == expected,"all active actions visible in one scroll list")
		check(menu.cards.get_parent() == menu.action_scroll,"no pagination")
	check(ProjectSettings.get_setting("display/window/stretch/aspect") == "expand","expand aspect")
	menu.show_section(9)
	menu.popup_centered(Vector2i(700,440))
	await process_frame
	await process_frame
	check(menu.size.y <= root.size.y,"management fits landscape window")
	_capture("ui_management_actions")
	for dimensions in [Vector2i(1280,720),Vector2i(2400,1080),Vector2i(1600,720)]:
		root.size = dimensions
		await process_frame
		await process_frame
		check(menu.size.y <= root.size.y and menu.size.x <= root.size.x,"management fits %s" % str(dimensions))
		check(menu.action_scroll.get_v_scroll_bar().max_value > menu.action_scroll.get_v_scroll_bar().page,"production list scrolls %s" % str(dimensions))
		_capture("ui_management_%dx%d" % [dimensions.x,dimensions.y])
	root.size = Vector2i(960,540)
	await process_frame
	menu.tabs.current_tab = 1
	menu.set_live_summary("Workshop  |  2 queued batches\nFurnace  |  Waiting for fuel")
	await process_frame
	_capture("ui_management_data")
	menu.hide()
	var profile := Profile.new()
	profile.theme = Frontier.make_theme()
	root.add_child(profile)
	profile.bind_colony(colony,0)
	profile.popup_centered(Vector2i(550,440))
	await process_frame
	check(profile.profile_tabs.get_tab_count() == 5,"five profile pages")
	check(profile.size.y <= root.size.y,"profile fits landscape window")
	for tab in 5:
		profile.profile_tabs.current_tab = tab
		await process_frame
		check(profile.name_label.is_visible_in_tree(),"fixed colonist header")
		_capture("ui_profile_%d" % tab)
	profile.hide()
	var chat := Chat.new()
	chat.theme = Frontier.make_theme()
	root.add_child(chat)
	chat.setup(colony)
	chat.popup_centered(Vector2i(460,360))
	await process_frame
	chat.entry.text = "Mag-ipon ng 100 wood"
	chat._preview()
	check(not chat.apply_button.disabled and colony.haven.state == "idle","preview remains non-mutating")
	_capture("ui_haven_chat")
	chat.hide()
	check(chat.apply_button.disabled,"closing clears pending confirmation")
	menu.queue_free()
	profile.queue_free()
	chat.queue_free()
	await process_frame
	print("UI layout failures: ",failures)
	quit(0 if failures == 0 else 1)

func _capture(name_text: String) -> void:
	if DisplayServer.get_name() == "headless": return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://visual_test_output"))
	var image := root.get_texture().get_image()
	if image != null and not image.is_empty(): image.save_png("res://visual_test_output/"+name_text+".png")
