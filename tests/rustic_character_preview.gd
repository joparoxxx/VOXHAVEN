extends SceneTree
## Studio contact sheets rendered by the actual runtime view, not concept art.
const View = preload("res://colony/colonist_view.gd")
const State = preload("res://colony/colonist_state.gd")
const TILE := Vector2i(300,360)
var viewport: SubViewport
var stage: Node3D
var label: Label

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	viewport = SubViewport.new()
	viewport.size = TILE
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.msaa_3d = Viewport.MSAA_4X
	root.add_child(viewport)
	stage = Node3D.new()
	viewport.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("e8e1d1")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("e7ddcc")
	env.environment.ambient_light_energy = 0.75
	stage.add_child(env)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45,-35,0)
	light.light_energy = 1.1
	stage.add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.30
	stage.add_child(camera)
	camera.position = Vector3(2.1,1.8,5.0)
	camera.look_at(Vector3(0,0.91,0))
	camera.current = true
	label = Label.new()
	label.position = Vector2(10,326)
	label.size = Vector2(280,28)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",20)
	label.add_theme_color_override("font_color",Color("514639"))
	viewport.add_child(label)
	var first: Array = []
	var second: Array = []
	for i in range(1,25):
		var entry := [i,"Generalist","Variant %02d" % i]
		if i <= 12: first.append(entry)
		else: second.append(entry)
	var ok := await _sheet(first,4,"rustic_characters_01_12.png")
	ok = (await _sheet(second,4,"rustic_characters_13_24.png")) and ok
	ok = (await _sheet([[1,"Miner","Miner"],[3,"Woodcutter","Timber"],[5,"Builder","Builder"],[7,"Hauler","Hauler"],[9,"Farmer","Farmer"],[11,"Generalist","Generalist"]],3,"rustic_job_outfits.png")) and ok
	print("Rustic studio previews: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)

func _sheet(entries: Array, columns: int, path: String) -> bool:
	var rows := ceili(float(entries.size())/columns)
	var sheet := Image.create_empty(TILE.x*columns,TILE.y*rows,false,Image.FORMAT_RGBA8)
	for i in entries.size():
		var data: Array = entries[i]
		var state := State.new(int(data[0]),str(data[2]),Vector3i.ZERO)
		state.job_role = str(data[1])
		var view := View.new()
		stage.add_child(view)
		view.setup(state)
		view.position = Vector3.ZERO
		view.name_label.hide()
		for player in view.animation_players:
			player.advance(0.0)
			player.pause()
		label.text = str(data[2])
		await process_frame
		await RenderingServer.frame_post_draw
		var image := viewport.get_texture().get_image()
		if image == null or image.is_empty():
			printerr("FAIL: empty character preview")
			view.free()
			return false
		image.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(image,Rect2i(Vector2i.ZERO,TILE),Vector2i((i%columns)*TILE.x,int(i/columns)*TILE.y))
		view.free()
	return sheet.save_png(path) == OK
