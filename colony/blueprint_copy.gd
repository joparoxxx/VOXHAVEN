extends RefCounted
## Transient clipboard for existing queued construction; no stock/escrow cloned.
const World = preload("res://world/voxel_world.gd")
const Builder = preload("res://colony/builder_jobs.gd")
const DIRS := [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]

static func capture(builder,columns: Array,stone_foundation: bool = false) -> Dictionary:
	var selected := {}
	for key in columns: selected[key] = true
	var picked := {}
	var origin := Vector3i(1000000,1000000,1000000)
	for p in builder.orders:
		if not selected.has(Vector2i(p.x,p.z)) or builder.scaffold_cells.has(p): continue
		picked[p] = int(builder.orders[p])
		origin = Vector3i(mini(origin.x,p.x),mini(origin.y,p.y),mini(origin.z,p.z))
	if picked.is_empty(): return {}
	var entries := {}
	var gates := {}
	var groups := {}
	for p in picked:
		var relative: Vector3i = p-origin
		var block := int(picked[p])
		# Only bottom-layer Wood/Dirt substitution; roofs retain side support.
		if stone_foundation and relative.y == 0 and block in [World.Block.DIRT,World.Block.OAK_PLANK]: block = World.Block.STONE
		entries[relative] = block
		if builder.area_groups.has(p): groups[relative] = int(builder.area_groups[p])
		var supports: Array[Vector3i] = []
		for q in builder.prerequisites.get(p,[]):
			if builder.orders.has(q) and not picked.has(q): return {}
			supports.append(q-origin)
		if not supports.is_empty(): gates[relative] = supports
	return {"entries":entries,"gates":gates,"groups":groups}

static func anchors(plan: Dictionary,origin: Vector3i) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for p in plan.get("entries",{}): result.append(origin+p)
	return result

static func preview(plan: Dictionary,origin: Vector3i,builder) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for p in plan.get("entries",{}):
		result.append_array(builder.job_footprint(origin+p,int(plan["entries"][p])))
	return result

static func cost(plan: Dictionary) -> String:
	var wood := 0
	var dirt := 0
	var stone := 0
	for block in plan.get("entries",{}).values():
		if block == World.Block.DIRT: dirt += 1
		elif block == World.Block.STONE: stone += 1
		else: wood += 1
	return "%d components: %d Dirt, %d Dressed Stone, %d Wood or %d Planks (mix by component)" % [wood+dirt+stone,dirt,stone,wood*Builder.WOOD_COST,wood*Builder.PLANK_COST]

static func _solid(world: World,p: Vector3i,built: Dictionary) -> bool:
	return built.has(p) or world.block_at(p) not in [World.Block.AIR,World.Block.WATER]

static func issue(plan: Dictionary,origin: Vector3i,builder) -> String:
	var world = builder.terrain
	var entries: Dictionary = plan.get("entries",{})
	if world == null or entries.is_empty(): return "No copied construction orders"
	if entries.size()+builder.orders.size() > Builder.MAX_ORDERS: return "Not enough build slots"
	var occupied := {}
	for p in builder.orders:
		for cell in builder.job_footprint(p,int(builder.orders[p])): occupied[cell] = true
	var future := {}
	for rel in entries:
		var p: Vector3i = origin+rel
		var block := int(entries[rel])
		if not builder.is_direct_job(block) and not builder.is_wood_job(block): return "Unsupported component"
		if builder._mining_conflict(p,block): return "Conflicting excavation"
		for cell in builder.job_footprint(p,block):
			if cell.y <= 0 or cell.y >= World.HEIGHT-2: return "Outside buildable height"
			if occupied.has(cell) or future.has(cell) or world.block_at(cell) != World.Block.AIR or world.furniture_cells.has(cell): return "Occupied or overlapping footprint"
			if builder._occupied(cell) or (builder.logistics != null and builder.logistics.storage_occupies(cell)) or (builder.woodcut != null and builder.woodcut.tree_exists(cell)): return "Worker, storage or tree in footprint"
			future[cell] = block
	for rel in entries:
		if int(entries[rel]) != Builder.BED_JOB: continue
		for cell in builder.job_footprint(origin+rel,Builder.BED_JOB):
			if future.has(cell+Vector3i.UP) or world.block_at(cell+Vector3i.UP) != World.Block.AIR or world.furniture_cells.has(cell+Vector3i.UP): return "Bed needs headroom"
	# Simulate support/dependency availability without changing real orders.
	# At most 64 passes over 64 components. Furniture never supplies support.
	var built := {}
	var done := {}
	for iteration in entries.size():
		var changed := false
		for rel in entries:
			if done.has(rel): continue
			var p: Vector3i = origin+rel
			var block := int(entries[rel])
			var ready := true
			for gate in plan.get("gates",{}).get(rel,[]):
				if not _solid(world,origin+gate,built): ready = false
			if not ready: continue
			var supported := _solid(world,p+Vector3i.DOWN,built)
			if block == World.Block.OAK_PLANK and not supported:
				for direction in DIRS:
					if _solid(world,p+direction,built): supported = true
			if block == Builder.BED_JOB: supported = supported and _solid(world,p+Vector3i.BACK+Vector3i.DOWN,built)
			if not supported: continue
			done[rel] = true
			if block not in [Builder.DOOR_JOB,Builder.BED_JOB]: built[p] = true
			changed = true
		if not changed: break
	return "" if done.size() == entries.size() else "Missing support or unresolved dependency"

static func queue(plan: Dictionary,origin: Vector3i,builder) -> bool:
	if not issue(plan,origin,builder).is_empty(): return false
	var remap := {}
	for rel in plan["entries"]:
		var p: Vector3i = origin+rel
		builder.orders[p] = int(plan["entries"][rel])
		if plan["gates"].has(rel):
			var supports: Array[Vector3i] = []
			for q in plan["gates"][rel]: supports.append(origin+q)
			builder.prerequisites[p] = supports
		if plan["groups"].has(rel):
			var id := int(plan["groups"][rel])
			if not remap.has(id): remap[id] = builder.begin_area()
			builder.area_groups[p] = remap[id]
	return true
