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
const BUILD_REACH_HORIZONTAL := 4
const BUILD_REACH_VERTICAL := 4
const MAX_REACH_SEARCH := 256
const OFFSETS := [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]
signal built(position: Vector3i,block: int)
signal material_spent(item: int,amount: int)
signal cancelled(position: Vector3i)
signal scaffold_queued(positions: Array)
signal scaffold_cleanup_queued(position: Vector3i)
const MAX_SCAFFOLD_STEPS := 3
const MAX_SCAFFOLD_CELLS := 6
const SCAFFOLD_CLEAR_RADIUS := 8
# One temporary access staircase at a time. Ordinary dirt orders consume
# real stock and are completed by normal builders. No teleport or free blocks.
var scaffold_target: Variant = null
var scaffold_entry := Vector3i.ZERO
var scaffold_cells: Dictionary = {} # cell -> placed by this scaffold
var scaffold_abandoned := false
var scaffold_suppressed: Dictionary = {} # targets whose scaffold was cancelled
var scaffold_scan_cursor := 0

var terrain: World
var logistics
var woodcut
var mining
var workers: Array = []
var orders: Dictionary = {} # position -> block
var delivered_wood: Dictionary = {} # position -> legacy wood-equivalent units
var delivered_material: Dictionary = {} # position -> actual delivered item ID; defaults to Wood
var wood_progress: Dictionary = {} # position -> completed simulated seconds
var prerequisites: Dictionary = {} # position -> supporting cells for staged blueprints
var area_groups: Dictionary = {} # terrain position -> independent layer batch ID
var next_area_group := 1
var paused_orders: Dictionary = {}
var priority_orders: Dictionary = {}
var reservations: Dictionary = {} # position -> worker id
var assignments: Dictionary = {} # worker id -> position
var work_positions: Dictionary = {}
var scan_cursor := 0
var escape_requests: Dictionary = {} # worker id -> closing block

func reset(refund_delivered: bool = true) -> void:
	if refund_delivered and not delivered_wood.is_empty() and logistics == null: return
	if refund_delivered:
		for p in delivered_wood:
			_refund_material(p)
	delivered_wood.clear()
	delivered_material.clear()
	wood_progress.clear()
	scaffold_target = null
	scaffold_cells.clear()
	scaffold_abandoned = false
	scaffold_suppressed.clear()
	scaffold_scan_cursor = 0
	if mining != null: mining.scaffold_cleanup.clear()
	prerequisites.clear()
	area_groups.clear()
	paused_orders.clear()
	priority_orders.clear()
	next_area_group = 1
	if logistics != null:
		for p in orders:
			logistics.cancel_blueprint(p)
		for worker in assignments:
			logistics.release_stock(int(worker))
	orders.clear()
	reservations.clear()
	assignments.clear()
	work_positions.clear()
	escape_requests.clear()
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

# Distinguish a replaced target from temporary support or access problems.
# Every occupied footprint cell matters, not only the anchor of a bed/door.
func _footprint_replaced(p: Vector3i, block: int) -> bool:
	if terrain == null: return false
	for cell in job_footprint(p,block):
		if terrain.block_at(cell) != World.Block.AIR or terrain.furniture_cells.has(cell): return true
	return false

# Called at the existing one-second scaffold cadence. At most MAX_ORDERS
# (64) footprints, with no path search. Keep blocked supports and paused
# orders unless the target itself has been physically replaced.
func reconcile_replaced_sites() -> void:
	if terrain == null or logistics == null: return
	for p in orders.keys():
		if orders.has(p) and _footprint_replaced(p,int(orders[p])):
			cancel(p)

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

func begin_area() -> int:
	var id := next_area_group
	next_area_group += 1
	return id

func _lower_area_pending(p: Vector3i) -> bool:
	if not area_groups.has(p): return false
	var group := int(area_groups[p])
	for other in area_groups:
		if other.y < p.y and int(area_groups[other]) == group and orders.has(other): return true
	return false

func _prerequisites_met(p: Vector3i) -> bool:
	if terrain == null or _lower_area_pending(p): return false
	for support in prerequisites.get(p,[]):
		if terrain.block_at(support) in [World.Block.AIR,World.Block.WATER]: return false
	return true

# Pending excavation takes precedence over a conflicting placement. Check
# the actual required support, including deeper stages not yet designated.
func _mining_cell_pending(cell: Vector3i) -> bool:
	if mining == null: return false
	if mining.designations.has(cell): return true
	var key := Vector2i(cell.x,cell.z)
	if not mining.excavation_columns.has(key): return false
	var limits: Dictionary = mining.excavation_columns[key]
	return cell.y >= int(limits["bottom"]) and cell.y <= int(limits["top"])

