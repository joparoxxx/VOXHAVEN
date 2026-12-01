extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Nav = preload("res://colony/navigation.gd")

var failures := 0
func _initialize() -> void:
	var world := World.new(731)
	for x in range(5):
		for z in range(2):
			world.set_block(Vector3i(x,49,z),World.Block.STONE)
			world.set_block(Vector3i(x,50,z),World.Block.AIR)
			world.set_block(Vector3i(x,51,z),World.Block.AIR)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	var first = colony.colonists[0]
	var second = colony.colonists[1]
	colony.colonists[2].health = 0.0
	first.job_role = "Miner"
	second.job_role = "Woodcutter"
	first.position = Vector3i(0,50,0)
	second.position = Vector3i(4,50,0)
	first.route = Nav.route(world, first.position, second.position)
	second.route = Nav.route(world, second.position, first.position)
	var goal_a: Vector3i = second.position
	var goal_b: Vector3i = first.position
	var reached_a := false
	var reached_b := false
	var overlap := false
	var used_detour := false
	for tick in range(30):
		colony.advance(Colony.STEP)
		overlap = overlap or first.position == second.position
		used_detour = used_detour or first.position.z == 1 or second.position.z == 1
		reached_a = reached_a or first.position == goal_a
		reached_b = reached_b or second.position == goal_b
		if reached_a and reached_b:
			break
	_check(not overlap,"workers never occupy the same cell")
	_check(used_detour and reached_a and reached_b,"head-on workers take the side route and reach both goals")
	var idle_blocker := Colony.new()
	idle_blocker.initialize(Vector3i(0,50,0))
	idle_blocker.terrain = world
	idle_blocker.colonists[2].health = 0.0
	var miner = idle_blocker.colonists[0]
	var blocker = idle_blocker.colonists[1]
	miner.job_role = "Miner"
	blocker.job_role = "Woodcutter"
	blocker.position = Vector3i(1,50,0)
	var target := Vector3i(4,49,0)
	var stand := Vector3i(3,50,0)
	idle_blocker.mining.designations[target] = miner.id
	idle_blocker.mining.assignments[miner.id] = target
	idle_blocker.mining.work_positions[miner.id] = stand
	miner.route = Nav.route(world,miner.position,stand)
	for tick in range(20):
		idle_blocker.advance(Colony.STEP)
		if miner.position == stand:
			break
	_check(miner.position == stand and idle_blocker.mining.has_assignment(miner.id),"stationary blocker is avoided without losing the mining reservation")
	# In a head-on bottleneck, a worker may need to step aside before the
	# original goal becomes reachable past the other worker.
	var start := Vector3i(1,50,0)
	var other := Vector3i(2,50,0)
	var finish := Vector3i(4,50,0)
	var passing := Nav.passing_route(world,start,finish,{other:true},[start,Vector3i(0,50,0)])
	_check(not passing.is_empty() and passing[0] != other and passing[0] != start and passing[-1] == finish,"narrow passage retreat resumes the original destination")
	for x in range(5):
		world.set_block(Vector3i(x,49,1),World.Block.AIR)
	var no_detour := Colony.new()
	no_detour.initialize(Vector3i(0,50,0))
	no_detour.terrain = world
	no_detour.colonists[2].health = 0.0
	var stuck = no_detour.colonists[0]
	stuck.job_role = "Miner"
	no_detour.colonists[1].job_role = "Woodcutter"
	no_detour.colonists[1].position = Vector3i(1,50,0)
	no_detour.mining.designations[target] = stuck.id
	no_detour.mining.assignments[stuck.id] = target
	no_detour.mining.work_positions[stuck.id] = stand
	stuck.route = Nav.route(world,stuck.position,stand)
	no_detour.advance(Colony.STEP * 3)
	_check(not no_detour.mining.has_assignment(stuck.id) and no_detour.mining.designations.has(target) and stuck.position != no_detour.colonists[1].position,"no detour releases reservation but keeps the mining order")
	print("Colonist path avoidance: ","PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)
