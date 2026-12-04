extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Builder = preload("res://colony/builder_jobs.gd")
const Copy = preload("res://colony/blueprint_copy.gd")
const Housing = preload("res://colony/housing.gd")
const Resources = preload("res://colony/resource_types.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void: super(42)
	func surface_at(_x: int,_z: int) -> int: return 49
	func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _fixture() -> Colony:
	var world := FlatWorld.new()
	for x in range(-5,22):
		for z in range(-5,15): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(-2,50,-1))
	colony.terrain = world
	colony.builder.terrain = world
	colony.builder.woodcut = null
	colony.logistics.terrain = world
	colony.mining.terrain = world
	for c in colony.colonists: c.health = 0.0
	return colony

func _initialize() -> void:
	var room_ok := _rooms()
	var copy_ok := _copy()
	var stress_ok := _stress()
	var phase5_ok := _phase5()
	print("Derived functional rooms and housing: ","PASS" if room_ok else "FAIL")
	print("Atomic copied blueprint and material substitution: ","PASS" if copy_ok else "FAIL")
	print("64-order construction save and refund stress: ","PASS" if stress_ok else "FAIL")
	print("Phase 5 room classification, growth readiness and social save: ","PASS" if phase5_ok else "FAIL")
	quit(0 if room_ok and copy_ok and stress_ok and phase5_ok else 1)

func _rooms() -> bool:
	var c := _fixture()
	var world = c.terrain
	for x in range(4):
		for z in range(4):
			world.set_block(Vector3i(x,52,z),World.Block.OAK_PLANK)
			if x in [0,3] or z in [0,3]:
				if x == 1 and z == 0: continue
				for y in [50,51]: world.set_block(Vector3i(x,y,z),World.Block.OAK_PLANK)
	var bed := Vector3i(2,50,1)
	var door := Vector3i(1,50,0)
	var depot := Vector3i(1,50,-2)
	if not world.place_furniture(bed,"bed") or not world.place_furniture(door,"door"): return false
	var room := Housing.assess(world,depot)
	if room["rooms"] != 1 or room["beds"] != 1 or room["accessible"] != 1: return false
	var report := Housing.capacity(room,1,2,2)
	if report["housing"] != 1 or report["spare"] != 0 or report["supported"] != 1: return false
	if Housing.capacity(room,1,2,0)["supported"] != 0: return false
	world.set_door_open(door,false)
	if Housing.assess(world,depot)["accessible"] != 0: return false
	world.set_door_open(door,true)
	world.set_block(Vector3i(1,52,1),World.Block.AIR)
	return Housing.assess(world,depot)["rooms"] == 0

func _copy() -> bool:
	var c := _fixture()
	var b = c.builder
	var p := Vector3i(2,50,2)
	var upper := p+Vector3i.UP
	var group: int = b.begin_area()
	if not b.designate(p,World.Block.DIRT,false,group) or not b.designate_above(upper,World.Block.OAK_PLANK,p,false,group): return false
	b.delivered_wood[upper] = b.WOOD_COST
	b.delivered_material[upper] = Resources.PLANKS
	var plan := Copy.capture(b,[Vector2i(p.x,p.z)],true)
	if plan.is_empty() or not Copy.cost(plan).contains("1 Dressed Stone"): return false
	var target := Vector3i(7,50,2)
	var before: Dictionary = b.snapshot()
	c.terrain.set_block(target+Vector3i.UP,World.Block.STONE)
	if Copy.queue(plan,target,b) or b.snapshot() != before: return false
	c.terrain.set_block(target+Vector3i.UP,World.Block.AIR)
	if not Copy.queue(plan,target,b) or b.orders.size() != 4: return false
	if b.orders[target] != World.Block.STONE or b.orders[target+Vector3i.UP] != World.Block.OAK_PLANK: return false
	if b.prerequisites[target+Vector3i.UP] != [target] or b.area_groups[target] == group or b.delivered_wood.has(target+Vector3i.UP): return false
	if not b.cancel(target) or b.orders.size() != 2 or b.delivered_material[upper] != Resources.PLANKS: return false
	return b.orders.has(p) and b.orders.has(upper)

func _stress() -> bool:
	var c := _fixture()
	var b = c.builder
	var keys: Array[Vector3i] = []
	for x in range(2,10):
		for z in range(2,10):
			var p := Vector3i(x,50,z)
			if not b.designate(p,World.Block.OAK_PLANK): return false
			b.delivered_wood[p] = b.WOOD_COST
			b.delivered_material[p] = Resources.PLANKS
			keys.append(p)
	if b.designate(Vector3i(12,50,2),World.Block.DIRT): return false
	var saved: Dictionary = JSON.parse_string(JSON.stringify(b.snapshot()))
	var other := _fixture()
	other.builder.restore(saved)
	if other.builder.orders.size() != 64: return false
	for p in keys:
		if not other.builder.cancel(p) or other.builder.cancel(p): return false
	return other.builder.orders.is_empty() and other.builder.delivered_wood.is_empty() and other.logistics.inventory.get(Resources.PLANKS,0) == 64*Builder.PLANK_COST

func _phase5() -> bool:
	var c := _fixture()
	var world = c.terrain
	for x in range(4):
		for z in range(4):
			world.set_block(Vector3i(x,52,z),World.Block.OAK_PLANK)
			if x in [0,3] or z in [0,3]:
				if x == 1 and z == 0: continue
				for y in [50,51]: world.set_block(Vector3i(x,y,z),World.Block.OAK_PLANK)
	var door := Vector3i(1,50,0)
	var station := Vector3i(1,50,1)
	var depot := Vector3i(1,50,-2)
	if not world.place_furniture(door,"door"): return false
	if Housing.station_room(world,station,depot) != "Enclosed workshop room": return false
	world.set_door_open(door,false)
	if not Housing.station_room(world,station,depot).contains("access unverified"): return false
	world.set_door_open(door,true)
	if Housing.growth_readiness({"accessible":4},3,5,5,c.daily_economy).find("no complete day") < 0: return false
	c.daily_economy.roll(2)
	c.daily_economy.record(2,Resources.FOOD,12,true)
	c.daily_economy.record(2,Resources.DRINKING_WATER,16,true)
	c.daily_economy.roll(3)
	if not Housing.growth_readiness({"accessible":4},3,5,5,c.daily_economy).begins_with("Supply readiness met"): return false
	c.enable_recovery()
	var a = c.colonists[0]
	var b = c.colonists[1]
	a.health = 100.0
	b.health = 100.0
	a.position = Vector3i(-2,50,-1)
	b.position = Vector3i(-1,50,-1)
	a.activity = "Idle"
	b.activity = "Idle"
	c._social_tick()
	if a.familiarity_with(b.id) != 1 or b.familiarity_with(a.id) != 1: return false
	var saved: Dictionary = JSON.parse_string(JSON.stringify(c.worker_settings()))
	var other := _fixture()
	other.restore_worker_settings(saved)
	return other.colonists[0].familiarity_with(b.id) == 1 and other.colonists[1].familiarity_with(a.id) == 1 and other.colonists[0].familiarity_with(a.id) == 0