func _mining_conflict(p: Vector3i,block: int) -> bool:
	for cell in job_footprint(p,block):
		if _mining_cell_pending(cell): return true
		var support := cell+Vector3i.DOWN
		if _mining_cell_pending(support):
			if block != World.Block.OAK_PLANK: return true
			var other_support := false
			for direction in OFFSETS:
				var side: Vector3i = cell+direction
				if terrain.block_at(side) not in [World.Block.AIR,World.Block.WATER] and not _mining_cell_pending(side): other_support = true
			if not other_support: return true
	if block == World.Block.OAK_PLANK and terrain.block_at(p+Vector3i.DOWN) in [World.Block.AIR,World.Block.WATER]:
		for direction in OFFSETS:
			var side: Vector3i = p+direction
			if terrain.block_at(side) not in [World.Block.AIR,World.Block.WATER] and not _mining_cell_pending(side): return false
		for direction in OFFSETS:
			if _mining_cell_pending(p+direction): return true
	return false

func _valid_site(p: Vector3i) -> bool:
	if paused_orders.has(p): return false
	if terrain == null or p.y <= 0 or p.y >= World.HEIGHT-2:
		return false
	if logistics != null and logistics.storage_occupies(p): return false
	if not _prerequisites_met(p): return false
	var block := int(orders.get(p,World.Block.DIRT))
	if _mining_conflict(p,block): return false
	if block in [DOOR_JOB,BED_JOB]:
		for cell in job_footprint(p,block):
			if logistics != null and logistics.storage_occupies(cell): return false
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
	if logistics != null and logistics.storage_occupies(p): return "stockpile occupies this cell"
	if _mining_conflict(p,block): return "conflicts with pending excavation"
	var desired := job_footprint(p,block)
	for existing in orders:
		for cell in job_footprint(existing,int(orders[existing])):
			if cell in desired: return "another order occupies this space"
	if block in [DOOR_JOB,BED_JOB]:
		for cell in job_footprint(p,block):
			if logistics != null and logistics.storage_occupies(cell): return "stockpile occupies this cell"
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
# Terrain placement is a bounded reach abstraction; furniture keeps local access.
# Use the same rule for planning, delivery and final placement.
func can_reach_site(stand: Vector3i, p: Vector3i, block: int) -> bool:
	if terrain == null: return false
	var delta := p-stand
	var horizontal := absi(delta.x)+absi(delta.z)
	var footprint := job_footprint(p,block)
	if stand in footprint or stand+Vector3i.UP in footprint: return false
	if horizontal == 1 and absi(delta.y) <= 1: return Nav.visible_work_cell(terrain,stand,p)
	if block in [DOOR_JOB,BED_JOB]: return false
	if horizontal == 0 or horizontal > BUILD_REACH_HORIZONTAL or absi(delta.y) > BUILD_REACH_VERTICAL: return false
	return Nav.visible_work_cell(terrain,stand,p)

# One bounded multi-goal search instead of running A* for every possible
# stand in a larger reach radius. Prefer unmarked work stands for Builders.
func work_route(start: Vector3i, p: Vector3i, block: int, worker_id: int, prefer_clear: bool = true) -> Dictionary:
	if terrain == null or not Nav.standable(terrain,start): return {}
	var pending := {}
	if prefer_clear:
		for target in orders:
			for cell in job_footprint(target,int(orders[target])): pending[cell] = true
	var blocked := {}
	for c in workers:
		if c.id != worker_id and c.health > 0.0: blocked[c.position] = true
	for id in work_positions:
		if int(id) != worker_id: blocked[work_positions[id]] = true
	if mining != null:
		for id in mining.work_positions:
			if int(id) != worker_id: blocked[mining.work_positions[id]] = true
	if woodcut != null:
		for id in woodcut.work_positions:
			if int(id) != worker_id: blocked[woodcut.work_positions[id]] = true
	var open: Array[Vector3i] = [start]
	var costs := {start:0}
	var parent := {}
	var fallback = null
	var reach := 1 if block in [DOOR_JOB,BED_JOB] else BUILD_REACH_HORIZONTAL
	var vertical := 1 if block in [DOOR_JOB,BED_JOB] else BUILD_REACH_VERTICAL
	for iteration in MAX_REACH_SEARCH:
		if open.is_empty(): break
		open.sort_custom(func(a: Vector3i,b: Vector3i) -> bool:
			return int(costs[a])+_reach_heuristic(a,p,reach,vertical) < int(costs[b])+_reach_heuristic(b,p,reach,vertical))
		var cell: Vector3i = open.pop_front()
		if not blocked.has(cell) and can_reach_site(cell,p,block):
			if not pending.has(cell) and not pending.has(cell+Vector3i.UP):
				return _work_result(start,cell,parent)
			if fallback == null: fallback = cell
		for direction in OFFSETS:
			for dy in [0,1,-1]:
				var next: Vector3i = cell+direction+Vector3i.UP*dy
				# Occupied cells are not legal work stands, but a temporary
				# occupant may yield on a walking route. Execution owns collision checks.
				if not Nav.can_step(terrain,cell,next): continue
				var cost := int(costs[cell])+1
				if cost >= int(costs.get(next,1000000)): continue
				if not costs.has(next) and costs.size() >= MAX_REACH_SEARCH: continue
				costs[next] = cost
				parent[next] = cell
				if not open.has(next): open.append(next)
	if fallback != null: return _work_result(start,fallback,parent)
	return {}

