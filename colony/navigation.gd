extends RefCounted
const World = preload("res://world/voxel_world.gd")
const LIMIT := 256
static func standable(world: World,p: Vector3i) -> bool:
	if p.y <= 0 or p.y >= World.HEIGHT-1: return false
	var floor_block := world.block_at(p-Vector3i.UP)
	return floor_block != World.Block.AIR and floor_block != World.Block.WATER and world.block_at(p)==World.Block.AIR and world.block_at(p+Vector3i.UP)==World.Block.AIR and not world.furniture_blocks(p) and not world.furniture_blocks(p+Vector3i.UP)

# Traverse the grid from the worker's eyes, excluding the work cell itself.
# Work ranges are bounded, so this never needs a physics query or a world scan.
static func visible_work_cell(world: World, stand: Vector3i, target: Vector3i) -> bool:
	var origin := Vector3(stand)+Vector3(0.5,1.4,0.5)
	var center := Vector3(target)+Vector3.ONE*0.5
	if _clear_work_ray(world,origin,center,target): return true
	# A face can still be visible when a neighboring block hides the center.
	for axis in 3:
		var sign := signf(origin[axis]-center[axis])
		if sign == 0.0: continue
		var face := center
		face[axis] += sign*0.499
		if _clear_work_ray(world,origin,face,target): return true
		# Exposed portions of a face can be much narrower than the whole voxel.
		var across := (axis+1)%3
		var other := (axis+2)%3
		for u in [-0.42,0.42]:
			for v in [-0.42,0.42]:
				var corner := face
				corner[across] += u
				corner[other] += v
				if _clear_work_ray(world,origin,corner,target): return true
	return false

static func _clear_work_ray(world: World, origin: Vector3, end: Vector3, target: Vector3i) -> bool:
	var cell := Vector3i(origin.floor())
	var direction := end-origin
	var step := Vector3i.ZERO
	var next := Vector3(INF,INF,INF)
	var stride := Vector3(INF,INF,INF)
	for axis in 3:
		if is_zero_approx(direction[axis]): continue
		step[axis] = 1 if direction[axis] > 0.0 else -1
		stride[axis] = absf(1.0/direction[axis])
		var boundary := float(cell[axis]+(1 if step[axis] > 0 else 0))
		next[axis] = (boundary-origin[axis])/direction[axis]
	var distance := target-cell
	for index in absi(distance.x)+absi(distance.y)+absi(distance.z)+1:
		if cell == target: return true
		if world.block_at(cell) != World.Block.AIR or world.furniture_blocks(cell): return false
		var axis := int(next.min_axis_index())
		cell[axis] += step[axis]
		next[axis] += stride[axis]
	return false

# A step up one voxel is a jump. Check headroom above the launch cell and
# two free landing cells, not just the existence of a solid floor.
static func can_step(world: World, start_cell: Vector3i, end_cell: Vector3i) -> bool:
	var delta := end_cell-start_cell
	if absi(delta.x)+absi(delta.z) != 1 or absi(delta.y) > 1: return false
	if not standable(world,end_cell): return false
	return delta.y != 1 or _jump_clear(world,start_cell)

static func _jump_clear(world: World, cell: Vector3i) -> bool:
	var overhead := cell+Vector3i.UP*2
	return world.block_at(overhead) == World.Block.AIR and not world.furniture_blocks(overhead)

static func route(world: World,start: Vector3i,goal: Vector3i,blocked: Dictionary = {}) -> Array[Vector3i]:
	var empty: Array[Vector3i] = []
	if not standable(world,start) or not standable(world,goal) or (goal != start and blocked.has(goal)): return empty
	var open: Array[Vector3i] = [start]
	var costs := {start:0}
	var parent := {}
	var scores := {start:heuristic(start,goal)}
	var by_score := func(a: Vector3i,b: Vector3i) -> bool: return scores[a] < scores[b]
	# A route is synchronous. Terrain, doors and workers cannot change during
	# this search, but the next route must observe edits and blocked cells anew.
	var standing := {start:true,goal:true}
	for iteration in LIMIT:
		if open.is_empty(): break
		open.sort_custom(by_score)
		var p: Vector3i = open.pop_front()
		if p == goal:
			var result: Array[Vector3i] = []
			while p != start:
				result.push_front(p)
				p = parent[p]
			return result
		var next_cost := int(costs[p])+1
		var jump_clear := _jump_clear(world,p)
		for d in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			for dy in [0,1,-1]:
				var q: Vector3i = p+d+Vector3i.UP*dy
				if blocked.has(q) or next_cost >= int(costs.get(q,1000000)): continue
				if dy == 1 and not jump_clear: continue
				if not standing.has(q): standing[q] = standable(world,q)
				if not standing[q]: continue
				costs[q] = next_cost
				scores[q] = next_cost+heuristic(q,goal)
				parent[q] = p
				if not open.has(q): open.append(q)
	return empty

## Preview-only reachability: one bounded search to any adjacent work stand.
static func reaches_any(world: World, start: Vector3i, goals: Dictionary) -> bool:
	if goals.is_empty() or not standable(world,start): return false
	var queue: Array[Vector3i] = [start]
	var visited := {start:true}
	var cursor := 0
	while cursor < queue.size() and cursor < LIMIT:
		var p: Vector3i = queue[cursor]
		cursor += 1
		if goals.has(p): return true
		for d in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			for dy in [0,1,-1]:
				var q: Vector3i = p+d+Vector3i.UP*dy
				if visited.has(q) or not can_step(world,p,q): continue
				if visited.size() >= LIMIT: continue
				visited[q] = true
				queue.append(q)
	return false

static func heuristic(a: Vector3i,b: Vector3i) -> int:
	return absi(a.x-b.x)+absi(a.z-b.z)

