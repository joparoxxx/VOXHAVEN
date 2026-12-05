extends Node3D
const World = preload("res://world/voxel_world.gd")
const Mesher = preload("res://world/chunk_mesh.gd")
const Save = preload("res://world/world_save.gd")
const Decor = preload("res://world/terrain_decor.gd")
const Atlas = preload("res://world/terrain_atlas.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const ColonistView = preload("res://colony/colonist_view.gd")
var colony := Colony.new()
var colonist_views: Dictionary = {}
var atlas: Dictionary = {}
const SAVE_PATH := "user://world.json"
const TEST_SAVE_PATH := "user://developer-test-world.json"
const TEST_MODE_KEY := &"voxhaven_developer_test"
const ASSET_LAB := "res://scenes/asset_lab.tscn"
const MIN_RADIUS := 2
const MAX_RADIUS := 4
const UNLOAD_BUFFER := 1
var render_radius := MIN_RADIUS
var worker := Thread.new()
var active_key := Vector2i.ZERO
var revision := 0
var active_revision := 0
var place_mode := false
var developer_test := false
var world_smoke := false
var remove_mode := false
var place_block := World.Block.DIRT
var developer_panel: PanelContainer
var developer_status: Label
var mining_designations: Dictionary = {}
var designation_markers: Dictionary = {}
var status: Label
var world := World.new(123)
var chunks: Dictionary = {}
var pending: Array[Vector2i] = []
var focus := Vector3(8,28,8)
var camera: Camera3D
var material := StandardMaterial3D.new()
var yaw := 0.7
var home_focus := Vector3.ZERO
var simulation_speed := 1.0
var selected_index := -1
var info: Label
var speed_button: Button
var autosave_elapsed := 0.0
const MIN_ZOOM := 12.0
const MAX_ZOOM := 48.0
var zoom := 32.0
var center_chunk := Vector2i(999999,999999)

func _ready() -> void:
	world_smoke = "--world-smoke" in OS.get_cmdline_user_args()
	developer_test = OS.is_debug_build() and bool(get_tree().get_meta(TEST_MODE_KEY, false))
	if not world_smoke:
		var restored := Save.restore(save_path())
		if restored != null: world = restored
	var spawn := world.find_spawn()
	focus = Vector3(spawn)+Vector3(0.5,1.0,0.5)
	home_focus = focus
	atlas = Atlas.build_lookup()
	material.albedo_texture = load(Atlas.ROOT+"block_bits_texture.png")
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55,-35,0)
	add_child(light)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("91b7d0")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.65
	add_child(env)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(camera)
	camera.make_current()
	update_camera()
	refresh_chunks()
	spawn_colony(spawn)
	var layer := CanvasLayer.new()
	add_child(layer)
	var bar := HBoxContainer.new()
	bar.position = Vector2(16,16)
	layer.add_child(bar)
	var actions := ["Mine", "Place", "Save"]
	if OS.is_debug_build():
		actions.append("Developer Test" if not developer_test else "Test Tools")
	for title in actions:
		var button := Button.new()
		button.text = title
		button.custom_minimum_size = Vector2(90,48)
		bar.add_child(button)
		button.pressed.connect(select_action.bind(title))
	for direction in [-1,1]:
		var zoom_button := Button.new()
		zoom_button.text = "+" if direction < 0 else "-"
		zoom_button.custom_minimum_size = Vector2(56,48)
		bar.add_child(zoom_button)
		zoom_button.pressed.connect(step_zoom.bind(direction))
	status = Label.new()
	status.text = "Mine: tap a solid block to designate it"
	var controls := VBoxContainer.new()
	controls.position = Vector2(16,76)
	layer.add_child(controls)
	var camera_bar := HBoxContainer.new()
	controls.add_child(camera_bar)
	for title in ["Rotate L","Rotate R","Reset","Colonist","Focus","1x"]:
		var button := Button.new()
		button.text = title
		button.custom_minimum_size = Vector2(76,48)
		camera_bar.add_child(button)
		button.pressed.connect(test_control.bind(title))
		if title == "1x": speed_button = button
	controls.add_child(status)
	info = Label.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.add_child(info)
	if developer_test:
		selected_index = 0
		build_developer_panel(controls)
		status.text = "Developer test world • saves are separate"

func save_path() -> String:
	return TEST_SAVE_PATH if developer_test else SAVE_PATH

func confirm_developer_mode() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Developer Test Mode"
	dialog.dialog_text = "Open the separate test world? Save your normal terrain first to keep unsaved edits."
	add_child(dialog)
	dialog.confirmed.connect(reload_mode.bind(true))
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

