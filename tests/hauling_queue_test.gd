extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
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
	ok = ok and _bag_transport()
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
	worker.position = colony.logistics.depot
	if not colony.logistics.progress(worker): return false
	if int(colony.logistics.inventory.get(World.Block.STONE,0)) != 16: return false
	worker.bag_rank = 10
	if not colony.logistics.reserve(worker): return false
	return colony.logistics.incoming_units() == 34 # remainder is below +10 capacity
