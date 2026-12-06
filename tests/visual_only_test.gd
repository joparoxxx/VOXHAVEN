extends SceneTree
## Isolated renderer fixture. No WorldView, colonist AI, saves, or APK export.
const Atlas = preload("res://world/terrain_atlas.gd")
const World = preload("res://world/voxel_world.gd")
const Mesher = preload("res://world/chunk_mesh.gd")
const Relief = preload("res://world/terrain_relief.gd")
const Style = preload("res://world/visual_style.gd")
const FX = preload("res://world/visual_fx.gd")
const Weather = preload("res://world/ambient_weather.gd")
const Trees = preload("res://world/tree_visual_library.gd")
const Plants = preload("res://world/small_vegetation.gd")
const CL1 = preload("res://colony/cl1_visual_library.gd")
const OUT := "res://visual_test_output/"
var failures := 0
var baseline_dir := OS.get_environment("VOXHAVEN_VISUAL_BASELINE")

func check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ",description)
	else:
		failures += 1
		printerr("FAIL: ",description)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Visual test requires Xvfb or a real display")
		quit(1)
		return
	root.size = Vector2i(960,540)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var image := Image.load_from_file(Atlas.TEXTURE_PATH)
	check(image != null and not image.is_empty(),"atlas loads")
	if image == null or image.is_empty():
		quit(1)
		return
	check(image.get_size() == Vector2i(512,512),"atlas dimensions")
	if image.get_size() != Vector2i(512,512):
		quit(1)
		return
	var padding_ok := true
	var detail_ok := true
	for tile in 85:
		var ox := (tile % 12)*40
		var oy := floori(float(tile)/12.0)*40
		var unique := {}
		for y in 40:
			for x in 40:
				var pixel := image.get_pixel(ox+x,oy+y)
				var expected := image.get_pixel(ox+clampi(x,4,35),oy+clampi(y,4,35))
				padding_ok = padding_ok and pixel == expected
				if x >= 4 and x <= 35 and y >= 4 and y <= 35: unique[pixel] = true
		detail_ok = detail_ok and unique.size() > 1
	check(padding_ok,"85 tiles have extruded padding")
	check(detail_ok,"85 tiles contain actual color detail")
	var texture := Atlas.texture_with_mipmaps()
	check(texture != null and texture.get_image().has_mipmaps(),"runtime texture has mipmaps")
	var world := World.new(123)
	for block in range(1,12):
		var p := Vector3i(2+((block-1)%4)*3,58,2+floori(float(block-1)/4.0)*3)
		world.set_block(p,block)
	# Recessed corner fixture at y=60, out of natural terrain.
	var p := Vector3i(13,60,13)
	world.set_block(p,World.Block.STONE)
	var empty_ao := Mesher.face_ao(world,world.generate_chunk(Vector2i.ZERO),Vector3i.ZERO,p,Vector3i.UP,63)
	world.set_block(p+Vector3i.UP+Vector3i.RIGHT,World.Block.STONE)
	world.set_block(p+Vector3i.UP+Vector3i.BACK,World.Block.STONE)
	var corner_ao := Mesher.face_ao(world,world.generate_chunk(Vector2i.ZERO),Vector3i.ZERO,p,Vector3i.UP,63)
	check(minimum_ao(empty_ao) == 1.0 and minimum_ao(corner_ao) < 0.8,"AO darkens occupied corner")
	var cut_ao := Mesher.face_ao(world,world.generate_chunk(Vector2i.ZERO),Vector3i.ZERO,p,Vector3i.UP,60)
	check(minimum_ao(cut_ao) == 1.0,"AO excludes hidden cutaway layers")
	var lookup := Atlas.build_lookup()
	var arrays := Mesher.generate(world,Vector2i.ZERO,lookup)
	var again := Mesher.generate(world,Vector2i.ZERO,lookup)
	var bare := Mesher.generate(world,Vector2i.ZERO)
	check(arrays[Mesh.ARRAY_VERTEX] == bare[Mesh.ARRAY_VERTEX] and arrays[Mesh.ARRAY_INDEX] == bare[Mesh.ARRAY_INDEX],"visual detail preserves collision mesh")
	check(arrays[Mesh.ARRAY_COLOR] == again[Mesh.ARRAY_COLOR],"deterministic vertex shading")
	var relief: Array = arrays[Mesh.ARRAY_MAX+1]
	check(relief[Mesh.ARRAY_VERTEX].size() <= Relief.MAX_PATCHES*Relief.TRIANGLES_PER_PATCH*3,"relief triangle budget")
	var scene := Node3D.new()
	root.add_child(scene)
	var solid := MeshInstance3D.new()
	solid.mesh = Mesher.upload(arrays)
	var material := ShaderMaterial.new()
	material.shader = preload("res://world/terrain_soft_palette.gdshader")
	material.set_shader_parameter("terrain_texture",texture)
	solid.material_override = material
	scene.add_child(solid)
	var detail := MeshInstance3D.new()
	detail.mesh = Mesher.upload_relief(arrays)
	detail.material_override = material
	scene.add_child(detail)
	var water := MeshInstance3D.new()
	water.mesh = Mesher.upload_water(arrays)
	var water_mat := ShaderMaterial.new()
	water_mat.shader = preload("res://world/water_surface.gdshader")
	water_mat.set_shader_parameter("ripple_speed",0.0)
	water.material_override = water_mat
	scene.add_child(water)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("91b7d0")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	scene.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55,-35,0)
	scene.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 13.0
	camera.far = 40.0
	scene.add_child(camera)
	camera.position = Vector3(19,74,22)
	camera.look_at(Vector3(7,59,6))
	camera.make_current()
	Style.lighting(env.environment,sun,12.0,1.0,Style.preset(1))
	check(not sun.shadow_enabled and not env.environment.fog_enabled,"medium keeps expensive effects disabled")
	var day := await capture("01_materials_day.png")
	var repeated := await capture("01_repeat_static.png")
	check(image_delta(day,repeated) <= 0.025,"static screenshot repeat stability")
	camera.size = 6.0
	camera.position = Vector3(13,65,13)
	camera.look_at(Vector3(6,59,5))
	check(camera.is_position_in_frustum(Vector3(6,59,5)),"close-up focus inside camera frustum")
	await capture("02_close_up.png")
	camera.size = 13.0
	camera.position = Vector3(19,74,22)
	camera.look_at(Vector3(7,59,6))
	Style.lighting(env.environment,sun,0.0,0.0,Style.preset(1))
	var night := await capture("03_materials_night.png")
	check(image_delta(day,night) > 0.03,"day and night render differently")
	Style.lighting(env.environment,sun,17.5,0.45,Style.preset(2))
	check(sun.shadow_enabled and env.environment.fog_enabled,"high enables shadows and fog")
	check(sun.light_color.r > sun.light_color.b,"warm twilight tint")
	await capture("04_twilight_high.png")
	Style.lighting(env.environment,sun,12.0,1.0,Style.preset(2),false)
	check(not sun.shadow_enabled and not env.environment.fog_enabled,"cutaway disables shadows and fog")
	Style.lighting(env.environment,sun,12.0,1.0,Style.preset(1))
	test_settings()
	var fx := FX.new()
	scene.add_child(fx)
	fx.set_limit(12)
	fx.set_cracks({Vector3i(5,58,5):0.85})
	check(fx.cracks.size() == 1 and fx.cracks[0].visible,"active crack overlay")
	fx.burst(Vector3i(5,59,5),Color("a9a7a0"))
	fx.burst(Vector3i(8,59,5),Color("9b7141"),true)
	check(fx.particles.size() == 12 and fx.batch.multimesh.visible_instance_count == 12,"particle pool capped")
	fx.tick(0.08)
	await capture("05_work_effects.png")
	fx.clear_crack(Vector3i(5,58,5))
	check(not fx.cracks[0].visible,"completed block hides crack")
	fx.tick(2.0)
	check(fx.particles.is_empty() and fx.batch.multimesh.visible_instance_count == 0,"particles retire")
	fx.set_limit(0)
	fx.burst(Vector3i.ZERO,Color.WHITE)
	check(fx.particles.is_empty(),"custom zero particles")
	var tree := MeshInstance3D.new()
	tree.mesh = Trees.mesh_for(0)
	tree.position = Vector3(11.5,59.0,5.5)
	scene.add_child(tree)
	var grass := MeshInstance3D.new()
	grass.mesh = Plants.build_mesh({Vector3i(8,59,5):0},Vector3.ZERO)
	scene.add_child(grass)
	Trees.set_wind(false)
	Plants.set_wind(false)
	var tm := tree.mesh.surface_get_material(0) as ShaderMaterial
	var pm := grass.mesh.surface_get_material(0) as ShaderMaterial
	check(tm != null and pm != null,"vegetation uses shared shader materials")
	if tm != null and pm != null:
		check(tm.get_shader_parameter("atlas") != null and pm.get_shader_parameter("atlas") != null,"vegetation textures bound")
		check(is_zero_approx(float(tm.get_shader_parameter("wind_strength"))) and is_zero_approx(float(pm.get_shader_parameter("wind_strength"))),"low disables wind")
		Trees.set_wind(true)
		Plants.set_wind(true)
		check(float(tm.get_shader_parameter("wind_strength")) > 0.0 and float(pm.get_shader_parameter("wind_strength")) > 0.0,"wind enabled on shared materials")
	var character_scene := CL1.scene_for("male_colonist")
	check(character_scene != null,"character imports for consistency fixture")
	if character_scene != null:
		var character := character_scene.instantiate() as Node3D
		if character != null:
			character.position = Vector3(2.5,59.0,5.5)
			scene.add_child(character)
			check(CL1.has_all_clips(character),"character five animation clips present")
	await capture("06_asset_consistency.png")
	var weather := Weather.new()
	scene.add_child(weather)
	weather.set_mode(1)
	weather.tick(0.25,Vector3(7,59,6))
	check(weather.visible and weather.batch.multimesh.instance_count == Weather.COUNT and weather.batch.multimesh.visible_instance_count == Weather.RAIN_COUNT,"bounded rain preview")
	await capture("07_rain.png")
	weather.set_mode(2)
	weather.tick(0.25,Vector3(7,59,6))
	await capture("08_snow.png")
	weather.tick(0.0,Vector3.ZERO,false)
	check(not weather.visible,"cutaway hides weather")
	weather.set_mode(0)
	report_budgets()
	print("Visual suite failures: ",failures)
	quit(0 if failures == 0 else 1)

