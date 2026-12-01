extends RefCounted
## Pure bounded selection geometry. No terrain mutations or scene dependencies.
const World = preload("res://world/voxel_world.gd")
const Dig = preload("res://colony/dig_planner.gd")
const LIMIT := Dig.MAX_COLUMNS
enum Shape { AREA, SINGLE, LINE, OUTLINE }
enum MineMode { EXCAVATE, LEVEL, STAIR, RAMP, TUNNEL, LAYER }
enum BuildMode { FILL, FLOOR, WALL, HOLLOW, PILLAR, STAIR }

# Line uses cardinal-connected steps, so diagonal walls and stairs do not
# leave corner-only gaps. At most LIMIT+1 entries represent oversized input.
static func line(first: Vector2i,last: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = [first]
	var cell := first
	var dx := absi(last.x-first.x)
	var dz := absi(last.y-first.y)
	var moved_x := 0
	var moved_z := 0
	while cell != last and result.size() <= LIMIT:
		if moved_x < dx and (moved_z >= dz or (moved_x+1)*dz <= (moved_z+1)*dx):
			cell.x += signi(last.x-first.x)
			moved_x += 1
		else:
			cell.y += signi(last.y-first.y)
			moved_z += 1
		result.append(cell)
	return result

static func columns(first: Vector3i,last: Vector3i,shape: int,edits: Dictionary = {}) -> Array[Vector2i]:
	var a := Vector2i(first.x,first.z)
	var b := Vector2i(last.x,last.z)
	var result: Array[Vector2i] = []
	match shape:
		Shape.SINGLE: result.append(a)
		Shape.LINE: result = line(a,b)
		Shape.OUTLINE:
			var x0 := mini(a.x,b.x)
			var x1 := maxi(a.x,b.x)
			var z0 := mini(a.y,b.y)
			var z1 := maxi(a.y,b.y)
			for x in range(x0,x1+1):
				result.append(Vector2i(x,z0))
				if result.size() > LIMIT: return result
				if z1 != z0: result.append(Vector2i(x,z1))
				if result.size() > LIMIT: return result
			for z in range(z0+1,z1):
				result.append(Vector2i(x0,z))
				if result.size() > LIMIT: return result
				if x1 != x0: result.append(Vector2i(x1,z))
				if result.size() > LIMIT: return result
		_:
			for z in range(mini(a.y,b.y),maxi(a.y,b.y)+1):
				for x in range(mini(a.x,b.x),maxi(a.x,b.x)+1):
					result.append(Vector2i(x,z))
					if result.size() > LIMIT: return result
	if result.size() > LIMIT: return result
	for key in edits:
		if not key is Vector2i: continue
		if bool(edits[key]):
			if not result.has(key): result.append(key)
		else:
			result.erase(key)
		if result.size() > LIMIT: return result
	return result

static func column_count(first: Vector3i,last: Vector3i,shape: int,edits: Dictionary = {}) -> int:
	if not edits.is_empty(): return columns(first,last,shape,edits).size()
	var w := absi(first.x-last.x)+1
	var d := absi(first.z-last.z)+1
	match shape:
		Shape.SINGLE: return 1
		Shape.LINE: return w+d-1
		Shape.OUTLINE: return w*d if w == 1 or d == 1 else w*2+d*2-4
		_: return w*d

# Bounds are inclusive block Y coordinates, not final standing elevation.
# LEVEL skips columns already at/below the plane; deeper-than-limit columns
# are explicitly excluded instead of silently promising a partial level.
static func excavation(world: World,keys: Array[Vector2i],first: Vector3i,mode: int,depth: int) -> Dictionary:
	var bounds := {}
	var skipped := 0
	if world == null or keys.size() > LIMIT or depth < 1 or depth > Dig.MAX_DEPTH:
		return {"bounds":bounds,"skipped":keys.size(),"blocks":0}
	var blocks := 0
	for i in keys.size():
		var key: Vector2i = keys[i]
		var surface := Dig.actual_surface(world,key.x,key.y)
		var top := surface
		var bottom := maxi(1,surface-depth+1)
		var stage := -1
		match mode:
			MineMode.LEVEL:
				bottom = first.y+1
			MineMode.STAIR:
				bottom = first.y-mini(depth,i+1)+1
			MineMode.RAMP:
				bottom = first.y-mini(depth,1+floori(float(i)/2.0))+1
			MineMode.TUNNEL:
				top = first.y+1
				bottom = first.y
				stage = i
			MineMode.LAYER:
				top = first.y
				bottom = first.y
		if top < 1 or top >= World.HEIGHT-1 or bottom < 1 or bottom > top or top-bottom+1 > Dig.MAX_DEPTH:
			skipped += 1
			continue
		var solid := 0
		for y in range(bottom,top+1):
			if world.block_at(Vector3i(key.x,y,key.y)) not in [World.Block.AIR,World.Block.WATER]: solid += 1
		if solid == 0:
			skipped += 1
			continue
		bounds[key] = {"top":top,"bottom":bottom,"stage":stage,"requested":depth if mode == MineMode.EXCAVATE else 0}
		blocks += solid
	return {"bounds":bounds,"skipped":skipped,"blocks":blocks}

static func build_height(mode: int,index: int,height: int) -> int:
	if mode == BuildMode.FLOOR: return 1
	if mode == BuildMode.STAIR: return mini(height,index+1)
	return height

static func build_count(keys: Array[Vector2i],mode: int,height: int) -> int:
	var result := 0
	for i in keys.size(): result += build_height(mode,i,height)
	return result
