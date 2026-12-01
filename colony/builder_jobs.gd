extends RefCounted
## Bounded Dirt and Wood build orders with tracked resource delivery.
const World = preload("res://world/voxel_world.gd")
const Nav = preload("res://colony/navigation.gd")
const Resources = preload("res://colony/resource_types.gd")
const WOOD_COST := 2
const PLANK_COST := 4
const DOOR_JOB := 1002
const BED_JOB := 1003
const MAX_ORDERS := 64
const MAX_SCAN := 8
const MAX_PREVIEW_BUILDERS := 3
const OFFSETS := [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]
signal built(position: Vector3i,block: int)

var terrain: World
var logistics
var woodcut
var workers: Array = []
var orders: Dictionary = {} # position -> block
var delivered_wood: Dictionary = {} # position -> legacy wood-equivalent units
var delivered_material: Dictionary = {} # position -> actual delivered item ID; defaults to Wood
var wood_progress: Dictionary = {} # position -> completed simulated seconds
var prerequisites: Dictionary = {} # position -> supporting cells for staged blueprints
var reservations: Dictionary = {} # position -> worker id
var assignments: Dictionary = {} # worker id -> position
var work_positions: Dictionary = {}
var scan_cursor := 0

func reset(refund_delivered: bool = true) -> void:
	if refund_delivered and not delivered_wood.is_empty() and logistics == null: return
	if refund_delivered:
		for p in delivered_wood:
			_refund_material(p)
	delivered_wood.clear()
	delivered_material.clear()
	wood_progress.clear()
	prerequisites.clear()
	if logistics != null:
		for p in orders:
			logistics.cancel_blueprint(p)
		for worker in assignments:
			logistics.release_stock(int(worker))
	orders.clear()
	reservations.clear()
	assignments.clear()
	work_positions.clear()
	scan_cursor = 0

func is_wood_job(block: int) -> bool:
	return block in [World.Block.OAK_PLANK,DOOR_JOB,BED_JOB]

# Both materials have equal raw-wood value: 1 Wood -> 2 Planks.
# Preserve the original 2-Wood demolition return and old blueprint economy.
func material_cost(item: int) -> int:
	return PLANK_COST if item == Resources.PLANKS else WOOD_COST

# Direct-stock jobs use the existing Dirt reservation/placement transaction.
# Stone terrain uses a processed item, not raw stone or a new terrain ID.
func stock_item(block: int) -> int:
	return Resources.DRESSED_STONE if block == World.Block.STONE else block

func is_direct_job(block: int) -> bool:
	return block in [World.Block.DIRT,World.Block.STONE]

func job_footprint(p: Vector3i, block: int) -> Array[Vector3i]:
	var cells: Array[Vector3i] = [p]
	if block == DOOR_JOB: cells.append(p+Vector3i.UP)
	elif block == BED_JOB: cells.append(p+Vector3i.BACK)
	return cells

func _job_occupied(p: Vector3i, block: int) -> bool:
	for cell in job_footprint(p,block):
		if _occupied(cell): return true
	return false

func _solid_support(p: Vector3i, block: int) -> bool:
	if terrain == null: return false
	if terrain.block_at(p+Vector3i.DOWN) not in [World.Block.AIR,World.Block.WATER]: return true
	# Wood may attach to a solid side, allowing anchored roofs. Existing
	# blocks do not collapse if that support is later removed.
	if block == World.Block.OAK_PLANK:
		for direction in OFFSETS:
			if terrain.block_at(p+direction) not in [World.Block.AIR,World.Block.WATER]: return true
	return false

func _prerequisites_met(p: Vector3i) -> bool:
	if terrain == null: return false
	for support in prerequisites.get(p,[]):
		if terrain.block_at(support) in [World.Block.AIR,World.Block.WATER]: return false
	return true