## Find one safe step out of a pending building cell without interrupting work.
static func build_clearance_step(world: World, start: Vector3i, targets: Dictionary, occupied: Dictionary) -> Variant:
	if not standable(world,start): return null
	var queue: Array[Vector3i] = [start]
	var first := {start:start}
	var cursor := 0
	while cursor < queue.size() and cursor < 96:
		var p: Vector3i = queue[cursor]
		cursor += 1
		if p != start and not targets.has(p) and not targets.has(p+Vector3i.UP):
			return first[p]
		if queue.size() >= 96: continue
		for direction in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			for dy in [0,1,-1]:
				var q: Vector3i = p+direction+Vector3i.UP*dy
				if first.has(q) or occupied.has(q) or not can_step(world,p,q): continue
				first[q] = q if p == start else first[p]
				queue.append(q)
				if queue.size() >= 96: break
			if queue.size() >= 96: break
	return null

## A threatened floor is a queued mining block somewhere below this cell.
static func threatened(cell: Vector3i, targets: Dictionary) -> bool:
	var key := Vector2i(cell.x,cell.z)
	return targets.has(key) and cell.y > int(targets[key])

## Find the first step toward an unoccupied, unreserved safe floor. Bounded
## breadth-first search supports leaving several marked columns in succession.
static func clearance_step(world: World, start: Vector3i, targets: Dictionary, occupied: Dictionary, reserved: Dictionary) -> Variant:
	if not standable(world,start):
		return null
	var queue: Array[Vector3i] = [start]
	var first_step := {start:start}
	var cursor := 0
	while cursor < queue.size() and cursor < 96:
		var p: Vector3i = queue[cursor]
		cursor += 1
		if p != start and not threatened(p,targets) and not reserved.has(p):
			return first_step[p]
		if queue.size() >= 96:
			continue
		for direction in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			for dy in [0,1,-1]:
				var q: Vector3i = p+direction+Vector3i.UP*dy
				if first_step.has(q) or occupied.has(q) or reserved.has(q):
					continue
				if not can_step(world,p,q): continue
				first_step[q] = q if p == start else first_step[p]
				queue.append(q)
				if queue.size() >= 96:
					break
			if queue.size() >= 96:
				break
	return null

## Briefly step aside in a narrow passage, then resume the original destination.
## Do not choose a stopping cell on the other worker's planned route.
static func passing_route(world: World, start: Vector3i, goal: Vector3i, occupied: Dictionary, other_route: Array) -> Array[Vector3i]:
	var empty: Array[Vector3i] = []
	var queue: Array[Vector3i] = [start]
	var parent := {}
	var visited := {start:true}
	var cursor := 0
	while cursor < queue.size() and cursor < 96:
		var p: Vector3i = queue[cursor]
		cursor += 1
		if p != start and not other_route.has(p):
			var onward := route(world,p,goal)
			if not onward.is_empty() or p == goal:
				var retreat: Array[Vector3i] = []
				var cell := p
				while cell != start:
					retreat.push_front(cell)
					cell = parent[cell]
				retreat.append_array(onward)
				return retreat
		for direction in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			for dy in [0,1,-1]:
				var q: Vector3i = p+direction+Vector3i.UP*dy
				if visited.has(q) or occupied.has(q) or not can_step(world,p,q): continue
				visited[q] = true
				parent[q] = p
				queue.append(q)
				if queue.size() >= 96: break
			if queue.size() >= 96: break
	return empty

# Hypothetical placement without editing the world. A filled cell with a
# true value is solid support; false means blocking furniture only.
static func _projected_standable(world: World,p: Vector3i,filled: Dictionary) -> bool:
	if p.y <= 0 or p.y >= World.HEIGHT-1 or filled.has(p) or filled.has(p+Vector3i.UP): return false
	if world.block_at(p) != World.Block.AIR or world.block_at(p+Vector3i.UP) != World.Block.AIR: return false
	if world.furniture_blocks(p) or world.furniture_blocks(p+Vector3i.UP): return false
	var floor_cell := p+Vector3i.DOWN
	return bool(filled.get(floor_cell,false)) or world.block_at(floor_cell) not in [World.Block.AIR,World.Block.WATER]

static func _projected_step(world: World,start: Vector3i,end: Vector3i,filled: Dictionary) -> bool:
	if not _projected_standable(world,end,filled): return false
	if end.y > start.y:
		var overhead := start+Vector3i.UP*2
		if filled.has(overhead) or world.block_at(overhead) != World.Block.AIR or world.furniture_blocks(overhead): return false
	return true

# Exit to the local outside of a closure site. A bounded miss is unknown,
# not proof of entrapment. Only a fully exhausted projected component
# can reject a placement. This avoids false positives in large spaces.
static func local_escape(world: World,start: Vector3i,site: Vector3i,filled: Dictionary = {},occupied: Dictionary = {}) -> Dictionary:
	if not _projected_standable(world,start,filled): return {"sealed":true}
	var queue: Array[Vector3i] = [start]
	var first := {start:start}
	var cursor := 0
	while cursor < queue.size() and cursor < 96:
		var p: Vector3i = queue[cursor]
		cursor += 1
		if absi(p.x-site.x)+absi(p.z-site.z) >= 4 or p.y >= site.y+3:
			return {"sealed":false,"step":first[p]}
		for direction in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			for dy in [0,1,-1]:
				var q: Vector3i = p+direction+Vector3i.UP*dy
				if first.has(q) or occupied.has(q) or not _projected_step(world,p,q,filled): continue
				if queue.size() >= 96: return {"sealed":false}
				first[q] = q if p == start else first[p]
				queue.append(q)
	return {"sealed":true}