func _reach_heuristic(cell: Vector3i,p: Vector3i,horizontal: int,vertical: int) -> int:
	return maxi(maxi(0,absi(cell.x-p.x)+absi(cell.z-p.z)-horizontal),maxi(0,absi(cell.y-p.y)-vertical))

func _work_result(start: Vector3i,stand: Vector3i,parent: Dictionary) -> Dictionary:
	var route: Array[Vector3i] = []
	var cell := stand
	while cell != start:
		route.push_front(cell)
		cell = parent[cell]
	return {"stand":stand,"route":route}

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
		if not work_route(c.position,p,block,c.id).is_empty():
			accessible = true
			break
	if not accessible:
		return {"warning":true,"message":"No Builder route found in %d bounded searches" % checked}
	if is_wood_job(block) and not hauler:
		return {"warning":true,"message":"No Hauler assigned"}
	return {"warning":false,"message":"Builder route found; delivery route checked when assigned" if is_wood_job(block) else "Builder route found"}

# Read-only inspection, bounded by the existing 64-order cap.
func order_anchor_at(cell: Vector3i) -> Variant:
	if orders.has(cell): return cell
	for p in orders:
		if cell in job_footprint(p,int(orders[p])): return p
	return null

func order_details(p: Vector3i) -> String:
	if not orders.has(p): return ""
	var block := int(orders[p])
	var name := "Door" if block == DOOR_JOB else ("Bed" if block == BED_JOB else ("Wood" if block == World.Block.OAK_PLANK else Resources.display_name(block)))
	var material := "1 "+Resources.display_name(stock_item(block))
	if is_wood_job(block):
		material = "%d Wood or %d Planks" % [WOOD_COST,PLANK_COST]
		if delivered_wood.has(p):
			var item := int(delivered_material.get(p,Resources.WOOD))
			material = "%d %s delivered" % [material_cost(item),Resources.display_name(item)]
	return "%s order at %s: %s | %s | Priority: %s" % [name,str(p),order_status(p),material,"High" if priority_orders.has(p) else "Normal"]

func construction_summary() -> String:
	var counts := {}
	var pending := 0
	var wood := 0
	var planks := 0
	var hauling := 0
	var reasons := {}
	for p in orders:
		var block := int(orders[p])
		counts[block] = int(counts.get(block,0))+1
		if is_wood_job(block):
			if delivered_wood.has(p):
				if int(delivered_material.get(p,Resources.WOOD)) == Resources.PLANKS: planks += PLANK_COST
				else: wood += WOOD_COST
			else:
				pending += 1
				if logistics != null and logistics.blueprint_reservations.has(p): hauling += 1
		var reason := order_status(p)
		reasons[reason] = int(reasons.get(reason,0))+1
	var lines := PackedStringArray(["Queued: %d / %d | Free slots: %d" % [orders.size(),MAX_ORDERS,MAX_ORDERS-orders.size()],
		"Assigned Builders: %d | Paused: %d | High priority: %d" % [assignments.size(),paused_orders.size(),priority_orders.size()],
		"Terrain: %d Dirt, %d Stone, %d Wood | Furniture: %d Door, %d Bed" % [counts.get(World.Block.DIRT,0),counts.get(World.Block.STONE,0),counts.get(World.Block.OAK_PLANK,0),counts.get(DOOR_JOB,0),counts.get(BED_JOB,0)],
		"Not yet delivered: %d wood components (includes %d Hauler claims)" % [pending,hauling],
		"Alternative total recipes: %d Wood OR %d Planks (mix by component)" % [pending*WOOD_COST,pending*PLANK_COST],
		"Delivered escrow: %d Wood, %d Planks" % [wood,planks],
		"Direct build demand (includes reservations): %d Dirt, %d Dressed Stone" % [counts.get(World.Block.DIRT,0),counts.get(World.Block.STONE,0)]])
	if logistics != null:
		lines.append("Main stock available: %d Dirt, %d Dressed Stone, %d Wood, %d Planks" % [logistics.available_units(World.Block.DIRT),logistics.available_units(Resources.DRESSED_STONE),logistics.available_units(Resources.WOOD),logistics.available_units(Resources.PLANKS)])
		lines.append("Wood delivery may also use receiving satellites with a complete recipe.")
	for reason in reasons: lines.append("%d × %s" % [int(reasons[reason]),reason])
	return "\n".join(lines)