func reload_mode(enabled: bool) -> void:
	get_tree().set_meta(TEST_MODE_KEY, enabled)
	if get_tree().reload_current_scene() != OK:
		get_tree().set_meta(TEST_MODE_KEY, developer_test)
		status.text = "Could not reload the world"

func build_developer_panel(parent: Control) -> void:
	developer_panel = PanelContainer.new()
	parent.add_child(developer_panel)
	var layout := VBoxContainer.new()
	developer_panel.add_child(layout)
	var heading := Label.new()
	heading.text = "Developer Test • terrain and colony"
	layout.add_child(heading)
	developer_status = Label.new()
	layout.add_child(developer_status)

	var actions := GridContainer.new()
	actions.columns = 3
	layout.add_child(actions)
	var blocks := OptionButton.new()
	for block_name in World.Block.keys():
		var block: int = World.Block[block_name]
		if block != World.Block.AIR:
			blocks.add_item("Place " + block_name.capitalize(), block)
	blocks.select(blocks.get_item_index(World.Block.DIRT))
	blocks.item_selected.connect(func(index: int) -> void:
		place_block = blocks.get_item_id(index) as World.Block
		select_action("Place")
	)
	actions.add_child(blocks)
	add_test_button(actions, "Remove block", select_action.bind("Remove"))
	add_test_button(actions, "Step 1 second", step_colony)
	add_test_button(actions, "Stress colonist", set_colonist_needs.bind(true))
	add_test_button(actions, "Restore colonist", set_colonist_needs.bind(false))
	add_test_button(actions, "Reload test save", reload_mode.bind(true))
	add_test_button(actions, "Asset Lab", open_asset_lab)
	add_test_button(actions, "Exit to normal world", reload_mode.bind(false))
	add_test_button(actions, "Hide tools", developer_panel.hide)
	for child in actions.get_children():
		child.custom_minimum_size.y = 48