func _valid_site(p: Vector3i) -> bool:
	if terrain == null or p.y <= 0 or p.y >= World.HEIGHT-2:
		return false
	if logistics != null and p == logistics.depot: return false
	if not _prerequisites_met(p): return false
	var block := int(orders.get(p,World.Block.DIRT))
	if block in [DOOR_JOB,BED_JOB]:
		for cell in job_footprint(p,block):
			if logistics != null and cell == logistics.depot: return false
			if woodcut != null and woodcut.tree_exists(cell): return false
		return terrain.can_place_furniture(p,"door" if block == DOOR_JOB else "bed") and (woodcut == null or not woodcut.tree_exists(p))
	if terrain.furniture_cells.has(p): return false
	if terrain.block_at(p) != World.Block.AIR or not _solid_support(p,block):
		return false
	return woodcut == null or not woodcut.tree_exists(p)

func _occupied(p: Vector3i) -> bool:
	for c in workers:
		if c.health > 0.0 and (c.position == p or c.position+Vector3i.UP == p):
			return true
	return false

func _stand_occupied(p: Vector3i, worker_id: int) -> bool:
	for c in workers:
		if c.id != worker_id and c.health > 0.0 and c.position == p: return true
	return false

func placement_issue(p: Vector3i, block: int, wait_for_clearance: bool = false) -> String:
	if not is_direct_job(block) and not is_wood_job(block): return "unsupported material"
	if orders.has(p): return "already queued"
	if orders.size() >= MAX_ORDERS: return "build queue is full"
	if terrain == null or p.y <= 0 or p.y >= World.HEIGHT-2: return "outside buildable height"
	if logistics != null and p == logistics.depot: return "stockpile occupies this cell"
	var desired := job_footprint(p,block)
	for existing in orders:
		for cell in job_footprint(existing,int(orders[existing])):
			if cell in desired: return "another order occupies this space"
	if block in [DOOR_JOB,BED_JOB]:
		for cell in job_footprint(p,block):
			if logistics != null and cell == logistics.depot: return "stockpile occupies this cell"
			if woodcut != null and woodcut.tree_exists(cell): return "tree occupies this cell"
		if not terrain.can_place_furniture(p,"door" if block == DOOR_JOB else "bed"): return "furniture needs clear supported space"
		if _job_occupied(p,block): return "colonist occupies this cell"
		return ""
	if terrain.furniture_cells.has(p): return "furniture occupies this cell"
	if terrain.block_at(p) != World.Block.AIR: return "space is not empty"
	if not _solid_support(p,block): return "solid support required"
	if woodcut != null and woodcut.tree_exists(p): return "tree occupies this cell"
	if _occupied(p) and not wait_for_clearance: return "colonist occupies this cell"
	return ""

# Only called on an explicit preview tap. Never treats a bounded search miss
# as permanent and never prevents the player from queueing an order.
func preview_access(p: Vector3i, block: int) -> Dictionary:
	if terrain == null: return {"warning":true,"message":"Access unavailable"}
	var builders: Array = []
	var hauler := false
	for c in workers:
		if c.health <= 0.0: continue
		if c.job_role == "Builder": builders.append(c)
		if c.job_role == "Hauler": hauler = true
	if builders.is_empty(): return {"warning":true,"message":"No Builder assigned"}
	var checked := 0
	var accessible := false
	for c in builders:
		if checked >= MAX_PREVIEW_BUILDERS: break
		checked += 1
		var goals := {}
		for direction in OFFSETS:
			for dy in [0,1,-1]:
				var stand: Vector3i = p+direction+Vector3i.UP*dy
				if Nav.standable(terrain,stand) and not _stand_occupied(stand,c.id) and stand not in job_footprint(p,block) and stand+Vector3i.UP not in job_footprint(p,block):
					goals[stand] = true
		if Nav.reaches_any(terrain,c.position,goals):
			accessible = true
			break
	if not accessible:
		return {"warning":true,"message":"No Builder route found in %d bounded searches" % checked}
	if is_wood_job(block) and not hauler:
		return {"warning":true,"message":"No Hauler assigned"}
	return {"warning":false,"message":"Builder route found; delivery route checked when assigned" if is_wood_job(block) else "Builder route found"}

