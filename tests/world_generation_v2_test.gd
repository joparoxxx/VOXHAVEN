extends SceneTree
## Deterministic generation, persistence, starter resource access and preview.
const World = preload("res://world/voxel_world.gd")
const Save = preload("res://world/world_save.gd")
const Nav = preload("res://colony/navigation.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Decor = preload("res://world/terrain_decor.gd")
const View = preload("res://world/world_view.gd")
const Setup = preload("res://world/world_setup_dialog.gd")
var failures := 0

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: "+label)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for seed_value in [123,-731,98765]:
		for preset in range(World.TERRAIN_NAMES.size()):
			var world := World.new(seed_value,World.GENERATOR_V2,{"terrain":preset,"water":preset%3,"ore":preset%3,"trees":preset%3})
			_check_start(world)
	_check_chunk_identity()
	_check_cache_eviction()
	_check_settings_and_persistence()
	_check_preview()
	print("World Generation V2: ", "PASS" if failures == 0 else "FAIL", " (",failures," failures)")
	quit(0 if failures == 0 else 1)

func _check_start(world: World) -> void:
	var spawn := world.find_spawn()
	var feet := spawn+Vector3i.UP
	var label := " seed "+str(world.world_seed)+" preset "+str(world.generation_settings["terrain"])
	check(spawn == Vector3i(0,World.START_HEIGHT,0) and Nav.standable(world,feet),"safe origin"+label)
	var flat := true
	for x in range(-8,8):
		for z in range(-8,8):
			var p := Vector3i(x,World.START_HEIGHT,z)
			if world.surface_at(x,z) != World.START_HEIGHT or world.block_at(p) != World.Block.GRASS or not Nav.standable(world,p+Vector3i.UP):
				flat = false
	check(flat,"16x16 starter building footprint"+label)
	var trees: Array[Vector3i] = []
	for key in [Vector2i(-1,-1),Vector2i(-1,0),Vector2i.ZERO]:
		trees.append_array(Decor.tree_positions(world,key))
	var starter_tree := Vector3i(-10,World.START_HEIGHT+1,2)
	check(starter_tree in trees,"guaranteed starter tree"+label)
	check(not Nav.route(world,feet,starter_tree+Vector3i.RIGHT).is_empty(),"reachable wood"+label)
	var harvested := {starter_tree:true}
	check(not Decor.tree_positions(world,world.chunk_of(starter_tree),harvested).has(starter_tree),"harvested tree does not reappear"+label)
	var colony := Colony.new()
	colony.initialize(feet)
	colony.terrain = world
	colony.water.terrain = world
	colony.mining.terrain = world
	var shore := Vector3i(11,World.WATER_LEVEL+1,0)
	check(colony.water.valid_site(shore) and not Nav.route(world,feet,shore).is_empty(),"reachable drinking water collection site"+label)
	var copper := Vector3i(0,World.START_HEIGHT,-10)
	check(world.block_at(copper) == World.Block.COPPER and not Nav.route(world,feet,copper+Vector3i.UP+Vector3i.BACK).is_empty(),"reachable exposed copper"+label)
	var foundation := Vector3i(1,0,0)
	check(world.block_at(foundation) == World.Block.DARK_STONE and not world.set_block(foundation,World.Block.AIR) and not colony.mining.designate(foundation),"immutable foundation"+label)

func _check_chunk_identity() -> void:
	var settings := {"terrain":2,"water":2,"ore":2,"trees":2}
	var a := World.new(731,World.GENERATOR_V2,settings)
	var b := World.new(731,World.GENERATOR_V2,settings)
	var different := World.new(732,World.GENERATOR_V2,settings)
	var key := Vector2i(-6,3)
	check(a.generate_chunk(key) == b.generate_chunk(key),"seed repeatability at negative coordinates")
	check(a.generate_chunk(key) != different.generate_chunk(key),"different seeds yield different terrain")
	var edited := Vector3i(-1,World.START_HEIGHT,0)
	check(a.set_block(edited,World.Block.AIR),"normal edit accepted")
	for chunk in [Vector2i(-1,0),Vector2i.ZERO,Vector2i(5,-3),Vector2i(-6,3)]:
		var data := a.generate_chunk(chunk)
		var exact := data.size() == World.CHUNK_SIZE*World.CHUNK_SIZE*World.HEIGHT
		for y in World.HEIGHT:
			for z in World.CHUNK_SIZE:
				for x in World.CHUNK_SIZE:
					var p := Vector3i(chunk.x*World.CHUNK_SIZE+x,y,chunk.y*World.CHUNK_SIZE+z)
					if int(data[(y*World.CHUNK_SIZE+z)*World.CHUNK_SIZE+x]) != a.block_at(p):
						exact = false
		check(exact,"chunk/query identity "+str(chunk))
	check(a._column_cache.size() <= World.COLUMN_CACHE_LIMIT,"bounded column cache")
	var view := View.new()
	view.world = a
	var snap := view._mesh_world_snapshot()
	check(snap.generator_version == World.GENERATOR_V2 and snap.generation_settings == settings and not snap.cache_columns,"immutable versioned mesh snapshot")
	check(snap.generate_chunk(key) == a.generate_chunk(key),"mesh snapshot matches data")
	view.free()

func _check_cache_eviction() -> void:
	var world := World.new(731,World.GENERATOR_V3)
	var uncached := World.new(731,World.GENERATOR_V3)
	uncached.cache_columns = false
	var limit := World.COLUMN_CACHE_LIMIT
	var exact := true
	for i in range(limit):
		var x := i-limit/2
		if world.surface_at(x,-37) != uncached.surface_at(x,-37): exact = false
	check(world._column_cache.size() == limit,"column cache fills to bounded capacity")
	var retained := Vector2i(1-limit/2,-37)
	world.surface_at(limit,37)
	check(world._column_cache.size() == limit and world._column_cache.has(retained),"cache overflow evicts one column rather than flushing all")
	for i in range(64):
		var x := limit+i
		if world.surface_at(x,-39) != uncached.surface_at(x,-39): exact = false
	check(exact and world._column_cache.size() == limit and world._column_cache_keys.size() == limit,"ring eviction preserves deterministic generation and capacity")

func _check_settings_and_persistence() -> void:
	var path := "user://world-generation-v2-test.json"
	var file := FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":1,"seed":123,"edits":[]}))
	file.close()
	var legacy := Save.restore(path)
	check(legacy != null and legacy.generator_version == World.GENERATOR_V1,"legacy save defaults to original generator")
	if legacy != null:
		check(legacy.generate_chunk(Vector2i(-1,1)) == World.new(123).generate_chunk(Vector2i(-1,1)),"unchanged legacy geology")
	var world := World.new(123,World.GENERATOR_V2,{"terrain":3,"water":0,"ore":2,"trees":0})
	var p := Vector3i(0,World.START_HEIGHT,0)
	world.set_block(p,World.Block.AIR)
	check(Save.save(world,path),"V2 save")
	var restored := Save.restore(path)
	check(restored != null and restored.generator_version == World.GENERATOR_V2 and restored.generation_settings == world.generation_settings,"V2 settings restored")
	if restored != null:
		check(restored.block_at(p) == World.Block.AIR and restored.generate_chunk(Vector2i(6,-3)) == world.generate_chunk(Vector2i(6,-3)),"V2 edits and unedited terrain round trip")
	file = FileAccess.open(path,FileAccess.WRITE)
	file.store_string(JSON.stringify({"version":1,"seed":123,"generator_version":99,"edits":[]}))
	file.close()
	check(Save.restore(path) == null,"unknown generator version is rejected rather than regenerated")
	DirAccess.remove_absolute(path)
	check(World.normalized_settings({"terrain":-1,"water":99,"ore":"invalid","trees":1.5}) == World.DEFAULT_SETTINGS,"settings validation")

func _check_preview() -> void:
	var dialog := Setup.new()
	get_root().add_child(dialog)
	dialog.seed_edit.text = "-731"
	dialog.choices["terrain"].select(2)
	dialog.refresh_preview()
	check(dialog.last_config.get("seed") == -731 and dialog.last_config.get("settings",{}).get("terrain") == 2,"preview uses selected seed and preset")
	check(dialog.preview.texture != null and dialog.preview.texture.get_width() == Setup.SAMPLE_SIDE,"bounded preview texture")
	dialog.seed_edit.text = "invalid"
	dialog.refresh_preview()
	check(dialog.configuration().is_empty() and dialog.get_ok_button().disabled,"invalid seed cannot start world")
	dialog.free()
