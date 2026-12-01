extends RefCounted
## Single original VOXHAVEN beacon: bounded radius, offline, no per-frame scans.
const Nav = preload("res://colony/navigation.gd")
const Resources = preload("res://colony/resource_types.gd")
const RADIUS := 8
const WORK_MULTIPLIER := 0.5
const STONE_COST := 4
const COPPER_COST := 2
var position: Variant = null
var logistics

func valid_site(p: Vector3i) -> bool:
	return logistics != null and logistics.terrain != null and Nav.standable(logistics.terrain,p) and not logistics._near_depot(p)

func place(p: Vector3i) -> bool:
	if position != null or not valid_site(p): return false
	if logistics.available_units(Resources.DRESSED_STONE) < STONE_COST or logistics.available_units(Resources.COPPER_INGOT) < COPPER_COST: return false
	logistics.inventory[Resources.DRESSED_STONE] = int(logistics.inventory.get(Resources.DRESSED_STONE,0)) - STONE_COST
	logistics.inventory[Resources.COPPER_INGOT] = int(logistics.inventory.get(Resources.COPPER_INGOT,0)) - COPPER_COST
	position = p
	return true

func remove() -> bool:
	if position == null or logistics == null: return false
	logistics.inventory[Resources.DRESSED_STONE] = int(logistics.inventory.get(Resources.DRESSED_STONE,0)) + STONE_COST
	logistics.inventory[Resources.COPPER_INGOT] = int(logistics.inventory.get(Resources.COPPER_INGOT,0)) + COPPER_COST
	position = null
	return true

func work_multiplier(worker_position: Vector3i) -> float:
	if position == null or not valid_site(position): return 1.0
	var diff: Vector3i = worker_position-position
	if diff.x*diff.x + diff.z*diff.z > RADIUS*RADIUS or absi(diff.y) > RADIUS: return 1.0
	return WORK_MULTIPLIER

func snapshot() -> Dictionary:
	if position == null: return {}
	return {"position":[position.x,position.y,position.z]}

func restore(data: Dictionary) -> void:
	position = null
	var row = data.get("position",[])
	if not row is Array or row.size() != 3: return
	for v in row:
		if not (v is int or v is float) or not is_finite(float(v)) or float(v) != floor(float(v)) or absf(float(v)) > 1000000.0: return
	position = Vector3i(int(row[0]),int(row[1]),int(row[2]))
