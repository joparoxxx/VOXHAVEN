extends RefCounted
## Bounded dirt placement orders. Stock is reserved on assignment and consumed once at completion.
const World = preload("res://world/voxel_world.gd")
const Nav = preload("res://colony/navigation.gd")
const MAX_ORDERS := 64
const MAX_SCAN := 8
const OFFSETS := [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]
signal built(position: Vector3i,block: int)

var terrain: World
var logistics
var woodcut
var workers: Array = []
var orders: Dictionary = {} # position -> block
var reservations: Dictionary = {} # position -> worker id
var assignments: Dictionary = {} # worker id -> position
var work_positions: Dictionary = {}
var scan_cursor := 0

func reset() -> void:
	if logistics != null:
		for worker in assignments:
			logistics.release_stock(int(worker))
	orders.clear()
	reservations.clear()
	assignments.clear()
	work_positions.clear()
	scan_cursor = 0

func _valid_site(p: Vector3i) -> bool:
	if terrain == null or p.y <= 0 or p.y >= World.HEIGHT-2:
		return false
	if terrain.block_at(p) != World.Block.AIR or terrain.block_at(p+Vector3i.DOWN) in [World.Block.AIR,World.Block.WATER]:
		return false
	return woodcut == null or not woodcut.tree_exists(p)

func _occupied(p: Vector3i) -> bool:
	for c in workers:
		if c.health > 0.0 and (c.position == p or c.position+Vector3i.UP == p):
			return true
	return false

func designate(p: Vector3i, block: int) -> bool:
	if block != World.Block.DIRT or orders.has(p) or orders.size() >= MAX_ORDERS or not _valid_site(p) or _occupied(p):
		return false
	orders[p] = block
	return true

func cancel(p: Vector3i) -> bool:
	if not orders.has(p): return false
	if reservations.has(p): release(int(reservations[p]))
	orders.erase(p)
	return true

func release(worker: int) -> void:
	if logistics != null: logistics.release_stock(worker)
	if not assignments.has(worker): return
	var p: Vector3i = assignments[worker]
	reservations.erase(p)
	assignments.erase(worker)
	work_positions.erase(worker)
	for c in workers:
		if c.id == worker:
			c.route.clear()
			c.work_progress = 0.0
			break

func has_assignment(worker: int) -> bool:
	return assignments.has(worker)

func reserve(c) -> bool:
	if terrain == null or logistics == null or assignments.has(c.id) or not Nav.standable(terrain,c.position): return false
	var keys := orders.keys()
	var checked := 0
	for offset in mini(keys.size(),MAX_SCAN):
		var p: Vector3i = keys[(scan_cursor+offset)%keys.size()]
		checked += 1
		if reservations.has(p) or not _valid_site(p) or _occupied(p) or logistics.available_units(int(orders[p])) < 1:
			continue
		for direction in OFFSETS:
			for dy in [0,1,-1]:
				var stand: Vector3i = p+direction+Vector3i.UP*dy
				if not Nav.standable(terrain,stand): continue
				var route := Nav.route(terrain,c.position,stand)
				if stand != c.position and route.is_empty(): continue
				if not logistics.reserve_stock(c.id,int(orders[p]),1): continue
				reservations[p] = c.id
				assignments[c.id] = p
				work_positions[c.id] = stand
				c.route = route
				c.actions.clear()
				scan_cursor = (scan_cursor+checked)%keys.size()
				return true
	if not keys.is_empty(): scan_cursor = (scan_cursor+checked)%keys.size()
	return false

func complete(c) -> bool:
	if not assignments.has(c.id) or terrain == null or logistics == null: return false
	var p: Vector3i = assignments[c.id]
	if not orders.has(p) or not _valid_site(p):
		if not cancel(p): release(c.id)
		return false
	var block := int(orders[p])
	if c.position != work_positions[c.id] or not Nav.standable(terrain,c.position) or _occupied(p):
		release(c.id)
		return false
	# Simulation is single-threaded. Consume only the assigned claim; refund if
	# the terrain write unexpectedly fails. No callbacks occur between these operations.
	if not logistics.consume_stock(c.id,block,1):
		release(c.id)
		return false
	if not terrain.set_block(p,block):
		logistics.inventory[block] = int(logistics.inventory.get(block,0))+1
		release(c.id)
		return false
	cancel(p)
	built.emit(p,block)
	return true

func snapshot() -> Dictionary:
	var rows: Array = []
	for p in orders: rows.append([p.x,p.y,p.z,int(orders[p])])
	return {"orders":rows}

func restore(data: Dictionary) -> void:
	reset()
	var rows = data.get("orders",[])
	if not rows is Array: return
	for row in rows:
		if orders.size() >= MAX_ORDERS: break
		if not row is Array or row.size() != 4: continue
		var valid := true
		for value in row:
			if not (value is int or value is float) or not is_finite(float(value)) or float(value) != floor(float(value)): valid = false
		if not valid: continue
		var p := Vector3i(int(row[0]),int(row[1]),int(row[2]))
		# Temporary loss of support or a tree must not erase a saved order.
		if int(row[3]) == World.Block.DIRT and terrain != null and p.y > 0 and p.y < World.HEIGHT-2 and terrain.block_at(p) == World.Block.AIR:
			orders[p] = World.Block.DIRT
