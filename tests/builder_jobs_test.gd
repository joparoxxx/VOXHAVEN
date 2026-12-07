extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Save = preload("res://world/world_save.gd")
const Nav = preload("res://colony/navigation.gd")
const Resources = preload("res://colony/resource_types.gd")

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
	ok = ok and colony.quests.tracker_text().contains("First Foundations · 0/3")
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
	ok = ok and colony.quests.tracker_text().contains("First Foundations · 1/3")
	ok = ok and _stock_claims()
	ok = ok and _competing_builders()
	ok = ok and _gather_haul_build()
	ok = ok and _role_change_releases_build()
	ok = ok and _stacked_orders()
	var visibility_ok := _work_visibility()
	var order_ok := _area_build_front()
	var area_ok := _occupied_area_fill()
	var jump_ok := _jump_clearance()
	var reach_ok := _remote_block_placement()
	var escape_ok := _escape_before_closure()
	var cancel_ok := _dependent_cancellation()
	var conflict_ok := _mining_build_conflict()
	var stage_ok := _layer_batch_controls()
	var bed_ok := _bed_exit_and_pause()
	var footprint_ok := _footprint_replacement_and_restore()
	ok = ok and visibility_ok and order_ok and area_ok and jump_ok and reach_ok and escape_ok and cancel_ok and conflict_ok and stage_ok and bed_ok and footprint_ok
	print("Builder placement, cost and pending save: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)

func _work_visibility() -> bool:
	var world := FlatWorld.new()
	for x in range(4): world.set_block(Vector3i(x,49,0),World.Block.STONE)
	var stand := Vector3i(0,50,0)
	var target := Vector3i(2,50,0)
	var colony := Colony.new()
	colony.initialize(stand)
	colony.terrain = world
	colony.builder.terrain = world
	colony.mining.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	colony.logistics.inventory[World.Block.DIRT] = 1
	var worker = colony.colonists[0]
	var ok: bool = colony.builder.designate(target,World.Block.DIRT) and colony.builder.reserve(worker)
	world.set_block(Vector3i(1,50,0),World.Block.STONE)
	world.set_block(Vector3i(1,51,0),World.Block.STONE)
	ok = ok and not colony.builder.can_reach_site(stand,target,World.Block.DIRT)
	ok = ok and not colony.builder.complete(worker) and colony.builder.orders.has(target)
	ok = ok and colony.logistics.available_units(World.Block.DIRT) == 1
	ok = ok and not Nav.visible_work_cell(world,stand,target)
	var low := Vector3i(1,49,0)
	ok = ok and not colony.mining.can_reach_target(stand,low)
	world.set_block(Vector3i(1,50,0),World.Block.AIR)
	world.set_block(Vector3i(1,51,0),World.Block.AIR)
	ok = ok and colony.builder.can_reach_site(stand,target,World.Block.DIRT) and colony.mining.can_reach_target(stand,low)
	colony.set_role(1,"Miner")
	ok = ok and colony.mining.designate(low) and colony.mining.reserve(worker) and colony.mining.work_positions[worker.id] == stand
	world.set_block(low+Vector3i.UP,World.Block.STONE)
	ok = ok and not colony.mining.complete(worker) and colony.mining.designations.has(low)
	ok = ok and world.block_at(low) == World.Block.STONE and colony.mining.drops.is_empty()
	world.set_block(low+Vector3i.UP,World.Block.AIR)
	ok = ok and colony.mining.reserve(worker) and colony.mining.complete(worker)
	ok = ok and world.block_at(low) == World.Block.AIR
	if not ok: printerr("FAIL: obstructed work retains orders and materials")
	return ok

func _area_build_front() -> bool:
	var world := FlatWorld.new()
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,-2))
	colony.builder.terrain = world
	var group: int = colony.builder.begin_area()
	var expected := [Vector3i(0,50,0),Vector3i(1,50,0),Vector3i(1,50,1),Vector3i(0,50,1)]
	for index in [2,0,3,1]:
		var p: Vector3i = expected[index]
		world.set_block(p+Vector3i.DOWN,World.Block.STONE)
		if not colony.builder.designate(p,World.Block.DIRT,true,group): return false
	var ok: bool = colony.builder.ordered_sites() == expected
	colony.builder.set_order_state([Vector2i(0,1)],"high")
	ok = ok and colony.builder.ordered_sites()[0] == expected[3]
	if not ok: printerr("FAIL: area build follows adjacent rows and honors priority")
	return ok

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