# A read-only status for the Inspect tool; this does not run pathfinding.
func order_status(p: Vector3i) -> String:
	if not orders.has(p): return ""
	if paused_orders.has(p): return "Paused"
	if _mining_conflict(p,int(orders[p])): return "Waiting: conflicting mining order"
	if _lower_area_pending(p): return "Waiting for lower construction layer"
	if not _prerequisites_met(p): return "Waiting for supporting block"
	if not _valid_site(p): return "Blocked: site or support changed"
	if _job_occupied(p,int(orders[p])): return "Waiting for colonist to clear site"
	if escape_requests.values().has(p): return "Waiting for safe exit clearance"
	if reservations.has(p): return "Builder assigned"
	if scaffold_cells.has(p): return "Temporary access step • waiting for Builder"
	if scaffold_target == p and not scaffold_abandoned: return "Preparing temporary access staircase"
	if logistics == null: return "Waiting for logistics"
	if is_wood_job(int(orders[p])):
		if delivered_wood.has(p): return "%s delivered; waiting for Builder or accessible route" % Resources.display_name(int(delivered_material.get(p,Resources.WOOD)))
		if logistics.blueprint_reservations.has(p): return "Hauler assigned to deliver building materials"
		if not logistics.has_blueprint_recipe(): return "Waiting for 2 Wood or 4 Planks in stockpile"
		return "Waiting for Hauler or accessible route"
	var item := stock_item(int(orders[p]))
	if logistics.available_units(item) < 1: return "Waiting for 1 %s in stockpile" % Resources.display_name(item)
	return "Waiting for Builder or accessible route"

func designate(p: Vector3i, block: int, wait_for_clearance: bool = false, area_group: int = 0) -> bool:
	if not placement_issue(p,block,wait_for_clearance).is_empty(): return false
	orders[p] = block
	if area_group > 0 and block not in [DOOR_JOB,BED_JOB]: area_groups[p] = area_group
	return true

# Queue an upper block only over an already queued, vertically adjacent block.
# It remains pending until that support physically exists.
func designate_above(p: Vector3i, block: int, support: Vector3i, wait_for_clearance: bool = false, area_group: int = 0) -> bool:
	if terrain == null or support != p + Vector3i.DOWN or not orders.has(support): return false
	if block not in [World.Block.DIRT,World.Block.STONE,World.Block.OAK_PLANK]: return false
	if orders.has(p) or orders.size() >= MAX_ORDERS or p.y <= 0 or p.y >= World.HEIGHT-2: return false
	if logistics != null and logistics.storage_occupies(p): return false
	for other in orders:
		if p in job_footprint(other,int(orders[other])): return false
	if terrain.furniture_cells.has(p) or terrain.block_at(p) != World.Block.AIR: return false
	if (_occupied(p) and not wait_for_clearance) or (woodcut != null and woodcut.tree_exists(p)) or _mining_conflict(p,block): return false
	orders[p] = block
	prerequisites[p] = [support]
	if area_group > 0: area_groups[p] = area_group
	return true

# Deposit requires an actual Hauler holding exactly the recipe beside the site.
# This API is not dispatched by the simulation until transport is integrated.
func accept_wood_delivery(c, p: Vector3i) -> bool:
	if logistics == null or not orders.has(p) or not is_wood_job(int(orders[p])) or delivered_wood.has(p): return false
	if c.job_role != "Hauler" or c.health <= 0.0 or not _valid_site(p) or _job_occupied(p,int(orders[p])): return false
	if not Nav.standable(terrain,c.position) or not can_reach_site(c.position,p,int(orders[p])): return false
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

# Cancel the transitive dependents of a removed, still-unbuilt support.
# Successful completion must NOT cancel dependents of a now-solid block.
func cancel(p: Vector3i) -> bool:
	if not orders.has(p): return false
	var removal: Array[Vector3i] = [p]
	var seen := {p:true}
	var cursor := 0
	while cursor < removal.size() and cursor < MAX_ORDERS:
		var support: Vector3i = removal[cursor]
		cursor += 1
		if terrain != null and terrain.block_at(support) not in [World.Block.AIR,World.Block.WATER]: continue
		for child in prerequisites:
			if orders.has(child) and not seen.has(child) and support in prerequisites[child]:
				seen[child] = true
				removal.append(child)
	for target in removal:
		if delivered_wood.has(target) and logistics == null: return false
	for target in removal:
		if scaffold_cells.has(target):
			scaffold_abandoned = true
			if scaffold_target != null: scaffold_suppressed[scaffold_target] = true
		_remove_order(target)
	return true

func _remove_order(p: Vector3i) -> void:
	if reservations.has(p): release(int(reservations[p]))
	if logistics != null: logistics.cancel_blueprint(p)
	if delivered_wood.has(p):
		_refund_material(p)
		delivered_wood.erase(p)
		delivered_material.erase(p)
	wood_progress.erase(p)
	prerequisites.erase(p)
	area_groups.erase(p)
	paused_orders.erase(p)
	priority_orders.erase(p)
	scaffold_suppressed.erase(p)
	orders.erase(p)
	for worker_id in escape_requests.keys():
		if escape_requests[worker_id] == p: escape_requests.erase(worker_id)
	cancelled.emit(p)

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

