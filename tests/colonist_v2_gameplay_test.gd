extends SceneTree
## Independent, deterministic gameplay-only tests for the new colonist V2 functions.
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Nav = preload("res://colony/navigation.gd")
const Save = preload("res://world/world_save.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void: super(42)
	func surface_at(_x: int,_z: int) -> int: return 49
	func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _initialize() -> void:
	var move_ok := _manual_move_and_zone()
	print("Manual movement, repath and saved zones: ", "PASS" if move_ok else "FAIL")
	var build_ok := _zone_build_claims()
	print("Zone-filtered building and stock claims: ", "PASS" if build_ok else "FAIL")
	var delivery_ok := _delivery_guard()
	print("Movement preserves carried resources: ", "PASS" if delivery_ok else "FAIL")
	quit(0 if move_ok and build_ok and delivery_ok else 1)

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


func _zone_build_claims() -> bool:
	var world := FlatWorld.new()
	for x in range(-2,8):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.builder.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var c = colony.colonists[0]
	var far := Vector3i(5,50,0)
	var near := Vector3i(1,50,0)
	if not colony.builder.designate(far,World.Block.DIRT) or not colony.builder.designate(near,World.Block.DIRT): return false
	colony.logistics.inventory[World.Block.DIRT] = 1
	if not colony.set_worker_zone(1,2) or not colony.builder.reserve(c): return false
	if colony.builder.assignments.get(1) != near or colony.logistics.available_units(World.Block.DIRT) != 0: return false
	if not colony.request_move(1,Vector3i(0,50,1)).is_empty(): return false
	return colony.active_job_count(1) == 0 and colony.builder.orders.has(near) and colony.builder.orders.has(far) and colony.logistics.available_units(World.Block.DIRT) == 1

func _delivery_guard() -> bool:
	var world := FlatWorld.new()
	for x in range(-2,5):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.set_role(1,"Hauler")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	colony.logistics.carried[1] = {"block":World.Block.DIRT,"count":2}
	var issue := colony.request_move(1,Vector3i(2,50,0))
	return not issue.is_empty() and int(colony.logistics.carried[1]["count"]) == 2 and not colony.manual_moves.has(1)
