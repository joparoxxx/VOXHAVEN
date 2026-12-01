extends RefCounted
## Recovery-first bootstrap. Time and rates are simulation units, not real time.
const Resources = preload("res://colony/resource_types.gd")
const Nav = preload("res://colony/navigation.gd")
const START_FOOD := 12
const START_WATER := 18
const MEAL_THRESHOLD := 55.0
const DRINK_THRESHOLD := 55.0
const MEAL_RELIEF := 45.0
const DRINK_RELIEF := 45.0
const RETRY_SECONDS := 2.0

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
