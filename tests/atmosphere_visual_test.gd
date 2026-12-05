extends SceneTree
const Atmosphere = preload("res://world/sky_atmosphere.gd")
const Style = preload("res://world/visual_style.gd")
const Weather = preload("res://world/ambient_weather.gd")
const OUT := "res://visual_test_output/"
var failures := 0
var queries := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool,label: String) -> void:
	if ok: print("PASS: ",label)
	else:
		failures += 1
		printerr("FAIL: ",label)

func _surface(x: int,z: int,snow: bool) -> Variant:
	queries += 1
	if snow and x < 0: return null
	return Vector3(x+0.5,0.03,z+0.5)

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("Atmosphere requires a real rendering backend")
		quit(1)
		return
	root.size = Vector2i(960,540)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var scene := Node3D.new()
	root.add_child(scene)
	var env_node := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env_node.environment = env
	scene.add_child(env_node)
	var sun := DirectionalLight3D.new()
	scene.add_child(sun)
	var platform := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(16,1,16)
	var ground := StandardMaterial3D.new()
	ground.albedo_color = Color("81976b")
	mesh.material = ground
	platform.mesh = mesh
	platform.position.y = -0.5
	scene.add_child(platform)
	var camera := Camera3D.new()
	camera.far = 80.0
	scene.add_child(camera)
	camera.position = Vector3(12,7,19)
	camera.look_at(Vector3(0,4,0))
	camera.make_current()
	var sky := Atmosphere.new()
	sky.attach(scene)
	await process_frame
	await RenderingServer.frame_post_draw
	sky.set_viewport_size(root.get_texture().get_size())
	var options := Style.preset(2)
	var low := Style.preset(0)
	check(not low["sky"] and not low["clouds"],"low skips sky shader")
	check(Style.normalized({"weather":99})["weather"] == 4,"weather upper bound includes automatic climate mode")
	check(Style.normalized({"weather":-1})["weather"] == 0,"weather lower bound clamps to clear")
	for mode in range(5):
		check(Style.normalized({"weather":mode})["weather"] == mode,"valid weather mode %d retained" % mode)
	sky.apply(env,12.0,1.0,low,true)
	check(env.background_mode == Environment.BG_COLOR,"low uses solid background")
	Style.lighting(env,sun,12.0,1.0,options)
	sky.apply(env,12.0,1.0,options,true)
	check(env.background_mode == Environment.BG_CANVAS and sky.backdrop.visible and env.background_canvas_max_layer == Atmosphere.BACKGROUND_LAYER,"runtime background canvas attached behind 3D")
	check(sky.material.get_shader_parameter("viewport_size") == Vector2(root.get_texture().get_size()),"sky uses actual render-target dimensions")
	var day := await capture("09_atmosphere_day.png")
	var phase_before := sky.phase
	sky.tick(1.0,options,true)
	check(sky.phase > phase_before,"cloud phase advances")
	var shifted := await capture("10_cloud_movement.png")
	var movement_delta := image_delta(day,shifted)
	print("Cloud screenshot RGB delta: ",movement_delta)
	check(movement_delta > 0.0001,"cloud movement changes actual rendered pixels")
	options["clouds"] = false
	sky.apply(env,12.0,1.0,options,true)
	check(float(sky.material.get_shader_parameter("cloud_enabled")) == 0.0,"cloud toggle")
	var cloudless := await capture("10b_clouds_disabled.png")
	check(image_delta(shifted,cloudless) > 0.0001,"cloud toggle changes actual rendered pixels")
	# Changing the backdrop must not paint over the opaque world platform.
	var ground_pixel := camera.unproject_position(Vector3.ZERO)
	var ratio := Vector2(day.get_size())/root.get_visible_rect().size
	var sample := Vector2i(ground_pixel*ratio)
	check(pixel_delta(day,cloudless,sample) <= 0.025,"sky canvas does not cover opaque terrain")
	var fixed_phase := sky.phase
	sky.tick(1.0,options,true)
	check(sky.phase == fixed_phase,"disabled clouds stop phase")
	options["clouds"] = true
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 20.0
	sky.apply(env,12.0,1.0,options,true)
	var ortho_day := await capture("10c_orthographic_clouds.png")
	sky.tick(1.0,options,true)
	var ortho_shift := await capture("10d_orthographic_cloud_movement.png")
	check(image_delta(ortho_day,ortho_shift) > 0.0001,"clouds render and move with gameplay orthographic camera")
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	Style.lighting(env,sun,6.0,0.35,options)
	sky.apply(env,6.0,0.35,options,true)
	var morning := await capture("11_dawn_mist.png")
	var dawn_fog := env.fog_density
	Style.lighting(env,sun,12.0,1.0,options)
	check(dawn_fog > env.fog_density,"morning mist stronger than midday")
	check(image_delta(day,morning) > 0.015,"dawn render differs")
	Style.lighting(env,sun,17.5,0.45,options)
	sky.apply(env,17.5,0.45,options,true)
	await capture("12_sunset.png")
	Style.lighting(env,sun,0.0,0.0,options)
	sky.apply(env,0.0,0.0,options,true)
	var night := await capture("13_moon_stars.png")
	check(image_delta(day,night) > 0.035,"night sky differs")
	var weather := Weather.new()
	scene.add_child(weather)
	options["weather"] = 1
	weather.set_mode(1)
	weather.tick(0.01,Vector3.ZERO,true,_surface)
	check(queries == Weather.GROUND_SAMPLES_PER_FRAME,"rain ground probes capped per frame")
	for frame in range(1,ceili(float(Weather.GROUND_COUNT)/Weather.GROUND_SAMPLES_PER_FRAME)):
		var previous_queries := queries
		weather.tick(0.01,Vector3.ZERO,true,_surface)
		check(queries-previous_queries <= Weather.GROUND_SAMPLES_PER_FRAME,"ground refresh remains bounded")
	check(weather.ground_points.size() == Weather.GROUND_COUNT and queries == Weather.GROUND_COUNT,"rain splash surface sample budget")
	check(weather.batch.multimesh.visible_instance_count == Weather.RAIN_COUNT and Weather.RAIN_COUNT < Weather.COUNT,"normal rain uses bounded density")
	check(weather.rain_mesh.size.x < 0.025 and weather.rain_mesh.size.y > 0.5,"thin rain streak geometry")
	check(weather.ground_rain is ArrayMesh and weather.ground_rain.get_surface_count() == 1,"single open ripple mesh")
	var drop_before := weather.batch.multimesh.get_instance_transform(0)
	var rain_color := weather.batch.multimesh.get_instance_color(0)
	check(rain_color.a >= 0.0 and rain_color.a <= 1.0,"rain alpha bounded")
	weather.tick(0.1,Vector3.ZERO,true,_surface)
	check(queries == Weather.GROUND_COUNT,"ground samples throttled")
	check(weather.batch.multimesh.get_instance_transform(0).origin != drop_before.origin,"streaks advance")
	Style.lighting(env,sun,12.0,1.0,options)
	sky.apply(env,12.0,1.0,options,true)
	var rainy := await capture("14_rain_splashes.png")
	weather.hide()
	var no_rain := await capture("14b_rain_disabled.png")
	check(image_delta(rainy,no_rain) > 0.00002,"rain and ripples change rendered pixels")
	weather.show()
	weather.tick(0.18,Vector3.ZERO,true,_surface)
	await capture("14c_rain_motion.png")
	options["weather"] = 2
	weather.set_mode(2)
	for frame in ceili(float(Weather.GROUND_COUNT)/Weather.GROUND_SAMPLES_PER_FRAME):
		weather.tick(0.01,Vector3.ZERO,true,_surface)
	check(weather.batch.multimesh.visible_instance_count == Weather.SNOW_COUNT,"snow density preserved")
	var initial_cover := weather.snow_cover
	weather.tick(8.0,Vector3.ZERO,true,_surface)
	check(weather.snow_cover > initial_cover and weather.snow_cover <= 1.0,"snow cover grows within bounds")
	check(weather.ground_points.size() < Weather.GROUND_COUNT,"excluded surfaces have no snow")
	Style.lighting(env,sun,12.0,1.0,options)
	sky.apply(env,12.0,1.0,options,true)
	await capture("15_snow_cover.png")
	options["weather"] = 3
	weather.set_mode(3)
	weather.tick(0.5,Vector3.ZERO,true,_surface)
	check(weather.mode == 3 and weather.batch.multimesh.mesh == weather.rain_mesh,"storm reuses rain batch")
	check(weather.batch.multimesh.visible_instance_count == Weather.COUNT,"storm density bounded")
	check(is_zero_approx(weather.snow_cover),"weather change clears snow cover")
	Style.lighting(env,sun,12.0,1.0,options)
	sky.apply(env,12.0,1.0,options,true)
	sky.tick(12.0,options,true)
	check(is_zero_approx(sky.flash),"storm flash disabled by default")
	options["lightning"] = true
	sky.apply(env,12.0,1.0,options,true)
	sky.tick(12.0,options,true)
	check(sky.flash > 0.0 and sky.flash <= 0.18,"opt-in storm pulse bounded")
	await capture("16_storm_lightning.png")
	sky.tick(0.5,options,true)
	check(is_zero_approx(sky.flash),"pulse ends without repeated flashes")
	sky.apply(env,12.0,1.0,options,false)
	Style.lighting(env,sun,12.0,1.0,options,false)
	weather.tick(0.0,Vector3.ZERO,false,_surface)
	check(env.background_mode == Environment.BG_COLOR and not sky.backdrop.visible and not env.fog_enabled and not weather.visible,"cutaway suppresses atmosphere")
	weather.set_mode(0)
	check(not weather.batch.visible and not weather.ground_batch.visible,"clear removes weather layers")
	print("Atmosphere failures: ",failures)
	quit(0 if failures == 0 else 1)

func capture(name: String) -> Image:
	# Allow render-thread uniforms and sky background to settle, without moving phase.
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
	if a == null or b == null or a.get_size() != b.get_size(): return 0.0
	var sum := 0.0
	var n := 0
	for y in range(0,a.get_height(),4):
		for x in range(0,a.get_width(),4):
			var p := a.get_pixel(x,y)
			var q := b.get_pixel(x,y)
			sum += (absf(p.r-q.r)+absf(p.g-q.g)+absf(p.b-q.b))/3.0
			n += 1
	return sum/maxi(1,n)

func pixel_delta(a: Image,b: Image,p: Vector2i) -> float:
	if a == null or b == null or a.get_size() != b.get_size(): return 1.0
	if p.x < 0 or p.y < 0 or p.x >= a.get_width() or p.y >= a.get_height(): return 1.0
	var c := a.get_pixelv(p)
	var d := b.get_pixelv(p)
	return (absf(c.r-d.r)+absf(c.g-d.g)+absf(c.b-d.b))/3.0