# A read-only status for the Inspect tool; this does not run pathfinding.
func order_status(p: Vector3i) -> String:
	if not orders.has(p): return ""
	if not _prerequisites_met(p): return "Waiting for supporting block"
	if not _valid_site(p): return "Blocked: site or support changed"
	if _job_occupied(p,int(orders[p])): return "Waiting for colonist to clear site"
	if reservations.has(p): return "Builder assigned"
	if logistics == null: return "Waiting for logistics"
	if is_wood_job(int(orders[p])):
		if delivered_wood.has(p): return "%s delivered; waiting for Builder or accessible route" % Resources.display_name(int(delivered_material.get(p,Resources.WOOD)))
		if logistics.blueprint_reservations.has(p): return "Hauler assigned to deliver building materials"
		if logistics.available_units(Resources.WOOD) < WOOD_COST and logistics.available_units(Resources.PLANKS) < PLANK_COST: return "Waiting for 2 Wood or 4 Planks in stockpile"
		return "Waiting for Hauler or accessible route"
	var item := stock_item(int(orders[p]))
	if logistics.available_units(item) < 1: return "Waiting for 1 %s in stockpile" % Resources.display_name(item)
	return "Waiting for Builder or accessible route"

func designate(p: Vector3i, block: int, wait_for_clearance: bool = false) -> bool:
	if not placement_issue(p,block,wait_for_clearance).is_empty(): return false
	orders[p] = block
	return true

# Queue an upper block only over an already queued, vertically adjacent block.
# It remains pending until that support physically exists.
func designate_above(p: Vector3i, block: int, support: Vector3i, wait_for_clearance: bool = false) -> bool:
	if terrain == null or support != p + Vector3i.DOWN or not orders.has(support): return false
	if block not in [World.Block.DIRT,World.Block.STONE,World.Block.OAK_PLANK]: return false
	if orders.has(p) or orders.size() >= MAX_ORDERS or p.y <= 0 or p.y >= World.HEIGHT-2: return false
	if logistics != null and p == logistics.depot: return false
	for other in orders:
		if p in job_footprint(other,int(orders[other])): return false
	if terrain.furniture_cells.has(p) or terrain.block_at(p) != World.Block.AIR: return false
	if (_occupied(p) and not wait_for_clearance) or (woodcut != null and woodcut.tree_exists(p)): return false
	orders[p] = block
	prerequisites[p] = [support]
	return true

# Deposit requires an actual Hauler holding exactly the recipe beside the site.
# This API is not dispatched by the simulation until transport is integrated.
func accept_wood_delivery(c, p: Vector3i) -> bool:
	if logistics == null or not orders.has(p) or not is_wood_job(int(orders[p])) or delivered_wood.has(p): return false
	if c.job_role != "Hauler" or c.health <= 0.0 or not _valid_site(p) or _job_occupied(p,int(orders[p])): return false
	if absi(c.position.x-p.x)+absi(c.position.z-p.z) > 1 or absi(c.position.y-p.y) > 1: return false
	var item: Dictionary = logistics.carried.get(c.id,{})
	var material := int(item.get("block",-1))
	if material not in [Resources.WOOD,Resources.PLANKS]: return false
	var cost := material_cost(material)
	if int(item.get("count",0)) < cost: return false
	delivered_wood[p] = WOOD_COST
	delivered_material[p] = material
	var remaining := int(item["count"])-cost
	if remaining == 0:
		logistics.carried.erase(c.id)
		logistics.delivery_claims.erase(c.id)
	else:
		item["count"] = remaining
		logistics.carried[c.id] = item
	return true

func _refund_material(p: Vector3i) -> void:
	if not delivered_wood.has(p): return
	var material := int(delivered_material.get(p,Resources.WOOD))
	_refund_item(material,material_cost(material))

func _refund_item(item: int, count: int) -> void:
	if logistics != null and count > 0:
		# Existing stock may exceed capacity; retaining it is safer than deleting it.
		logistics.inventory[item] = int(logistics.inventory.get(item,0))+count

