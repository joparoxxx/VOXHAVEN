extends SceneTree
const Developer = preload("res://world/developer_tools.gd")
const World = preload("res://world/voxel_world.gd")
const Plan = preload("res://colony/terrain_plan.gd")
const Mesher = preload("res://world/chunk_mesh.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Alerts = preload("res://world/colony_alerts.gd")
const Resources = preload("res://colony/resource_types.gd")

class TestView extends "res://world/world_view.gd":
	var area_mined := false
	var work_taps := 0
	var area_placed := false
	var pan_count := 0
	func pan_camera(_movement: Vector2) -> void:
		pan_count += 1
	func _ray_hit(screen: Vector2) -> Dictionary:
		return {"position": Vector3(screen.x, 1.0, screen.y), "normal": Vector3.UP}
	func _mine_selected() -> void:
		area_mined = true
	func _place_selected() -> void:
		area_placed = true
	func pick_block(_screen: Vector2) -> void:
		work_taps += 1

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void: super(42)
	func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

class MoveView extends "res://world/world_view.gd":
	var tapped_index := -1
	var pan_count := 0
	var orbit_count := 0
	var top_face := true
	var profile_opened := false
	func _worker_index_at(_screen: Vector2,_hit: Dictionary) -> int:
		return tapped_index
	func _ray_hit(screen: Vector2) -> Dictionary:
		return {"position":Vector3(screen.x+0.5,50.0,screen.y+0.5),"normal":Vector3.UP if top_face else Vector3.RIGHT}
	func pan_camera(_movement: Vector2) -> void:
		pan_count += 1
	func orbit_camera(_movement: Vector2) -> void:
		orbit_count += 1
	func _open_colonist_profile() -> void:
		profile_opened = true

class AreaView extends "res://world/world_view.gd":
	func show_build_markers(_positions: Array) -> void: pass

func _initialize() -> void:
	_check_direct_worker_control()
	_check_area_placement()
	_check_large_area_and_side_face()
	_check_terrain_modes()
	_check_frontier_theme()
	_check_management_catalog()
	_check_construction_catalog()
	_check_debug_sandbox()
	_check_alerts()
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
	_check(view.selection_stage == 2 and view.selection_first != view.selection_last and view.pan_count == 0, "One finger drag selects in Select mode")
	_check(not view.area_mined and not view.area_placed,"Drag release is preview only")
	view.clear_selection()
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
	_check(view.selection_count() == 81 and view.status.text.contains("81"), "Large selection keeps the full rectangular footprint")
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
	# Contextual HUD reflects the same gameplay mode without owning orders.
	view.hud_mode_label = Label.new()
	view.depth_controls = HBoxContainer.new()
	view.selection_clear_button = Button.new()
	view.place_material_selector = OptionButton.new()
	view.area_material_selector = OptionButton.new()
	view.place_height_controls = HBoxContainer.new()
	view.selection_actions = HFlowContainer.new()
	view.area_confirm = Button.new()
	view.main_bar = HFlowContainer.new()
	view.select_action("Pan")
	_check(not view.camera_control_enabled and not view.hud_mode_label.visible, "Pan exits pivot mode and labels active mode")
	_check(not view.depth_controls.visible and not view.selection_clear_button.visible and not view.place_material_selector.visible, "Pan hides contextual work controls")
	view.select_action("Select")
	_check(not view.selection_actions.visible and not view.depth_controls.visible and not view.hud_mode_label.visible, "Select awaits a complete area")
	_touch(view, 0, true, Vector2(1,1))
	_drag(view, 0, Vector2(14,1), Vector2(13,0))
	_check(view.selection_stage == 1 and not view.selection_actions.visible, "Dragging has no committed action")
	_touch(view, 0, false, Vector2(14,1))
	_check(view.selection_stage == 2 and view.dig_depth == 1 and view.place_height == 1,"One drag finalizes preview with depth and height 1")
	_check(view.selection_actions.visible and view.main_bar.visible and not view.depth_controls.visible and not view.place_height_controls.visible and not view.area_material_selector.visible and not view.area_confirm.visible, "Complete area asks which action before exposing settings")
	view._confirm_area_intent()
	_check(not view.area_mined and not view.area_placed, "Confirm without intent does not submit work")
	view._choose_area_intent("Mine")
	_check(not view.depth_controls.visible and not view.place_height_controls.visible and not view.area_material_selector.visible and view.area_confirm.visible and not view.area_mined, "Mine review keeps options collapsed and awaits confirmation")
	view._toggle_area_options()
	_check(view.depth_controls.visible,"More options exposes mine depth")
	view._choose_area_intent("Place")
	_check(not view.depth_controls.visible and view.place_height_controls.visible and view.area_material_selector.visible and not view.area_placed, "Place shows only construction settings")
	view.adjust_place_height(1)
	_check(view.place_height == 2 and view.status.text.contains("Height 2"), "Place height updates and is explained")
	view._confirm_area_intent()
	_check(view.area_placed, "Confirm applies the selected area")
	view._cancel_hud_preview()
	_check(not view.selection_clear_button.visible and not view.depth_controls.visible and view.selection_stage == 0, "Cancel clears preview only")
	view.select_action("Pan")
	_check(view.main_bar.visible and view.action_mode == "Pan","Back returns to normal toolbar")
	_check(view.colony.mining.designations.has(existing), "Cancel preview preserves existing orders")
	view._on_camera_control_toggled(true)
	view.select_action("Place")
	_check(not view.camera_control_enabled and view.place_material_selector.visible and not view.hud_mode_label.visible, "Place exits pivot and exposes material selection")
	view._on_camera_control_toggled(true)
	_check(not view.place_material_selector.visible and view.hud_mode_label.text == "Camera pivot", "Camera pivot hides construction selector")
	view._management_command("farm")
	_check(view.action_mode == "Farm" and not view.camera_control_enabled and not view.hud_mode_label.visible, "Farm management command exits camera pivot")
	var farm_taps: int = view.work_taps
	_touch(view, 0, true, Vector2(1,1))
	_touch(view, 0, false, Vector2(1,1))
	_check(view.work_taps == farm_taps+1, "Farm tap submits one work action")
	view._on_camera_control_toggled(true)
	view._management_command("collect_water")
	_check(view.action_mode == "Collect Water" and not view.camera_control_enabled, "Water command exits camera pivot")
	var water_taps: int = view.work_taps
	_touch(view,0,true,Vector2(1,1))
	_touch(view,0,false,Vector2(1,1))
	_check(view.work_taps == water_taps+1,"Water tap submits one work action")
	view.area_confirm.free()
	view.main_bar.free()
	view.hud_mode_label.free()
	view.depth_controls.free()
	view.selection_actions.free()
	view.place_height_controls.free()
	view.area_material_selector.free()
	view.selection_clear_button.free()
	view.place_material_selector.free()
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
	_check(button.custom_minimum_size.y >= 56 and button.custom_minimum_size.x >= 56 and button.icon is AtlasTexture, "Touch target and icon")
	var selected_style := theme.get_stylebox("pressed", "FrontierTool") as StyleBoxTexture
	_check(selected_style != null and selected_style.region_rect == frontier.REGIONS["button_primary_selected"], "Selected work tool has distinct border")
	button.free()

func _check_debug_sandbox() -> void:
	var view := TestView.new()
	view.debug_active = true
	_check(not view.save_colony(), "Debug sandbox blocks normal saves")
	view.free()
	if not Developer.available():
		return
	var colony := Colony.new()
	var terrain := World.new(123)
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = terrain
	for i in range(1,20):
		var p := Vector3i(i,50,0)
		terrain.set_block(p-Vector3i.UP,World.Block.STONE)
		terrain.set_block(p,World.Block.AIR)
		terrain.set_block(p+Vector3i.UP,World.Block.AIR)
	var first := Developer.add_colonist(colony,Vector3i(1,50,0),"Builder")
	_check(first != null and first.id == 4 and first.job_role == "Builder", "Debug spawn assigns stable ID and selected role")
	_check(Developer.add_colonist(colony,Vector3i(1,50,0),"Miner") == null, "Occupied spawn rejected")
	_check(Developer.add_colonist(colony,Vector3i(2,50,0),"Invalid") == null, "Invalid debug role rejected")
	_check(Developer.add_colonist(colony,Vector3i(2,49,0),"Miner") == null, "Solid spawn rejected")
	for i in range(2,Developer.MAX_COLONISTS-2):
		_check(Developer.add_colonist(colony,Vector3i(i,50,0),"Hauler") != null, "Free debug spawn")
	_check(colony.colonists.size() == Developer.MAX_COLONISTS, "Debug population cap reached")
	_check(Developer.add_colonist(colony,Vector3i(19,50,0),"Miner") == null, "Cannot exceed debug population cap")
	_check(colony.mining.workers.size() == Developer.MAX_COLONISTS and colony.builder.workers.size() == Developer.MAX_COLONISTS, "Job safety sees debug workers")
	Developer.grant_stock(colony)
	_check(colony.logistics.stored_units() == 600, "Debug grant creates expected six resources")
	Developer.stress_needs(colony)
	_check(colony.colonists[0].hunger == 90.0 and colony.colonists[0].stamina == 20.0, "Debug stress applies needs")
	Developer.reset_needs(colony)
	_check(colony.colonists[0].hunger == 0.0 and colony.colonists[0].health == 100.0, "Debug recovery resets needs")

func _check_management_catalog() -> void:
	var menu = preload("res://world/colony_management.gd")
	var frontier = preload("res://assets/ui/frontier/frontier_theme.gd")
	var allowed := ["profile","center","storage","save","mine","select","cancel","clear","stockpile","build_dirt","build_wood","build_stone","build_door","build_bed","build_house","inspect","water","farm","toggle_husbandry","collect_water","beacon_site","craft_site","craft_planks","craft_stone","craft_copper","craft_iron","craft_gold","craft_diamond","craft_heavensteel","craft_repeat","craft_cancel","furnace_site","furnace_repeat","furnace_cancel","craft_pause","furnace_pause","craft_defer","furnace_defer","craft_remove_next","furnace_remove_next","craft_target","furnace_target","haven_chat","survey_start","survey_resume","survey_cancel","trade_accept","research_irrigation","research_workshop","event_accept","event_decline","event_ack","event_mode","pause","speed1","speed2","speed3","new_world","reset_camera","camera_speed","stats","pan","camera","close"]
	allowed.append_array(["quest_journal","quest_claim","quest_cancel_watch","quest_tracker","colony_promote","cancel_pending_area"])
	var titles := {}
	var planned := 0
	var active := 0
	for section in menu.SECTIONS:
		_check(not titles.has(section[0]), "Unique management section: " + section[0])
		titles[section[0]] = true
		_check(frontier.REGIONS.has(section[1]), "Management section icon: " + section[1])
		_check(menu.PAGES.has(section[0]) and not menu.PAGES[section[0]].is_empty(), "Management page: " + section[0])
		for row in menu.PAGES[section[0]]:
			_check(row.size() == 4 and frontier.REGIONS.has(row[2]), "Management card icon and shape")
			if row[3] == "":
				planned += 1
			else:
				active += 1
				_check(row[3] in allowed, "Management action is allowlisted: " + row[3])
	_check(titles.size() == 18 and menu.PAGES.size() == titles.size(), "All management sections exist")
	_check(planned > 0 and active > 0, "Planned and active controls are represented")

func _check_alerts() -> void:
	var colony := Colony.new()
	colony.initialize(Vector3i.ZERO)
	_check(Alerts.current(colony).is_empty(),"Alerts disabled before recovery bootstrap")
	colony.enable_recovery()
	_check(Alerts.current(colony).is_empty(),"No alert with adequate starter supplies")
	colony.logistics.inventory.clear()
	colony.colonists[0].thirst = 90.0
	var active := Alerts.current(colony)
	_check(active.size() >= 3 and active[0].begins_with("Low drinking water"),"Water shortage first; urgent wellbeing and producer alerts")
	_check(Alerts.current(colony) == active,"Stable alert snapshot; no accumulating duplicates")
	colony.logistics.inventory[Resources.FOOD] = 12
	colony.logistics.inventory[Resources.DRINKING_WATER] = 18
	colony.colonists[0].thirst = 0.0
	_check(Alerts.current(colony).is_empty(),"Recovered conditions clear alerts")
	colony.logistics.set_filter(Resources.WOOD)
	_check(Alerts.current(colony).size() == 1,"Supply filter warning")

func _check_area_placement() -> void:
	var view := AreaView.new()
	var world := FlatWorld.new()
	for x in range(3,5):
		for z in range(2): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	view.world = world
	view.colony.initialize(Vector3i(0,50,0))
	view.colony.terrain = world
	view.colony.builder.terrain = world
	view.status = Label.new()
	view.area_material_selector = OptionButton.new()
	view.area_material_selector.add_item("Dirt",World.Block.DIRT)
	view.selection_first = Vector3i(3,49,0)
	view.selection_last = Vector3i(4,49,1)
	view.selection_stage = 2
	view.place_height = 2
	view._place_selected()
	_check(view.colony.builder.orders.size() == 8 and view.colony.builder.prerequisites.size() == 4, "Selected 2x2 area queues two supported layers")
	_check(view.selection_stage == 0 and view.action_mode == "Pan" and view.status.text.contains("Queued 8"), "Area placement reports result and clears selection")
	view.selection_first = Vector3i(0,49,0)
	view.selection_last = Vector3i(8,49,8)
	view.selection_stage = 2
	view._place_selected()
	_check(view.colony.builder.orders.size() == 8 and view.selection_stage == 2, "Oversized placement is rejected without changing existing orders")
	view.area_material_selector.free()
	view.status.free()
	view.free()

func _check_terrain_modes() -> void:
	var first := Vector3i(0,49,0)
	var last := Vector3i(2,49,3)
	_check(Plan.column_count(first,last,Plan.Shape.AREA) == 12,"Rectangle selects 3x4")
	_check(Plan.column_count(first,last,Plan.Shape.OUTLINE) == 10,"Hollow perimeter skips interior")
	_check(Plan.column_count(first,last,Plan.Shape.SINGLE) == 1,"Single cell selection")
	var line := Plan.columns(first,last,Plan.Shape.LINE)
	_check(line.size() == 6 and line[0] == Vector2i.ZERO and line[-1] == Vector2i(2,3),"Line includes both endpoints")
	for i in range(1,line.size()):
		_check(absi(line[i].x-line[i-1].x)+absi(line[i].y-line[i-1].y) == 1,"Line cells share a face")
	var edited := Plan.columns(first,last,Plan.Shape.AREA,{Vector2i.ZERO:false,Vector2i(3,0):true})
	_check(edited.size() == 12 and not edited.has(Vector2i.ZERO) and edited.has(Vector2i(3,0)),"Selection add/remove is exact")
	_check(Plan.columns(first,Vector3i(100000,49,100000),Plan.Shape.AREA).size() == Plan.LIMIT+1,"Oversized preview remains bounded")
	_check(Plan.build_count(line,Plan.BuildMode.FLOOR,4) == 6,"Floor ignores extra height")
	_check(Plan.build_count(line,Plan.BuildMode.STAIR,3) == 15,"Staircase caps height")
	var terrain := FlatWorld.new()
	for key in line:
		for y in range(45,51): terrain.set_block(Vector3i(key.x,y,key.y),World.Block.STONE)
	var level := Plan.excavation(terrain,line,first,Plan.MineMode.LEVEL,1)
	_check(int(level["blocks"]) == line.size(),"Level removes only above plane")
	var tunnel := Plan.excavation(terrain,line,first,Plan.MineMode.TUNNEL,1)
	_check(int(tunnel["blocks"]) == line.size()*2 and int(tunnel["bounds"][line[1]]["stage"]) == 1,"Tunnel has two-high staged columns")
	var stairs := Plan.excavation(terrain,line,first,Plan.MineMode.STAIR,3)
	_check(int(stairs["bounds"][line[0]]["bottom"]) == 49 and int(stairs["bounds"][line[2]]["bottom"]) == 47 and int(stairs["bounds"][line[2]]["top"]) == 49,"Descending tunnel has bounded ascent headroom")
	var ramp := Plan.excavation(terrain,line,first,Plan.MineMode.RAMP,3)
	_check(int(ramp["bounds"][line[0]]["bottom"]) == 49 and int(ramp["bounds"][line[1]]["bottom"]) == 49 and int(ramp["bounds"][line[2]]["bottom"]) == 48,"Ramp uses two-cell treads")
	var layer := Plan.excavation(terrain,line,first,Plan.MineMode.LAYER,1)
	_check(int(layer["blocks"]) == line.size() and int(layer["bounds"][line[0]]["top"]) == 49,"Layer uses picked Y")
	var world := World.new(42)
	world.set_block(Vector3i(0,5,0),World.Block.STONE)
	world.set_block(Vector3i(0,6,0),World.Block.STONE)
	var before := world.edits.duplicate()
	var arrays := Mesher.generate(world,Vector2i.ZERO,{},5)
	var ceiling_ok := true
	var cut_face := false
	for vertex in arrays[Mesh.ARRAY_VERTEX]:
		if vertex.y > 6.001: ceiling_ok = false
		if is_equal_approx(vertex.y,6.0): cut_face = true
	_check(ceiling_ok and cut_face and world.edits == before,"Underground cutaway exposes capped geometry without changing terrain")

# Drive the actual tap dispatcher and movement API with a deterministic ray
# fixture. Test gestures separately from renderer/physics-dependent picking.
func _check_direct_worker_control() -> void:
	var view := MoveView.new()
	view.status = Label.new()
	view.camera = Camera3D.new()
	view.add_child(view.camera)
	var terrain := FlatWorld.new()
	for x in range(-2,9):
		for z in range(-2,5): terrain.set_block(Vector3i(x,49,z),World.Block.STONE)
	view.world = terrain
	view.colony.initialize(Vector3i(0,50,0))
	view.colony.terrain = terrain
	view.colony.mining.terrain = terrain
	view.colony.builder.terrain = terrain
	view.colony.woodcut.terrain = terrain
	view.colony.colonists[1].position = Vector3i(0,50,1)
	view.colony.colonists[2].position = Vector3i(0,50,2)
	_check(view.controlled_worker_id == -1 and view.action_mode == "Pan","Default profile index does not arm movement")
	view.tapped_index = 1
	view._tap_world(Vector2(0,1))
	_check(view.controlled_worker_id == 2 and view.action_mode == "Move colonist","Tap live worker arms its movement")
	view._tap_world(Vector2(0,1))
	_check(view.profile_opened,"Double tap preserves profile access")
	view.tapped_index = -1
	view._tap_world(Vector2(4,1))
	var target := Vector3i(4,50,1)
	_check(view.colony.manual_moves.get(2) == target and not view.colony.manual_moves.has(1),"Ground tap routes only the selected worker")
	_check(view.colony.colonists[1].position != target and view.action_mode == "Move colonist","Move order is a route, not teleport; selection remains")
	view.top_face = false
	view._tap_world(Vector2(5,1))
	_check(view.colony.manual_moves.get(2) == target,"Side face cannot overwrite destination")
	view.top_face = true
	view._tap_world(Vector2(0,0))
	_check(view.colony.manual_moves.get(2) == target,"Occupied destination cannot discard valid order")
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.pressed = true
	press.position = Vector2(4,1)
	view._unhandled_input(press)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(24,1)
	drag.relative = Vector2(20,0)
	view._unhandled_input(drag)
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.position = drag.position
	view._unhandled_input(release)
	_check(view.pan_count == 1 and view.colony.manual_moves.get(2) == target,"Drag pans without redirecting worker")
	# A two-finger gesture cannot become a ground tap when fingers lift.
	press.position = Vector2(0,0)
	view._unhandled_input(press)
	var second_press := InputEventScreenTouch.new()
	second_press.index = 1
	second_press.pressed = true
	second_press.position = Vector2(40,0)
	view._unhandled_input(second_press)
	drag.position = Vector2(20,0)
	view._unhandled_input(drag)
	var second_release := InputEventScreenTouch.new()
	second_release.index = 1
	second_release.position = second_press.position
	view._unhandled_input(second_release)
	release.position = drag.position
	view._unhandled_input(release)
	_check(view.orbit_count > 0 and view.colony.manual_moves.get(2) == target,"Pinch/rotation never redirects selected worker")
	view._tap_world(Vector2(6,1))
	_check(view.colony.manual_moves.get(2) == Vector3i(6,50,1),"Repeated ground tap redirects selected worker")
	view.tapped_index = 0
	view._tap_world(Vector2(0,0))
	_check(view.controlled_worker_id == 1 and view.colony.manual_moves.has(2),"Switch worker without cancelling previous movement")
	view.tapped_index = -1
	view._tap_world(Vector2(4,0))
	_check(view.colony.manual_moves.has(1) and view.colony.manual_moves.has(2),"Independent manual routes")
	view._stop_selected_move()
	_check(not view.colony.manual_moves.has(1) and view.colony.manual_moves.has(2),"Stop affects selected worker only")
	view.select_action("Pan")
	_check(view.controlled_worker_id == -1 and view.colony.manual_moves.has(2),"Deselect leaves accepted move intact")
	view.tapped_index = 1
	view._tap_world(Vector2(0,1))
	view._on_camera_control_toggled(true)
	_check(view.controlled_worker_id == -1 and view.camera_control_enabled and view.action_mode == "Pan","Camera pivot disarms move input")
	view._tap_world(Vector2(3,2))
	_check(view.colony.manual_moves.get(2) == Vector3i(6,50,1),"Pivot tap cannot issue a move")
	view._on_camera_control_toggled(false)
	view.tapped_index = 1
	view._tap_world(Vector2(0,1))
	view._on_profile_selected(2)
	_check(view.controlled_worker_id == -1 and view.action_mode == "Pan","Browsing another profile disarms previous worker")
	view.tapped_index = 2
	view._tap_world(Vector2(0,2))
	view.select_action("Select")
	_check(view.controlled_worker_id == -1 and view.action_mode == "Select","Terrain selection disarms worker input")
	view.select_action("Pan")
	view.tapped_index = 0
	view._tap_world(Vector2(0,0))
	view._toggle_move_group()
	view.tapped_index = 1
	view._tap_world(Vector2(0,1))
	_check(view.move_group_enabled and view._move_ids().size() == 2,"Group mode adds worker without opening profile")
	view.tapped_index = -1
	view._tap_world(Vector2(5,2))
	_check(view.colony.manual_moves.has(1) and view.colony.manual_moves.has(2) and view.colony.manual_moves[1] != view.colony.manual_moves[2],"Group tap assigns distinct destinations")
	view._stop_selected_move()
	_check(not view.colony.manual_moves.has(1) and not view.colony.manual_moves.has(2),"Group stop cancels selected routes")
	view._on_camera_control_toggled(true)
	_check(not view.move_group_enabled and view.move_group_ids.is_empty(),"Camera clears group authorization")
	view._on_camera_control_toggled(false)
	view.tapped_index = 0
	view._tap_world(Vector2(0,0))
	view._toggle_move_group()
	view.tapped_index = 1
	view._tap_world(Vector2(0,1))
	terrain.set_block(Vector3i(0,53,0),World.Block.STONE)
	var before_edits := terrain.edits.duplicate()
	view._locate_selected_worker()
	_check(view.layer_y == 51 and view._move_ids().size() == 2,"Locate reveals worker below a constructed roof")
	view.set_layer_view(51,true)
	_check(view.layer_y == 51 and view.action_mode == "Move colonist" and view._move_ids().size() == 2,"Layer changes preserve explicitly selected group")
	view._step_layer(-1)
	_check(view.layer_y == 50 and view._move_ids().size() == 2,"Layer shortcut keeps group")
	view._locate_selected_worker()
	_check(view.focus == Vector3(view.colony.colonists[0].position)+Vector3(0.5,0.9,0.5) and terrain.edits == before_edits,"Locate centers worker without mutating terrain")
	view._restore_full_view()
	_check(view.layer_y == World.HEIGHT-1 and view.move_group_enabled,"Full view preserves move authorization")
	view.status.free()
	view.free()

func _check_construction_catalog() -> void:
	var view := AreaView.new()
	var world := FlatWorld.new()
	for x in range(-2,12):
		for z in range(-2,5): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	view.world = world
	view.colony.initialize(Vector3i(-2,50,0))
	view.colony.terrain = world
	view.colony.builder.terrain = world
	view.colony.logistics.terrain = world
	view.status = Label.new()
	view.place_material_selector = OptionButton.new()
	var jobs = view.colony.builder
	var menu := {"build_door":jobs.DOOR_JOB,"build_bed":jobs.BED_JOB,"build_house":view.HOUSE_SHELL}
	for command in menu:
		view.place_material_selector.add_item(command,int(menu[command]))
	for command in menu:
		view.selection_stage = 2
		view._management_command(command)
		_check(view.place_material == int(menu[command]) and view.action_mode == "Place" and view.selection_stage == 0,"Construction catalog shortcut: "+command)
	_check(view.status.text.contains("248 Planks"),"House catalog shows alternate recipes")
	var bed := Vector3i(3,50,0)
	var door := Vector3i(5,50,0)
	var dirt := Vector3i(7,50,0)
	var stone := Vector3i(8,50,0)
	_check(jobs.designate(bed,jobs.BED_JOB) and jobs.designate(door,jobs.DOOR_JOB) and jobs.designate(dirt,World.Block.DIRT) and jobs.designate(stone,World.Block.STONE),"Mixed construction catalog orders")
	jobs.delivered_wood[bed] = jobs.WOOD_COST
	jobs.delivered_material[bed] = Resources.PLANKS
	jobs.set_order_state([Vector2i(bed.x,bed.z)],"high")
	_check(jobs.order_anchor_at(bed+Vector3i.BACK) == bed and jobs.order_anchor_at(door+Vector3i.UP) == door,"Inspect entire furniture footprint")
	_check(jobs.order_details(bed).contains("4 Planks delivered") and jobs.order_details(bed).contains("Priority: High"),"Inspector reports actual typed escrow")
	var before: Dictionary = jobs.snapshot()
	var summary: String = jobs.construction_summary()
	_check(summary.contains("Queued: 4 / 64") and summary.contains("Alternative total recipes: 2 Wood OR 4 Planks") and summary.contains("Delivered escrow: 0 Wood, 4 Planks") and summary.contains("1 Dirt, 1 Dressed Stone"),"Construction summary separates demand from escrow")
	_check(jobs.snapshot() == before,"Construction inspector is read-only")
	view.place_material_selector.free()
	view.status.free()
	view.free()

class FaceView extends "res://world/world_view.gd":
	var face := Vector3.RIGHT
	var target := Vector3i.ZERO
	func _ray_hit(_screen: Vector2) -> Dictionary:
		return {"position":Vector3(4,50.5,0.5) if face.x > 0.0 else Vector3(3,50.5,0.5),"normal":face}
	func _place_at(p: Vector3i) -> void:
		target = p

func _check_large_area_and_side_face() -> void:
	var face_view := FaceView.new()
	face_view.action_mode = "Place"
	face_view.pick_block(Vector2.ZERO)
	_check(face_view.target == Vector3i(4,50,0),"Right face targets the next block at the same height")
	face_view.face = Vector3.LEFT
	face_view.pick_block(Vector2.ZERO)
	_check(face_view.target == Vector3i(2,50,0),"Left face targets the previous block at the same height")
	face_view.free()
	var view := AreaView.new()
	var world := FlatWorld.new()
	for x in range(3,12):
		for z in range(9): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	view.world = world
	view.colony.initialize(Vector3i.ZERO)
	view.colony.builder.terrain = world
	view.status = Label.new()
	view.area_material_selector = OptionButton.new()
	view.area_material_selector.add_item("Dirt",World.Block.DIRT)
	view.selection_first = Vector3i(3,49,0)
	view.selection_last = Vector3i(11,49,8)
	view.selection_stage = 2
	view.area_intent = "Place"
	view._confirm_area_intent()
	_check(view.pending_area.get("count") == 81 and view.selection_stage == 0,"Confirm retains the entire large area")
	for i in 9: view._feed_area_batch()
	_check(view.colony.builder.orders.size() == 64 and view.pending_area.get("cursor") == 64,"Large area waits at the active job cap")
	for p in view.colony.builder.orders.keys().slice(0,17):
		world.set_block(p,World.Block.DIRT)
		view.colony.builder.cancel(p)
	for i in 3: view._feed_area_batch()
	_check(view.pending_area.is_empty() and view.colony.builder.orders.size() == 64 and view.colony.builder.orders.has(Vector3i(11,50,8)),"All remaining columns enter the queue when slots open")
	view.colony.dig.terrain = world
	view.colony.mining.terrain = world
	view.selection_first = Vector3i(3,49,0)
	view.selection_last = Vector3i(11,49,8)
	view.selection_stage = 2
	view.area_intent = "Mine"
	view.dig_depth = 1
	view._confirm_area_intent()
	view._feed_area_batch()
	_check(view.colony.dig.columns.size() == 8 and view.pending_area.get("cursor") == 8,"Large excavation sends a bounded batch to the real dig planner")
	view.area_material_selector.free()
	view.status.free()
	view.free()
