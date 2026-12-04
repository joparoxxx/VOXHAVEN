extends RefCounted
## Ambient, nonblocking wildlife. Chunk IDs are stable; local positions
## are transient, with no resource output or saved population growth.
const World = preload("res://world/voxel_world.gd")
const Nav = preload("res://colony/navigation.gd")
const MAX_ANIMALS := 6
const MAX_CHUNKS_SCAN := 12
const SPAWN_ATTEMPTS := 8
const MOVE_SECONDS := 0.5
const FLEE_RANGE := 3
const DIRECTIONS := [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]
var animals: Dictionary = {} # home chunk -> position, direction, activity
var terrain: World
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
	for key in animals.keys():
		if not keys.has(key): animals.erase(key)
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
		if animals.has(key): continue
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
	for key in animals.keys():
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
