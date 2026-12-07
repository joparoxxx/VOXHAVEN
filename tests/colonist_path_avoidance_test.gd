extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Nav = preload("res://colony/navigation.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void: super(731)
	func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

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
	_moving_blocker_detour()
	_staircase_handoff()
	_idle_staircase_blocker()
	_recheck_edited_passage()
	print("Colonist path avoidance: ","PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)

func _recheck_edited_passage() -> void:
	var world := FlatWorld.new()
	var start := Vector3i(0,50,0)
	var landing := start+Vector3i(1,1,0)
	var goal := start+Vector3i(2,0,0)
	for cell in [start,landing,goal]:
		world.set_block(cell+Vector3i.DOWN,World.Block.STONE)
	_check(Nav.route(world,start,goal) == [landing,goal],"raised landing connects the passage")
	var overhead := start+Vector3i.UP*2
	world.set_block(overhead,World.Block.STONE)
	_check(Nav.route(world,start,goal).is_empty(),"new overhead block prevents the jump")
	world.set_block(overhead,World.Block.AIR)
	_check(Nav.route(world,start,goal,{landing:true}).is_empty(),"occupied landing blocks the passage")
	_check(Nav.route(world,start,goal) == [landing,goal],"cleared headroom and landing reopen the route")

# Single-width staircase with a refuge only at its lower end. The higher
# ID worker must wait in the refuge, then resume the original destination.
func _staircase_handoff() -> void:
	var world := FlatWorld.new()
	for x in range(-2,1):
		world.set_block(Vector3i(x,49,0),World.Block.STONE)
	world.set_block(Vector3i(0,49,1),World.Block.STONE)
	world.set_block(Vector3i(1,50,0),World.Block.STONE)
	world.set_block(Vector3i(2,51,0),World.Block.STONE)
	world.set_block(Vector3i(3,51,0),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	var descending = colony.colonists[0]
	var ascending = colony.colonists[1]
	colony.colonists[2].health = 0.0
	descending.job_role = "Hauler"
	ascending.job_role = "Builder"
	descending.position = Vector3i(1,51,0)
	ascending.position = Vector3i(0,50,0)
	var low_goal := Vector3i(-2,50,0)
	var high_goal := Vector3i(3,52,0)
	descending.route = Nav.route(world,descending.position,low_goal)
	ascending.route = Nav.route(world,ascending.position,high_goal)
	var refuge_used := false
	var overlap := false
	for tick in range(32):
		colony.advance(Colony.STEP)
		refuge_used = refuge_used or ascending.position == Vector3i(0,50,1)
		overlap = overlap or descending.position == ascending.position
		if descending.position == low_goal and ascending.position == high_goal: break
	_check(refuge_used and not overlap and descending.position == low_goal and ascending.position == high_goal,
		"single-width stairs negotiate a refuge and both workers finish their routes")

# An idle worker at the landing must yield when the only approach is blocked.
func _idle_staircase_blocker() -> void:
	var world := FlatWorld.new()
	world.set_block(Vector3i(0,49,0),World.Block.STONE)
	world.set_block(Vector3i(1,50,0),World.Block.STONE)
	world.set_block(Vector3i(2,51,0),World.Block.STONE)
	world.set_block(Vector3i(3,51,0),World.Block.STONE)
	world.set_block(Vector3i(2,51,1),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	var hauler = colony.colonists[0]
	var blocker = colony.colonists[1]
	colony.colonists[2].health = 0.0
	hauler.job_role = "Hauler"
	blocker.job_role = "Builder"
	blocker.position = Vector3i(2,52,0)
	var goal := Vector3i(3,52,0)
	hauler.route = Nav.route(world,hauler.position,goal)
	var moved_aside := false
	var overlap := false
	for tick in range(24):
		colony.advance(Colony.STEP)
		moved_aside = moved_aside or blocker.position == Vector3i(2,52,1)
		overlap = overlap or hauler.position == blocker.position
		if hauler.position == goal: break
	_check(moved_aside and not overlap and hauler.position == goal,
		"idle staircase blocker moves to refuge without cancelling approaching route")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _moving_blocker_detour() -> void:
	var world := FlatWorld.new()
	for x in range(5):
		for z in range(2): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	var mover = colony.colonists[0]
	var blocker = colony.colonists[1]
	colony.colonists[2].health = 0.0
	mover.job_role = "Builder"
	blocker.job_role = "Builder"
	blocker.position = Vector3i(1,50,0)
	blocker.route = Nav.route(world,blocker.position,Vector3i(3,50,0))
	var goal := Vector3i(4,50,0)
	mover.route = Nav.route(world,mover.position,goal)
	colony.manual_moves[mover.id] = goal
	# Hold the blocker in place to model congestion ahead, but keep its
	# nonempty route. Only execute the moving worker in this fixture.
	colony.execute(mover)
	colony.execute(mover)
	_check(not mover.route.is_empty() and mover.route[0] != blocker.position and mover.route[-1] == goal and colony.manual_moves.get(mover.id) == goal,"moving blocker detour retains manual destination")
	for tick in range(12):
		if mover.position == goal: break
		colony.execute(mover)
	_check(mover.position == goal and mover.position != blocker.position,"moving blocker detour reaches goal without overlap")
