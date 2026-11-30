extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")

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
	print("Hauling queue fairness: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
