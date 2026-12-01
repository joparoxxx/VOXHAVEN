extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Orders = preload("res://colony/work_orders.gd")
const Tools = preload("res://colony/tool_registry.gd")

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
	_check(not colony.mining.respects_excavation_floor(target),"cancelled excavation protects remaining surface")
	# A cancelled column must not resurrect from a stale save row. A separate
	# authorized order tests the temporary-occupancy restore behavior.
	var saved: Array[Vector3i] = [target]
	worker.position = target + Vector3i.UP
	colony.mining.restore_jobs(saved)
	_check(not colony.mining.designations.has(target),"cancelled excavation rejects stale restored order")
	colony.dig.authorize_bottom(Vector2i(target.x,target.z),target.y)
	colony.mining.restore_jobs(saved)
	_check(colony.mining.designations.has(target),"restore preserves temporarily occupied mining job")
	_check(not colony.mining.reserve(worker),"occupied restored job stays protected")
	worker.position = Vector3i(0,50,0)
	_check(colony.mining.reserve(worker),"restored job resumes once worker moves away")
	_check_clearance()
	_check_builder_break_pace()
	_check_tool_gate()
	_check_hardness()
	print("Mining refinement: ","PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)

var failures := 0
func _check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",description)

func _check_clearance() -> void:
	# Wide solid fixture: a Builder works while two specialized workers
	# obstruct the final queued blocks. All workers must keep their support.
	var world := FlatWorld.new()
	for x in range(-2,5):
		for z in range(-2,3):
			for y in [48,49]:
				world.set_block(Vector3i(x,y,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(-1,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.dig.terrain = world
	colony.colonists[0].job_role = "Builder"
	colony.colonists[1].job_role = "Hauler"
	colony.colonists[2].job_role = "Woodcutter"
	colony.colonists[1].position = Vector3i(-1,50,1)
	colony.colonists[2].position = Vector3i(-1,50,-1)
	var a := Vector3i(0,49,0)
	var b := Vector3i(1,49,0)
	_check(colony.mining.designate(a) and colony.mining.designate(b),"queue final blocks before workers step onto them")
	colony.colonists[1].position = a+Vector3i.UP
	colony.colonists[2].position = b+Vector3i.UP
	colony.advance(Colony.STEP)
	_check(not colony.mining.is_worker_above(a) and not colony.mining.is_worker_above(b),"both blockers vacate queued floors")
	var safe := true
	for tick in range(80):
		colony.advance(Colony.STEP)
		for worker in colony.colonists:
			safe = safe and world.block_at(worker.position+Vector3i.DOWN) != World.Block.AIR
		if world.block_at(a) == World.Block.AIR and world.block_at(b) == World.Block.AIR:
			break
	_check(safe and world.block_at(a) == World.Block.AIR and world.block_at(b) == World.Block.AIR,"multiple-worker final blocks complete without removing occupied floors")

	# Lower excavation layer may not yet have a mining designation because
	# the worker is standing directly on it. Planner intent must still clear it.
	var deep_world := FlatWorld.new()
	for x in range(-2,3):
		for z in range(-2,3):
			for y in [47,48,49]:
				deep_world.set_block(Vector3i(x,y,z),World.Block.STONE)
	var deep_colony := Colony.new()
	deep_colony.initialize(Vector3i(-1,50,0))
	deep_colony.terrain = deep_world
	deep_colony.mining.terrain = deep_world
	deep_colony.dig.terrain = deep_world
	deep_colony.colonists[0].job_role = "Builder"
	deep_colony.colonists[1].job_role = "Hauler"
	deep_colony.colonists[1].position = Vector3i(-1,50,1)
	deep_colony.colonists[2].health = 0.0
	var top := Vector3i(0,49,0)
	var bottom := top+Vector3i.DOWN
	_check(deep_colony.dig.request_area(top,top,2) == 1,"two-layer excavation accepted")
	deep_colony.mining.cancel(top)
	deep_world.set_block(top,World.Block.AIR)
	deep_colony.colonists[1].position = top
	deep_colony.dig.schedule()
	_check(not deep_colony.mining.designations.has(bottom) and deep_colony.dig.clearance_targets.has(Vector2i.ZERO),"occupied lower layer remains planned")
	deep_colony.advance(Colony.STEP)
	_check(not deep_colony.mining.is_worker_above(bottom),"worker vacates even when next layer was not yet designated")
	for tick in range(80):
		deep_colony.advance(Colony.STEP)
		if deep_world.block_at(bottom) == World.Block.AIR:
			break
	_check(deep_world.block_at(bottom) == World.Block.AIR,"lower layer resumes after clearance")

	# One isolated pedestal: no legal step. Preserve the worker and pending job.
	var isolated := FlatWorld.new()
	var floor_cell := Vector3i(0,49,0)
	isolated.set_block(floor_cell,World.Block.STONE)
	var alone := Colony.new()
	alone.initialize(floor_cell+Vector3i.UP)
	alone.terrain = isolated
	alone.colonists[0].job_role = "Builder"
	alone.colonists[1].health = 0.0
	alone.colonists[2].health = 0.0
	alone.mining.terrain = isolated
	var saved: Array[Vector3i] = [floor_cell]
	alone.mining.restore_jobs(saved)
	for tick in range(8):
		alone.advance(Colony.STEP)
	_check(isolated.block_at(floor_cell) == World.Block.STONE and alone.mining.designations.has(floor_cell) and alone.colonists[0].position == floor_cell+Vector3i.UP,"no safe exit leaves floor and order intact")

func _check_builder_break_pace() -> void:
	# Two solid blocks can both be reached without moving. Start near the
	# work threshold to catch repeated rest pauses after each completed block.
	var world := FlatWorld.new()
	for x in range(-2,3):
		for z in range(-2,3):
			world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var left := Vector3i(-1,50,0)
	var right := Vector3i(1,50,0)
	world.set_block(left,World.Block.STONE)
	world.set_block(right,World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.colonists[0].job_role = "Builder"
	colony.colonists[0].stamina = 16.0
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	_check(colony.mining.designate(left) and colony.mining.designate(right),"queue adjacent Builder blocks")
	var first_tick := -1
	var second_tick := -1
	for tick in range(40):
		colony.advance(Colony.STEP)
		var broken := int(world.block_at(left) == World.Block.AIR) + int(world.block_at(right) == World.Block.AIR)
		if broken >= 1 and first_tick < 0: first_tick = tick
		if broken == 2:
			second_tick = tick
			break
	_check(first_tick >= 0 and second_tick >= 0 and second_tick-first_tick <= 6,"Builder resumes nearby break promptly even at low stamina")
	_check(not colony.mining.is_worker_above(left) and not colony.mining.is_worker_above(right),"faster Builder still preserves occupied-block safety")

func _check_tool_gate() -> void:
	var world := FlatWorld.new()
	for x in range(-2,3):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var target := Vector3i(1,50,0)
	world.set_block(target,World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0
	colony.colonists[2].health = 0
	var worker = colony.colonists[0]
	_check(colony.mining.designate(target),"tool fixture queues a block")
	_check(colony.set_tool(1,Tools.HANDS) and not colony.mining.reserve(worker),"empty hands cannot reserve digging")
	_check(colony.set_tool(1,Tools.PICKAXE) and colony.mining.reserve(worker),"pickaxe can reserve common terrain")
	_check(worker.tool_duration("dig",Colony.BUILDER_BREAK_DURATION) == 0.75,"alternate tool has measurable work-time penalty")
	_check(colony.set_tool(1,Tools.AXE) and not colony.mining.has_assignment(1) and colony.mining.designations.has(target),"changing tool releases reservation without cancelling order")
	_check(not colony.mining.reserve(worker),"wrong tool cannot reserve digging")
	_check(colony.set_tool(1,Tools.MALLET) and colony.mining.reserve(worker),"building mallet restores work")
	for tick in 12:
		colony.advance(Colony.STEP)
		if world.block_at(target) == World.Block.AIR: break
	_check(world.block_at(target) == World.Block.AIR,"correct equipment completes the existing order")
	_check(colony.set_role(1,"Miner") and worker.tool_id == Tools.AUTO,"role changes bootstrap the correct starter kit")

# Reserve adjacent targets and execute fixed work ticks without travel.
func _break_ticks(block: int, role: String, tool: int) -> int:
	var world := FlatWorld.new()
	for x in range(-2,3):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var target := Vector3i(1,50,0)
	world.set_block(target,block)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.set_role(1,role)
	colony.set_tool(1,tool)
	colony.colonists[1].health = 0
	colony.colonists[2].health = 0
	var worker = colony.colonists[0]
	if not colony.mining.designate(target) or not colony.mining.reserve(worker) or not worker.route.is_empty(): return -1
	for tick in range(12):
		colony.execute(worker)
		if world.block_at(target) == World.Block.AIR:
			if colony.mining.drops.get(target,{}).get("count",0) != 1: return -1
			return tick+1
	return -1

func _check_hardness() -> void:
	_check(_break_ticks(World.Block.DIRT,"Builder",Tools.AUTO) == 1,"soft dirt takes one Builder work tick")
	_check(_break_ticks(World.Block.STONE,"Builder",Tools.AUTO) == 2,"stone retains the verified two-tick Builder cadence")
	_check(_break_ticks(World.Block.DARK_STONE,"Builder",Tools.AUTO) == 3,"hard stone requires an additional work tick")
	_check(_break_ticks(World.Block.STONE,"Builder",Tools.PICKAXE) == 3,"alternate tool is slower on common blocks")
	_check(_break_ticks(World.Block.COPPER,"Miner",Tools.AUTO) == 3,"starter copper retains three work ticks")
	_check(_break_ticks(World.Block.SILVER,"Miner",Tools.AUTO) == 4,"silver requires four work ticks")
	_check(_break_ticks(World.Block.GOLD,"Miner",Tools.PICKAXE) == 5,"starter pickaxe can still mine harder gold")
	_check(_break_ticks(World.Block.GOLD,"Miner",Tools.MALLET) == -1,"wrong tool cannot reserve harder ore")