func set_order_state(keys: Array,mode: String) -> int:
	var selected := {}
	for key in keys: selected[key] = true
	var changed := 0
	for p in orders.keys():
		if not selected.has(Vector2i(p.x,p.z)): continue
		match mode:
			"pause":
				paused_orders[p] = true
				for worker_id in escape_requests.keys():
					if escape_requests[worker_id] == p: escape_requests.erase(worker_id)
				if reservations.has(p): release(int(reservations[p]))
				if logistics != null: logistics.cancel_blueprint(p)
			"resume": paused_orders.erase(p)
			"high": priority_orders[p] = true
			"normal": priority_orders.erase(p)
			_: continue
		changed += 1
	if changed > 0: scan_cursor = 0
	return changed

func ordered_sites() -> Array:
	var keys := orders.keys()
	var insertion := {}
	var group_order := {}
	for index in keys.size():
		var p: Vector3i = keys[index]
		insertion[p] = index
		var group := int(area_groups.get(p,0))
		if group > 0 and not group_order.has(group): group_order[group] = index
	keys.sort_custom(func(a: Vector3i,b: Vector3i) -> bool:
		if priority_orders.has(a) != priority_orders.has(b): return priority_orders.has(a)
		var ga := int(area_groups.get(a,0))
		var gb := int(area_groups.get(b,0))
		var ra := int(group_order.get(ga,insertion[a]))
		var rb := int(group_order.get(gb,insertion[b]))
		if ra != rb: return ra < rb
		if a.y != b.y: return a.y < b.y
		if a.z != b.z: return a.z < b.z
		# Alternate row direction so a flat build grows along a continuous front.
		return a.x < b.x if posmod(a.z,2) == 0 else a.x > b.x)
	return keys

func reserve(c) -> bool:
	if terrain == null or logistics == null or assignments.has(c.id) or not c.can_work("build") or not Nav.standable(terrain,c.position): return false
	var keys := ordered_sites()
	var checked := mini(keys.size(),MAX_SCAN)
	var window: Array[Vector3i] = []
	for offset in checked:
		var p: Vector3i = keys[(scan_cursor+offset)%keys.size()]
		if c.allows_work_at(p) and c.can_retry_work("build",p,terrain.edit_revision): window.append(p)
	# Preserve wood/furniture blueprint staging order. Rank ordinary terrain
	# jobs within the same bounded search window, not across the entire map.
	if not window.any(func(p: Vector3i) -> bool: return area_groups.has(p) or is_wood_job(int(orders[p]))):
		window.sort_custom(func(a: Vector3i,b: Vector3i) -> bool:
			if priority_orders.has(a) != priority_orders.has(b): return priority_orders.has(a)
			return Nav.heuristic(c.position,a)+absi(c.position.y-a.y) < Nav.heuristic(c.position,b)+absi(c.position.y-b.y))
	for p in window:
		var block := int(orders[p])
		var ready: bool = int(delivered_wood.get(p,0)) == WOOD_COST if is_wood_job(block) else logistics.available_units(stock_item(block)) >= 1
		if not ready or reservations.has(p) or not _valid_site(p) or _job_occupied(p,block):
			continue
		var work := work_route(c.position,p,block,c.id)
		if work.is_empty(): continue
		var best_stand: Vector3i = work["stand"]
		var best_route: Array[Vector3i] = work["route"]
		if is_direct_job(block) and not logistics.reserve_stock(c.id,stock_item(block),1): continue
		reservations[p] = c.id
		assignments[c.id] = p
		work_positions[c.id] = best_stand
		c.work_progress = float(wood_progress.get(p,0.0)) if is_wood_job(block) else 0.0
		c.route = best_route
		c.actions.clear()
		scan_cursor = 0 if area_groups.has(p) else (scan_cursor+checked)%keys.size()
		return true
	if not keys.is_empty(): scan_cursor = (scan_cursor+checked)%keys.size()
	return false

# Before a terrain placement closes an opening, prove nearby workers
# can still leave. Existing isolated workers are not a reason to reject
# unrelated work. Workers may jump onto the newly placed block.
func _would_close_exit(p: Vector3i,block: int) -> bool:
	# Doors are initially open, but beds block movement without supporting
	# a worker above them. Project both bed cells before committing materials.
	if block == DOOR_JOB: return false
	var filled := {}
	for cell in job_footprint(p,block): filled[cell] = block != BED_JOB
	var blocked := false
	for worker in workers:
		if worker.health <= 0.0: continue
		var cell: Vector3i = worker.position
		if Nav.heuristic(cell,p) >= 4 or absi(cell.y-p.y) > 3: continue
		if not Nav.standable(terrain,cell): continue
		var after := Nav.local_escape(terrain,cell,p,filled)
		if not bool(after.get("sealed",false)): continue
		var before := Nav.local_escape(terrain,cell,p)
		if bool(before.get("sealed",false)) or not before.has("step"): continue
		escape_requests[worker.id] = p
		blocked = true
	return blocked

