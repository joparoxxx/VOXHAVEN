extends RefCounted
## Unified Mine command: chopping standing trees, mining blocks and excavation.
## UI uses this one dispatcher. No terrain model or asset substitution occurs.
const World = preload("res://world/voxel_world.gd")
const Mining = preload("res://colony/mining_jobs.gd")
const Woodcut = preload("res://colony/woodcut_jobs.gd")
const Dig = preload("res://colony/dig_planner.gd")

static func single(world: World, mining: Mining, woodcut: Woodcut, dig: Dig, p: Vector3i, depth: int) -> Dictionary:
	if dig.columns.has(Vector2i(p.x,p.z)):
		var markers: Array[Vector3i] = []
		for key in dig.owned:
			var target: Vector3i = key
			if target.x == p.x and target.z == p.z:
				markers.append(target)
		dig.cancel_area(p,p)
		return {"job":"cancel_dig","message":"Excavation cancelled","markers":markers}
	if mining.is_tree_base(p):
		var tree := p + Vector3i.UP
		if woodcut.designations.has(tree):
			woodcut.cancel(tree)
			return {"job":"cancel_tree","message":"Tree cutting cancelled"}
		if woodcut.designate(tree):
			return {"job":"tree","message":"Tree marked for woodcutting"}
		return {"job":"none","message":"Cannot assign this tree"}
	if depth == 1 and mining.is_worker_above(p):
		return {"job":"none","message":"Cannot mine below a colonist"}
	if mining.is_tree_above(p):
		return {"job":"none","message":"Tree above: cut the tree first"}
	if depth == 1:
		if mining.designations.has(p):
			mining.cancel(p)
			return {"job":"cancel_mine","message":"Block mining cancelled"}
		if not world.furniture.has(p):
			if world.block_at(p) in [World.Block.AIR,World.Block.WATER] or mining.is_protected(p):
				return {"job":"none","message":"Cannot mine this block"}
			dig.authorize_bottom(Vector2i(p.x,p.z),p.y)
		if mining.designate(p):
			return {"job":"mine","message":"Block marked for mining: 1 layer"}
		return {"job":"none","message":"Cannot mine this block"}
	var count := dig.request_area(p,p,depth)
	if count > 0:
		return {"job":"dig","message":"Excavation queued: %d layers" % depth}
	return {"job":"none","message":"No valid excavation here"}

static func area(world: World, mining: Mining, woodcut: Woodcut, dig: Dig, first: Vector3i, last: Vector3i, depth: int, revise_depth: bool = false) -> Dictionary:
	var x0 := mini(first.x,last.x)
	var x1 := maxi(first.x,last.x)
	var z0 := mini(first.z,last.z)
	var z1 := maxi(first.z,last.z)
	if (x1-x0+1)*(z1-z0+1) > Dig.MAX_COLUMNS:
		return {"columns":0,"trees":[],"message":"Select up to 64 ground cells"}
	var marked_trees: Array[Vector3i] = []
	for z in range(z0,z1+1):
		for x in range(x0,x1+1):
			var surface := Dig.actual_surface(world,x,z)
			if surface <= 0: continue
			var ground := Vector3i(x,surface,z)
			if mining.is_tree_base(ground):
				var tree := ground + Vector3i.UP
				if woodcut.designate(tree):
					marked_trees.append(tree)
	var columns := dig.request_area(first,last,depth,revise_depth)
	var message := "Mine queued: %d columns, %d trees, %d layers deep" % [columns,marked_trees.size(),depth]
	if columns == 0 and marked_trees.is_empty():
		message = "No new work: area already queued, blocked, or queue full"
	return {"columns":columns,"trees":marked_trees,"message":message}

# Explicit shaped bounds share the exact same protected planner and unified
# tree-cut dispatcher. Underground/tunnel orders do not cut surface trees.
static func shaped_area(world: World,mining: Mining,woodcut: Woodcut,dig: Dig,keys: Array[Vector2i],bounds: Dictionary,harvest_trees: bool,revise_depth: bool = true) -> Dictionary:
	if keys.size() > Dig.MAX_COLUMNS:
		return {"columns":0,"trees":[],"message":"Select up to 64 ground cells"}
	var marked_trees: Array[Vector3i] = []
	if harvest_trees:
		for key in keys:
			var surface := Dig.actual_surface(world,key.x,key.y)
			if surface <= 0: continue
			var ground := Vector3i(key.x,surface,key.y)
			if mining.is_tree_base(ground) and woodcut.designate(ground+Vector3i.UP): marked_trees.append(ground+Vector3i.UP)
	var columns := dig.request_bounds(bounds,revise_depth)
	var skipped := maxi(0,keys.size()-columns-marked_trees.size())
	var message := "Mine queued: %d columns, %d trees; %d skipped/already queued" % [columns,marked_trees.size(),skipped]
	if columns == 0 and marked_trees.is_empty(): message = "No new work: selected cells empty, protected, already queued or beyond limits"
	return {"columns":columns,"trees":marked_trees,"message":message}