func add_test_button(parent: Control, title: String, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.pressed.connect(action)
	parent.add_child(button)

func step_colony() -> void:
	simulation_speed = 0.0
	speed_button.text = "Resume"
	colony.advance(Colony.STEP)

func set_colonist_needs(stressed: bool) -> void:
	var colonist = colony.colonists[selected_index]
	colonist.hunger = 95.0 if stressed else 0.0
	colonist.thirst = 95.0 if stressed else 0.0
	colonist.stamina = 15.0 if stressed else 100.0
	colonist.health = 100.0
	colonist.happiness = 70.0
	colonist.route.clear()
	colonist.actions.clear()
	colonist.next_decision = colony.elapsed

func open_asset_lab() -> void:
	if get_tree().change_scene_to_file(ASSET_LAB) != OK:
		status.text = "Could not open Asset Lab"

func test_control(action: String) -> void:
	match action:
		"Rotate L": yaw -= PI/4.0
		"Rotate R": yaw += PI/4.0
		"Reset":
			focus = home_focus
			yaw = 0.7
			zoom = 32.0
		"Colonist":
			if not colony.colonists.is_empty():
				selected_index = (selected_index+1)%colony.colonists.size()
		"Focus":
			if selected_index >= 0 and selected_index < colony.colonists.size():
				focus = Vector3(colony.colonists[selected_index].position)+Vector3(0.5,0.5,0.5)
		"1x":
			simulation_speed = fmod(simulation_speed+1.0,4.0)
			speed_button.text = "Resume" if simulation_speed == 0.0 else "%dx" % int(simulation_speed)
	update_camera()
	refresh_chunks()

func update_info() -> void:
	if info == null: return
	info.text = "FPS: %d | Chunks: %d | Colony time: %ds | Mining jobs: %d" % [Engine.get_frames_per_second(),chunks.size(),int(colony.elapsed),mining_designations.size()]
	if selected_index >= 0 and selected_index < colony.colonists.size():
		var c = colony.colonists[selected_index]
		info.text += "\n%s | %s | HP %d | Hunger %d | Thirst %d | Stamina %d | Mood %d" % [c.display_name,c.activity,int(c.health),int(c.hunger),int(c.thirst),int(c.stamina),int(c.happiness)]
		if developer_test and developer_panel.visible:
			var biome: int = world.biome_at(c.position.x, c.position.z)
			developer_status.text = "Seed %d • %s • %s\n%d queued chunks • %d voxel edits • %d route steps" % [
				world.world_seed, World.Biome.keys()[biome].capitalize(), str(c.position),
				pending.size(), world.edits.size(), c.route.size()
			]

func select_action(action: String) -> void:
	match action:
		"Developer Test":
			confirm_developer_mode()
		"Test Tools":
			developer_panel.visible = not developer_panel.visible
		"Save":
			status.text = "Terrain saved" if Save.save(world, save_path()) else "Save failed"
		"Mine":
			place_mode = false
			remove_mode = false
			status.text = "Mine: tap a solid block to designate it"
		"Place":
			place_mode = true
			remove_mode = false
			status.text = "Place %s: tap a surface" % World.Block.keys()[place_block].capitalize()
		"Remove":
			place_mode = false
			remove_mode = true
			status.text = "Remove: tap a solid block"

func pick_block(screen: Vector2) -> void:
	var start := camera.project_ray_origin(screen)
	var end := start + camera.project_ray_normal(screen)*200.0
	var query := PhysicsRayQueryParameters3D.create(start,end)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty(): return
	var point: Vector3 = hit.position + hit.normal*(0.01 if place_mode else -0.01)
	var p := Vector3i(point.floor())
	if place_mode:
		if edit_block(p,place_block): status.text = "Block placed"
	elif remove_mode:
		if world.block_at(p) != World.Block.AIR and edit_block(p,World.Block.AIR):
			status.text = "Block removed"
	else:
		if world.block_at(p) == World.Block.AIR:
			status.text = "Cannot designate air"
		elif mining_designations.has(p):
			remove_mining_designation(p)
			status.text = "Mining designation cancelled"
		else:
			add_mining_designation(p)
			status.text = "Mining designated at %s" % str(p)

func add_mining_designation(p: Vector3i) -> void:
	mining_designations[p] = true
	var marker := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 1.025
	marker.mesh = cube
	var overlay := StandardMaterial3D.new()
	overlay.albedo_color = Color(1.0, 0.65, 0.1, 0.28)
	overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	overlay.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	marker.material_override = overlay
	marker.position = Vector3(p) + Vector3.ONE * 0.5
	add_child(marker)
	designation_markers[p] = marker

func remove_mining_designation(p: Vector3i) -> void:
	mining_designations.erase(p)
	if designation_markers.has(p):
		designation_markers[p].queue_free()
		designation_markers.erase(p)

func step_zoom(direction: int) -> void:
	set_zoom(zoom * pow(1.2,direction))

func set_zoom(value: float) -> void:
	zoom = clampf(value,MIN_ZOOM,MAX_ZOOM)
	update_camera()
	refresh_chunks()

func update_camera() -> void:
	camera.size = zoom
	camera.position = focus + Vector3(sin(yaw)*40,40,cos(yaw)*40)
	camera.look_at(focus)

func refresh_chunks() -> void:
	var next := world.chunk_of(Vector3i(focus.floor()))
	var viewport_size := get_viewport().get_visible_rect().size
	var desired := clampi(ceili(zoom * maxf(1.0,viewport_size.x/maxf(1.0,viewport_size.y)) / 32.0)+1,MIN_RADIUS,MAX_RADIUS)
	if world_smoke: desired = MIN_RADIUS
	if next == center_chunk and desired == render_radius: return
	center_chunk = next
	render_radius = desired
	pending.clear()
	for key in chunks.keys():
		if absi(key.x-next.x)>render_radius+UNLOAD_BUFFER or absi(key.y-next.y)>render_radius+UNLOAD_BUFFER:
			chunks[key].queue_free()
			chunks.erase(key)
	for z in range(-render_radius,render_radius+1):
		for x in range(-render_radius,render_radius+1):
			var key := next+Vector2i(x,z)
			if not chunks.has(key) and not (worker.is_started() and key == active_key and active_revision == revision): pending.append(key)
	pending.sort_custom(func(a: Vector2i,b: Vector2i) -> bool: return a.distance_squared_to(center_chunk) < b.distance_squared_to(center_chunk))

func _process(_delta: float) -> void:
	if simulation_speed > 0.0: colony.advance(_delta*simulation_speed)
	update_info()
	if not world_smoke:
		autosave_elapsed += _delta
		if autosave_elapsed >= 60.0:
			autosave_elapsed = 0.0
			if not Save.save(world,save_path()): status.text = "Autosave failed"
	for colonist in colony.colonists:
		if colonist_views.has(colonist.id):
			var view = colonist_views[colonist.id]
			view.visible = chunks.has(world.chunk_of(colonist.position)) and colonist.health > 0.0
			view.sync_state(colonist,_delta)
	if worker.is_started() and not worker.is_alive():
		var arrays: Array = worker.wait_to_finish()
		if active_revision == revision and in_window(active_key):
			build_chunk(active_key,Mesher.upload(arrays))
		elif in_window(active_key) and not pending.has(active_key):
			pending.append(active_key)
	if not worker.is_started() and not pending.is_empty():
		active_key = pending.pop_front()
		active_revision = revision
		var snapshot := World.new(world.world_seed)
		snapshot.edits = world.edits.duplicate()
		if worker.start(Mesher.generate.bind(snapshot,active_key,atlas)) != OK:
			build_chunk(active_key,Mesher.upload(Mesher.generate(snapshot,active_key,atlas)))
	if world_smoke and pending.is_empty() and not worker.is_started():
		get_tree().quit(0 if chunks.size() == (MIN_RADIUS*2+1)*(MIN_RADIUS*2+1) else 1)

func in_window(key: Vector2i) -> bool:
	return absi(key.x-center_chunk.x)<=render_radius and absi(key.y-center_chunk.y)<=render_radius

func _exit_tree() -> void:
	if worker.is_started(): worker.wait_to_finish()

func build_chunk(key: Vector2i, mesh: ArrayMesh) -> void:
	if chunks.has(key):
		chunks[key].queue_free()
		chunks.erase(key)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = Vector3(key.x*16,0,key.y*16)
	add_child(node)
	if mesh.get_surface_count()>0: node.create_trimesh_collision()
	Decor.populate(world,key,node)
	chunks[key] = node

func edit_block(p: Vector3i, block: int) -> bool:
	if not world.set_block(p,block): return false
	if mining_designations.has(p): remove_mining_designation(p)
	revision += 1
	var key := world.chunk_of(p)
	for offset in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		var affected: Vector2i = key+offset
		if chunks.has(affected) and not pending.has(affected): pending.append(affected)
	return true

var touch_points: Dictionary = {}
var touch_start := Vector2.ZERO
var touch_dragged := false
var multi_touch := false

func pan_camera(movement: Vector2) -> void:
	var height := maxf(1.0,get_viewport().get_visible_rect().size.y)
	focus += Vector3(-movement.x,0,-movement.y).rotated(Vector3.UP,yaw)*zoom/height
	update_camera()
	refresh_chunks()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if touch_points.is_empty():
				touch_start = event.position
				touch_dragged = false
				multi_touch = false
			touch_points[event.index] = event.position
			if touch_points.size() > 1: multi_touch = true
		elif touch_points.has(event.index):
			touch_points.erase(event.index)
			if touch_points.is_empty() and not multi_touch and not touch_dragged and not event.canceled:
				pick_block(event.position)
		return
	if event is InputEventScreenDrag:
		if not touch_points.has(event.index): return
		if touch_points.size() == 2:
			var other := Vector2.ZERO
			for index in touch_points:
				if index != event.index: other = touch_points[index]
			var previous: Vector2 = touch_points[event.index]
			var old_distance := previous.distance_to(other)
			var new_distance: float = event.position.distance_to(other)
			if old_distance > 8.0 and new_distance > 8.0:
				set_zoom(zoom * old_distance / new_distance)
		elif touch_points.size() == 1 and not multi_touch:
			if event.position.distance_to(touch_start) > 12: touch_dragged = true
			if touch_dragged: pan_camera(event.relative)
		touch_points[event.index] = event.position
		return
	if event is InputEventMagnifyGesture:
		if touch_points.is_empty(): set_zoom(zoom/maxf(event.factor,0.01))
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT: pick_block(event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP: step_zoom(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN: step_zoom(1)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and touch_points.is_empty():
		pan_camera(event.relative)

func spawn_colony(spawn: Vector3i) -> void:
	colony.initialize(spawn+Vector3i.UP)
	colony.terrain = world
	var candidates: Array[Vector3i] = []
	for radius in range(0,9):
		for z in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(z)) != radius: continue
				for y in range(World.HEIGHT-2,0,-1):
					var p := Vector3i(spawn.x+x,y,spawn.z+z)
					if world.block_at(p-Vector3i.UP) != World.Block.AIR and world.block_at(p) == World.Block.AIR and world.block_at(p+Vector3i.UP) == World.Block.AIR:
						candidates.append(p)
						break
				if candidates.size() >= 3: break
			if candidates.size() >= 3: break
		if candidates.size() >= 3: break
	for i in mini(candidates.size(),colony.colonists.size()):
		var colonist = colony.colonists[i]
		colonist.position = candidates[i]
		var view := ColonistView.new()
		add_child(view)
		view.setup(colonist)
		view.visible = false
		colonist_views[colonist.id] = view
