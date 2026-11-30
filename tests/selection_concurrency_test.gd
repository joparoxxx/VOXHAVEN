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

class TestView extends "res://world/world_view.gd":
	func queue_chunk_rebuild(_p: Vector3i) -> void:
		pass

var failures := 0
func _initialize() -> void:
	var view := TestView.new()
	view.status = Label.new()
	view._record_selection(Vector3i(1,48,0))
	var hint: String = view.status.text
	view._on_block_mined(Vector3i(4,48,0),World.Block.STONE)
	_check(view.selection_stage == 1 and view.status.text == hint,"mining does not interrupt selection feedback")
	view._on_tree_chopped(Vector3i(4,48,0),1)
	view._on_resources_delivered(World.Block.STONE,1)
	_check(view.status.text == hint,"other work notifications do not interrupt selection")
	view.status.free()
	view.free()
	var world := FlatWorld.new()
	for p in [Vector3i(1,48,0),Vector3i(1,47,0),Vector3i(2,50,0)]:
		world.set_block(p,World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,55,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.dig.terrain = world
	var old := Vector3i(1,48,0)
	var newer := Vector3i(2,50,0)
	_check(colony.dig.request_area(old,old,2) == 1,"initial area queued")
	var original: Dictionary = colony.dig.columns[Vector2i(1,0)].duplicate()
	colony.mining.designations[old] = 1
	colony.mining.assignments[1] = old
	colony.mining.work_positions[1] = Vector3i(0,55,0)
	colony.colonists[0].route = [Vector3i(0,54,0)]
	_check(colony.dig.request_area(old,old,8) == 0 and colony.dig.columns[Vector2i(1,0)] == original,"overlap leaves existing depth unchanged")
	colony.woodcut.terrain = world
	var overlap := Orders.area(world,colony.mining,colony.woodcut,colony.dig,old,old,8)
	_check(overlap.columns == 0 and overlap.message.contains("No new work"),"repeated area gives clear feedback")
	_check(colony.dig.request_area(newer,newer,1) == 1,"new area queues while work continues")
	_check(colony.mining.assignments.has(1) and colony.mining.designations.has(old) and not colony.colonists[0].route.is_empty(),"new higher area keeps already assigned work")
	_check(colony.mining.designations.has(newer),"new upper block is queued")
	var snapshot: Dictionary = colony.dig.snapshot()
	var clone := Colony.new()
	clone.initialize(Vector3i(0,55,0))
	clone.mining.terrain = world
	clone.dig.terrain = world
	clone.dig.restore(snapshot)
	_check(clone.dig.columns.size() == 2 and clone.dig.columns[Vector2i(1,0)] == original,"concurrent requests survive save data round trip")
	var paused: Array[Vector3i] = []
	var another := Colony.new()
	another.initialize(Vector3i(0,55,0))
	another.mining.terrain = world
	another.dig.terrain = world
	another.dig.unqueued.connect(func(p: Vector3i) -> void: paused.append(p))
	another.dig.request_area(old,old,2)
	another.dig.request_area(newer,newer,1)
	_check(paused.has(old) and another.dig.columns.has(Vector2i(1,0)) and not another.mining.designations.has(old),"unassigned lower work remains planned and clears its marker")
	print("Selection during colony work: ","PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)

func _check(value: bool, message: String) -> void:
	if not value:
		failures += 1
		printerr("FAIL: ",message)
