extends SceneTree

class TestView extends "res://world/world_view.gd":
	var area_mined := false
	var work_taps := 0
	var pan_count := 0
	func pan_camera(_movement: Vector2) -> void:
		pan_count += 1
	func _ray_hit(screen: Vector2) -> Dictionary:
		return {"position": Vector3(screen.x, 1.0, screen.y), "normal": Vector3.UP}
	func _mine_selected() -> void:
		area_mined = true
	func pick_block(_screen: Vector2) -> void:
		work_taps += 1

func _initialize() -> void:
	_check_frontier_theme()
	var view := TestView.new()
	view.status = Label.new()
	view.camera_switch = Button.new()
	view.camera_switch.toggle_mode = true
	view.camera_control_enabled = true
	view.camera_switch.set_pressed_no_signal(true)
	view.select_action("Mine")
	_check(not view.camera_control_enabled and not view.camera_switch.button_pressed, "Mine exits camera mode")
	_touch(view, 0, true, Vector2(1, 1))
	_touch(view, 0, false, Vector2(1, 1))
	_check(view.work_taps == 1, "Mine tap submits one work action")
	view.camera_control_enabled = true
	view.camera_switch.set_pressed_no_signal(true)
	view.select_action("Select")
	_check(not view.camera_control_enabled and not view.camera_switch.button_pressed, "Select exits camera mode")
	view._record_selection(Vector3i(1, 0, 1))
	view.select_action("Mine")
	_check(not view.area_mined and view.selection_stage == 1 and view.action_mode == "Select", "Mine waits for second corner")
	view.clear_selection()
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = Vector2(1, 1)
	view._unhandled_input(down)
	var motion := InputEventMouseMotion.new()
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	motion.position = Vector2(21, 21)
	motion.relative = Vector2(20, 20)
	view._unhandled_input(motion)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = motion.position
	view._unhandled_input(up)
	_check(view.selection_stage == 2 and view.selection_first != view.selection_last, "Mouse drag selects area")
	view.select_action("Mine")
	_check(view.area_mined, "Mine applies completed area")
	view.clear_selection()
	view.area_mined = false
	# Select toggles off; a second press re-enables it.
	if view.action_mode == "Select":
		view.select_action("Select")
	view.select_action("Select")
	_touch(view, 0, true, Vector2(1, 1))
	_drag(view, 0, Vector2(21, 21), Vector2(20, 20))
	_touch(view, 0, false, Vector2(21, 21))
	_check(view.selection_stage == 0 and view.pan_count > 0, "One finger drag pans even with Select ON")
	view._select_screen(Vector2(1,1))
	view._select_screen(Vector2(4,4))
	_check(view.selection_stage == 2 and view.selection_first != view.selection_last, "Two taps select area")
	view.select_action("Select")
	_check(view.action_mode == "Pan" and view.selection_stage == 0, "Select button toggles off and clears preview")
	var before_disabled: int = view.work_taps
	_touch(view, 0, true, Vector2(4,4))
	_touch(view, 0, false, Vector2(4,4))
	_check(view.work_taps == before_disabled, "Disabled Select does not submit work")
	view.select_action("Select")
	var existing := Vector3i(2, 3, 4)
	view.colony.mining.designations[existing] = true
	var has_clear := view.has_method("_clear_selection_action")
	if has_clear:
		view.call("_clear_selection_action")
	_check(has_clear and view.selection_stage == 0 and view.status.text.contains("Selection cleared"), "Clear selection discards preview")
	_check(view.colony.mining.designations.has(existing), "Clear selection keeps existing work orders")
	view.clear_selection()
	view._record_selection(Vector3i(0, 0, 0))
	view._record_selection(Vector3i(8, 0, 8))
	_check(view.status.text.contains("64"), "Oversized area explains limit")
	view.clear_selection()
	_touch(view, 0, true, Vector2(1, 1))
	_drag(view, 0, Vector2(21, 21), Vector2(20, 20))
	_touch(view, 1, true, Vector2(41, 21))
	_check(view.selection_stage == 0, "Second finger does not create selection")
	var rotation_start: float = view.yaw
	_drag(view, 0, Vector2(31,21), Vector2(10,0))
	_drag(view, 1, Vector2(51,21), Vector2(10,0))
	_check(view.yaw != rotation_start, "Two fingers rotate even with Select ON")
	_touch(view, 2, true, Vector2(71, 21))
	_touch(view, 2, false, Vector2(71, 21))
	_check(is_equal_approx(view.pinch_reference_distance, 20.0), "Pinch resets when third finger leaves")
	_touch(view, 1, false, Vector2(41, 21))
	_drag(view, 0, Vector2(41, 21), Vector2(10, 0))
	_check(view.pan_count > 0 and view.selection_stage == 0, "Remaining finger pans without selecting after pinch")
	_touch(view, 0, false, Vector2(21, 21))
	_check(view.selection_stage == 0 and not view.area_mined, "Multitouch release does not issue work")
	view._on_camera_control_toggled(true)
	var old_yaw: float = view.yaw
	var previous_taps: int = view.work_taps
	_touch(view, 0, true, Vector2(0, 0))
	_touch(view, 1, true, Vector2(40, 0))
	_touch(view, 1, false, Vector2(40, 0))
	_drag(view, 0, Vector2(10, 0), Vector2(10, 0))
	_touch(view, 0, false, Vector2(10, 0))
	_check(view.yaw == old_yaw and view.work_taps == previous_taps, "Remaining finger pans without a tap after pinch")
	old_yaw = view.yaw
	_touch(view, 0, true, Vector2(1, 1))
	_touch(view, 0, false, Vector2(1, 1))
	_check(view.work_taps == previous_taps, "Camera pivot tap does not submit work")
	_touch(view, 0, true, Vector2(1, 1))
	_drag(view, 0, Vector2(21, 1), Vector2(20, 0))
	_touch(view, 0, false, Vector2(21, 1))
	_check(view.yaw == old_yaw and view.selection_stage == 0, "Camera mode one-finger drag pans without selecting")
	_touch(view, 0, true, Vector2(10,10))
	_touch(view, 1, true, Vector2(50,10))
	_drag(view, 0, Vector2(30,10), Vector2(20,0))
	_drag(view, 1, Vector2(70,10), Vector2(20,0))
	_touch(view, 1, false, Vector2(70,10))
	_touch(view, 0, false, Vector2(30,10))
	_check(view.yaw != old_yaw and view.work_taps == previous_taps, "Camera mode two-finger rotation never submits work")
	view.status.free()
	view.camera_switch.free()
	view.free()
	print("Controls regression: ", "PASS" if _failures == 0 else "FAIL")
	quit(0 if _failures == 0 else 1)

