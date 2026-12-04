extends RefCounted
## Derived, bounded housing assessment. No saved room IDs or population mutation.
const World = preload("res://world/voxel_world.gd")
const Nav = preload("res://colony/navigation.gd")
const Resources = preload("res://colony/resource_types.gd")
const Balance = preload("res://colony/needs_balance.gd")
const MAX_ROOM_CELLS := 64
const MAX_ACCESS_CHECKS := 16
const DIRS := [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]

static func solid(world: World,p: Vector3i) -> bool:
	return world.block_at(p) not in [World.Block.AIR,World.Block.WATER]

# A supported, roofed, two-high interior. A door is an enclosure boundary
# even when open, but actual access later uses the current navigation rules.
static func _room(world: World,start: Vector3i) -> Dictionary:
	var cells: Dictionary = {start:true}
	var beds := {}
	var doors := {}
	var queue: Array[Vector3i] = [start]
	var cursor := 0
	while cursor < queue.size():
		var p: Vector3i = queue[cursor]
		cursor += 1
		if not solid(world,p+Vector3i.DOWN) or not solid(world,p+Vector3i.UP*2): return {}
		if world.block_at(p) != World.Block.AIR or world.block_at(p+Vector3i.UP) != World.Block.AIR: return {}
		var furniture = world.furniture_anchor(p)
		if furniture != null:
			if world.furniture[furniture]["kind"] != "bed": return {}
			beds[furniture] = true
		for direction in DIRS:
			var q: Vector3i = p+direction
			var anchor = world.furniture_anchor(q)
			if anchor != null and world.furniture[anchor]["kind"] == "door" and anchor == q:
				doors[anchor] = true
				continue
			if solid(world,q) and solid(world,q+Vector3i.UP): continue
			if cells.has(q): continue
			if cells.size() >= MAX_ROOM_CELLS: return {}
			cells[q] = true
			queue.append(q)
	if doors.is_empty(): return {}
	return {"cells":cells,"beds":beds,"doors":doors}

static func assess(world: World,depot: Vector3i) -> Dictionary:
	var result := {"rooms":0,"beds":0,"accessible":0,"unchecked":0}
	if world == null: return result
	var visited := {}
	var checks := 0
	for anchor in world.furniture:
		if world.furniture[anchor]["kind"] != "bed" or visited.has(anchor): continue
		var room := _room(world,anchor)
		if room.is_empty(): continue
		result["rooms"] += 1
		for bed in room["beds"]:
			visited[bed] = true
			result["beds"] += 1
			if checks >= MAX_ACCESS_CHECKS:
				result["unchecked"] += 1
				continue
			var goals := {}
			for cell in world.furniture_footprint(bed,"bed"):
				for direction in DIRS:
					var stand: Vector3i = cell+direction
					if room["cells"].has(stand) and Nav.standable(world,stand): goals[stand] = true
			checks += 1
			if Nav.reaches_any(world,depot,goals): result["accessible"] += 1
	return result

# One meal and drink per supported resident is a conservative stock snapshot,
# not a sustainable production forecast or authorization to recruit.
static func capacity(housing: Dictionary,living: int,food: int,water: int) -> Dictionary:
	var beds := int(housing.get("accessible",0))
	var supported := mini(beds,mini(maxi(0,food)/Balance.LOW_PER_WORKER,maxi(0,water)/Balance.LOW_PER_WORKER))
	return {"living":living,"housing":beds,"supported":supported,"spare":maxi(0,supported-living),"unhoused":maxi(0,living-beds)}