func complete(c) -> bool:
	if not assignments.has(c.id) or terrain == null or logistics == null: return false
	if not c.can_work("build"):
		release(c.id)
		return false
	var p: Vector3i = assignments[c.id]
	if not orders.has(p):
		release(c.id)
		return false
	var occupied_by_terrain := _footprint_replaced(p,int(orders[p]))
	if occupied_by_terrain:
		# A permanently replaced target refunds its delivered materials.
		if not cancel(p): release(c.id)
		return false
	if not _valid_site(p):
		# Support, occupancy and mining conflicts may be temporary.
		release(c.id)
		return false
	var block := int(orders[p])
	if c.position != work_positions[c.id] or not Nav.standable(terrain,c.position) or _job_occupied(p,block) or not can_reach_site(c.position,p,block):
		release(c.id)
		return false
	if _would_close_exit(p,block):
		release(c.id)
		return false
	# A completed wall must not bury a cancelled delivery or mined resource.
	var drop_moves = logistics.plan_build_drop_clearance(job_footprint(p,block),c.position)
	if drop_moves == null:
		release(c.id)
		return false
	# Simulation is single-threaded. Consume only the assigned claim; refund if
	# the terrain write unexpectedly fails. No callbacks occur between these operations.
	var spent_item := stock_item(block)
	var spent_count := 1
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
		spent_item = int(delivered_material.get(p,Resources.WOOD))
		spent_count = material_cost(spent_item)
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
	if scaffold_cells.has(p): scaffold_cells[p] = true
	_remove_order(p)
	material_spent.emit(spent_item,spent_count)
	built.emit(p,block)
	return true

# Only after ordinary job selection fails. Candidate geometry uses a
# reachable flat approach, at most three rises and six real Dirt blocks.
# All cells and their headroom are checked before enqueueing any order.
func try_scaffold(c) -> bool:
	if terrain == null or logistics == null or mining == null or scaffold_target != null or not c.can_work("build") or not Nav.standable(terrain,c.position): return false
	if logistics.available_units(World.Block.DIRT) < 1: return false
	var keys := ordered_sites()
	if keys.is_empty(): return false
	for offset in mini(keys.size(),MAX_SCAN):
		var index := (scaffold_scan_cursor+offset)%keys.size()
		var target: Vector3i = keys[index]
		var block := int(orders[target])
		if is_wood_job(block) and not delivered_wood.has(target): continue
		if is_direct_job(block) and logistics.available_units(stock_item(block)) < 1: continue
		if scaffold_suppressed.has(target) or not c.allows_work_at(target) or reservations.has(target) or not _valid_site(target) or _job_occupied(target,block): continue
		if block in [DOOR_JOB,BED_JOB] or target.y-c.position.y <= BUILD_REACH_VERTICAL or target.y-c.position.y > BUILD_REACH_VERTICAL+MAX_SCAFFOLD_STEPS: continue
		if not work_route(c.position,target,block,c.id).is_empty(): continue
		# Prefer the highest bounded approach with a two-cell reach corridor;
		# a supported pillar may obstruct a closer, lower work stand.
		for direction in OFFSETS:
			var rises := MAX_SCAFFOLD_STEPS
			var entry: Vector3i = Vector3i(target.x,c.position.y,target.z)+direction*(rises+2)
			if not Nav.standable(terrain,entry) or _stand_occupied(entry,c.id): continue
			if c.position != entry and Nav.route(terrain,c.position,entry).is_empty(): continue
			var cells: Array[Vector3i] = []
			var valid := true
			for step in range(1,rises+1):
				var foot: Vector3i = entry-direction*step
				if not Nav.standable(terrain,foot): valid = false; break
				var key := Vector2i(foot.x,foot.z)
				if mining.manual_bottoms.has(key) or mining.excavation_columns.has(key): valid = false; break
				# No occupied cells, future building footprint, tree or
				# overhead obstruction in the whole planned stair volume.
				for dy in range(step+3):
					var p: Vector3i = foot+Vector3i.UP*dy
					if p.y >= World.HEIGHT-2 or terrain.block_at(p) != World.Block.AIR or terrain.furniture_cells.has(p) or _occupied(p) or _mining_cell_pending(p) or (logistics != null and logistics.storage_occupies(p)) or (woodcut != null and woodcut.tree_exists(p)):
						valid = false
						break
					for other in orders:
						if p in job_footprint(other,int(orders[other])): valid = false; break
					if not valid: break
					if dy < step: cells.append(p)
				if not valid: break
			if not valid or cells.is_empty() or cells.size() > MAX_SCAFFOLD_CELLS or orders.size()+cells.size() > MAX_ORDERS or logistics.available_units(World.Block.DIRT) < cells.size()+(1 if stock_item(block) == World.Block.DIRT else 0): continue
			# At the top, the target must be within the existing reach
			# envelope. Verify the current corridor is unobstructed.
			var stand: Vector3i = entry-direction*rises+Vector3i.UP*rises
			if not can_reach_site(stand,target,block): continue
			scaffold_target = target
			scaffold_entry = entry
			scaffold_abandoned = false
			for p in cells:
				orders[p] = World.Block.DIRT
				scaffold_cells[p] = false
				priority_orders[p] = true
				if scaffold_cells.has(p+Vector3i.DOWN): prerequisites[p] = [p+Vector3i.DOWN]
			scaffold_scan_cursor = (index+1)%keys.size()
			scaffold_queued.emit(cells)
			return true
	scaffold_scan_cursor = (scaffold_scan_cursor+mini(keys.size(),MAX_SCAN))%keys.size()
	return false

