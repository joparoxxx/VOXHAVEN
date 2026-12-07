extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Clock = preload("res://colony/world_clock.gd")
const Climate = preload("res://colony/climate.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Farm = preload("res://colony/farm_jobs.gd")
const Save = preload("res://world/world_save.gd")
const Mesher = preload("res://world/chunk_mesh.gd")
const View = preload("res://world/world_view.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void: super(-731)
	func surface_at(_x: int,_z: int) -> int: return 49
	func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _initialize() -> void:
	var replay := _replay()
	var farm := _farm()
	var chunks := _chunks() and _edit_footprint()
	var seam := _chunk_seam()
	var animals := _farm_animals()
	print("Climate cycle, clock replay and save: ","PASS" if replay else "FAIL")
	print("Bounded irrigation and collection modifiers: ","PASS" if farm else "FAIL")
	print("Loaded dirty chunk retained across camera boundary: ","PASS" if chunks else "FAIL")
	print("Queued voxel edit refreshes both seam meshes and collisions: ","PASS" if seam else "FAIL")
	print("Farmer animal retrieval and persistence: ","PASS" if animals else "FAIL")
	quit(0 if replay and farm and chunks and seam and animals else 1)

func _replay() -> bool:
	var states := {}
	var seasons := {}
	var seed_value := -731
	for slot in range(4*4*4):
		var tick := slot*Climate.WINDOW_TICKS
		var a := Climate.sample(seed_value,tick)
		if a != Climate.sample(seed_value,tick+Climate.WINDOW_TICKS-1): return false
		states[a["weather"]] = true
		seasons[a["season"]] = true
		if Climate.growth_rate(a) <= 0.0 or Climate.collection_rate(a) <= 0.0: return false
	if states.size() != 3 or seasons.size() != 4 or Climate.sample(seed_value,16*Clock.TICKS_PER_DAY)["season"] != 0: return false
	var c := Colony.new()
	c.initialize(Vector3i.ZERO)
	c.terrain = FlatWorld.new()
	for worker in c.colonists: worker.health = 0.0
	c.enable_environment()
	c.clock.restore(Climate.WINDOW_TICKS-1)
	c._update_environment()
	var before := c.climate_state.duplicate()
	c.advance(0.0)
	if c.climate_state != before: return false
	c.advance(Colony.STEP)
	if c.climate_state != Climate.sample(seed_value,Climate.WINDOW_TICKS): return false
	var path := "user://environment_test.json"
	if not Save.save(c.terrain,path,[],{},{},{},[],{},{},{},false,[],[],{},c.clock.ticks): return false
	var restored := Save.restore(path)
	var ticks := Save.restore_clock_ticks(path)
	DirAccess.remove_absolute(path)
	return restored != null and Climate.sample(restored.world_seed,ticks) == c.climate_state

func _farm() -> bool:
	var world := FlatWorld.new()
	var soil := Vector3i(0,49,0)
	world.set_block(soil,World.Block.DIRT)
	var farm := Farm.new()
	farm.terrain = world
	if not farm.designate(soil): return false
	farm.plots[soil] = {"stage":Farm.GROWING,"remaining":Farm.GROW_SECONDS}
	farm.tick(1.0)
	if not is_equal_approx(float(farm.plots[soil]["remaining"]),29.0): return false
	farm.irrigation_enabled = true
	farm.climate_growth = 1.10
	if farm.irrigated(soil): return false
	var dry := farm.plot_growth_rate(soil)
	var channel := soil+Vector3i(2,0,0)
	world.set_block(channel,World.Block.WATER)
	if not farm.irrigated(soil) or farm.plot_growth_rate(soil) <= dry: return false
	var before := float(farm.plots[soil]["remaining"])
	farm.tick(1.0)
	if not is_equal_approx(float(farm.plots[soil]["remaining"]),before-farm.plot_growth_rate(soil)): return false
	world.set_block(channel,World.Block.AIR)
	if farm.irrigated(soil) or not is_equal_approx(farm.plot_growth_rate(soil),dry): return false
	var c := Colony.new()
	c.initialize(Vector3i.ZERO)
	c.terrain = world
	c.enable_environment()
	if c.water.collection_rate != Climate.collection_rate(c.climate_state): return false
	return Climate.region_info(world,soil).contains("Generated surface") and not c.water.valid_site(soil+Vector3i.UP)

func _farm_animals() -> bool:
	var world := FlatWorld.new()
	for x in range(-1,11):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.GRASS)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.wildlife.terrain = world
	colony.farm.terrain = world
	colony.set_role(1,"Farmer")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var farmer = colony.colonists[0]
	var plot := Vector3i(1,49,0)
	if not colony.farm.designate(plot): return false
	var key := Vector2i.ZERO
	colony.wildlife.animals[key] = {"position":Vector3i(7,50,0),"direction":Vector3i.RIGHT,"activity":"Grazing"}
	if colony.wildlife.reserve_farmer(farmer,colony.farm.plots,{}): return false
	colony.wildlife.husbandry_enabled = true
	# Existing crop work gets first reservation before the new idle task.
	colony.execute(farmer)
	if not colony.farm.has_assignment(farmer.id) or colony.wildlife.jobs.has(farmer.id): return false
	colony.farm.release(farmer.id)
	farmer.route.clear()
	colony.farm.plots[plot] = {"stage":Farm.GROWING,"remaining":1000.0}
	for tick in 120:
		colony.advance(Colony.STEP)
		if colony.active_job_count(farmer.id) > 1: return false
		if colony.wildlife.tamed.has(key): break
	if not colony.wildlife.tamed.has(key): return false
	var site: Vector3i = colony.wildlife.tamed[key]
	if site.y != 50 or absi(site.x-plot.x)+absi(site.z-plot.z) != 1: return false
	var path := "user://husbandry-test.json"
	if not Save.save(world,path,[],{},{},{},[],{},{},{},false,[],[],{},colony.clock.ticks,colony.production_snapshot()): return false
	var saved := Save.restore_craft(path)
	DirAccess.remove_absolute(path)
	var another := Colony.new()
	another.initialize(Vector3i.ZERO)
	another.wildlife.terrain = world
	another.restore_production(saved)
	another.wildlife.sync_chunks([key],key,[])
	return another.wildlife.husbandry_enabled and another.wildlife.tamed.get(key) == site and another.wildlife.animals[key]["activity"] == "Tended at farm"

func _chunks() -> bool:
	var v := View.new()
	v.world = FlatWorld.new()
	v.center_chunk = Vector2i.ZERO
	v.render_radius = 2
	var dirty := Vector2i.ZERO
	var buffered := Vector2i(-2,0)
	for key in [dirty,buffered]:
		var node := Node3D.new()
		v.add_child(node)
		v.chunks[key] = node
	v.queue_chunk_rebuild(Vector3i(0,49,0))
	v.pending.append(buffered)
	v._reconcile_chunk_queue(Vector2i(1,0),2)
	var ok: bool = v.pending.has(dirty) and v.pending.has(buffered) and v.chunks.has(buffered)
	var count := v.pending.count(dirty)
	ok = ok and count == 1
	v._reconcile_chunk_queue(Vector2i(2,0),2)
	ok = ok and v.pending.has(dirty) and not v.chunks.has(buffered) and not v.pending.has(buffered)
	v.free()
	return ok

func _edit_footprint() -> bool:
	var view := View.new()
	view.world = World.new(123)
	for z in range(-1,2):
		for x in range(-1,2):
			var node := MeshInstance3D.new()
			view.add_child(node)
			view.chunks[Vector2i(x,z)] = node
	view.queue_chunk_rebuild(Vector3i(7,52,6))
	var ok: bool = view.pending == [Vector2i.ZERO]
	view.pending.clear()
	view.queue_chunk_rebuild(Vector3i(-1,52,-1))
	ok = ok and view.pending.size() == 4
	for key in [Vector2i(-1,-1),Vector2i(0,-1),Vector2i(-1,0),Vector2i.ZERO]:
		ok = ok and view.pending.has(key)
	view.pending.clear()
	view.pending.append(Vector2i.ZERO)
	view._update_chunk_worker()
	var active: int = view.active_revision
	view.queue_chunk_rebuild(Vector3i(23,52,20))
	ok = ok and view.revision == active
	view.queue_chunk_rebuild(Vector3i(16,52,6))
	ok = ok and view.revision != active
	view._exit_tree()
	view.free()
	return ok

func _chunk_seam() -> bool:
	var view := View.new()
	var world := World.new(123)
	view.world = world
	view.layer_y = 62
	view.center_chunk = Vector2i.ZERO
	view.render_radius = 1
	var edited := Vector3i(15,60,8)
	var neighbor := edited + Vector3i.RIGHT
	var left := world.chunk_of(edited)
	var right := world.chunk_of(neighbor)
	world.set_block(edited,World.Block.STONE)
	world.set_block(neighbor,World.Block.STONE)
	for key in [left,right]:
		view.build_chunk(key,Mesher.upload(Mesher.generate(world,key,{},view.layer_y)))
	var original_left: MeshInstance3D = view.chunks[left]
	var original_right: MeshInstance3D = view.chunks[right]
	var ok := _seam_geometry(original_left,original_right,true)
	ok = view.edit_block(edited,World.Block.AIR) and ok
	view._reconcile_chunk_queue(right,1)
	ok = ok and view.center_chunk == right and view.pending.count(left) == 1 and view.pending.count(right) == 1
	# Service the production queue until both published chunks are replaced.
	var deadline := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < deadline and (view.chunks[left] == original_left or view.chunks[right] == original_right):
		view._update_chunk_worker()
		if view.worker.is_alive():
			OS.delay_msec(1)
	ok = ok and view.chunks[left] != original_left and view.chunks[right] != original_right
	ok = ok and world.block_at(edited) == World.Block.AIR and world.block_at(neighbor) == World.Block.STONE
	ok = ok and _seam_geometry(view.chunks[left],view.chunks[right],false)
	view._exit_tree()
	view.free()
	return ok

func _seam_geometry(left: MeshInstance3D,right: MeshInstance3D, before: bool) -> bool:
	var left_top := Rect2(15,8,1,1)
	var right_side := Rect2(60,8,1,1)
	for source in [0,1]:
		var left_faces := _terrain_faces(left,source == 1)
		var right_faces := _terrain_faces(right,source == 1)
		if left_faces.is_empty() or right_faces.is_empty(): return false
		if _face_present(left_faces,1,61.0,left_top) != before: return false
		if _face_present(right_faces,0,0.0,right_side) == before: return false
	return true

func _terrain_faces(chunk: MeshInstance3D,collision: bool) -> PackedVector3Array:
	if not collision:
		return chunk.mesh.get_faces()
	var shapes := chunk.find_children("*","CollisionShape3D",true,false)
	if shapes.size() != 1: return PackedVector3Array()
	var shape := (shapes[0] as CollisionShape3D).shape as ConcavePolygonShape3D
	return shape.get_faces() if shape != null else PackedVector3Array()

func _face_present(faces: PackedVector3Array,axis: int,coordinate: float,region: Rect2) -> bool:
	for i in range(0,faces.size(),3):
		var a := faces[i]
		var b := faces[i+1]
		var c := faces[i+2]
		if a[axis] != coordinate or b[axis] != coordinate or c[axis] != coordinate:
			continue
		var center := (a + b + c) / 3.0
		if region.has_point(Vector2(center[1-axis],center.z)):
			return true
	return false