# Reproduce a 3x4 fill with a Builder initially standing in the footprint.
# The actual fixed-step AI must finish all twelve cells and retain support.
func _occupied_area_fill() -> bool:
	var world := FlatWorld.new()
	for x in range(-2,6):
		for z in range(-2,7):
			world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(-2,50,-2))
	colony.terrain = world
	colony.builder.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var worker = colony.colonists[0]
	worker.position = Vector3i(1,50,1)
	colony.logistics.inventory[World.Block.DIRT] = 12
	for x in range(3):
		for z in range(4):
			if not colony.builder.designate(Vector3i(x,50,z),World.Block.DIRT,true):
				printerr("Occupied area queue rejected ",Vector3i(x,50,z))
				return false
	var safe := true
	for tick in range(600):
		colony.advance(Colony.STEP)
		safe = safe and Nav.standable(world,worker.position)
		if colony.builder.orders.is_empty(): break
	var built := 0
	for x in range(3):
		for z in range(4):
			if world.block_at(Vector3i(x,50,z)) == World.Block.DIRT: built += 1
	var ok := safe and built == 12 and colony.builder.orders.is_empty() and colony.logistics.available_units(World.Block.DIRT) == 0 and colony.logistics.stock_claims.is_empty()
	ok = ok and colony.quests.tracker_text().contains("First Foundations · Reward ready")
	ok = ok and colony.quests.claim_next(colony.logistics,1).begins_with("First Foundations reward claimed")
	colony.restore_production(JSON.parse_string(JSON.stringify(colony.production_snapshot())))
	ok = ok and colony.quests.claim_next(colony.logistics,1) == "No mission reward to claim."
	ok = ok and colony.quests.colony_xp == 5 and colony.logistics.available_units(Resources.DRESSED_STONE) == 2
	if not ok: printerr("3x4 area fill: built=",built," pending=",colony.builder.orders," worker=",worker.position," activity=",worker.activity)
	return ok

# Escape from a final build cell surrounded by already built one-block steps.
# A low ceiling must reject the jump instead of clipping through terrain.
func _jump_clearance() -> bool:
	var world := FlatWorld.new()
	for x in range(-1,2):
		for z in range(-1,2):
			world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var start := Vector3i(0,50,0)
	for d in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
		world.set_block(start+d,World.Block.DIRT)
	var landing := start+Vector3i.RIGHT+Vector3i.UP
	var ok := Nav.can_step(world,start,landing) and Nav.route(world,start,landing).size() == 1
	world.set_block(start+Vector3i.UP*2,World.Block.STONE)
	ok = ok and not Nav.can_step(world,start,landing)
	world.set_block(start+Vector3i.UP*2,World.Block.AIR)
	var colony := Colony.new()
	colony.initialize(Vector3i(-1,50,-1))
	colony.terrain = world
	colony.builder.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var worker = colony.colonists[0]
	worker.position = start
	colony.logistics.inventory[World.Block.DIRT] = 1
	ok = ok and colony.builder.designate(start,World.Block.DIRT,true)
	colony.advance(Colony.STEP)
	ok = ok and worker.position.y == start.y+1 and worker.activity == "Jumping" and Nav.standable(world,worker.position)
	for tick in range(80):
		colony.advance(Colony.STEP)
		if colony.builder.orders.is_empty(): break
	ok = ok and world.block_at(start) == World.Block.DIRT and colony.builder.orders.is_empty() and Nav.standable(world,worker.position)
	if not ok: printerr("Jump clearance failed: worker=",worker.position," pending=",colony.builder.orders)
	return ok