func cancel(p: Vector3i) -> bool:
	if not orders.has(p) or (delivered_wood.has(p) and logistics == null): return false
	if reservations.has(p): release(int(reservations[p]))
	if logistics != null: logistics.cancel_blueprint(p)
	if delivered_wood.has(p):
		_refund_material(p)
		delivered_wood.erase(p)
		delivered_material.erase(p)
	wood_progress.erase(p)
	prerequisites.erase(p)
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
	if terrain == null or logistics == null or assignments.has(c.id) or not c.can_work("build") or not Nav.standable(terrain,c.position): return false
	var keys := orders.keys()
	# Prefer a stable work stand outside the remaining blueprint footprint.
	# Only fall back to a temporary stand if no safe alternative is reachable.
	var pending_cells := {}
	for cell in keys:
		for footprint_cell in job_footprint(cell,int(orders[cell])): pending_cells[footprint_cell] = true
	var checked := 0
	for offset in mini(keys.size(),MAX_SCAN):
		var p: Vector3i = keys[(scan_cursor+offset)%keys.size()]
		checked += 1
		var block := int(orders[p])
		var ready: bool = int(delivered_wood.get(p,0)) == WOOD_COST if is_wood_job(block) else logistics.available_units(stock_item(block)) >= 1
		if not ready or reservations.has(p) or not _valid_site(p) or _job_occupied(p,block):
			continue
		var footprint := job_footprint(p,block)
		var best_stand := Vector3i.ZERO
		var best_route: Array[Vector3i] = []
		var best_score := 1000000
		for direction in OFFSETS:
			for dy in [0,1,-1]:
				var stand: Vector3i = p+direction+Vector3i.UP*dy
				if not Nav.standable(terrain,stand) or _stand_occupied(stand,c.id) or stand in footprint or stand+Vector3i.UP in footprint: continue
				if work_positions.values().has(stand): continue
				var unsafe := pending_cells.has(stand) or pending_cells.has(stand+Vector3i.UP)
				var route := Nav.route(terrain,c.position,stand)
				if stand != c.position and route.is_empty(): continue
				var score := route.size() + (1000 if unsafe else 0)
				if score < best_score:
					best_score = score
					best_stand = stand
					best_route = route
				if best_score == 0: break
			if best_score == 0: break
		if best_score == 1000000: continue
		if is_direct_job(block) and not logistics.reserve_stock(c.id,stock_item(block),1): continue
		reservations[p] = c.id
		assignments[c.id] = p
		work_positions[c.id] = best_stand
		c.work_progress = float(wood_progress.get(p,0.0)) if is_wood_job(block) else 0.0
		c.route = best_route
		c.actions.clear()
		scan_cursor = (scan_cursor+checked)%keys.size()
		return true
	if not keys.is_empty(): scan_cursor = (scan_cursor+checked)%keys.size()
	return false

func complete(c) -> bool:
	if not assignments.has(c.id) or terrain == null or logistics == null: return false
	if not c.can_work("build"):
		release(c.id)
		return false
	var p: Vector3i = assignments[c.id]
	if not orders.has(p) or not _valid_site(p):
		if not cancel(p): release(c.id)
		return false
	var block := int(orders[p])
	if c.position != work_positions[c.id] or not Nav.standable(terrain,c.position) or _job_occupied(p,block):
		release(c.id)
		return false
	# A completed wall must not bury a cancelled delivery or mined resource.
	var drop_moves = logistics.plan_build_drop_clearance(job_footprint(p,block),c.position)
	if drop_moves == null:
		release(c.id)
		return false
	# Simulation is single-threaded. Consume only the assigned claim; refund if
	# the terrain write unexpectedly fails. No callbacks occur between these operations.
	if is_wood_job(block):
		if int(delivered_wood.get(p,0)) != WOOD_COST:
			release(c.id)
			return false
		var placed := false
		if block == World.Block.OAK_PLANK: placed = terrain.set_block(p,block)
		elif block == DOOR_JOB: placed = terrain.place_furniture(p,"door")
		else: placed = terrain.place_furniture(p,"bed")
		if not placed:
			release(c.id)
			return false
		delivered_wood.erase(p)
		delivered_material.erase(p)
	else:
		var item := stock_item(block)
		if not logistics.consume_stock(c.id,item,1):
			release(c.id)
			return false
		if not terrain.set_block(p,block):
			logistics.inventory[item] = int(logistics.inventory.get(item,0))+1
			release(c.id)
			return false
	logistics.apply_build_drop_clearance(drop_moves)
	cancel(p)
	built.emit(p,block)
	return true