func capture(name: String) -> Image:
	await process_frame
	await RenderingServer.frame_post_draw
	var screenshot := root.get_texture().get_image()
	if screenshot == null or screenshot.is_empty():
		check(false,"nonempty screenshot "+name)
		return null
	var colors := {}
	for y in range(0,screenshot.get_height(),8):
		for x in range(0,screenshot.get_width(),8):
			colors[screenshot.get_pixel(x,y)] = true
	check(colors.size() > 16,"nonblank rendered image "+name)
	check(screenshot.save_png(OUT+name) == OK,"saved "+name)
	if not baseline_dir.is_empty():
		var reference_path := baseline_dir.path_join(name)
		if FileAccess.file_exists(reference_path):
			var reference := Image.load_from_file(reference_path)
			check(image_delta(reference,screenshot) <= 0.06,"approved baseline "+name)
		else:
			print("NOT RUN: baseline unavailable ",name)
	return screenshot

func minimum_ao(values: PackedFloat32Array) -> float:
	var result := 1.0
	for value in values: result = minf(result,value)
	return result

func image_delta(a: Image,b: Image) -> float:
	if a == null or b == null or a.get_size() != b.get_size(): return 1.0
	var sum := 0.0
	var count := 0
	for y in range(0,a.get_height(),4):
		for x in range(0,a.get_width(),4):
			var p := a.get_pixel(x,y)
			var q := b.get_pixel(x,y)
			sum += (absf(p.r-q.r)+absf(p.g-q.g)+absf(p.b-q.b))/3.0
			count += 1
	return sum/maxi(1,count)

