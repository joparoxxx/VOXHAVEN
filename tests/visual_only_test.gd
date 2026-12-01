extends SceneTree
## Isolated renderer fixture. No WorldView, colonist AI, saves, or APK export.
const Atlas = preload("res://world/terrain_atlas.gd")
const World = preload("res://world/voxel_world.gd")
const Mesher = preload("res://world/chunk_mesh.gd")
const Relief = preload("res://world/terrain_relief.gd")
const OUT := "res://visual_test_output/"
var failures := 0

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
	check(relief[Mesh.ARRAY_VERTEX].size() <= Relief.MAX_PATCHES*12,"relief triangle budget")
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
	await capture("01_materials_day.png")
	camera.size = 6.0
	camera.position = Vector3(13,65,13)
	camera.look_at(Vector3(6,59,5))
	await capture("02_close_up.png")
	camera.size = 13.0
	camera.position = Vector3(19,74,22)
	camera.look_at(Vector3(7,59,6))
	env.environment.background_color = Color("34465c")
	env.environment.ambient_light_color = Color("b0c1e4")
	env.environment.ambient_light_energy = 0.38
	sun.light_color = Color("a9bbec")
	sun.light_energy = 0.18
	await capture("03_materials_night.png")
	print("Visual suite failures: ",failures)
	quit(0 if failures == 0 else 1)

func capture(name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var screenshot := root.get_texture().get_image()
	if screenshot == null or screenshot.is_empty():
		check(false,"nonempty screenshot "+name)
		return
	var colors := {}
	for y in range(0,screenshot.get_height(),8):
		for x in range(0,screenshot.get_width(),8):
			colors[screenshot.get_pixel(x,y)] = true
	check(colors.size() > 16,"nonblank rendered image "+name)
	check(screenshot.save_png(OUT+name) == OK,"saved "+name)

func minimum_ao(values: PackedFloat32Array) -> float:
	var result := 1.0
	for value in values: result = minf(result,value)
	return result
