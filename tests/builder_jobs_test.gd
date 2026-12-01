extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Save = preload("res://world/world_save.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void: super(42)
	func surface_at(_x: int, _z: int) -> int: return 49
	func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _initialize() -> void:
	var world := FlatWorld.new()
	for x in range(5):
		for z in range(-1,2):
			world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var has_builder := "builder" in colony
	if not has_builder:
		printerr("FAIL: builder jobs missing")
		quit(1)
		return
	var target := Vector3i(3,50,0)
	colony.builder.terrain = world
	var ok: bool = colony.builder.designate(target,World.Block.DIRT)
	for tick in 8: colony.advance(Colony.STEP)
	ok = ok and world.block_at(target) == World.Block.AIR and colony.builder.orders.has(target)
	var path := "user://vox-builder-test.json"
	ok = ok and Save.save(world,path,[],colony.logistics.snapshot(),{},{},colony.worker_roles(),colony.builder.snapshot())
	var pending: Dictionary = Save.restore_build_orders(path)
	ok = ok and not pending.is_empty()
	var reload_world = Save.restore(path)
	reload_world.set_block(target+Vector3i.DOWN,World.Block.AIR)
	var reloaded := Colony.new()
	reloaded.initialize(Vector3i(0,50,0))
	reloaded.terrain = reload_world
	reloaded.builder.terrain = reload_world
	reloaded.builder.restore(pending)
	ok = ok and reloaded.builder.orders.has(target)
	DirAccess.remove_absolute(path)
	colony.logistics.inventory[World.Block.DIRT] = 1
	for tick in 80:
		colony.advance(Colony.STEP)
		if world.block_at(target) == World.Block.DIRT: break
	ok = ok and world.block_at(target) == World.Block.DIRT and int(colony.logistics.inventory.get(World.Block.DIRT,0)) == 0
	ok = ok and colony.builder.orders.is_empty()
	var dig_target := Vector3i(4,49,0)
	ok = ok and colony.mining.designate(dig_target)
	for tick in 80:
		colony.advance(Colony.STEP)
		if world.block_at(dig_target) == World.Block.AIR: break
	ok = ok and world.block_at(dig_target) == World.Block.AIR
	var other := Vector3i(1,50,1)
	ok = ok and colony.builder.designate(other,World.Block.DIRT)
	ok = ok and colony.builder.cancel(other) and not colony.builder.orders.has(other)
	ok = ok and _stock_claims()
	ok = ok and _competing_builders()
	ok = ok and _gather_haul_build()
	ok = ok and _role_change_releases_build()
	ok = ok and _stacked_orders()
	print("Builder placement, cost and pending save: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)

func _stock_claims() -> bool:
	var world := FlatWorld.new()
	for x in range(5):
		for z in range(-2,3):
			world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.builder.terrain = world
	colony.colonists[1].position = Vector3i(0,50,1)
	colony.colonists[2].health = 0.0
	colony.set_role(1,"Builder")
	colony.set_role(2,"Builder")
	var a := Vector3i(3,50,-1)
	var b := Vector3i(3,50,1)
	var first = colony.colonists[0]
	var second = colony.colonists[1]
	var stock = colony.logistics
	stock.inventory[World.Block.DIRT] = 1
	if not colony.builder.designate(a,World.Block.DIRT) or not colony.builder.designate(b,World.Block.DIRT): return false
	if not colony.builder.reserve(first): return false
	if stock.reserved_units(World.Block.DIRT) != 1 or stock.available_units(World.Block.DIRT) != 0 or stock.stored_units() != 1: return false
	if colony.builder.reserve(second): return false
	if stock.consume_stock(second.id,World.Block.DIRT,1): return false
	var saved_stock: Dictionary = stock.snapshot()
	var saved_orders: Dictionary = colony.builder.snapshot()
	var assigned: Vector3i = colony.builder.assignments[first.id]
	if not colony.builder.cancel(assigned): return false
	if stock.available_units(World.Block.DIRT) != 1 or stock.reserved_units(World.Block.DIRT) != 0: return false
	if not colony.builder.reserve(second): return false
	if not colony.set_role(second.id,"Hauler"): return false
	if stock.available_units(World.Block.DIRT) != 1 or not stock.stock_claims.is_empty(): return false
	# An in-flight claim is not persisted as consumed or as a stale worker lock.
	stock.restore(saved_stock)
	colony.builder.restore(saved_orders)
	if stock.stored_units() != 1 or stock.available_units(World.Block.DIRT) != 1 or colony.builder.orders.size() != 2: return false
	if not colony.builder.reserve(first): return false
	var target: Vector3i = colony.builder.assignments[first.id]
	first.position = colony.builder.work_positions[first.id]
	if not colony.builder.complete(first): return false
	return world.block_at(target) == World.Block.DIRT and stock.stored_units() == 0 and stock.stock_claims.is_empty() and not colony.builder.complete(first)

func _competing_builders() -> bool:
	var world := FlatWorld.new()
	for x in range(5):
		for z in range(-2,3):
			world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.builder.terrain = world
	colony.colonists[1].position = Vector3i(0,50,1)
	colony.colonists[2].health = 0.0
	colony.set_role(1,"Builder")
	colony.set_role(2,"Builder")
	var a := Vector3i(3,50,-1)
	var b := Vector3i(3,50,1)
	if not colony.builder.designate(a,World.Block.DIRT) or not colony.builder.designate(b,World.Block.DIRT): return false
	colony.logistics.inventory[World.Block.DIRT] = 1
	for tick in 100: colony.advance(Colony.STEP)
	return int(world.block_at(a) == World.Block.DIRT)+int(world.block_at(b) == World.Block.DIRT) == 1 and int(colony.logistics.inventory.get(World.Block.DIRT,0)) == 0 and colony.builder.orders.size() == 1

func _gather_haul_build() -> bool:
	var world := FlatWorld.new()
	for x in range(7):
		for z in range(-1,2): world.set_block(Vector3i(x,49,z),World.Block.DIRT)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.builder.terrain = world
	colony.colonists[1].position = Vector3i(0,50,1)
	colony.colonists[2].health = 0.0
	colony.set_role(1,"Builder")
	colony.set_role(2,"Hauler")
	var dig := Vector3i(3,49,0)
	var build := Vector3i(5,50,0)
	if not colony.mining.designate(dig) or not colony.builder.designate(build,World.Block.DIRT): return false
	for tick in 300:
		colony.advance(Colony.STEP)
		if world.block_at(build) == World.Block.DIRT: break
	var ok := world.block_at(dig) == World.Block.AIR and world.block_at(build) == World.Block.DIRT and int(colony.logistics.inventory.get(World.Block.DIRT,0)) == 0 and colony.mining.drops.is_empty()
	if not ok: print("Gather/build diagnostic: ",world.block_at(dig)," ",world.block_at(build)," stock ",colony.logistics.inventory," drops ",colony.mining.drops," activity ",colony.colonists[0].activity," / ",colony.colonists[1].activity," positions ",colony.colonists[0].position," / ",colony.colonists[1].position," roles ",colony.worker_roles())
	return ok

func _role_change_releases_build() -> bool:
	var world := FlatWorld.new()
	for x in range(4): world.set_block(Vector3i(x,49,0),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.builder.terrain = world
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	colony.set_role(1,"Builder")
	colony.logistics.inventory[World.Block.DIRT] = 1
	var target := Vector3i(3,50,0)
	if not colony.builder.designate(target,World.Block.DIRT) or not colony.builder.reserve(colony.colonists[0]): return false
	if not colony.set_role(1,"Hauler"): return false
	return not colony.builder.has_assignment(1) and colony.builder.orders.has(target) and colony.colonists[0].route.is_empty() and int(colony.logistics.inventory.get(World.Block.DIRT,0)) == 1

func _stacked_orders() -> bool:
	var world := FlatWorld.new()
	world.set_block(Vector3i(3,49,0),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.builder.terrain = world
	var base := Vector3i(3,50,0)
	var upper := base + Vector3i.UP
	if colony.builder.designate_above(upper,World.Block.DIRT,base): return false
	if not colony.builder.designate(base,World.Block.DIRT): return false
	if not colony.builder.designate_above(upper,World.Block.DIRT,base): return false
	if colony.builder.order_status(upper) != "Waiting for supporting block": return false
	var saved: Dictionary = colony.builder.snapshot()
	colony.builder.restore(saved)
	if not colony.builder.orders.has(upper) or colony.builder._prerequisites_met(upper): return false
	world.set_block(base,World.Block.DIRT)
	return colony.builder._prerequisites_met(upper) and colony.builder._valid_site(upper) and not colony.builder.designate_above(upper,World.Block.DIRT,base)
