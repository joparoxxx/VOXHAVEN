extends SceneTree
const Rig = preload("res://world/camera_rig.gd")

class TestView extends "res://world/world_view.gd":
	var work_taps := 0
	func pick_block(_screen: Vector2) -> void:
		work_taps += 1

var failures := 0
func _initialize() -> void:
	var view := TestView.new()
	view.status = Label.new()
	var down := InputEventScreenTouch.new()
	down.index = 0
	down.position = Vector2(30,30)
	down.pressed = true
	view._unhandled_input(down)
	view.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_check(view.touch_points.is_empty(),"interruption clears tracked touches")
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.position = down.position
	view._unhandled_input(release)
	_check(view.work_taps == 0,"stale release does not issue work")
	view.selection_stage = 1
	view.select_drag_active = true
	view.colony.mining.designations[Vector3i(3,4,5)] = 0
	view.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	_check(view.selection_stage == 0 and view.colony.mining.designations.has(Vector3i(3,4,5)),"interruption clears only unfinished drag")
	var sensitivity := view.has_method("set_camera_sensitivity")
	_check(sensitivity,"camera sensitivity control exists")
	if sensitivity:
		view.call("set_camera_sensitivity",0.5)
		var initial: float = view.yaw
		view.orbit_camera(Vector2(10,0))
		var slow: float = absf(view.yaw - initial)
		view.yaw = initial
		view.call("set_camera_sensitivity",1.5)
		view.orbit_camera(Vector2(10,0))
		_check(absf(view.yaw - initial) > slow * 2.9,"camera speed changes orbit sensitivity")
		view.camera_settings_path = "user://voxhaven-camera-controls-test.cfg"
		view.cycle_camera_sensitivity()
		view.set_camera_sensitivity(1.5)
		view._load_camera_settings()
		_check(is_equal_approx(view.camera_sensitivity,0.5),"camera speed survives reload")
		DirAccess.remove_absolute(view.camera_settings_path)
	var can_center := view.has_method("center_colony_camera")
	_check(can_center,"center colony action exists")
	if can_center:
		view.colony.initialize(Vector3i(4,20,6))
		view.colony.colonists[1].position = Vector3i(8,20,6)
		view.colony.colonists[2].health = 0.0
		view.camera_control_enabled = true
		view.call("center_colony_camera")
		_check(view.focus.is_equal_approx(Vector3(6.5,20.5,6.5)) and view.camera_control_enabled,"center uses living workers and keeps camera mode")
	var angles := Rig.observer_angles(Vector2.ZERO,Vector2(100,10000))
	_check(is_equal_approx(absf(angles.y),1.35) and absf(angles.x) > 0.1,"observer look yaw and pitch bounded")
	_check(Rig.observer_direction(0.0,Vector2.ZERO).is_equal_approx(Vector3.BACK),"observer faces colonist forward")
	_check(is_equal_approx(Rig.observer_direction(0.7,angles).length(),1.0),"observer direction normalized")
	view.status.free()
	view.free()
	print("Camera controls: ","PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)
