extends RefCounted
## Renewable static water, collected from dry walkable shoreline by Haulers.
const World = preload("res://world/voxel_world.gd")
const Nav = preload("res://colony/navigation.gd")
const Colonist = preload("res://colony/colonist_state.gd")
const Resources = preload("res://colony/resource_types.gd")
const Balance = preload("res://colony/needs_balance.gd")
const MAX_SITES := 4
const TARGET_STOCK := Balance.WATER_TARGET
const BATCH := 3
const WORK_SECONDS := 1.0
signal changed(p: Vector3i)
signal collected_water(item: int,amount: int)
var terrain: World
var workers: Array[Colonist] = []
var sites: Dictionary = {} # dry standing cell -> true
var assignments: Dictionary = {}
var claims: Dictionary = {}
var _revision := -1
var collection_rate := 1.0

func reset() -> void:
	sites.clear()
	assignments.clear()
	claims.clear()
	_revision = -1

func valid_site(p: Vector3i) -> bool:
	if terrain == null or not Nav.standable(terrain,p): return false
	for d in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
		for dy in [0,-1]:
			if terrain.block_at(p+d+Vector3i.UP*dy) == World.Block.WATER: return true
	return false

func designate(p: Vector3i) -> bool:
	if sites.has(p) or sites.size() >= MAX_SITES or not valid_site(p): return false
	sites[p] = true
	changed.emit(p)
	return true

func has_assignment(id: int) -> bool:
	return assignments.has(id)

func release(id: int) -> void:
	if not assignments.has(id): return
	claims.erase(assignments[id])
	assignments.erase(id)
	for c in workers:
		if c.id == id:
			c.route.clear()
			c.work_progress = 0.0
			break

func cancel(p: Vector3i) -> bool:
	if not sites.has(p): return false
	if claims.has(p): release(int(claims[p]))
	sites.erase(p)
	changed.emit(p)
	return true

func tick() -> void:
	if terrain == null or sites.is_empty() or _revision == terrain.edit_revision: return
	_revision = terrain.edit_revision
	for p in sites.keys():
		if not valid_site(p): cancel(p)

# Count pending water as well as stocked water, so abandoned cargo cannot
# trigger unlimited production. Only scanned at throttled job selection/work.
func wanted_units(logistics) -> int:
	if not logistics.accepts(Resources.DRINKING_WATER): return 0
	var total: int = logistics.supply_units(Resources.DRINKING_WATER)
	return mini(BATCH,mini(logistics.free_units(),maxi(0,TARGET_STOCK-total)))

func reserve(c: Colonist, logistics) -> bool:
	if sites.is_empty() or c.job_role != "Hauler" or has_assignment(c.id) or logistics.has_job(c.id) or wanted_units(logistics) <= 0: return false
	var occupied := {}
	for worker in workers:
		if worker.id != c.id and worker.health > 0.0: occupied[worker.position] = true
	for p in sites:
		if not c.allows_work_at(p) or claims.has(p) or occupied.has(p) or not valid_site(p): continue
		var route := Nav.route(terrain,c.position,p,occupied)
		if c.position != p and route.is_empty(): continue
		claims[p] = c.id
		assignments[c.id] = p
		c.route = route
		c.actions.clear()
		c.work_progress = 0.0
		return true
	return false

func progress(c: Colonist, logistics, seconds: float) -> bool:
	if not assignments.has(c.id): return false
	var p: Vector3i = assignments[c.id]
	if c.job_role != "Hauler" or c.position != p or not valid_site(p):
		release(c.id)
		return false
	c.activity = "Collecting water"
	c.work_progress += seconds
	if c.work_progress < WORK_SECONDS/clampf(collection_rate,0.5,2.0): return true
	var amount := wanted_units(logistics)
	release(c.id)
	if amount <= 0: return false
	# Transfer to the existing carried-item pipeline only after finding a
	# reachable depot and rechecking storage capacity. No water voxel removal.
	if not logistics.collect_at_source(c,Resources.DRINKING_WATER,amount):
		c.activity = "Water delivery blocked"
		return false
	collected_water.emit(Resources.DRINKING_WATER,amount)
	c.stamina = maxf(0.0,c.stamina-1.0*c.energy_multiplier())
	return true

func snapshot() -> Array:
	var rows: Array = []
	for p in sites: rows.append([p.x,p.y,p.z])
	return rows

func restore(rows: Array) -> void:
	reset()
	for row in rows:
		if sites.size() >= MAX_SITES: break
		if not row is Array or row.size() != 3: continue
		var ok := true
		for value in row:
			if not (value is int or value is float) or not is_finite(float(value)) or float(value) != floor(float(value)) or absf(float(value)) > 2147483647.0:
				ok = false
				break
		if ok: designate(Vector3i(int(row[0]),int(row[1]),int(row[2])))
