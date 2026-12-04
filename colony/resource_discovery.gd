extends RefCounted
## Incremental nearby searches; existing job managers handle reachability and reservations.
const World = preload("res://world/voxel_world.gd")
const Tools = preload("res://colony/tool_registry.gd")
const Decor = preload("res://world/terrain_decor.gd")
const RADIUS := 4
const VERTICAL_RADIUS := 4
const COLUMNS_PER_SEARCH := 8
const TREES_PER_SEARCH := 2
const CHUNK_OFFSETS := [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(1,1)]

var cursors: Dictionary = {}
var tree_cursors: Dictionary = {}
var tree_offsets: Dictionary = {}
var tree_origins: Dictionary = {}

func reset() -> void:
	cursors.clear()
	tree_cursors.clear()
	tree_offsets.clear()
	tree_origins.clear()

func find_ore(c, world, mining) -> Variant:
	var width := RADIUS * 2 + 1
	var total := width * width
	var cursor := int(cursors.get(c.id,0))
	for n in COLUMNS_PER_SEARCH:
		var index := (cursor+n) % total
		var x: int = c.position.x + index % width - RADIUS
		var z: int = c.position.z + int(index / width) - RADIUS
		# Manual excavation owns the column until its requested depth is done.
		if mining.excavation_columns.has(Vector2i(x,z)): continue
		for dy in range(-VERTICAL_RADIUS,VERTICAL_RADIUS+1):
			var p := Vector3i(x,c.position.y+dy,z)
			if not c.allows_work_at(p) or not c.can_retry_work("mine",p,world.edit_revision): continue
			if not Tools.is_ore(world.block_at(p)) or not Tools.can_mine_block(c.effective_tool(),world.block_at(p)):
				continue
			if mining.designations.has(p) or not mining.designate(p):
				continue
			if mining.reserve(c):
				cursors[c.id] = (index+1) % total
				if mining.assignments.get(c.id) == p:
					return p
				mining.cancel(p)
				return null
			mining.cancel(p)
	cursors[c.id] = (cursor+COLUMNS_PER_SEARCH) % total
	return null

func find_tree(c, world, woodcut) -> Variant:
	var index := int(tree_cursors.get(c.id,0)) % CHUNK_OFFSETS.size()
	tree_cursors[c.id] = (index+1) % CHUNK_OFFSETS.size()
	var origin: Vector2i = world.chunk_of(c.position)
	if tree_origins.get(c.id) != origin:
		tree_origins[c.id] = origin
		tree_offsets[c.id] = {}
	var key: Vector2i = origin + CHUNK_OFFSETS[index]
	var trees := Decor.tree_positions(world,key,woodcut.harvested)
	if trees.is_empty(): return null
	var offsets: Dictionary = tree_offsets[c.id]
	var start := int(offsets.get(key,0)) % trees.size()
	for offset in mini(TREES_PER_SEARCH,trees.size()):
		var p: Vector3i = trees[(start+offset)%trees.size()]
		offsets[key] = (start+offset+1)%trees.size()
		if absi(p.x-c.position.x) > 16 or absi(p.z-c.position.z) > 16:
			continue
		if not c.allows_work_at(p) or not c.can_retry_work("chop",p,world.edit_revision): continue
		if woodcut.designations.has(p) or not woodcut.designate(p):
			continue
		if woodcut.reserve(c):
			if woodcut.assignments.get(c.id) == p:
				return p
			woodcut.cancel(p)
			return null
		woodcut.cancel(p)
	return null
