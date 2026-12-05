extends RefCounted
## Bounded local hare population with optional farm relocation.
const World = preload("res://world/voxel_world.gd")
const Nav = preload("res://colony/navigation.gd")
const MAX_ANIMALS := 6
const MAX_TAMED := 4
const SEARCH_RADIUS := 16
const MAX_CHUNKS_SCAN := 12
const SPAWN_ATTEMPTS := 8
const MOVE_SECONDS := 0.5
const FLEE_RANGE := 3
const DIRECTIONS := [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]
var animals: Dictionary = {} # home chunk -> position, direction, activity
var terrain: World
var husbandry_enabled := false
var tamed: Dictionary = {} # wild source chunk -> farm cell
var jobs: Dictionary = {} # one active relocation, indexed by Farmer ID
var _elapsed := 0.0
var _step := 0

func _hash(key: Vector2i, salt: int) -> int:
	return absi(hash([terrain.world_seed,key.x,key.y,salt]))

func _safe(p: Vector3i, key: Vector2i, occupied: Dictionary) -> bool:
	return terrain.chunk_of(p) == key and not occupied.has(p) and Nav.standable(terrain,p)

func _spawn(key: Vector2i, occupied: Dictionary) -> bool:
	for attempt in SPAWN_ATTEMPTS:
		var h := _hash(key,attempt)
		var x := key.x*World.CHUNK_SIZE+2+posmod(h,12)
		var z := key.y*World.CHUNK_SIZE+2+posmod(floori(float(h)/12.0),12)
		var p := Vector3i(x,terrain.surface_at(x,z)+1,z)
		if not _safe(p,key,occupied) or terrain.block_at(p-Vector3i.UP) != World.Block.GRASS: continue
		animals[key] = {"position":p,"direction":Vector3i.BACK,"activity":"Grazing"}
		occupied[p] = true
		return true
	return false

func _occupied(workers: Array, excluded: Dictionary) -> Dictionary:
	var result := excluded.duplicate()
	for c in workers:
		if c.health > 0.0: result[c.position] = true
	return result

# Call at HUD cadence with actual loaded chunks. Never scan the whole world.
func sync_chunks(keys: Array, center: Vector2i, workers: Array, excluded: Dictionary = {}) -> void:
	if terrain == null: return
	var reserved = jobs.values().front().get("animal") if not jobs.is_empty() else null
	for key in animals.keys():
		if key == reserved: continue
		var position: Vector3i = animals[key]["position"]
		if not keys.has(terrain.chunk_of(position)) or (tamed.has(key) and not Nav.standable(terrain,position)): animals.erase(key)
	for key in tamed:
		var home: Vector3i = tamed[key]
		if keys.has(terrain.chunk_of(home)) and Nav.standable(terrain,home):
			animals[key] = {"position":home,"direction":Vector3i.BACK,"activity":"Tended at farm"}
	var ordered := keys.duplicate()
	ordered.sort_custom(func(a: Vector2i,b: Vector2i) -> bool:
		var da := a.distance_squared_to(center)
		var db := b.distance_squared_to(center)
		if da != db: return da < db
		return a.x < b.x if a.x != b.x else a.y < b.y
	)
	var occupied := _occupied(workers,excluded)
	for row in animals.values(): occupied[row["position"]] = true
	for i in mini(ordered.size(),MAX_CHUNKS_SCAN):
		if animals.size() >= MAX_ANIMALS: break
		var key: Vector2i = ordered[i]
		if animals.has(key) or tamed.has(key): continue
		# Sparse deterministic distribution; no random global population.
		if posmod(_hash(key,99),3) == 0: continue
		_spawn(key,occupied)

func _distance_to_worker(p: Vector3i, workers: Array) -> int:
	var nearest := 999999
	for c in workers:
		if c.health > 0.0:
			nearest = mini(nearest,absi(c.position.x-p.x)+absi(c.position.y-p.y)+absi(c.position.z-p.z))
	return nearest

func advance(seconds: float, workers: Array, excluded: Dictionary = {}) -> void:
	if terrain == null or not is_finite(seconds) or seconds <= 0.0: return
	_elapsed += seconds
	if _elapsed < MOVE_SECONDS: return
	_elapsed = fmod(_elapsed,MOVE_SECONDS)
	_step += 1
	var occupied := _occupied(workers,excluded)
	for row in animals.values(): occupied[row["position"]] = true
	var reserved = jobs.values().front().get("animal") if not jobs.is_empty() else null
	for key in animals.keys():
		if tamed.has(key) or key == reserved: continue
		var row: Dictionary = animals[key]
		var p: Vector3i = row["position"]
		occupied.erase(p)
		if not Nav.standable(terrain,p) or excluded.has(p):
			animals.erase(key)
			continue
		var near := _distance_to_worker(p,workers)
		var flee := near <= FLEE_RANGE
		row["activity"] = "Alert" if flee else "Grazing"
		if not flee and posmod(_hash(key,_step),3) != 0:
			occupied[p] = true
			continue
		var best := p
		var best_distance := near
		for i in 4:
			var direction: Vector3i = DIRECTIONS[posmod(_hash(key,_step)+i,4)]
			for dy in [0,1,-1]:
				var q: Vector3i = p+direction+Vector3i.UP*dy
				if not _safe(q,key,occupied) or _distance_to_worker(q,workers) == 0: continue
				if dy == 1 and terrain.block_at(p+Vector3i.UP*2) != World.Block.AIR: continue
				var distance := _distance_to_worker(q,workers)
				if flee and distance <= best_distance: continue
				best = q
				best_distance = distance
				break
			if not flee and best != p: break
		if best != p:
			row["position"] = best
			row["direction"] = Vector3i(best.x-p.x,0,best.z-p.z)
			row["activity"] = "Fleeing" if flee else "Wandering"
		occupied[best] = true