func snapshot() -> Dictionary:
	var rows: Array = []
	for p in orders:
		var row := [p.x,p.y,p.z,int(orders[p])]
		if is_wood_job(int(orders[p])):
			row.append(int(delivered_wood.get(p,0)))
			row.append(clampi(roundi(float(wood_progress.get(p,0.0))*4.0),0,5))
			# Keep legacy six-field rows for raw Wood and pending orders.
			if delivered_material.get(p,Resources.WOOD) == Resources.PLANKS: row.append(Resources.PLANKS)
		rows.append(row)
	var gates: Array = []
	for p in prerequisites:
		if not orders.has(p): continue
		var supports: Array = []
		for q in prerequisites[p]: supports.append([q.x,q.y,q.z])
		gates.append([p.x,p.y,p.z,supports])
	return {"orders":rows,"prerequisites":gates}

func restore(data: Dictionary) -> void:
	reset(false)
	var rows = data.get("orders",[])
	if not rows is Array: return
	for row in rows:
		if orders.size() >= MAX_ORDERS: break
		if not row is Array or row.size() not in [4,5,6,7]: continue
		var valid := true
		for value in row:
			if not (value is int or value is float) or not is_finite(float(value)) or float(value) != floor(float(value)): valid = false
		if not valid: continue
		var p := Vector3i(int(row[0]),int(row[1]),int(row[2]))
		# Temporary loss of support or a tree must not erase a saved order.
		var block := int(row[3])
		var delivered := int(row[4]) if row.size() >= 5 else 0
		var progress_ticks := int(row[5]) if row.size() >= 6 else 0
		var material := int(row[6]) if row.size() == 7 else Resources.WOOD
		if material not in [Resources.WOOD,Resources.PLANKS] or (row.size() == 7 and (delivered != WOOD_COST or not is_wood_job(block))): continue
		if (not is_direct_job(block) and not is_wood_job(block)) or delivered not in [0,WOOD_COST] or progress_ticks < 0 or progress_ticks > 5: continue
		if (is_direct_job(block) and (delivered != 0 or progress_ticks != 0)) or (delivered == 0 and progress_ticks != 0): continue
		if terrain != null and p.y > 0 and p.y < World.HEIGHT-2 and terrain.block_at(p) == World.Block.AIR and not orders.has(p):
			orders[p] = block
			if delivered > 0:
				delivered_wood[p] = delivered
				delivered_material[p] = material
			if progress_ticks > 0: wood_progress[p] = float(progress_ticks)*0.25
		elif delivered > 0 and not orders.has(p):
			_refund_item(material,material_cost(material))
	var gates = data.get("prerequisites",[])
	if not gates is Array: return
	for row in gates:
		if not row is Array or row.size() != 4 or not row[3] is Array or row[3].size() > 16: continue
		var valid := true
		for value in [row[0],row[1],row[2]]:
			if not (value is int or value is float) or not is_finite(float(value)) or float(value) != floor(float(value)): valid = false
		if not valid: continue
		var p := Vector3i(int(row[0]),int(row[1]),int(row[2]))
		if not orders.has(p) or prerequisites.has(p): continue
		var supports: Array[Vector3i] = []
		for entry in row[3]:
			if not entry is Array or entry.size() != 3:
				valid = false
				break
			for value in entry:
				if not (value is int or value is float) or not is_finite(float(value)) or float(value) != floor(float(value)): valid = false
			if not valid: break
			var q := Vector3i(int(entry[0]),int(entry[1]),int(entry[2]))
			if q.y < 0 or q.y >= World.HEIGHT:
				valid = false
				break
			supports.append(q)
		if valid and not supports.is_empty(): prerequisites[p] = supports