# Range is checked both at assignment and completion; a newly obstructed
# remote target stays queued with its resources available for another attempt.
func _remote_block_placement() -> bool:
	var world := FlatWorld.new()
	for x in range(-1,8):
		for z in range(-1,2): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	var start := Vector3i(0,50,0)
	colony.initialize(start)
	colony.terrain = world
	colony.builder.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var worker = colony.colonists[0]
	var target := Vector3i(4,50,0)
	colony.logistics.inventory[World.Block.DIRT] = 1
	if not colony.builder.designate(target,World.Block.DIRT): return false
	if not colony.builder.can_reach_site(start,target,World.Block.DIRT): return false
	if colony.builder.can_reach_site(start,target+Vector3i.RIGHT,World.Block.DIRT): return false
	if colony.builder.can_reach_site(start,start+Vector3i.UP*2,World.Block.OAK_PLANK): return false
	if colony.builder.can_reach_site(start,target,colony.builder.BED_JOB): return false
	if not colony.builder.reserve(worker) or not worker.route.is_empty(): return false
	# A wall built after reservation must invalidate the reach at commit time.
	for y in [50,51]: world.set_block(Vector3i(2,y,0),World.Block.STONE)
	if colony.builder.complete(worker): return false
	if not colony.builder.orders.has(target) or colony.logistics.available_units(World.Block.DIRT) != 1 or world.block_at(target) != World.Block.AIR: return false
	for y in [50,51]: world.set_block(Vector3i(2,y,0),World.Block.AIR)
	if not colony.builder.reserve(worker) or not worker.route.is_empty(): return false
	if not colony.builder.complete(worker): return false
	if worker.position != start or world.block_at(target) != World.Block.DIRT or colony.logistics.available_units(World.Block.DIRT) != 0: return false
	# Raised target with a supported column; no requirement to climb beside it.
	var high := Vector3i(4,54,0)
	for y in range(51,54): world.set_block(Vector3i(4,y,0),World.Block.DIRT)
	colony.logistics.inventory[World.Block.DIRT] = 1
	if not colony.builder.designate(high,World.Block.DIRT): return false
	if not colony.builder.reserve(worker) or not worker.route.is_empty(): return false
	if not colony.builder.complete(worker): return false
	return worker.position == start and world.block_at(high) == World.Block.DIRT and colony.builder.orders.is_empty() and colony.logistics.stock_claims.is_empty()

# A two-high enclosure with a roof and one open doorway. Refuse to seal
# its last opening while another worker is inside, then evacuate and finish.
func _escape_before_closure() -> bool:
	var world := FlatWorld.new()
	for x in range(-4,7):
		for z in range(-5,7):
			world.set_block(Vector3i(x,49,z),World.Block.STONE)
	for x in range(3):
		for z in range(3):
			world.set_block(Vector3i(x,52,z),World.Block.STONE)
			if (x in [0,2] or z in [0,2]) and not (x == 1 and z == 0):
				for y in [50,51]: world.set_block(Vector3i(x,y,z),World.Block.STONE)
	var site := Vector3i(1,50,0)
	var inside := Vector3i(1,50,1)
	if not bool(Nav.local_escape(world,inside,site,{site:true}).get("sealed",false)): return false
	if bool(Nav.local_escape(world,inside,site).get("sealed",true)): return false
	var colony := Colony.new()
	colony.initialize(Vector3i(1,50,-3))
	colony.terrain = world
	colony.builder.terrain = world
	colony.set_role(1,"Builder")
	colony.set_role(2,"Hauler")
	colony.colonists[1].position = inside
	colony.colonists[2].health = 0.0
	var worker = colony.colonists[0]
	colony.logistics.inventory[World.Block.DIRT] = 1
	if not colony.builder.designate(site,World.Block.DIRT) or not colony.builder.reserve(worker) or not worker.route.is_empty(): return false
	if colony.builder.complete(worker): return false
	if not colony.builder.escape_requests.has(2) or colony.logistics.available_units(World.Block.DIRT) != 1: return false
	for tick in range(200):
		colony.advance(Colony.STEP)
		if colony.builder.orders.is_empty(): break
	var ok := world.block_at(site) == World.Block.DIRT and colony.builder.orders.is_empty() and colony.colonists[1].position != inside and Nav.standable(world,colony.colonists[1].position)
	if not ok: printerr("FAIL: safe closure: pending=",colony.builder.orders," evacuations=",colony.builder.escape_requests)
	return ok

func _dependent_cancellation() -> bool:
	var world := FlatWorld.new()
	for x in range(-2,6):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.builder.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var base := Vector3i(3,50,0)
	var middle := base+Vector3i.UP
	var top := middle+Vector3i.UP
	var unrelated := Vector3i(4,50,1)
	var jobs = colony.builder
	var stock = colony.logistics
	if not jobs.designate(base,World.Block.DIRT) or not jobs.designate_above(middle,World.Block.OAK_PLANK,base) or not jobs.designate_above(top,World.Block.DIRT,middle) or not jobs.designate(unrelated,World.Block.DIRT): return false
	jobs.delivered_wood[middle] = 2
	stock.inventory[World.Block.DIRT] = 1
	if not jobs.reserve(colony.colonists[0]): return false
	if not jobs.cancel(base): return false
	var ok: bool = not jobs.orders.has(base) and not jobs.orders.has(middle) and not jobs.orders.has(top) and jobs.orders.has(unrelated) and jobs.prerequisites.is_empty()
	ok = ok and stock.available_units(World.Block.DIRT) == 1 and stock.available_units(Resources.WOOD) == 2 and stock.stock_claims.is_empty()
	if not ok: printerr("FAIL: dependent cancellation/refund")
	return ok

