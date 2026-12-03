extends SceneTree
## Independent, deterministic gameplay-only tests for the new colonist V2 functions.
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Nav = preload("res://colony/navigation.gd")
const Save = preload("res://world/world_save.gd")
const Tools = preload("res://colony/tool_registry.gd")
const Resources = preload("res://colony/resource_types.gd")
const Colonist = preload("res://colony/colonist_state.gd")
const Needs = preload("res://colony/needs_recovery.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void: super(42)
	func surface_at(_x: int,_z: int) -> int: return 49
	func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _initialize() -> void:
	var move_ok := _manual_move_and_zone()
	print("Manual movement, repath and saved zones: ", "PASS" if move_ok else "FAIL")
	var build_ok := _zone_build_claims()
	print("Zone-filtered building and stock claims: ", "PASS" if build_ok else "FAIL")
	var delivery_ok := _delivery_guard()
	print("Movement preserves carried resources: ", "PASS" if delivery_ok else "FAIL")
	var retry_ok := _blocked_route_retry()
	print("Blocked job memory, claim release and retry: ", "PASS" if retry_ok else "FAIL")
	var progress_ok := _work_progress()
	print("Live progress and completed job memory: ", "PASS" if progress_ok else "FAIL")
	var group_ok := _group_movement()
	print("Group move safety and unique destinations: ", "PASS" if group_ok else "FAIL")
	var return_ok := _return_access()
	print("Underground return and blocked route safety: ", "PASS" if return_ok else "FAIL")
	var rescue_ok := _short_rescue()
	print("Natural-wall rescue, conservation and safe return: ", "PASS" if rescue_ok else "FAIL")
	var mastery_ok := _mastery_progression()
	print("Successful job XP, attributes and saved mastery: ", "PASS" if mastery_ok else "FAIL")
	var maintenance_ok := _automatic_maintenance()
	print("Material-paid automatic tool maintenance and claim safety: ", "PASS" if maintenance_ok else "FAIL")
	var rest_ok := _bounded_rest_search()
	print("Low stamina: bounded bed searches and ground recovery: ", "PASS" if rest_ok else "FAIL")
	quit(0 if move_ok and build_ok and delivery_ok and retry_ok and progress_ok and group_ok and return_ok and rescue_ok and mastery_ok and maintenance_ok and rest_ok else 1)

func _manual_move_and_zone() -> bool:
	var world := FlatWorld.new()
	for x in range(-2,9):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	var start := Vector3i(0,50,0)
	colony.initialize(start)
	colony.terrain = world
	colony.mining.terrain = world
	colony.builder.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var worker = colony.colonists[0]
	var far := Vector3i(6,49,0)
	var near := Vector3i(1,49,0)
	var ok := colony.mining.designate(far) and colony.mining.designate(near)
	ok = ok and colony.mining.reserve(worker) and colony.mining.assignments.get(1) == near
	# Invalid movement must not discard the current assignment.
	ok = ok and not colony.request_move(1,Vector3i(8,55,0)).is_empty() and colony.mining.has_assignment(1)
	var destination := Vector3i(4,50,0)
	ok = ok and colony.request_move(1,destination).is_empty() and not colony.mining.has_assignment(1) and colony.mining.designations.has(near)
	# Remove the interrupted order, then block the first planned step with a
	# wall. The worker must route around it rather than teleport or stall.
	colony.mining.cancel(near)
	var first_step: Vector3i = worker.route[0] if not worker.route.is_empty() else Vector3i(1,50,0)
	for y in [0,1]: world.set_block(first_step+Vector3i.UP*y,World.Block.STONE)
	for tick in range(40):
		colony.advance(Colony.STEP)
		ok = ok and Nav.standable(world,worker.position)
		if not colony.manual_moves.has(1): break
	ok = ok and worker.position == destination and not colony.manual_moves.has(1)
	ok = ok and colony.request_move(1,Vector3i(3,50,1)).is_empty() and colony.cancel_move(1) and worker.route.is_empty()
	# A zone is centered once, not a radius that follows the worker. It
	# filters job targets, but manual movement and supply travel stay legal.
	ok = ok and colony.set_worker_zone(1,1) and not worker.allows_work_at(far)
	ok = ok and not colony.mining.reserve(worker)
	var local := Vector3i(3,49,0)
	ok = ok and colony.mining.designate(local) and colony.mining.reserve(worker) and colony.mining.assignments.get(1) == local
	colony.mining.release(1)
	var copy := Colony.new()
	copy.initialize(start)
	var path := "user://colonist_settings_test.json"
	ok = ok and Save.save(world,path,[],{},{},{},[],{},{},{},false,[],[],{},800,{},{},{},colony.worker_settings())
	copy.restore_worker_settings(Save.restore_worker_settings(path))
	ok = ok and copy.colonists[0].work_zone_center == Vector2i(4,0) and copy.colonists[0].work_zone_radius == 1
	ok = ok and not copy.colonists[0].allows_work_at(far) and copy.colonists[0].allows_work_at(local)
	copy.restore_worker_settings({})
	ok = ok and copy.colonists[0].work_zone_radius == 0 and copy.colonists[0].allows_work_at(far)
	DirAccess.remove_absolute(path)
	return ok


func _zone_build_claims() -> bool:
	var world := FlatWorld.new()
	for x in range(-2,8):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.builder.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var c = colony.colonists[0]
	var far := Vector3i(5,50,0)
	var near := Vector3i(1,50,0)
	if not colony.builder.designate(far,World.Block.DIRT) or not colony.builder.designate(near,World.Block.DIRT): return false
	colony.logistics.inventory[World.Block.DIRT] = 1
	if not colony.set_worker_zone(1,2) or not colony.builder.reserve(c): return false
	if colony.builder.assignments.get(1) != near or colony.logistics.available_units(World.Block.DIRT) != 0: return false
	if not colony.request_move(1,Vector3i(0,50,1)).is_empty(): return false
	return colony.active_job_count(1) == 0 and colony.builder.orders.has(near) and colony.builder.orders.has(far) and colony.logistics.available_units(World.Block.DIRT) == 1

func _delivery_guard() -> bool:
	var world := FlatWorld.new()
	for x in range(-2,5):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.set_role(1,"Hauler")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	colony.logistics.carried[1] = {"block":World.Block.DIRT,"count":2}
	var issue := colony.request_move(1,Vector3i(2,50,0))
	return not issue.is_empty() and int(colony.logistics.carried[1]["count"]) == 2 and not colony.manual_moves.has(1)

func _blocked_route_retry() -> bool:
	var world := FlatWorld.new()
	for x in range(10): world.set_block(Vector3i(x,49,0),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.builder.terrain = world
	colony.set_role(1,"Builder")
	colony.set_role(2,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var first = colony.colonists[0]
	var second = colony.colonists[1]
	var target := Vector3i(8,50,0)
	colony.logistics.inventory[World.Block.DIRT] = 1
	if not colony.builder.designate(target,World.Block.DIRT) or not colony.builder.reserve(first) or first.route.is_empty(): return false
	var wall: Vector3i = first.route[0]
	world.set_block(wall,World.Block.STONE)
	world.set_block(wall+Vector3i.UP,World.Block.STONE)
	colony.advance(Colony.STEP)
	if colony.builder.has_assignment(1) or not colony.builder.orders.has(target) or colony.logistics.available_units(World.Block.DIRT) != 1: return false
	if first.last_interrupted.get("target") != target or first.can_retry_work("build",target,world.edit_revision): return false
	if colony.builder.reserve(first): return false
	# The second worker can reach the same target from the opposite side.
	second.position = Vector3i(7,50,0)
	second.health = 100.0
	if not colony.builder.reserve(second) or colony.builder.assignments.get(2) != target: return false
	colony.builder.release(2)
	second.health = 0.0
	# A changed terrain revision immediately permits a new attempt.
	world.set_block(wall,World.Block.AIR)
	world.set_block(wall+Vector3i.UP,World.Block.AIR)
	if not first.can_retry_work("build",target,world.edit_revision) or not colony.builder.reserve(first): return false
	colony.builder.release(1)
	first.defer_work("build",target,world.edit_revision,"Traffic blocked")
	for tick in range(16): first.tick(Colony.STEP)
	if not first.can_retry_work("build",target,world.edit_revision): return false
	for x in range(20): first.defer_work("mine",Vector3i(x,49,0),world.edit_revision,"Path blocked")
	return first.deferred_work.size() == first.MAX_DEFERRED_JOBS and colony.logistics.available_units(World.Block.DIRT) == 1

func _work_progress() -> bool:
	var world := FlatWorld.new()
	for x in range(-2,4):
		for z in range(-1,2): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var c = colony.colonists[0]
	var target := Vector3i(1,49,0)
	if not colony.mining.designate(target) or not colony.mining.reserve(c): return false
	if colony.worker_progress(c) != -1.0: return false
	c.activity = "Mining"
	var duration := colony.current_work_duration(c)
	if duration <= 0.0: return false
	c.work_progress = duration*0.5
	if not is_equal_approx(colony.worker_progress(c),0.5): return false
	c.defer_work("mine",target,world.edit_revision,"Earlier blocked route")
	c.work_progress = duration
	colony.advance(Colony.STEP)
	return world.block_at(target) == World.Block.AIR and c.last_interrupted.is_empty() and colony.worker_progress(c) < 0.0

func _group_movement() -> bool:
	var world := FlatWorld.new()
	for x in range(-3,10):
		for z in range(-3,4): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.builder.terrain = world
	colony.mining.terrain = world
	colony.colonists[1].position = Vector3i(0,50,1)
	colony.colonists[2].position = Vector3i(0,50,2)
	var center := Vector3i(5,50,0)
	colony.logistics.carried[3] = {"block":World.Block.DIRT,"count":2}
	var report := colony.request_group_move([1,2,2,3],center)
	if report["accepted"].size() != 2 or not report["refused"].has(3): return false
	if colony.manual_moves[1] == colony.manual_moves[2] or colony.manual_moves.has(3): return false
	if int(colony.logistics.carried[3]["count"]) != 2: return false
	var old := colony.manual_moves.duplicate()
	if colony.request_move(1,colony.manual_moves[2]).is_empty(): return false
	if colony.request_group_move([1,2],Vector3i(9,55,0))["issue"].is_empty(): return false
	if colony.manual_moves != old: return false
	colony.logistics.carried.clear()
	colony.colonists[2].health = 0.0
	for tick in range(80):
		colony.advance(Colony.STEP)
		if colony.manual_moves.is_empty(): break
	return colony.manual_moves.is_empty() and colony.colonists[0].position == old[1] and colony.colonists[1].position == old[2]

func _return_access() -> bool:
	var world := FlatWorld.new()
	# Three step tunnel, two cells of headroom plus jump launch clearance.
	for x in range(7):
		var y := 49-mini(x,3)
		world.set_block(Vector3i(x,y,0),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.builder.terrain = world
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var c = colony.colonists[0]
	c.position = Vector3i(6,47,0)
	if not colony.request_return_to_depot(1).is_empty(): return false
	var goal: Vector3i = colony.manual_moves[1]
	var edits := world.edits.duplicate()
	for tick in range(80):
		colony.advance(Colony.STEP)
		if not colony.manual_moves.has(1): break
	if c.position != goal or not colony.logistics._near_depot(c.position) or world.edits != edits: return false
	c.position = Vector3i(6,47,0)
	# Sever the only route without changing the worker or its accepted order.
	world.set_block(Vector3i(3,46,0),World.Block.AIR)
	if not colony.request_move(1,Vector3i(5,47,0)).is_empty(): return false
	var previous := colony.manual_moves.duplicate()
	if colony.request_return_to_depot(1).is_empty() or colony.manual_moves != previous: return false
	colony.logistics.carried[1] = {"block":World.Block.DIRT,"count":1}
	return colony.request_return_to_depot(1) == "Finish current delivery first" and colony.manual_moves == previous

# Natural blocks are separate from edits so the planner can distinguish
# original terrain from player-built walls. All real mining still uses edits.
class RescueWorld extends FlatWorld:
	var natural: Dictionary = {}
	func block_at(p: Vector3i) -> int: return int(edits.get(p,natural.get(p,Block.AIR)))

func _rescue_fixture() -> Colony:
	var world := RescueWorld.new()
	for x in range(7): world.natural[Vector3i(x,49,0)] = World.Block.STONE
	world.natural[Vector3i(3,50,0)] = World.Block.STONE
	world.natural[Vector3i(3,51,0)] = World.Block.STONE
	world.natural[Vector3i(3,52,0)] = World.Block.STONE
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.dig.terrain = world
	colony.builder.terrain = world
	colony.colonists[0].position = Vector3i(4,50,0)
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	return colony

func _short_rescue() -> bool:
	var colony := _rescue_fixture()
	var world: World = colony.terrain
	var c = colony.colonists[0]
	var opening := Vector3i(3,50,0)
	var key := Vector2i(3,0)
	if colony.request_return_to_depot(1).is_empty(): return false
	if not colony.request_rescue_access(1).begins_with("Rescue queued"): return false
	if world.block_at(opening) != World.Block.STONE or not colony.dig.priority_columns.has(key) or colony.dig.active.size() != 1: return false
	if colony.request_rescue_access(1) != "A rescue is already active": return false
	var events: Array[Vector3i] = []
	colony.mining.mined.connect(func(p: Vector3i,_block: int): events.append(p))
	var safe := true
	for tick in range(160):
		colony.advance(Colony.STEP)
		safe = safe and Nav.standable(world,c.position)
		if colony.rescue_requests.is_empty() and colony.manual_moves.is_empty() and colony.logistics._near_depot(c.position): break
	var units := 0
	for row in colony.mining.drops.values():
		if int(row["block"]) == World.Block.STONE: units += int(row["count"])
	var ok := safe and events == [opening+Vector3i.UP,opening] and units == 2 and colony.logistics._near_depot(c.position) and colony.rescue_requests.is_empty()
	ok = ok and world.block_at(opening+Vector3i.DOWN) == World.Block.STONE and world.block_at(opening+Vector3i.UP*2) == World.Block.STONE
	var blocked := _rescue_fixture()
	blocked.terrain.set_block(opening,World.Block.OAK_PLANK)
	ok = ok and not blocked.request_rescue_access(1).begins_with("Rescue queued") and blocked.dig.columns.is_empty()
	var no_builder := _rescue_fixture()
	no_builder.set_role(1,"Hauler")
	ok = ok and not no_builder.request_rescue_access(1).begins_with("Rescue queued") and no_builder.dig.columns.is_empty()
	var cancelled := _rescue_fixture()
	ok = ok and cancelled.request_rescue_access(1).begins_with("Rescue queued")
	cancelled.dig.cancel_columns([key])
	cancelled.advance(Colony.STEP)
	ok = ok and cancelled.rescue_requests.is_empty() and cancelled.manual_moves.is_empty() and cancelled.terrain.block_at(opening) == World.Block.STONE
	if not ok: printerr("FAIL: rescue events=",events," safe=",safe," drops=",units," position=",c.position)
	return ok

func _progression_fixture() -> Colony:
	var world := FlatWorld.new()
	for x in range(-2,9):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.logistics.terrain = world
	colony.builder.terrain = world
	colony.dig.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	colony.enable_equipment_progression()
	colony.enable_colonist_progression()
	return colony

func _mastery_progression() -> bool:
	var colony := _progression_fixture()
	var c: Colonist = colony.colonists[0]
	var target := Vector3i(3,50,0)
	colony.terrain.set_block(target,World.Block.DIRT)
	if not colony.mining.designate(target): return false
	for tick in range(100):
		colony.advance(Colony.STEP)
		if colony.terrain.block_at(target) == World.Block.AIR: break
	if colony.terrain.block_at(target) != World.Block.AIR or int(c.completed_jobs.get("Building",0)) != 1 or int(c.skill_xp.get("Building",0)) <= 0: return false
	var old_xp := int(c.skill_xp["Building"])
	# Failed designations and idle ticks do not earn XP.
	if colony.mining.designate(target): return false
	for tick in range(16): colony.advance(Colony.STEP)
	if int(c.skill_xp["Building"]) != old_xp: return false
	# Hauling awards once at committed delivery, not reservation or pickup.
	colony.set_role(1,"Hauler")
	var drop := Vector3i(2,50,1)
	if not colony.mining.add_drop(drop,World.Block.STONE,3): return false
	c.position = drop
	if not colony.logistics.reserve(c) or int(c.completed_jobs.get("Hauling",0)) != 0: return false
	if not colony.logistics.progress(c) or int(c.completed_jobs.get("Hauling",0)) != 0: return false
	for tick in range(60):
		colony.advance(Colony.STEP)
		if not colony.logistics.has_job(c.id): break
	if int(c.completed_jobs.get("Hauling",0)) != 1 or colony.logistics.available_units(World.Block.STONE) != 3: return false
	var base := c.work_multiplier("Building")
	for i in range(200): c.award_work("Building",30)
	if c.skill_level("Building") != Colonist.MAX_LEVEL or int(c.skill_xp["Building"]) != Colonist.MAX_XP: return false
	if c.work_multiplier("Building") >= base or c.work_multiplier("Building") < 0.78: return false
	if c.attribute("Strength") == colony.colonists[1].attribute("Strength"): return false
	if c.hauling_capacity() > Colonist.BAG_BASE_CAPACITY+4: return false
	if c.movement_rate() > 1.0 or c.movement_rate() < 0.88 or c.energy_multiplier() < 0.84: return false
	# JSON round trip through the actual worker-settings save field.
	c.auto_maintain = false
	var path := "user://voxhaven-mastery-test.json"
	var ok := Save.save(colony.terrain,path,[],{},{},{},[],{},{},{},false,[],[],{},800,{},{},{},colony.worker_settings())
	var copy := _progression_fixture()
	copy.restore_worker_settings(Save.restore_worker_settings(path))
	DirAccess.remove_absolute(path)
	var restored: Colonist = copy.colonists[0]
	ok = ok and restored.skill_level("Building") == Colonist.MAX_LEVEL and int(restored.completed_jobs.get("Hauling",0)) == 1 and not restored.auto_maintain
	ok = ok and restored.attribute("Dexterity") == c.attribute("Dexterity")
	restored.restore_progression({"xp":{"Building":999999999999.0,"Mining":"bad","Timber":-1},"jobs":{"Hauling":-7},"auto_maintain":"bad"})
	ok = ok and restored.skill_level("Building") == Colonist.MAX_LEVEL and restored.skill_level("Mining") == 1 and restored.skill_level("Timber") == 1 and int(restored.completed_jobs.get("Hauling",0)) == 0 and restored.auto_maintain
	restored.restore_work_settings({"zone":[0,0,0]})
	ok = ok and restored.skill_level("Building") == 1 and restored.auto_maintain
	if not ok: printerr("FAIL: mastery migration, bounds or persisted stats")
	return ok

func _automatic_maintenance() -> bool:
	var colony := _progression_fixture()
	var c: Colonist = colony.colonists[0]
	var stock = colony.logistics
	c.position = stock.depot
	c.wood_remaining = 0
	stock.inventory[Resources.WOOD] = 2
	if not stock.reserve_stock(2,Resources.WOOD,2): return false
	if colony._try_maintain_tool(c) or c.wood_remaining != 0: return false
	stock.release_stock(2)
	colony.elapsed += 4.0
	if not colony._try_maintain_tool(c) or c.wood_remaining != Tools.WOOD_DURABILITY or stock.available_units(Resources.WOOD) != 0: return false
	stock.inventory[Resources.COPPER_INGOT] = 4
	if not colony.set_tool(c.id,Tools.COPPER_MALLET): return false
	c.paid_remaining = 1
	c.wear_tool()
	if c.effective_tool() != Tools.WOOD_MALLET or c.preferred_tool != Tools.COPPER_MALLET: return false
	c.auto_maintain = false
	colony.elapsed += 4.0
	if colony._try_maintain_tool(c) or stock.available_units(Resources.COPPER_INGOT) != 2: return false
	c.auto_maintain = true
	if not stock.reserve_stock(2,Resources.COPPER_INGOT,2): return false
	if colony._try_maintain_tool(c) or c.effective_tool() != Tools.WOOD_MALLET: return false
	stock.release_stock(2)
	colony.elapsed += 4.0
	if not colony._try_maintain_tool(c) or c.effective_tool() != Tools.COPPER_MALLET or c.paid_remaining != Tools.COPPER_DURABILITY or stock.available_units(Resources.COPPER_INGOT) != 0: return false
	c.paid_remaining = 1
	c.wear_tool()
	stock.inventory[Resources.COPPER_INGOT] = 2
	colony.elapsed += 4.0
	# Existing manual movement and cargo are never interrupted.
	if not colony.request_move(c.id,Vector3i(2,50,0)).is_empty(): return false
	if colony._try_maintain_tool(c) or not colony.manual_moves.has(c.id) or stock.available_units(Resources.COPPER_INGOT) != 2: return false
	colony.cancel_move(c.id)
	colony.set_role(c.id,"Miner")
	return c.preferred_tool == Tools.AUTO and c.effective_tool() == Tools.WOOD_PICKAXE

# Three exhausted workers, nearby but disconnected beds: all keep recovering
# rather than launching repeated full A* searches in the same fixed step.
func _bounded_rest_search() -> bool:
	var world := FlatWorld.new()
	for x in range(4):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	for x in range(6,12):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	if not world.place_furniture(Vector3i(8,50,0),"bed"): return false
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.enable_recovery(true)
	colony.clock.restore(600)
	for i in range(3):
		var c = colony.colonists[i]
		colony.set_role(c.id,"Builder")
		c.position = Vector3i(i,50,0)
		c.stamina = 4.0
		c.health = 80.0
	for tick in range(32):
		var before := colony.bed_search_count
		colony.advance(Colony.STEP)
		if colony.bed_search_count-before > 1: return false
	if colony.bed_search_count != 3:
		printerr("FAIL: rest search count=",colony.bed_search_count)
		return false
	for c in colony.colonists:
		if c.stamina < 35.0 or not c.route.is_empty() or not c.resting or c.health != 80.0:
			printerr("FAIL: ground rest ",c.position," energy=",c.stamina," health=",c.health)
			return false
	# A nearby reachable bed must still be selected with legal steps.
	var bed := Vector3i(2,50,1)
	if not world.place_furniture(bed,"bed"): return false
	var start := Vector3i(0,50,-1)
	var path := Needs.bed_route(world,start,{Vector3i(1,50,0):true})
	if path.is_empty() or not Needs.beside_bed(world,path[-1]) or path.size() > Needs.BED_MAX_DISTANCE: return false
	for step in path:
		if not Nav.can_step(world,start,step) or step == Vector3i(1,50,0): return false
		start = step
	# No furniture should schedule zero bed searches.
	world.remove_furniture(bed)
	world.remove_furniture(Vector3i(8,50,0))
	var searches := colony.bed_search_count
	for tick in range(12): colony.advance(Colony.STEP)
	return colony.bed_search_count == searches
