extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Orders = preload("res://colony/work_orders.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void:
		super(42)
	func surface_at(_x: int, _z: int) -> int:
		return 49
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
	colony.dig.terrain = world
	colony.woodcut.terrain = world
	var worker = colony.colonists[0]
	colony.colonists[1].health = 0
	colony.colonists[2].health = 0
	for x in range(100,106):
		var blocked := Vector3i(x,49,0)
		world.set_block(blocked,World.Block.STONE)
		colony.mining.designate(blocked)
	var target := Vector3i(3,49,0)
	colony.mining.designate(target)
	var reserved := false
	for attempt in range(3):
		if colony.mining.reserve(worker):
			reserved = true
			break
	_check(reserved and colony.mining.assignments.get(worker.id) == target,"reachable job after blocked jobs is eventually reserved")
	_check(not worker.route.is_empty(),"worker has an active route before cancellation")
	colony.mining.cancel(target)
	_check(worker.route.is_empty(),"cancelling reserved job stops its route")
	colony.mining.reset()
	var first := Orders.single(world,colony.mining,colony.woodcut,colony.dig,target,2)
	var second := Orders.single(world,colony.mining,colony.woodcut,colony.dig,target,2)
	_check(first.job == "dig" and second.job == "cancel_dig" and colony.dig.columns.is_empty() and colony.mining.designations.is_empty(),"second tap cancels deep excavation")
	var saved: Array[Vector3i] = [target]
	worker.position = target + Vector3i.UP
	colony.mining.restore_jobs(saved)
	_check(colony.mining.designations.has(target),"restore preserves temporarily occupied mining job")
	_check(not colony.mining.reserve(worker),"occupied restored job stays protected")
	worker.position = Vector3i(0,50,0)
	_check(colony.mining.reserve(worker),"restored job resumes once worker moves away")
	print("Mining refinement: ","PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)

var failures := 0
func _check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",description)
