extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Nav = preload("res://colony/navigation.gd")
const View = preload("res://colony/colonist_view.gd")
const Save = preload("res://world/world_save.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void: super(42)
	func surface_at(_x: int,_z: int) -> int: return 49
	func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _initialize() -> void:
	var world := World.new(731)
	for x in range(9):
		for z in range(-1,2):
			world.set_block(Vector3i(x,49,z),World.Block.STONE)
			world.set_block(Vector3i(x,50,z),World.Block.AIR)
			world.set_block(Vector3i(x,51,z),World.Block.AIR)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var c = colony.colonists[0]
	var visual := View.new()
	get_root().add_child(visual)
	visual.setup(c)
	var route: Array[Vector3i] = Nav.route(world,c.position,Vector3i(6,50,0))
	var ok := route.size()==6
	c.route = route
	for i in range(6):
		colony.advance(Colony.STEP)
		var previous: float = visual.position.x
		# Simulate four frames between successive logical waypoints.
		visual.sync_state(c,Colony.STEP*0.25)
		ok = ok and visual.position.x>previous and visual.position.x<float(i+1)+0.5
		for frame in range(3):
			visual.sync_state(c,Colony.STEP*0.25)
		ok = ok and visual.position.x>=float(i+1)+0.49
		ok = ok and c.position==Vector3i(i+1,50,0)
		ok = ok and c.activity=="Walking"
	ok = ok and absf(colony.elapsed-1.5)<0.0001
	ok = ok and visual.position.distance_to(Vector3(6.5,50.0,0.5))<0.01

	# Mining now takes a sustained work phase; arriving does not delete a block.
	var target := Vector3i(7,49,0)
	ok = ok and colony.mining.designate(target)
	colony.advance(Colony.STEP) # reserve the adjacent mining position
	ok = ok and colony.mining.has_assignment(c.id)
	colony.advance(Colony.STEP) # 0.25 seconds of work
	visual.sync_state(c,Colony.STEP)
	ok = ok and c.activity=="Mining"
	ok = ok and c.work_progress > 0.0
	ok = ok and world.block_at(target)==World.Block.STONE
	colony.advance(Colony.STEP * 2.0) # finish the next 0.5 seconds
	ok = ok and world.block_at(target)==World.Block.AIR
	ok = ok and c.work_progress==0.0
	ok = ok and colony.mining.drops.has(target)
	var manual_ok := _manual_move_and_zone()
	if not manual_ok: printerr("FAIL: manual movement, zone and ranked work")
	ok = ok and manual_ok
	print("Continuous movement and timed mining: ", "PASS" if ok else "FAIL")
	visual.free()
	quit(0 if ok else 1)

func _manual_move_and_zone() -> bool:
	var world := FlatWorld.new()
	for x in range(-2,9):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	var start := Vector3i(0,50,0)
	colony.initialize(start)
	colony.terrain = world
	colony.mining.terrain = world
	colony.builder.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var worker = colony.colonists[0]
	var far := Vector3i(6,49,0)
	var near := Vector3i(1,49,0)
	var ok := colony.mining.designate(far) and colony.mining.designate(near)
	ok = ok and colony.mining.reserve(worker) and colony.mining.assignments.get(1) == near
	# Invalid movement must not discard the current assignment.
	ok = ok and not colony.request_move(1,Vector3i(8,55,0)).is_empty() and colony.mining.has_assignment(1)
	var destination := Vector3i(4,50,0)
	ok = ok and colony.request_move(1,destination).is_empty() and not colony.mining.has_assignment(1) and colony.mining.designations.has(near)
	# Remove the interrupted order, then block the first planned step with a
	# wall. The worker must route around it rather than teleport or stall.
	colony.mining.cancel(near)
	var first_step: Vector3i = worker.route[0] if not worker.route.is_empty() else Vector3i(1,50,0)
	for y in [0,1]: world.set_block(first_step+Vector3i.UP*y,World.Block.STONE)
	for tick in range(40):
		colony.advance(Colony.STEP)
		ok = ok and Nav.standable(world,worker.position)
		if not colony.manual_moves.has(1): break
	ok = ok and worker.position == destination and not colony.manual_moves.has(1)
	ok = ok and colony.request_move(1,Vector3i(3,50,1)).is_empty() and colony.cancel_move(1) and worker.route.is_empty()
	# A zone is centered once, not a radius that follows the worker. It
	# filters job targets, but manual movement and supply travel stay legal.
	ok = ok and colony.set_worker_zone(1,1) and not worker.allows_work_at(far)
	ok = ok and not colony.mining.reserve(worker)
	var local := Vector3i(3,49,0)
	ok = ok and colony.mining.designate(local) and colony.mining.reserve(worker) and colony.mining.assignments.get(1) == local
	colony.mining.release(1)
	var copy := Colony.new()
	copy.initialize(start)
	var path := "user://colonist_settings_test.json"
	ok = ok and Save.save(world,path,[],{},{},{},[],{},{},{},false,[],[],{},800,{},{},{},colony.worker_settings())
	copy.restore_worker_settings(Save.restore_worker_settings(path))
	ok = ok and copy.colonists[0].work_zone_center == Vector2i(4,0) and copy.colonists[0].work_zone_radius == 1
	ok = ok and not copy.colonists[0].allows_work_at(far) and copy.colonists[0].allows_work_at(local)
	copy.restore_worker_settings({})
	ok = ok and copy.colonists[0].work_zone_radius == 0 and copy.colonists[0].allows_work_at(far)
	DirAccess.remove_absolute(path)
	return ok