func reserve_farmer(worker, plots: Dictionary, occupied: Dictionary) -> bool:
	if not husbandry_enabled or terrain == null or plots.is_empty() or not jobs.is_empty() or tamed.size() >= MAX_TAMED: return false
	var nearby := animals.keys()
	nearby.sort_custom(func(a: Vector2i,b: Vector2i) -> bool:
		return Nav.heuristic(worker.position,animals[a]["position"]) < Nav.heuristic(worker.position,animals[b]["position"]))
	for key in nearby:
		if tamed.has(key): continue
		var p: Vector3i = animals[key]["position"]
		if Nav.heuristic(worker.position,p) > SEARCH_RADIUS or not worker.allows_work_at(p) or occupied.has(p) or not Nav.standable(terrain,p): continue
		var route := Nav.route(terrain,worker.position,p,occupied)
		if route.is_empty() and worker.position != p: continue
		jobs[worker.id] = {"animal":key,"origin":p,"farm":null,"home":null}
		worker.route = route
		worker.activity = "Approaching hare"
		return true
	return false

func progress_farmer(worker, plots: Dictionary, occupied: Dictionary) -> bool:
	var job: Dictionary = jobs[worker.id]
	var key: Vector2i = job["animal"]
	if not husbandry_enabled or not animals.has(key):
		release(worker.id)
		return false
	if job["home"] == null:
		if worker.position != job["origin"]:
			release(worker.id)
			return false
		# Plot cells stay free for crops. Pick a walkable staging cell next to one.
		var tested := 0
		for soil: Vector3i in plots:
			for direction in DIRECTIONS:
				var home: Vector3i = soil+Vector3i.UP+direction
				if plots.has(home-Vector3i.UP) or occupied.has(home) or tamed.values().has(home) or not Nav.standable(terrain,home): continue
				if not worker.allows_work_at(home): continue
				var path := Nav.route(terrain,worker.position,home,occupied)
				tested += 1
				if not path.is_empty() or worker.position == home:
					job["farm"] = soil
					job["home"] = home
					worker.route = path
					worker.activity = "Bringing hare to farm"
					return true
				if tested >= 4: break
			if tested >= 4: break
		release(worker.id)
		worker.activity = "No reachable space beside farm"
		return false
	var home: Vector3i = job["home"]
	if worker.position != home or not plots.has(job["farm"]) or plots.has(home-Vector3i.UP) or not Nav.standable(terrain,home):
		release(worker.id)
		return false
	tamed[key] = home
	animals[key] = {"position":home,"direction":Vector3i.BACK,"activity":"Tended at farm"}
	jobs.erase(worker.id)
	worker.activity = "Hare settled at farm"
	return true

func release(worker_id: int) -> void:
	if not jobs.has(worker_id): return
	var job: Dictionary = jobs[worker_id]
	var key: Vector2i = job["animal"]
	if animals.has(key):
		if Nav.standable(terrain,job["origin"]):
			animals[key]["position"] = job["origin"]
			animals[key]["activity"] = "Grazing"
		else:
			animals.erase(key)
	jobs.erase(worker_id)

func farmer_moved(worker) -> void:
	var job: Dictionary = jobs[worker.id]
	if job["home"] == null:
		worker.activity = "Approaching hare"
		return
	worker.activity = "Bringing hare to farm"
	if animals.has(job["animal"]):
		animals[job["animal"]]["position"] = worker.position
		animals[job["animal"]]["activity"] = "Returning to farm"

func snapshot() -> Dictionary:
	var rows := []
	for key: Vector2i in tamed:
		var p: Vector3i = tamed[key]
		rows.append([key.x,key.y,p.x,p.y,p.z])
	return {"enabled":husbandry_enabled,"tamed":rows}

func restore(saved: Variant) -> void:
	tamed.clear()
	jobs.clear()
	animals.clear()
	husbandry_enabled = saved is Dictionary and saved.get("enabled",false) == true
	if not saved is Dictionary or not saved.get("tamed") is Array: return
	for row in saved["tamed"].slice(0,MAX_TAMED):
		if not row is Array or row.size() != 5: continue
		if not row.all(func(value): return (value is int or value is float) and is_finite(float(value)) and absf(float(value)) <= 1000000.0 and float(value) == floor(float(value))): continue
		var p := Vector3i(int(row[2]),int(row[3]),int(row[4]))
		if p.y <= 0 or p.y >= World.HEIGHT or tamed.values().has(p): continue
		tamed[Vector2i(int(row[0]),int(row[1]))] = p
