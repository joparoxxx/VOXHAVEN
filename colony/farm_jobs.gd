extends RefCounted
## Bounded starter farm. Each plot holds one reusable seed allotment.
## Food enters the ordinary drop/haul/storage pipeline, never inventory directly.
const World = preload("res://world/voxel_world.gd")
const Nav = preload("res://colony/navigation.gd")
const Colonist = preload("res://colony/colonist_state.gd")
const Resources = preload("res://colony/resource_types.gd")
const Balance = preload("res://colony/needs_balance.gd")
const MAX_PLOTS := 8
const GROW_SECONDS := 30.0
const WORK_SECONDS := 0.5
const FOOD_YIELD := 3
const QUEUED := 0
const PREPARED := 1
const GROWING := 2
const RIPE := 3
signal changed(p: Vector3i)
signal harvested_food(item: int,amount: int)
var terrain: World
var workers: Array[Colonist] = []
var plots: Dictionary = {} # soil cell -> stage and remaining simulated seconds
var assignments: Dictionary = {} # worker id -> soil cell
var claims: Dictionary = {} # soil cell -> worker id
var _revision := -1

func reset() -> void:
	plots.clear()
	assignments.clear()
	claims.clear()
	_revision = -1

func valid_site(p: Vector3i) -> bool:
	return terrain != null and terrain.block_at(p) in [World.Block.GRASS,World.Block.DIRT] and Nav.standable(terrain,p+Vector3i.UP)

func designate(p: Vector3i) -> bool:
	if plots.has(p) or plots.size() >= MAX_PLOTS or not valid_site(p): return false
	plots[p] = {"stage":QUEUED,"remaining":0.0}
	changed.emit(p)
	return true

func has_assignment(id: int) -> bool:
	return assignments.has(id)

func release(id: int) -> void:
	if not assignments.has(id): return
	var p: Vector3i = assignments[id]
	claims.erase(p)
	assignments.erase(id)
	for c in workers:
		if c.id == id:
			c.route.clear()
			c.work_progress = 0.0
			break

func cancel(p: Vector3i) -> bool:
	if not plots.has(p): return false
	if claims.has(p): release(int(claims[p]))
	plots.erase(p)
	changed.emit(p)
	return true

func tick(seconds: float) -> void:
	if terrain == null or plots.is_empty(): return
	var edited := _revision != terrain.edit_revision
	_revision = terrain.edit_revision
	for p in plots.keys():
		if edited and not valid_site(p):
			cancel(p)
			continue
		var row: Dictionary = plots[p]
		if int(row["stage"]) == GROWING:
			row["remaining"] = maxf(0.0,float(row["remaining"])-seconds)
			if float(row["remaining"]) <= 0.0:
				row["stage"] = RIPE
				changed.emit(p)

func harvest_allowed(logistics) -> bool:
	return logistics.accepts(Resources.FOOD) and logistics.free_units() >= FOOD_YIELD and logistics.supply_units(Resources.FOOD)+FOOD_YIELD <= Balance.FOOD_TARGET

func reserve(c: Colonist, logistics = null) -> bool:
	if c.job_role != "Farmer" or has_assignment(c.id) or terrain == null: return false
	var occupied := {}
	for worker in workers:
		if worker.id != c.id and worker.health > 0.0: occupied[worker.position] = true
	# MAX_PLOTS bounds all candidate route searches; ripe crops take priority.
	for wanted in [RIPE,PREPARED,QUEUED]:
		if wanted == RIPE and logistics != null and not harvest_allowed(logistics): continue
		for p in plots:
			if not c.allows_work_at(p) or int(plots[p]["stage"]) != wanted or claims.has(p) or not valid_site(p): continue
			var stand: Vector3i = p+Vector3i.UP
			if occupied.has(stand): continue
			var route := Nav.route(terrain,c.position,stand,occupied)
			if c.position != stand and route.is_empty(): continue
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
	if c.job_role != "Farmer" or not plots.has(p) or not valid_site(p) or c.position != p+Vector3i.UP:
		release(c.id)
		return false
	var row: Dictionary = plots[p]
	var stage := int(row["stage"])
	match stage:
		QUEUED: c.activity = "Preparing soil"
		PREPARED: c.activity = "Sowing"
		RIPE: c.activity = "Harvesting"
		_: 
			release(c.id)
			return false
	c.work_progress += seconds
	if c.work_progress < WORK_SECONDS*c.work_multiplier("Farming"): return true
	if stage == RIPE:
		if not harvest_allowed(logistics):
			release(c.id)
			c.activity = "Harvest waiting: stock target or capacity"
			return false
		# A full or incompatible drop registry leaves the ripe crop intact.
		if not logistics.add_drop(p+Vector3i.UP,Resources.FOOD,FOOD_YIELD):
			release(c.id)
			c.activity = "Harvest blocked: clear drops"
			return false
		row["stage"] = PREPARED
		harvested_food.emit(Resources.FOOD,FOOD_YIELD)
	elif stage == QUEUED:
		row["stage"] = PREPARED
	else:
		row["stage"] = GROWING
		row["remaining"] = GROW_SECONDS
	release(c.id)
	c.stamina = maxf(0.0,c.stamina-1.0*c.energy_multiplier())
	c.award_work("Farming",6)
	changed.emit(p)
	return true

func stage_label(p: Vector3i) -> String:
	if not plots.has(p): return "No plot"
	var row: Dictionary = plots[p]
	match int(row["stage"]):
		QUEUED: return "Queued"
		PREPARED: return "Prepared"
		GROWING: return "Growing (%.0fs)" % ceilf(float(row["remaining"]))
		RIPE: return "Ready to harvest"
	return "Unknown"

func snapshot() -> Array:
	var rows: Array = []
	for p in plots:
		rows.append([p.x,p.y,p.z,int(plots[p]["stage"]),float(plots[p]["remaining"])])
	return rows

func restore(rows: Array) -> void:
	reset()
	for row in rows:
		if plots.size() >= MAX_PLOTS: break
		if not row is Array or row.size() != 5: continue
		var ok := true
		for i in range(5):
			var value = row[i]
			if not (value is int or value is float) or not is_finite(float(value)):
				ok = false
				break
			if i < 4 and (float(value) != floor(float(value)) or absf(float(value)) > 2147483647.0):
				ok = false
				break
		if not ok: continue
		var p := Vector3i(int(row[0]),int(row[1]),int(row[2]))
		var stage := int(row[3])
		if plots.has(p) or not valid_site(p) or stage < QUEUED or stage > RIPE: continue
		var remaining := clampf(float(row[4]),0.0,GROW_SECONDS) if stage == GROWING else 0.0
		plots[p] = {"stage":stage,"remaining":remaining}
		changed.emit(p)
