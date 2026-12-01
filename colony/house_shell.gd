extends RefCounted
## First house shell: 4x4 floor, two-high walls, open doorway, flat roof
## and removable block staircase. Existing wood jobs own delivery and saves.
const World = preload("res://world/voxel_world.gd")
const BLOCK_COUNT := 60
const WOOD_COST := BLOCK_COUNT * 2

static func cells(origin: Vector3i) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	# The floor rests on existing level ground.
	for z in 4:
		for x in 4: result.append(origin+Vector3i(x,0,z))
	# Exterior stairs permit workers to reach the roof without a new voxel type.
	for step in 3:
		for y in range(step+1):
			result.append(origin+Vector3i(-3+step,y,1))
	# The north opening is two cells high and remains walkable.
	for y in [1,2]:
		for z in 4:
			for x in 4:
				if x != 0 and x != 3 and z != 0 and z != 3: continue
				if x == 1 and z == 0: continue
				result.append(origin+Vector3i(x,y,z))
	# Edges have wall support; the interior can attach to completed roof edges.
	for edge_pass in [true,false]:
		for z in 4:
			for x in 4:
				var edge := x == 0 or x == 3 or z == 0 or z == 3
				if edge == edge_pass: result.append(origin+Vector3i(x,3,z))
	return result

static func issue(builder, origin: Vector3i) -> String:
	var world = builder.terrain
	if world == null: return "terrain unavailable"
	var positions := cells(origin)
	if positions.size() != BLOCK_COUNT or builder.orders.size()+positions.size() > builder.MAX_ORDERS:
		return "not enough space in build queue"
	var seen := {}
	for p in positions:
		if seen.has(p): return "invalid house layout"
		seen[p] = true
		if p.y <= 0 or p.y >= World.HEIGHT-2: return "outside buildable height"
		if builder.orders.has(p): return "existing order overlaps"
		if builder.logistics != null and p == builder.logistics.depot: return "stockpile occupies footprint"
		if world.block_at(p) != World.Block.AIR: return "footprint is not empty"
		if builder._occupied(p): return "colonist occupies footprint"
		if p.y == origin.y:
			if world.block_at(p+Vector3i.DOWN) in [World.Block.AIR,World.Block.WATER]:
				return "level solid ground required"
			if builder.woodcut != null and builder.woodcut.tree_exists(p):
				return "tree occupies footprint"
	return ""

static func queue(builder, origin: Vector3i) -> bool:
	if not issue(builder,origin).is_empty(): return false
	# Atomic in the single-threaded simulation. Future components wait until
	# their supporting blocks are built; each remains an ordinary saved order.
	for p in cells(origin): builder.orders[p] = World.Block.OAK_PLANK
	return true
