extends RefCounted
const World = preload("res://world/voxel_world.gd")
const LIMIT := 256
static func standable(world: World,p: Vector3i) -> bool:
	return p.y > 0 and p.y < World.HEIGHT-1 and world.block_at(p-Vector3i.UP)!=World.Block.AIR and world.block_at(p-Vector3i.UP)!=World.Block.WATER and world.block_at(p)==World.Block.AIR and world.block_at(p+Vector3i.UP)==World.Block.AIR and not world.furniture_blocks(p) and not world.furniture_blocks(p+Vector3i.UP)

static func route(world: World,start: Vector3i,goal: Vector3i,blocked: Dictionary = {}) -> Array[Vector3i]:
	var empty: Array[Vector3i] = []
	if not standable(world,start) or not standable(world,goal) or (goal != start and blocked.has(goal)): return empty
	var open: Array[Vector3i] = [start]
	var costs := {start:0}
	var parent := {}
	for iteration in LIMIT:
		if open.is_empty(): break
		open.sort_custom(func(a: Vector3i,b: Vector3i) -> bool: return int(costs[a])+heuristic(a,goal)<int(costs[b])+heuristic(b,goal))
		var p: Vector3i = open.pop_front()
		if p == goal:
			var result: Array[Vector3i] = []
			while p != start:
				result.push_front(p)
				p = parent[p]
			return result
		for d in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
			for dy in [0,1,-1]:
				var q: Vector3i = p+d+Vector3i.UP*dy
				if blocked.has(q): continue
				if not standable(world,q): continue
				if dy == 1 and (world.block_at(p+Vector3i.UP*2)!=World.Block.AIR or world.furniture_blocks(p+Vector3i.UP*2)): continue
				var cost: int = int(costs[p])+1
				if cost < int(costs.get(q,1000000)):
					costs[q]=cost
					parent[q]=p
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
				if visited.has(q) or not standable(world,q): continue
				if dy == 1 and (world.block_at(p+Vector3i.UP*2) != World.Block.AIR or world.furniture_blocks(p+Vector3i.UP*2)): continue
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
				if first.has(q) or occupied.has(q) or not standable(world,q): continue
				if dy == 1 and (world.block_at(p+Vector3i.UP*2) != World.Block.AIR or world.furniture_blocks(p+Vector3i.UP*2)): continue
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
				if not standable(world,q):
					continue
				if dy == 1 and (world.block_at(p+Vector3i.UP*2) != World.Block.AIR or world.furniture_blocks(p+Vector3i.UP*2)):
					continue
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
				if visited.has(q) or occupied.has(q) or not standable(world,q): continue
				if dy == 1 and (world.block_at(p+Vector3i.UP*2) != World.Block.AIR or world.furniture_blocks(p+Vector3i.UP*2)): continue
				visited[q] = true
				parent[q] = p
				queue.append(q)
				if queue.size() >= 96: break
			if queue.size() >= 96: break
	return empty