var _failures := 0
func _touch(view: TestView, index: int, pressed: bool, position: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.pressed = pressed
	event.position = position
	view._unhandled_input(event)

func _drag(view: TestView, index: int, position: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = position
	event.relative = relative
	view._unhandled_input(event)

func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", message)

func _check_frontier_theme() -> void:
	var frontier = preload("res://assets/ui/frontier/frontier_theme.gd")
	_check(frontier.REGIONS.size() == 172, "All approved Frontier assets present")
	_check(frontier.ATLAS.get_size() == Vector2(512, 1024), "Atlas source dimensions")
	for id in frontier.REGIONS:
		var rect: Rect2 = frontier.REGIONS[id]
		_check(Rect2(Vector2.ZERO, frontier.ATLAS.get_size()).encloses(rect), "Atlas rectangle: " + id)
	var theme: Theme = frontier.make_theme()
	for type in ["Button", "MenuButton", "FrontierTool", "FrontierCamera", "FrontierDanger"]:
		for state in ["normal", "hover", "pressed", "disabled", "focus"]:
			_check(theme.get_stylebox(state, type) is StyleBoxTexture, "Frontier state: " + type + "/" + state)
	var button := Button.new()
	button.theme = theme
	frontier.decorate(button, "mine", "FrontierTool")
	_check(button.custom_minimum_size.y >= 48 and button.icon is AtlasTexture, "Touch target and icon")
	var selected_style := theme.get_stylebox("pressed", "FrontierTool") as StyleBoxTexture
	_check(selected_style != null and selected_style.region_rect == frontier.REGIONS["button_primary_selected"], "Selected work tool has distinct border")
	button.free()
