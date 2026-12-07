extends RefCounted
## First house shell: 4x4 floor, two-high walls, open doorway, flat roof
## and removable block staircase. Existing wood jobs own delivery and saves.
const World = preload("res://world/voxel_world.gd")
const Builder = preload("res://colony/builder_jobs.gd")
const BLOCK_COUNT := 62
const PREVIEW_COUNT := 64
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
	# Door opens at the north entrance; the bed occupies two interior cells.
	result.append(origin+Vector3i(1,1,0))
	result.append(origin+Vector3i(2,1,1))
	return result

# Match the committed component against this blueprint. Existing worlds and
# copied orders need no new instance ID. Only local furniture lookups precede
# the full check, and callers stop checking once the milestone is earned.
static var _offsets := cells(Vector3i.ZERO)
const DOOR_OFFSET := Vector3i(1,1,0)
const BED_OFFSET := Vector3i(2,1,1)

static func completed_at(world: World,origin: Vector3i) -> bool:
	if world.furniture.get(origin+DOOR_OFFSET,{}).get("kind") != "door": return false
	if world.furniture.get(origin+BED_OFFSET,{}).get("kind") != "bed": return false
	for offset in _offsets:
		if offset != DOOR_OFFSET and offset != BED_OFFSET and world.block_at(origin+offset) != World.Block.OAK_PLANK:
			return false
	return true

static func completed_by(world: World,cell: Vector3i,block: int) -> bool:
	if world.furniture.size() < 2: return false
	if block == Builder.DOOR_JOB: return completed_at(world,cell-DOOR_OFFSET)
	if block == Builder.BED_JOB: return completed_at(world,cell-BED_OFFSET)
	if block == World.Block.OAK_PLANK:
		for offset in _offsets:
			if offset != DOOR_OFFSET and offset != BED_OFFSET and completed_at(world,cell-offset): return true
	return false

static func preview_cells(origin: Vector3i) -> Array[Vector3i]:
	var result := cells(origin)
	result.append(origin+Vector3i(1,2,0))
	result.append(origin+Vector3i(2,1,2))
	return result

# The roof must wait for a continuously climbable exterior staircase.
# Otherwise side support can cause a roof to trap workers before the stairs exist.
static func prerequisites(origin: Vector3i) -> Dictionary:
	var gates := {}
	var first := origin+Vector3i(-3,0,1)
	var middle_base := origin+Vector3i(-2,0,1)
	var middle_top := origin+Vector3i(-2,1,1)
	var last_base := origin+Vector3i(-1,0,1)
	var last_middle := origin+Vector3i(-1,1,1)
	var last_top := origin+Vector3i(-1,2,1)
	gates[middle_top] = [first,middle_base]
	gates[last_middle] = [last_base]
	gates[last_top] = [last_middle,middle_top]
	var roof: Array[Vector3i] = []
	for p in cells(origin):
		if p.y == origin.y+3:
			gates[p] = [last_top]
			roof.append(p)
	# Furniture cannot obstruct routes until the shell and stairs are complete.
	gates[origin+Vector3i(1,1,0)] = roof.duplicate()
	gates[origin+Vector3i(2,1,1)] = roof.duplicate()
	return gates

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
		if world.block_at(p) != World.Block.AIR or world.furniture_cells.has(p): return "footprint is not empty"
		if builder._occupied(p): return "colonist occupies footprint"
		if p.y == origin.y:
			if world.block_at(p+Vector3i.DOWN) in [World.Block.AIR,World.Block.WATER]:
				return "level solid ground required"
			if builder.woodcut != null and builder.woodcut.tree_exists(p):
				return "tree occupies footprint"
	# The upper door and second bed cell are part of the footprint too.
	for p in [origin+Vector3i(1,2,0),origin+Vector3i(2,1,2),origin+Vector3i(2,2,1),origin+Vector3i(2,2,2)]:
		if builder.orders.has(p) or world.block_at(p) != World.Block.AIR or world.furniture_cells.has(p):
			return "furniture footprint is not empty"
		if builder._occupied(p): return "colonist occupies footprint"
	return ""

static func queue(builder, origin: Vector3i) -> bool:
	if not issue(builder,origin).is_empty(): return false
	# Atomic in the single-threaded simulation. Future components wait until
	# their supporting blocks are built; each remains an ordinary saved order.
	var door := origin+Vector3i(1,1,0)
	var bed := origin+Vector3i(2,1,1)
	for p in cells(origin):
		builder.orders[p] = Builder.DOOR_JOB if p == door else (Builder.BED_JOB if p == bed else World.Block.OAK_PLANK)
	var gates := prerequisites(origin)
	for p in gates: builder.prerequisites[p] = gates[p]
	return true