func _mining_build_conflict() -> bool:
	var world := FlatWorld.new()
	for x in range(-2,6):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.builder.terrain = world
	colony.mining.terrain = world
	colony.dig.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var p := Vector3i(3,50,0)
	var floor_cell := p+Vector3i.DOWN
	if not colony.builder.designate(p,World.Block.DIRT): return false
	if colony.dig.request_area(floor_cell,floor_cell,1) != 1: return false
	colony.logistics.inventory[World.Block.DIRT] = 1
	var ok: bool = "conflicting mining" in colony.builder.order_status(p) and not colony.builder.reserve(colony.colonists[0])
	ok = ok and colony.builder.orders.has(p) and colony.dig.cancel_area(floor_cell,floor_cell) == 1
	ok = ok and colony.builder.reserve(colony.colonists[0])
	if not ok: printerr("FAIL: mining/build support conflict")
	return ok

func _layer_batch_controls() -> bool:
	var world := FlatWorld.new()
	for x in range(-2,6):
		for z in range(-2,5): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(-2,50,-2))
	colony.terrain = world
	colony.builder.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var jobs = colony.builder
	var group: int = jobs.begin_area()
	var first := Vector3i(0,50,0)
	var second := Vector3i(1,50,0)
	var upper := first+Vector3i.UP
	if not jobs.designate(first,World.Block.DIRT,true,group) or not jobs.designate(second,World.Block.DIRT,true,group) or not jobs.designate_above(upper,World.Block.DIRT,first,true,group): return false
	colony.logistics.inventory[World.Block.DIRT] = 3
	jobs.set_order_state([Vector2i(0,0)],"pause")
	jobs.set_order_state([Vector2i(1,0)],"high")
	var copy := Colony.new()
	copy.initialize(Vector3i(-2,50,-2))
	copy.terrain = world
	copy.builder.terrain = world
	copy.builder.restore(jobs.snapshot())
	var ok: bool = copy.builder.paused_orders.has(first) and copy.builder.paused_orders.has(upper) and copy.builder.priority_orders.has(second)
	ok = ok and not copy.builder._prerequisites_met(upper)
	jobs.set_order_state([Vector2i(0,0)],"resume")
	var built: Array[Vector3i] = []
	jobs.built.connect(func(p: Vector3i,_block: int): built.append(p))
	for tick in range(600):
		colony.advance(Colony.STEP)
		if jobs.orders.is_empty(): break
	ok = ok and built.size() == 3 and jobs.orders.is_empty()
	if built.size() == 3: ok = ok and built[0].y == 50 and built[1].y == 50 and built[2].y == 51
	ok = ok and colony.logistics.available_units(World.Block.DIRT) == 0
	if not ok: printerr("FAIL: area-wide layer staging and saved controls: ",built)
	return ok