func scaffold_finished() -> bool:
	return scaffold_target != null and (scaffold_abandoned or not orders.has(scaffold_target))

# Do not auto-demolish while a nearby worker is elevated, while another
# order can use the support, or when a solid/furniture block sits above.
# Uncertain cases keep the paid-for access steps rather than risk trapping.
func scaffold_removal_safe(p: Vector3i) -> bool:
	if not scaffold_finished() or not bool(scaffold_cells.get(p,false)) or terrain == null: return false
	if terrain.block_at(p) != World.Block.DIRT or terrain.block_at(p+Vector3i.UP) != World.Block.AIR or terrain.furniture_support(p): return false
	for direction in OFFSETS:
		if terrain.block_at(p+direction) == World.Block.OAK_PLANK: return false
	for site in orders:
		for cell in job_footprint(site,int(orders[site])):
			if cell == p+Vector3i.UP or cell in [p+Vector3i.LEFT,p+Vector3i.RIGHT,p+Vector3i.FORWARD,p+Vector3i.BACK]: return false
	for worker in workers:
		if worker.health <= 0.0: continue
		var cell: Vector3i = worker.position
		if cell.y > scaffold_entry.y and Nav.heuristic(cell,p) <= SCAFFOLD_CLEAR_RADIUS: return false
	return true

func tick_scaffold() -> void:
	for p in scaffold_suppressed.keys():
		if not orders.has(p): scaffold_suppressed.erase(p)
	if scaffold_target == null or terrain == null or mining == null: return
	for p in scaffold_cells.keys():
		if bool(scaffold_cells[p]):
			if terrain.block_at(p) != World.Block.DIRT:
				# A queued automatic cleanup must never turn into an ordinary
				# mining order against a replacement block.
				if mining.scaffold_cleanup.has(p): mining.cancel(p)
				scaffold_cells.erase(p)
				mining.scaffold_cleanup.erase(p)
				if not scaffold_finished(): scaffold_abandoned = true
		elif not orders.has(p):
			scaffold_cells.erase(p)
			scaffold_abandoned = true
	if not scaffold_finished(): return
	if scaffold_abandoned and orders.has(scaffold_target): scaffold_suppressed[scaffold_target] = true
	# Cancel only generated unbuilt orders; never cancel the player's target.
	for p in scaffold_cells.keys():
		if not bool(scaffold_cells[p]):
			if orders.has(p): _remove_order(p)
			scaffold_cells.erase(p)
	if scaffold_cells.is_empty():
		scaffold_target = null
		scaffold_abandoned = false
		return
	# A single top-down cleanup job; regular mining yields exactly one dirt.
	var top_cells := scaffold_cells.keys()
	top_cells.sort_custom(func(a: Vector3i,b: Vector3i) -> bool: return a.y > b.y)
	for p in top_cells:
		if mining.scaffold_cleanup.has(p):
			if mining.designations.has(p): return
			mining.scaffold_cleanup.erase(p)
		if not scaffold_removal_safe(p): continue
		mining.scaffold_cleanup[p] = true
		if mining.designate(p):
			scaffold_cleanup_queued.emit(p)
			return
		mining.scaffold_cleanup.erase(p)

# Called synchronously for a real mined temporary block, so a save between
# fixed ticks cannot retain stale ownership of removed terrain.
func forget_scaffold_cell(p: Vector3i) -> void:
	if not scaffold_cells.has(p): return
	if not scaffold_finished(): scaffold_abandoned = true
	scaffold_cells.erase(p)
	if mining != null: mining.scaffold_cleanup.erase(p)

func scaffold_snapshot() -> Dictionary:
	if scaffold_target == null: return {}
	var target: Vector3i = scaffold_target
	var rows: Array = []
	for p in scaffold_cells:
		if bool(scaffold_cells[p]) and terrain.block_at(p) != World.Block.DIRT: continue
		if not bool(scaffold_cells[p]) and not orders.has(p): continue
		rows.append([p.x,p.y,p.z,bool(scaffold_cells[p]),mining != null and mining.scaffold_cleanup.has(p)])
	if rows.is_empty(): return {}
	return {"target":[target.x,target.y,target.z],"entry":[scaffold_entry.x,scaffold_entry.y,scaffold_entry.z],"cells":rows,"abandoned":scaffold_abandoned}

