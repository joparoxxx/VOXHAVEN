extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Nav = preload("res://colony/navigation.gd")
const Save = preload("res://world/world_save.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void: super(42)
	func surface_at(_x: int,_z: int) -> int: return 49
	func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _initialize() -> void:
	var access_ok := _access_and_cleanup()
	var persistence_ok := _saved_positions()
	print("Temporary access lifecycle: ","PASS" if access_ok else "FAIL")
	print("Safe restored worker positions: ","PASS" if persistence_ok else "FAIL")
	quit(0 if access_ok and persistence_ok else 1)

func _fixture() -> Colony:
	var world := FlatWorld.new()
	for x in range(-8,9):
		for z in range(-8,9):
			world.set_block(Vector3i(x,49,z),World.Block.STONE)
	for y in range(50,55): world.set_block(Vector3i(0,y,0),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,6))
	colony.terrain = world
	colony.mining.terrain = world
	colony.builder.terrain = world
	colony.woodcut.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	return colony

func _access_and_cleanup() -> bool:
	var colony := _fixture()
	var target := Vector3i(0,55,0)
	var worker = colony.colonists[0]
	var jobs = colony.builder
	if not jobs.designate(target,World.Block.DIRT): return false
	colony.logistics.inventory[World.Block.DIRT] = 6
	if jobs.try_scaffold(worker) or jobs.orders.size() != 1: return false
	colony.logistics.inventory[World.Block.DIRT] = 7
	if not jobs.work_route(worker.position,target,World.Block.DIRT,worker.id).is_empty(): return false
	if not jobs.try_scaffold(worker) or jobs.scaffold_cells.size() != 6: return false
	var cells: Array = jobs.scaffold_cells.keys()
	var path := "user://scaffold-regression.json"
	if not Save.save(colony.terrain,path,[],colony.logistics.snapshot(),{},{},[],jobs.snapshot()): return false
	var snapshot: Dictionary = Save.restore_build_orders(path)
	DirAccess.remove_absolute(path)
	var copy := _fixture()
	copy.logistics.inventory[World.Block.DIRT] = 7
	copy.builder.restore(snapshot)
	if copy.builder.scaffold_target != target or copy.builder.scaffold_cells != jobs.scaffold_cells: return false
	# Cancel a temporary order without removing the original player target.
	if not copy.builder.cancel(cells[0]): return false
	copy.builder.tick_scaffold()
	if not copy.builder.orders.has(target) or not copy.builder.scaffold_cells.is_empty() or copy.builder.try_scaffold(copy.colonists[0]): return false
	var safe := true
	var elevated := false
	for tick in range(1200):
		colony.advance(Colony.STEP)
		safe = safe and Nav.standable(colony.terrain,worker.position)
		elevated = elevated or worker.position.y > 50
		if colony.terrain.block_at(target) == World.Block.DIRT and jobs.scaffold_target == null: break
	var removed := true
	for p in cells:
		if colony.terrain.block_at(p) != World.Block.AIR: removed = false
	var recovered := int(colony.logistics.inventory.get(World.Block.DIRT,0))
	for p in colony.mining.drops:
		var row: Dictionary = colony.mining.drops[p]
		if int(row["block"]) == World.Block.DIRT: recovered += int(row["count"])
	var ok := safe and elevated and removed and colony.terrain.block_at(target) == World.Block.DIRT and jobs.scaffold_target == null and recovered == 6
	if not ok: printerr("FAIL: scaffold lifecycle safe=",safe," elevated=",elevated," removed=",removed," recovered=",recovered," orders=",jobs.orders," cells=",jobs.scaffold_cells," worker=",worker.position," activity=",worker.activity)
	return ok

func _saved_positions() -> bool:
	var colony := _fixture()
	for c in colony.colonists: c.health = 100.0
	var positions := [Vector3i(-2,50,0),Vector3i(2,50,0),Vector3i(0,55,0)]
	for i in 3: colony.colonists[i].position = positions[i]
	var path := "user://worker-position-regression.json"
	if not Save.save(colony.terrain,path,[],{},{},{},[],{},{},{},false,[],[],{},800,{},{},{},colony.worker_settings()): return false
	var saved := Save.restore_worker_settings(path)
	DirAccess.remove_absolute(path)
	var copy := _fixture()
	for c in copy.colonists: c.health = 100.0
	if copy.restore_worker_positions(saved) != 3: return false
	for i in 3:
		if copy.colonists[i].position != positions[i]: return false
	# Duplicate and invalid coordinates, plus a planned floor excavation.
	saved["2"]["position"] = saved["1"]["position"].duplicate()
	saved["3"]["position"] = [0,999,0]
	var old := _fixture()
	for c in old.colonists: c.health = 100.0
	old.mining.designations[Vector3i(-2,49,0)] = 0
	if old.restore_worker_positions(saved) != 0: return false
	var occupied := {}
	for c in old.colonists:
		if occupied.has(c.position) or not Nav.standable(old.terrain,c.position) or c.position == positions[0]: return false
		occupied[c.position] = true
	return old.restore_worker_positions({"1":{"zone":[0,0,0]}}) == 0
