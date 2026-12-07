extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Save = preload("res://world/world_save.gd")
const Resources = preload("res://colony/resource_types.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void:
		super(42)
	func block_at(p: Vector3i) -> int:
		return int(edits.get(p, Block.AIR))

func _initialize() -> void:
	var world := FlatWorld.new()
	for x in range(4):
		world.set_block(Vector3i(x,49,0),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.logistics.terrain = world
	for x in range(100,108):
		colony.mining.drops[Vector3i(x,49,0)] = {"block": World.Block.STONE, "count": 1}
	var reachable := Vector3i(3,49,0)
	colony.mining.drops[reachable] = {"block": World.Block.GOLD, "count": 1}
	var worker = colony.colonists[0]
	var found := false
	for attempt in range(3):
		if colony.logistics.reserve(worker):
			found = true
			break
	var ok: bool = found and colony.logistics.assignments.get(worker.id) == reachable
	ok = ok and _capacity_and_filter()
	ok = ok and _bag_upgrade()
	var tier_ok := _bag_material_progression()
	ok = ok and _bag_transport() and tier_ok
	var satellite_ok := _satellite_storage()
	var transfer_ok := _direct_satellite_transfer()
	var blueprint_ok := _satellite_blueprints()
	var balance_ok := _auto_balance()
	ok = ok and balance_ok
	print("Automatic stockpile balancing: ","PASS" if balance_ok else "FAIL")
	ok = ok and blueprint_ok
	print("Satellite blueprint delivery: ","PASS" if blueprint_ok else "FAIL")
	ok = ok and transfer_ok
	print("Direct satellite transfers: ","PASS" if transfer_ok else "FAIL")
	print("Satellite inventory, hauling, transfer and save conservation: ","PASS" if satellite_ok else "FAIL")
	var priority_ok := _collection_priority()
	ok = ok and satellite_ok and priority_ok
	print("Hauling queue fairness: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)

func _capacity_and_filter() -> bool:
	var world := FlatWorld.new()
	for x in range(5):
		for z in range(-1,2): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	var stock = colony.logistics
	stock.terrain = world
	var first = colony.colonists[0]
	var second = colony.colonists[1]
	second.position = Vector3i(0,50,1)
	colony.colonists[2].health = 0.0
	stock.inventory[World.Block.DIRT] = stock.DEFAULT_CAPACITY-2
	var a := Vector3i(1,49,0)
	var b := Vector3i(1,49,1)
	colony.mining.drops[a] = {"block":World.Block.GOLD,"count":5}
	colony.mining.drops[b] = {"block":World.Block.STONE,"count":1}
	if not stock.set_filter(World.Block.GOLD) or not stock.reserve(first): return false
	if stock.assignments[first.id] != a or stock.incoming_units() != 2 or stock.free_units() != 0: return false
	if stock.reserve(second): return false
	if not stock.set_filter(World.Block.STONE): return false
	first.position = Vector3i(1,50,0)
	if not stock.progress(first) or int(stock.carried[first.id]["count"]) != 2: return false
	if int(colony.mining.drops[a]["count"]) != 3: return false
	first.position = stock.depot
	if not stock.progress(first) or stock.stored_units() != stock.capacity: return false
	if stock.reserve(second) or not stock.expand_capacity(): return false
	if not stock.reserve(second) or stock.assignments[second.id] != b: return false
	stock.release(second.id,second.position)
	if stock.incoming_units() != 0: return false
	var saved: Dictionary = stock.snapshot()
	var previous_capacity: int = stock.capacity
	stock.restore(saved)
	return stock.capacity == previous_capacity and stock.accepted_item == World.Block.STONE and stock.stored_units() == stock.DEFAULT_CAPACITY and stock.incoming_units() == 0 and stock.unhauled_units() == 4

func _bag_upgrade() -> bool:
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	var worker = colony.colonists[0]
	worker.job_role = "Hauler"
	colony.logistics.inventory[Resources.WOOD] = 20 # Wood
	if worker.hauling_capacity() != 16: return false
	for rank in range(1,11):
		if not colony.upgrade_hauling_bag(worker.id): return false
		if worker.bag_rank != rank or worker.hauling_capacity() != 16+2*rank: return false
	if colony.upgrade_hauling_bag(worker.id) or int(colony.logistics.inventory.get(Resources.WOOD,0)) != 0: return false
	var saved := colony.worker_equipment()
	worker.bag_rank = 0
	colony.restore_worker_equipment(saved)
	if worker.bag_rank != 10: return false
	worker.bag_rank = 0
	colony.restore_worker_equipment({str(worker.id): {"bag_rank":"bad"}})
	if worker.bag_rank != 0: return false
	return true

func _bag_transport() -> bool:
	var world := FlatWorld.new()
	for x in range(4): world.set_block(Vector3i(x,49,0),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.logistics.terrain = world
	var worker = colony.colonists[0]
	worker.job_role = "Hauler"
	var drop := Vector3i(1,49,0)
	colony.mining.drops[drop] = {"block":World.Block.STONE,"count":50}
	if not colony.logistics.reserve(worker): return false
	if colony.logistics.incoming_units() != 16: return false
	worker.position = Vector3i(1,50,0)
	if not colony.logistics.progress(worker): return false
	if int(colony.logistics.carried[worker.id]["count"]) != 16: return false
	if int(colony.mining.drops[drop]["count"]) != 34: return false
	# An in-flight material upgrade may increase future capacity only.
	colony.logistics.inventory[Resources.DRESSED_STONE] = 4
	if not colony.upgrade_bag_material(worker.id): return false
	if colony.logistics.incoming_units() != 16 or int(colony.logistics.carried[worker.id]["count"]) != 16: return false
	worker.position = colony.logistics.depot
	if not colony.logistics.progress(worker): return false
	if int(colony.logistics.inventory.get(World.Block.STONE,0)) != 16: return false
	worker.bag_rank = 10
	if not colony.logistics.reserve(worker): return false
	return colony.logistics.incoming_units() == 34 # remainder is below +10 capacity

func _satellite_storage() -> bool:
	var world := FlatWorld.new()
	for x in range(14):
		for z in range(-1,2): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.logistics.terrain = world
	colony.builder.terrain = world
	var stock = colony.logistics
	var worker = colony.colonists[0]
	colony.set_role(1,"Hauler")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var site := Vector3i(10,50,0)
	var id: int = stock.add_satellite(site)
	if id <= 0 or stock.add_satellite(site) != 0 or stock.set_depot(site): return false
	if not colony.mining.is_protected(site-Vector3i.UP) or colony.builder.designate(site,World.Block.DIRT): return false
	if not stock.configure_satellite(id,Resources.WOOD,1,false): return false
	var source := Vector3i(8,49,0)
	# Two fresh units share a stack with eighteen previously stored or refunded units.
	if not stock.add_drop(source,Resources.WOOD,18) or not stock.add_drop(source,Resources.WOOD,2,2): return false
	stock.restore(JSON.parse_string(JSON.stringify(stock.snapshot())))
	worker.position = Vector3i(8,50,0)
	if not stock.reserve(worker) or int(stock.delivery_claims[1]["site"]) != id or stock.incoming_units(id) != 16 or stock.incoming_units() != 0: return false
	if stock.remove_satellite(id): return false
	# Filter changes preserve the incoming promise. A snapshot during cargo
	# transit restores it at the same destination without duplicating drops.
	if not stock.configure_satellite(id,World.Block.GOLD,1,false) or not stock.progress(worker): return false
	# A released pickup carries its source count back to the ground.
	stock.release(1,source)
	if not stock.configure_satellite(id,Resources.WOOD,1,false): return false
	if not stock.reserve(worker) or not stock.progress(worker): return false
	if not colony.quests.tracker_text().contains("First Haul · 0/3"): return false
	var snapshot: Dictionary = stock.snapshot()
	var restored := Colony.new()
	restored.initialize(Vector3i(0,50,0))
	restored.terrain = world
	restored.logistics.terrain = world
	restored.logistics.restore(snapshot)
	if restored.logistics.satellite_stored(id) != 16 or restored.logistics.supply_units(Resources.WOOD) != 20 or restored.logistics.available_units(Resources.WOOD) != 0: return false
	for tick in range(40):
		colony.advance(Colony.STEP)
		if not stock.has_job(1): break
	if stock.satellite_stored(id) != 16 or stock.stored_units() != 0 or stock.supply_units(Resources.WOOD) != 20: return false
	if not colony.quests.tracker_text().contains("First Haul · 2/3"): return false
	colony.restore_production(JSON.parse_string(JSON.stringify(colony.production_snapshot())))
	# Export from this buffer using a real second transport. Reserve source
	# first, then consume it only when the worker reaches the satellite.
	if not stock.configure_satellite(id,World.Block.GOLD,1,true): return false
	if not stock.reserve_transfer(worker) or stock.satellite_stored(id) != 16 or stock.incoming_units() != 16: return false
	stock.release(1,worker.position)
	worker.route.clear()
	if stock.satellite_stored(id) != 16 or stock.incoming_units() != 0: return false
	if not stock.reserve_transfer(worker): return false
	for tick in range(100):
		colony.advance(Colony.STEP)
		if not stock.has_job(1): break
	var ok: bool = stock.available_units(Resources.WOOD) == 16 and stock.satellite_stored(id) == 0 and stock.supply_units(Resources.WOOD) == 20
	ok = ok and stock.remove_satellite(id) and not colony.mining.is_protected(site-Vector3i.UP)
	ok = ok and colony.quests.tracker_text().contains("First Haul · 2/3")
	# Legacy saves retain the main ledger and have no satellite state.
	stock.restore({"depot":[0,50,0],"inventory":[[World.Block.STONE,9]]})
	ok = ok and stock.satellites.is_empty() and stock.available_units(World.Block.STONE) == 9
	if not ok: printerr("FAIL: satellite conservation main=",stock.inventory," satellite=",stock.satellites)
	return ok

func _bag_material_progression() -> bool:
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	var worker = colony.colonists[0]
	worker.job_role = "Hauler"
	var stock = colony.logistics
	stock.inventory[Resources.WOOD] = 2
	if not colony.upgrade_hauling_bag(worker.id): return false
	if worker.bag_rank != 1 or worker.hauling_capacity() != 18: return false
	var materials := [Resources.DRESSED_STONE,Resources.COPPER_INGOT,Resources.IRON_INGOT,Resources.DIAMOND,Resources.HEAVENSTEEL_INGOT]
	for i in range(materials.size()):
		var item: int = materials[i]
		stock.inventory[item] = 4
		if not stock.reserve_stock(99,item,1): return false
		if colony.upgrade_bag_material(worker.id): return false
		stock.release_stock(99)
		if not colony.upgrade_bag_material(worker.id): return false
		if worker.bag_tier != i+1 or worker.bag_rank != 1 or worker.hauling_capacity() != 26+8*i: return false
		if stock.available_units(item) != 0: return false
	if colony.upgrade_bag_material(worker.id): return false
	stock.inventory[Resources.HEAVENSTEEL_INGOT] = 2
	if not colony.upgrade_hauling_bag(worker.id) or worker.hauling_capacity() != 60: return false
	var saved = JSON.parse_string(JSON.stringify(colony.worker_equipment()))
	var restored := Colony.new()
	restored.initialize(Vector3i(0,50,0))
	restored.restore_worker_equipment(saved)
	if restored.colonists[0].bag_tier != 5 or restored.colonists[0].bag_rank != 2: return false
	restored.restore_worker_equipment({"1":{"bag_rank":7}})
	if restored.colonists[0].bag_tier != 0 or restored.colonists[0].hauling_capacity() != 30: return false
	restored.restore_worker_equipment({"1":{"bag_tier":999,"bag_rank":2}})
	if restored.colonists[0].bag_tier != 0: return false
	worker.job_role = "Builder"
	stock.inventory[Resources.HEAVENSTEEL_INGOT] = 2
	if colony.upgrade_hauling_bag(worker.id): return false
	worker.job_role = "Hauler"
	worker.health = 0.0
	return not colony.upgrade_hauling_bag(worker.id) and stock.available_units(Resources.HEAVENSTEEL_INGOT) == 2

# Survival > missing construction stock > nearest routine material;
# the fourth successful assignment uses the rotating queue instead.
func _collection_priority() -> bool:
	var world := FlatWorld.new()
	for x in range(10):
		for z in range(-1,2): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.logistics.terrain = world
	colony.builder.terrain = world
	var worker = colony.colonists[0]
	worker.job_role = "Hauler"
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var stock = colony.logistics
	var routine := Vector3i(1,49,0)
	var building := Vector3i(4,49,0)
	var food := Vector3i(7,49,0)
	if not colony.builder.designate(Vector3i(8,50,1),World.Block.DIRT): return false
	colony.mining.drops[routine] = {"block":World.Block.STONE,"count":2}
	colony.mining.drops[building] = {"block":World.Block.DIRT,"count":2}
	colony.mining.drops[food] = {"block":Resources.FOOD,"count":2}
	if not stock.reserve(worker) or stock.assignments.get(worker.id) != food:
		printerr("FAIL: low food collection priority")
		return false
	if stock._collection_demand().has(Resources.FOOD): return false
	stock.release(worker.id,worker.position)
	stock.inventory[Resources.FOOD] = 1
	if not stock.reserve(worker) or stock.assignments.get(worker.id) != building:
		printerr("FAIL: missing construction material priority")
		return false
	if stock._collection_demand().has(World.Block.DIRT): return false
	stock.release(worker.id,worker.position)
	stock.inventory[World.Block.DIRT] = 1
	if not stock.reserve(worker) or stock.assignments.get(worker.id) != routine: return false
	stock.release(worker.id,worker.position)
	stock.inventory.clear()
	if not stock.reserve(worker) or stock.assignments.get(worker.id) != routine:
		printerr("FAIL: rotating ordinary-resource fairness")
		return false
	stock.release(worker.id,worker.position)
	if stock.priority_streak != 0 or not stock.delivery_claims.is_empty() or not stock.reservations.is_empty(): return false
	return stock.supply_units(World.Block.DIRT) == 2 and stock.supply_units(Resources.FOOD) == 2

# Two Haulers share source stock and destination capacity without using main.
# Unpicked reservations vanish on reload; carried goods recover exactly once.
func _direct_satellite_transfer() -> bool:
	var world := FlatWorld.new()
	for x in range(16):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	var stock = colony.logistics
	stock.terrain = world
	var first = colony.colonists[0]
	var second = colony.colonists[1]
	colony.set_role(1,"Hauler")
	colony.set_role(2,"Hauler")
	colony.colonists[2].health = 0.0
	first.position = Vector3i(3,50,0)
	second.position = Vector3i(4,50,1)
	var source: int = stock.add_satellite(Vector3i(4,50,0))
	var target: int = stock.add_satellite(Vector3i(11,50,0))
	if source <= 0 or target <= 0 or stock.set_export_target(source,source): return false
	stock.satellites[source]["inventory"][World.Block.STONE] = 40
	stock.satellites[target]["inventory"][World.Block.STONE] = 236
	stock.inventory[World.Block.DIRT] = stock.DEFAULT_CAPACITY
	if not stock.set_export_target(source,target) or not stock.configure_satellite(source,0,0,true): return false
	if stock.set_export_target(target,source): return false
	if not stock.configure_satellite(target,World.Block.GOLD,0,false): return false
	if stock.reserve_transfer(first): return false
	if not stock.configure_satellite(target,World.Block.STONE,0,false): return false
	if not stock.reserve_transfer(first) or not stock.reserve_transfer(second): return false
	if stock.incoming_units(target) != 20 or stock.incoming_units() != 0 or stock.satellite_stored(source) != 40: return false
	if int(stock.delivery_claims[1]["count"]) != 16 or int(stock.delivery_claims[2]["count"]) != 4: return false
	var before: Dictionary = stock.snapshot()
	var restored := Colony.new()
	restored.initialize(Vector3i(0,50,0))
	restored.logistics.terrain = world
	restored.logistics.restore(before)
	if restored.logistics.satellite_stored(source) != 40 or restored.logistics.incoming_units(target) != 0: return false
	if int(restored.logistics.satellites[source]["export_target"]) != target: return false
	if not stock.progress(first): return false
	var during: Dictionary = stock.snapshot()
	restored.logistics.restore(during)
	if restored.logistics.satellite_stored(source) != 24 or restored.logistics.satellite_stored(target) != 252 or restored.logistics.supply_units(World.Block.STONE) != 276: return false
	stock.release(second.id,second.position)
	second.route.clear()
	if stock.incoming_units(target) != 16 or stock.satellite_stored(source) != 24: return false
	# In-flight promise survives destination filter changes.
	stock.configure_satellite(target,World.Block.GOLD,0,false)
	first.position = Vector3i(10,50,0)
	if not stock.progress(first) or stock.satellite_stored(target) != 252 or stock.supply_units(World.Block.STONE) != 276: return false
	if stock.reserve_transfer(first): return false
	# Removing an empty target disables the referring route.
	stock.satellites[target]["inventory"].clear()
	if not stock.remove_satellite(target): return false
	return not bool(stock.satellites[source]["export"]) and int(stock.satellites[source]["export_target"]) == 0

# Direct building supply is not a main-depot delivery claim. Share source
# stock with export reservations; restore unpicked stock and carried recipes
# exactly once using the existing ledger recovery rules.
func _satellite_blueprints() -> bool:
	var world := FlatWorld.new()
	for x in range(14):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.logistics.terrain = world
	colony.builder.terrain = world
	var stock = colony.logistics
	var jobs = colony.builder
	var first = colony.colonists[0]
	var second = colony.colonists[1]
	colony.set_role(1,"Hauler")
	colony.set_role(2,"Hauler")
	colony.colonists[2].health = 0.0
	first.position = Vector3i(3,50,0)
	second.position = Vector3i(4,50,1)
	var source: int = stock.add_satellite(Vector3i(4,50,0))
	if source <= 0: return false
	stock.satellites[source]["inventory"][Resources.PLANKS] = 4
	var a := Vector3i(9,50,0)
	var b := Vector3i(10,50,1)
	if not jobs.designate(a,World.Block.OAK_PLANK) or not jobs.designate(b,World.Block.OAK_PLANK): return false
	if not stock.has_blueprint_recipe() or not stock.reserve_blueprint(first): return false
	if stock.reserve_blueprint(second) or stock._transfer_reserved(source,Resources.PLANKS) != 4: return false
	var claimed: Dictionary = colony.inventory_ledger()[Resources.PLANKS]
	if claimed["reserved"] != 4 or claimed["satellite"] != 4 or claimed["total"] != 4: return false
	var chosen: Vector3i = stock.blueprint_assignments[first.id]
	if not stock.configure_satellite(source,0,0,true) or stock.reserve_transfer(second): return false
	var restored := Colony.new()
	restored.initialize(Vector3i(0,50,0))
	restored.logistics.terrain = world
	restored.builder.terrain = world
	restored.logistics.restore(stock.snapshot())
	if restored.logistics.satellite_stored(source) != 4 or not restored.logistics.blueprint_source_claims.is_empty(): return false
	if not jobs.cancel(chosen) or stock.has_job(first.id) or stock._transfer_reserved(source,Resources.PLANKS) != 0: return false
	if not stock.configure_satellite(source,0,0,false) or not stock.reserve_blueprint(first): return false
	if not stock.progress(first) or stock.satellite_stored(source) != 0 or int(stock.carried[first.id]["count"]) != 4: return false
	if not stock.blueprint_source_claims.is_empty() or stock.stored_units() != 0 or stock.incoming_units() != 0: return false
	var transit: Dictionary = colony.inventory_ledger()[Resources.PLANKS]
	if transit["cargo"] != 4 or transit["reserved"] != 0 or transit["total"] != claimed["total"]: return false
	var path := "user://hauling_transit_ledger_test.json"
	if not Save.save(world,path,[],stock.snapshot()): return false
	restored.logistics.restore(Save.restore_logistics(path))
	DirAccess.remove_absolute(path)
	var recovered: Dictionary = restored.inventory_ledger()[Resources.PLANKS]
	if recovered["available_main"] != 4 or recovered["cargo"] != 0 or recovered["reserved"] != 0 or recovered["total"] != transit["total"]: return false
	if restored.logistics.satellite_stored(source) != 0: return false
	if not first.route.is_empty(): first.position = first.route[-1]
	first.route.clear()
	chosen = stock.blueprint_assignments[first.id]
	if not stock.progress(first) or jobs.delivered_material.get(chosen,0) != Resources.PLANKS or stock.carried.has(first.id): return false
	if stock.stored_units() != 0 or stock.satellite_stored(source) != 0 or stock.has_job(first.id): return false
	# Escrow is refunded exactly once through the existing cancellation path.
	return jobs.cancel(chosen) and stock.available_units(Resources.PLANKS) == 4 and not jobs.cancel(chosen)

# Auto balancing is opt-in, bounded, and preserves manual routes. Project
# source/destination claims for two Haulers and conserve cargo on save.
func _auto_balance() -> bool:
	var world := FlatWorld.new()
	for x in range(16):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	var stock = colony.logistics
	stock.terrain = world
	var first = colony.colonists[0]
	var second = colony.colonists[1]
	colony.set_role(1,"Hauler")
	colony.set_role(2,"Hauler")
	colony.colonists[2].health = 0.0
	first.position = Vector3i(3,50,0)
	second.position = Vector3i(4,50,1)
	var source: int = stock.add_satellite(Vector3i(4,50,0))
	var target: int = stock.add_satellite(Vector3i(11,50,0))
	if source <= 0 or target <= 0: return false
	stock.inventory[World.Block.DIRT] = stock.DEFAULT_CAPACITY
	stock.satellites[source]["inventory"][World.Block.STONE] = 240
	stock.satellites[target]["inventory"][World.Block.STONE] = 120
	if stock.reserve_balance(first): return false
	if not stock.set_auto_balance(source,true) or not stock.set_auto_balance(target,true): return false
	if not stock.configure_satellite(target,World.Block.GOLD,0,false): return false
	if stock.reserve_balance(first): return false
	if not stock.configure_satellite(target,World.Block.STONE,0,false): return false
	if not stock.reserve_balance(first) or stock.reserve_balance(second): return false
	if stock.incoming_units(target) != 8 or stock.satellite_stored(source) != 240: return false
	if not stock.progress(first) or stock.satellite_stored(source) != 232: return false
	var restored := Colony.new()
	restored.initialize(Vector3i(0,50,0))
	restored.logistics.terrain = world
	restored.logistics.restore(stock.snapshot())
	if not bool(restored.logistics.satellites[source]["auto_balance"]): return false
	if restored.logistics.satellite_stored(target) != 128 or restored.logistics.supply_units(World.Block.STONE) != 360: return false
	first.position = Vector3i(10,50,0)
	if not stock.progress(first) or stock.satellite_stored(target) != 128: return false
	if stock.reserve_balance(first) or stock.reserve_balance(second): return false
	# Manual export overrides balancing and can deliberately drain further.
	stock.inventory.clear()
	if not stock.configure_satellite(source,0,0,true): return false
	if stock.reserve_balance(second) or not stock.reserve_transfer(second): return false
	stock.release(second.id,second.position)
	return stock.supply_units(World.Block.STONE) == 360 and stock.delivery_claims.is_empty()
