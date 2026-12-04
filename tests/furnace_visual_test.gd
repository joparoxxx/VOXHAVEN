extends SceneTree
const Furnace = preload("res://world/furnace_view.gd")
const Craft = preload("res://colony/craft_jobs.gd")
const Worker = preload("res://colony/colonist_state.gd")
const OUT := "res://visual_test_output/"
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool,label: String) -> void:
	if ok: print("PASS: ",label)
	else:
		failures += 1
		printerr("FAIL: ",label)

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		quit(1)
		return
	root.size = Vector2i(800,600)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var scene := Node3D.new()
	root.add_child(scene)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("34465c")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.65
	scene.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45,30,0)
	scene.add_child(sun)
	var furnace := Furnace.new()
	scene.add_child(furnace)
	var mesh := Furnace.body_mesh()
	check(mesh != null,"existing furnace asset reused")
	if mesh == null:
		quit(1)
		return
	check(mesh.get_surface_count() == 1,"one body surface and shared atlas")
	if mesh.get_surface_count() != 1:
		quit(1)
		return
	var body_arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = body_arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = body_arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = body_arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = body_arrays[Mesh.ARRAY_INDEX]
	check(vertices.size() == 328 and normals.size() == vertices.size() and uv.size() == vertices.size(),"complete vertex, normal and UV channels")
	var tangent_data: Variant = body_arrays[Mesh.ARRAY_TANGENT]
	check(tangent_data == null or tangent_data.size() == vertices.size()*4,"no stale tangent channel")
	var valid_indices := true
	for index in indices:
		if index < 0 or index >= vertices.size(): valid_indices = false
	check(valid_indices and indices.size() == 492,"all body and chimney triangles present")
	check(indices.size()/3+Furnace.FLAME_COUNT*12 == 200,"body and flame triangle budget")
	check(absf(mesh.get_aabb().size.y-1.3125) < 0.001 and absf(mesh.get_aabb().position.y) < 0.001,"chimney height and bottom origin")
	check(mesh.surface_get_material(0) != null and furnace.body.mesh == mesh,"valid shared body material in displayed mesh")
	var processor := Craft.new()
	processor.furnace_mode = true
	processor.station = Vector3i.ZERO
	var worker := Worker.new(1,"Tester",Vector3i.ZERO)
	processor.workers = [worker]
	processor.worker_id = 1
	check(not Furnace.active_processing(processor),"no fire without delivered fuel")
	processor.buffered = 1
	processor.fuel_paid = true
	processor.delivering = true
	check(not Furnace.active_processing(processor),"no fire during delivery")
	processor.delivering = false
	check(not Furnace.active_processing(processor),"queued fuel not yet processing")
	worker.activity = "Processing Copper ingot"
	worker.work_progress = 0.25
	check(Furnace.active_processing(processor),"fire bound to actual work")
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.3
	scene.add_child(camera)
	camera.position = Vector3(1.6,1.55,3.4)
	camera.look_at(Vector3(0,0.62,0))
	camera.make_current()
	var idle := await capture("17_furnace_idle.png")
	check(nonempty_body(idle),"opaque furnace body visible before ignition")
	furnace.set_burning(Furnace.active_processing(processor),false)
	check(furnace.fire.visible and not furnace.glow.visible,"active flames with cheap lighting")
	var active := await capture("18_furnace_active.png")
	var transform_before := furnace.fire.multimesh.get_instance_transform(0)
	furnace.tick(0.24)
	check(not transform_before.is_equal_approx(furnace.fire.multimesh.get_instance_transform(0)),"actual flame geometry animates")
	var moving := await capture("19_furnace_flicker.png")
	check(image_delta(idle,active) > 0.0001,"ignition visible in render")
	check(image_delta(active,moving) > 0.00001,"flicker visible in render")
	furnace.set_burning(true,true)
	check(furnace.glow.visible and not furnace.glow.shadow_enabled,"optional bounded shadowless glow")
	furnace.tick(0.0)
	var paused := furnace.phase
	furnace.tick(0.0)
	check(furnace.phase == paused,"pause freezes fire animation")
	processor.worker_id = 0
	furnace.set_burning(Furnace.active_processing(processor),true)
	check(not furnace.fire.visible and not furnace.glow.visible,"completion or cancellation extinguishes fire")
	var off := await capture("20_furnace_extinguished.png")
	check(image_delta(idle,off) <= 0.025,"idle appearance restored")
	print("Furnace visual failures: ",failures)
	quit(0 if failures == 0 else 1)

func capture(name: String) -> Image:
	for frame in 2:
		await process_frame
		await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image()
	if result == null or result.is_empty():
		check(false,"render "+name)
		return null
	check(result.save_png(OUT+name) == OK,"saved "+name)
	return result

func image_delta(a: Image,b: Image) -> float:
	if a == null or b == null or a.get_size() != b.get_size(): return 1.0
	var sum := 0.0
	var count := 0
	for y in range(0,a.get_height(),2):
		for x in range(0,a.get_width(),2):
			var p := a.get_pixel(x,y)
			var q := b.get_pixel(x,y)
			sum += (absf(p.r-q.r)+absf(p.g-q.g)+absf(p.b-q.b))/3.0
			count += 1
	return sum/maxi(1,count)

func nonempty_body(image: Image) -> bool:
	if image == null or image.is_empty(): return false
	var background := image.get_pixel(0,0)
	var hits := 0
	for y in range(image.get_height()/4, image.get_height()*3/4,4):
		for x in range(image.get_width()/4,image.get_width()*3/4,4):
			var c := image.get_pixel(x,y)
			if absf(c.r-background.r)+absf(c.g-background.g)+absf(c.b-background.b) > 0.10: hits += 1
	return hits > 40