func test_settings() -> void:
	check(not Style.relief_visible(Style.preset(0),12.0),"low disables relief")
	check(Style.relief_visible(Style.preset(1),12.0) and not Style.relief_visible(Style.preset(1),30.0),"relief zoom limit")
	var custom := Style.normalized({"particles":999,"shadows":true,"wind":false})
	check(custom["particles"] == 64 and custom["shadows"] and not custom["wind"],"custom limits validated")
	var path := "user://visual_qa_%d.cfg" % OS.get_process_id()
	check(Style.save_settings(3,custom,path),"graphics settings save")
	var restored := Style.load_settings(path)
	check(restored["index"] == 3 and restored["options"] == custom,"custom settings round trip")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func report_budgets() -> void:
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var prims := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var texture_bytes := int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED))
	print("Visual fixture counters: draws=",draws," primitives=",prims," texture_bytes=",texture_bytes)
	if draws > 0: check(draws <= 256,"fixture draw-call ceiling")
	else: print("NOT RUN: draw-call counter unavailable")
	if prims > 0: check(prims <= 1000000,"fixture primitive ceiling")
	else: print("NOT RUN: primitive counter unavailable")
	if texture_bytes > 0: check(texture_bytes <= 512*1024*1024,"fixture texture-memory ceiling")
	else: print("NOT RUN: texture-memory counter unavailable")
	if baseline_dir.is_empty(): print("NOT RUN: cross-run approved screenshot baseline (no baseline supplied)")
