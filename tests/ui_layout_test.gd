extends SceneTree
const Management = preload("res://world/colony_management.gd")
const Profile = preload("res://world/colonist_profile.gd")
const Chat = preload("res://world/haven_chat_panel.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Frontier = preload("res://assets/ui/frontier/frontier_theme.gd")
const World = preload("res://world/voxel_world.gd")
const View = preload("res://world/world_view.gd")
var failures := 0
var dispatched: Array[String] = []

class HUDView extends "res://world/world_view.gd":
	func _ready() -> void: pass
	func _process(_delta: float) -> void: pass
	func update_info() -> void: _refresh_hud_status()

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool,message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _run() -> void:
	check(ProjectSettings.get_setting("display/window/stretch/aspect") == "expand","expanded aspect")
	check(ProjectSettings.get_setting("display/window/handheld/orientation") == 0,"landscape")
	check(ProjectSettings.get_setting("display/window/size/viewport_height") == 540,"mobile base")
	check(View.safe_insets(Vector2(2400,1080),Vector2(1200,540),Rect2(100,40,2200,1000)) == Vector4(50,20,50,20),"pixel-to-canvas safe insets")
	root.content_scale_size = Vector2i(960,540)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var view := HUDView.new()
	root.add_child(view)
	view.colony.initialize(Vector3i(0,50,0))
	view.world = World.new(123)
	view.colony.terrain = view.world
	view._build_mobile_ui()
	var menu := view.colony_management
	var seen := {}
	for group in Management.GROUPS:
		for index in group[1]:
			check(not seen.has(index),"section unique")
			seen[index] = true
	check(seen.size() == Management.SECTIONS.size(),"all sections")
	var all_commands := {}
	for index in Management.SECTIONS.size():
		menu.show_section(index)
		var expected := []
		for row in Management.PAGES[menu.section_name()]:
			if str(row[3]).is_empty() or (row[3] == "debug" and not Management.Developer.available()): continue
			expected.append(str(row[3]))
		var shown := []
		for button in menu.action_buttons:
			var cmd: String = button.get_meta("command")
			shown.append(cmd)
			check(not all_commands.has(cmd),"canonical "+cmd)
			all_commands[cmd] = true
			check(button.text.contains("\n") and button.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING,"visible description and title")
			check(button.mouse_filter == Control.MOUSE_FILTER_PASS and button.action_mode == BaseButton.ACTION_MODE_BUTTON_RELEASE,"scroll-friendly card")
			check(button.custom_minimum_size.y >= Frontier.MIN_TOUCH,"touch target")
		expected.sort()
		shown.sort()
		check(expected == shown,"all actions without pages: "+menu.section_name())
	menu.show_section(9)
	check(menu.action_buttons.size() >= 20,"all Production actions in one list")
	check(not menu.has_method("page_count"),"no paging")
	menu.command_requested.connect(func(command: String): dispatched.append(command))
	# Actual HUD at requested physical sizes, with logical canvas expansion.
	for dimensions in [Vector2i(1280,720),Vector2i(2400,1080),Vector2i(1600,720)]:
		root.size = dimensions
		await process_frame
		await process_frame
		view._refresh_hud_safe_area()
		view._refresh_hud_status()
		await process_frame
		var logical := root.get_visible_rect().size
		for panel in view.hud_safe_panels:
			check(panel.get_global_rect().end.x <= logical.x+1 and panel.get_global_rect().end.y <= logical.y+1,"dock within viewport "+str(dimensions))
		check(view.clock_label.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING,"clock untrimmed")
		check(view.clock_label.size.x+1 >= view.clock_label.get_minimum_size().x,"clock fits "+str(dimensions))
		for label in view.resource_chips:
			check(label.size.x+1 >= label.get_minimum_size().x,"resource fits "+str(dimensions))
		for control in view.main_bar.get_children():
			if control is BaseButton and control.visible:
				check(control.size.y >= Frontier.MIN_TOUCH and control.size.x >= Frontier.MIN_TOUCH,"HUD touch target "+control.text)
		_capture("ui_hud_%dx%d" % [dimensions.x,dimensions.y])
		view._open_management_section("Production")
		await process_frame
		await process_frame
		check(menu.scroll.get_v_scroll_bar().max_value > menu.scroll.get_v_scroll_bar().page,"production scrolls")
		check(menu.size.y <= logical.y and menu.size.x <= logical.x,"dialog fits "+str(dimensions))
		menu.scroll.ensure_control_visible(menu.action_buttons[-1])
		await process_frame
		check(menu.scroll.scroll_vertical > 0,"last action reachable by scroll")
		menu.scroll.scroll_vertical = 0
		await process_frame
		_capture("ui_management_%dx%d" % [dimensions.x,dimensions.y])
		menu.hide()
	# Native mouse-as-touch drag test; physical Android swipe still required.
	Input.emulate_touch_from_mouse = true
	view._open_management_section("Production")
	await process_frame
	await process_frame
	menu.scroll.scroll_vertical = 0
	await process_frame
	var first: Button = menu.action_buttons[0]
	var start := first.get_global_rect().get_center()
	# Window-local logical coordinates; push GUI events directly to the embedded dialog.
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = start
	menu.push_input(down,true)
	for step in range(1,7):
		var motion := InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		motion.position = start-Vector2(0,step*24)
		motion.relative = Vector2(0,-24)
		menu.push_input(motion,true)
		await process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = start-Vector2(0,144)
	menu.push_input(up,true)
	await process_frame
	check(dispatched.is_empty(),"drag must not activate action")
	check(menu.scroll.scroll_vertical > 0,"drag scrolls action list")
	menu.hide()
	Input.emulate_touch_from_mouse = false
	view._open_colonist_profile()
	await process_frame
	var profile := view.colonist_profile
	check(profile.profile_tabs.get_tab_count() == 5,"five profile pages")
	for tab in 5:
		profile.profile_tabs.current_tab = tab
		await process_frame
		check(profile.name_label.is_visible_in_tree(),"fixed colonist header")
		_capture("ui_profile_%d" % tab)
	profile.hide()
	view._open_haven_chat()
	await process_frame
	var chat := view.haven_chat
	chat.entry.text = "Mag-ipon ng 100 wood"
	chat._preview()
	check(not chat.apply_button.disabled and view.colony.haven.state == "idle","preview non-mutating")
	_capture("ui_haven_chat")
	chat.hide()
	check(chat.apply_button.disabled,"close clears confirmation")
	view.queue_free()
	await process_frame
	print("UI layout failures: ",failures)
	quit(0 if failures == 0 else 1)

func _capture(name_text: String) -> void:
	if DisplayServer.get_name() == "headless": return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://visual_test_output"))
	var image := root.get_texture().get_image()
	if image != null and not image.is_empty(): image.save_png("res://visual_test_output/"+name_text+".png")
