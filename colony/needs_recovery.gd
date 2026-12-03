extends RefCounted
## Recovery-first bootstrap. Time and rates are simulation units, not real time.
const Resources = preload("res://colony/resource_types.gd")
const Nav = preload("res://colony/navigation.gd")
const World = preload("res://world/voxel_world.gd")
const Balance = preload("res://colony/needs_balance.gd")
const START_FOOD := Balance.FOOD_TARGET
const START_WATER := Balance.WATER_TARGET
const MEAL_THRESHOLD := 55.0
const DRINK_THRESHOLD := 55.0
const MEAL_RELIEF := 45.0
const DRINK_RELIEF := 45.0
const RETRY_SECONDS := 2.0
const REST_START := 25.0
const REST_END := 85.0
const NIGHT_REST_START := 70.0
const NIGHT_REST_END := 95.0
const REST_CRITICAL := 5.0
const GROUND_REST_RATE := 4.0
const BED_REST_RATE := 8.0
const HEALTH_RATE := 1.0
const HEALTH_GOAL := 100.0
const BED_SEARCH_LIMIT := 128
const BED_MAX_DISTANCE := 12
const BED_MISS_RETRY := 8.0
const BED_SEARCH_SPACING := 0.5

# Prefer the more urgent available need; never consume supplies on assignment.
static func next_item(c, logistics) -> int:
	var food: bool = c.hunger >= MEAL_THRESHOLD and logistics.available_units(Resources.FOOD) > 0
	var water: bool = c.thirst >= DRINK_THRESHOLD and logistics.available_units(Resources.DRINKING_WATER) > 0
	if water and (not food or c.thirst >= c.hunger): return Resources.DRINKING_WATER
	if food: return Resources.FOOD
	return 0

static func consume(c, logistics, item: int) -> bool:
	if item not in [Resources.FOOD,Resources.DRINKING_WATER] or logistics.terrain == null: return false
	if not Nav.standable(logistics.terrain,c.position) or not logistics._near_depot(c.position): return false
	if item == Resources.FOOD and c.hunger < MEAL_THRESHOLD: return false
	if item == Resources.DRINKING_WATER and c.thirst < DRINK_THRESHOLD: return false
	if not logistics.reserve_stock(c.id,item,1): return false
	if not logistics.consume_stock(c.id,item,1):
		logistics.release_stock(c.id)
		return false
	if item == Resources.FOOD:
		c.hunger = maxf(0.0,c.hunger-MEAL_RELIEF)
		c.activity = "Eating"
	else:
		c.thirst = maxf(0.0,c.thirst-DRINK_RELIEF)
		c.activity = "Drinking"
	return true

# Beds remain solid furniture. Rest at an adjacent legal standing cell,
# never inside the bed or in an unwalkable/occupied cell.
static func beside_bed(world: World, p: Vector3i) -> bool:
	for direction in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
		var anchor = world.furniture_anchor(p+direction)
		if anchor != null and world.furniture[anchor]["kind"] == "bed": return true
	return false

# One local multi-goal BFS, not up to eight independent A* searches.
# Probe only reachable stands, respecting occupied cells and legal steps.
# A bounded miss falls back to ground rest; no distant path is mandatory.
static func bed_route(world: World, start: Vector3i, occupied: Dictionary) -> Array[Vector3i]:
	var empty: Array[Vector3i] = []
	if world.furniture.is_empty() or not Nav.standable(world,start) or beside_bed(world,start): return empty
	var nearby := false
	for anchor in world.furniture:
		if world.furniture[anchor]["kind"] == "bed" and absi(anchor.x-start.x)+absi(anchor.y-start.y)+absi(anchor.z-start.z) <= BED_MAX_DISTANCE+2:
			nearby = true
			break
	if not nearby: return empty
	var queue: Array[Vector3i] = [start]
	var parent := {start:start}
	var depth := {start:0}
	var cursor := 0
	while cursor < queue.size():
		var p: Vector3i = queue[cursor]
		cursor += 1
		if p != start and beside_bed(world,p):
			var route: Array[Vector3i] = []
			while p != start:
				route.push_front(p)
				p = parent[p]
			return route
		if int(depth[p]) >= BED_MAX_DISTANCE or queue.size() >= BED_SEARCH_LIMIT: continue
		for d in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			for dy in [0,1,-1]:
				var q: Vector3i = p+d+Vector3i.UP*dy
				if parent.has(q) or occupied.has(q) or not Nav.can_step(world,p,q): continue
				parent[q] = p
				depth[q] = int(depth[p])+1
				queue.append(q)
				if queue.size() >= BED_SEARCH_LIMIT: break
			if queue.size() >= BED_SEARCH_LIMIT: break
	return empty

static func nourished(c) -> bool:
	return c.hunger < MEAL_THRESHOLD and c.thirst < DRINK_THRESHOLD

static func rest_tick(c, bed: bool, seconds: float) -> void:
	c.stamina = minf(100.0,c.stamina+seconds*(BED_REST_RATE if bed else GROUND_REST_RATE))
	if bed and nourished(c):
		c.health = minf(100.0,c.health+seconds*HEALTH_RATE)
	c.activity = "Resting by bed" if bed else "Resting"