# Bed placement must not seal a single-width corridor or pretend the bed
# is solid terrain that a worker can jump onto. Pause releases evacuation
# without deleting delivered material or the actual construction order.
func _bed_exit_and_pause() -> bool:
	var world := FlatWorld.new()
	for x in range(-4,7):
		for z in range(-5,7): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	for z in range(0,4):
		for x in range(0,3):
			if x in [0,2] or z == 3:
				for y in [50,51]: world.set_block(Vector3i(x,y,z),World.Block.STONE)
			world.set_block(Vector3i(x,52,z),World.Block.STONE)
	var site := Vector3i(1,50,0)
	var inside := Vector3i(1,50,2)
	var outside := Vector3i(1,50,-1)
	var colony := Colony.new()
	colony.initialize(outside)
	colony.terrain = world
	colony.builder.terrain = world
	colony.set_role(1,"Builder")
	colony.set_role(2,"Hauler")
	colony.colonists[1].position = inside
	colony.colonists[2].health = 0.0
	var jobs = colony.builder
	var worker = colony.colonists[0]
	if not jobs.designate(site,jobs.BED_JOB): return false
	jobs.delivered_wood[site] = jobs.WOOD_COST
	if not jobs.reserve(worker) or not worker.route.is_empty(): return false
	if jobs.complete(worker) or not jobs.escape_requests.has(2): return false
	if world.furniture.has(site) or not jobs.delivered_wood.has(site): return false
	jobs.set_order_state([Vector2i(site.x,site.z)],"pause")
	if not jobs.escape_requests.is_empty() or not jobs.orders.has(site) or not jobs.delivered_wood.has(site): return false
	jobs.set_order_state([Vector2i(site.x,site.z)],"resume")
	colony.colonists[1].position = Vector3i(4,50,-1)
	if not jobs.reserve(worker) or not worker.route.is_empty(): return false
	var ok: bool = jobs.complete(worker) and world.furniture.has(site) and not jobs.orders.has(site) and jobs.delivered_wood.is_empty()
	ok = ok and colony.quests.tracker_text().contains("First Foundations · 0/3")
	if not ok: printerr("FAIL: bed closure, pause or material conservation")
	return ok

# A secondary furniture cell may be replaced after material delivery.
# Refund the typed escrow exactly once, preserve a temporarily unsupported
# order, and never restore two blueprints with overlapping footprints.
func _footprint_replacement_and_restore() -> bool:
	var world := FlatWorld.new()
	for x in range(-3,9):
		for z in range(-3,5): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(-2,50,0))
	colony.terrain = world
	colony.builder.terrain = world
	colony.logistics.terrain = world
	for worker in colony.colonists: worker.health = 0.0
	var jobs = colony.builder
	var stock = colony.logistics
	var bed := Vector3i(2,50,0)
	var other := Vector3i(5,50,0)
	if not jobs.designate(bed,jobs.BED_JOB) or not jobs.designate(other,World.Block.OAK_PLANK): return false
	jobs.delivered_wood[bed] = jobs.WOOD_COST
	jobs.delivered_material[bed] = Resources.PLANKS
	jobs.set_order_state([Vector2i(bed.x,bed.z)],"pause")
	world.set_block(bed+Vector3i.BACK,World.Block.STONE)
	world.set_block(other+Vector3i.DOWN,World.Block.AIR)
	for tick in range(8): colony.advance(Colony.STEP)
	if jobs.orders.has(bed) or not jobs.orders.has(other) or stock.inventory.get(Resources.PLANKS,0) != jobs.PLANK_COST or not jobs.delivered_wood.is_empty() or not jobs.paused_orders.is_empty():
		printerr("FAIL: replacement reconciliation, typed refund or temporary support")
		return false
	jobs.reconcile_replaced_sites()
	if stock.inventory.get(Resources.PLANKS,0) != jobs.PLANK_COST: return false
	var saved := Colony.new()
	saved.initialize(Vector3i(-2,50,0))
	saved.builder.terrain = world
	saved.logistics.terrain = world
	var door := Vector3i(3,50,2)
	var top := door+Vector3i.UP
	var rows := [[bed.x,bed.y,bed.z,jobs.BED_JOB,2,0,Resources.PLANKS],
		[door.x,door.y,door.z,jobs.DOOR_JOB,2,0],
		[top.x,top.y,top.z,World.Block.OAK_PLANK,2,0],
		[door.x,door.y,door.z,jobs.DOOR_JOB,2,0],
		[other.x,other.y,other.z,World.Block.OAK_PLANK,0,0]]
	saved.builder.restore(JSON.parse_string(JSON.stringify({"orders":rows})))
	if saved.builder.orders.size() != 2 or not saved.builder.orders.has(door) or not saved.builder.orders.has(other) or saved.builder.orders.has(top) or saved.builder.orders.has(bed):
		printerr("FAIL: restored footprint overlap or replaced target")
		return false
	if saved.logistics.inventory.get(Resources.PLANKS,0) != jobs.PLANK_COST or saved.logistics.inventory.get(Resources.WOOD,0) != jobs.WOOD_COST: return false
	if not saved.builder.cancel(door) or saved.builder.cancel(door): return false
	if saved.logistics.inventory.get(Resources.WOOD,0) != 2*jobs.WOOD_COST: return false
	print("Construction footprint replacement and typed save refunds: PASS")
	return true