static func _saved_cell(row: Variant) -> Variant:
	if not row is Array or row.size() != 3: return null
	for v in row:
		if not (v is int or v is float) or not is_finite(float(v)) or floor(float(v)) != float(v) or absf(float(v)) > 1000000.0: return null
	if int(row[1]) <= 0 or int(row[1]) >= World.HEIGHT-2: return null
	return Vector3i(int(row[0]),int(row[1]),int(row[2]))

func restore_scaffold(data: Variant) -> void:
	if not data is Dictionary or terrain == null or mining == null: return
	var target = _saved_cell(data.get("target"))
	var entry = _saved_cell(data.get("entry"))
	var rows = data.get("cells",[])
	if target == null or entry == null or not rows is Array or rows.is_empty() or rows.size() > MAX_SCAFFOLD_CELLS: return
	var cells := {}
	var cleanup := {}
	for row in rows:
		if not row is Array or row.size() != 5 or not row[3] is bool or not row[4] is bool: return
		var p = _saved_cell(row.slice(0,3))
		if p == null or p == target or cells.has(p) or Nav.heuristic(p,entry) > MAX_SCAFFOLD_STEPS or p.y < entry.y or p.y >= entry.y+MAX_SCAFFOLD_STEPS: return
		if row[3]:
			if terrain.block_at(p) != World.Block.DIRT or not terrain.edits.has(p): return
		elif orders.get(p) != World.Block.DIRT: return
		cells[p] = row[3]
		if row[4] and row[3]: cleanup[p] = true
	scaffold_target = target
	scaffold_entry = entry
	scaffold_cells = cells
	scaffold_abandoned = bool(data.get("abandoned",false))
	for p in cleanup: mining.scaffold_cleanup[p] = true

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
	var groups: Array = []
	for p in area_groups:
		if orders.has(p): groups.append([p.x,p.y,p.z,int(area_groups[p])])
	var controls: Array = []
	for p in orders:
		if paused_orders.has(p) or priority_orders.has(p): controls.append([p.x,p.y,p.z,paused_orders.has(p),priority_orders.has(p)])
	var suppressed: Array = []
	for p in scaffold_suppressed:
		if orders.has(p): suppressed.append([p.x,p.y,p.z])
	# Abandonment can be saved before the next cleanup tick.
	if scaffold_abandoned and scaffold_target != null and orders.has(scaffold_target):
		var target: Vector3i = scaffold_target
		var row := [target.x,target.y,target.z]
		if not suppressed.has(row): suppressed.append(row)
	return {"orders":rows,"prerequisites":gates,"area_groups":groups,"controls":controls,"scaffold":scaffold_snapshot(),"scaffold_suppressed":suppressed}

func restore(data: Dictionary) -> void:
	reset(false)
	var rows = data.get("orders",[])
	if not rows is Array: return
	var restored_footprints := {}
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
		# A duplicate anchor is not a second independent material deposit.
		if orders.has(p): continue
		var overlap := false
		for cell in job_footprint(p,block):
			if restored_footprints.has(cell): overlap = true
		if terrain != null and p.y > 0 and p.y < World.HEIGHT-2 and not _footprint_replaced(p,block) and not overlap:
			orders[p] = block
			for cell in job_footprint(p,block): restored_footprints[cell] = true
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

	var groups = data.get("area_groups",[])
	if not groups is Array: return
	# Remap arbitrary saved IDs to bounded fresh IDs; no numeric overflow.
	var restored_ids := {}
	for row in groups:
		if not row is Array or row.size() != 4: continue
		var valid := true
		for value in row:
			if not (value is int or value is float) or not is_finite(float(value)) or float(value) != floor(float(value)): valid = false
		if not valid: continue
		var p := Vector3i(int(row[0]),int(row[1]),int(row[2]))
		if not orders.has(p) or area_groups.has(p) or int(row[3]) <= 0 or int(orders[p]) in [DOOR_JOB,BED_JOB]: continue
		var saved_id := int(row[3])
		if not restored_ids.has(saved_id): restored_ids[saved_id] = begin_area()
		area_groups[p] = restored_ids[saved_id]

	var controls = data.get("controls",[])
	if controls is Array:
		for row in controls:
			if not row is Array or row.size() != 5: continue
			var valid := true
			for i in range(3):
				if not (row[i] is int or row[i] is float) or not is_finite(float(row[i])) or float(row[i]) != floor(float(row[i])): valid = false
			if not valid or not row[3] is bool or not row[4] is bool: continue
			var p := Vector3i(int(row[0]),int(row[1]),int(row[2]))
			if not orders.has(p): continue
			if row[3]: paused_orders[p] = true
			if row[4]: priority_orders[p] = true

	restore_scaffold(data.get("scaffold",{}))
	var suppressed = data.get("scaffold_suppressed",[])
	if suppressed is Array:
		for i in mini(suppressed.size(),MAX_ORDERS):
			var target = _saved_cell(suppressed[i])
			if target != null and orders.has(target):
				scaffold_suppressed[target] = true
