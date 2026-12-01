extends RefCounted
## Deterministic colony resources: recoverable drops, hauling reservations and depot stock.
## Stores block-type item counts; no cloud, physics pickup nodes or unbounded job scans.
const World = preload("res://world/voxel_world.gd")
const Nav = preload("res://colony/navigation.gd")
const Colonist = preload("res://colony/colonist_state.gd")
const MiningJobs = preload("res://colony/mining_jobs.gd")
const Resources = preload("res://colony/resource_types.gd")

const MAX_DROPS_SCAN := 8
const MAX_BLUEPRINT_BATCH := 2
const DEFAULT_CAPACITY := 1024
const CAPACITY_STEP := 512
const MAX_CAPACITY := 1048576
const MAX_DROPS := MiningJobs.MAX_DROPS
const PICKUP_OFFSETS := [
 Vector3i.ZERO, # cancelled deliveries can drop goods at a walkable foot cell
 Vector3i.UP, Vector3i.LEFT + Vector3i.UP, Vector3i.RIGHT + Vector3i.UP,
 Vector3i.FORWARD + Vector3i.UP, Vector3i.BACK + Vector3i.UP,
 Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK
]

signal delivered(block: int, count: int)

var terrain: World
var mining: MiningJobs
var builder_ref: WeakRef # avoid RefCounted ownership cycle
var blueprint_assignments: Dictionary = {} # worker ID -> current target
var blueprint_queues: Dictionary = {} # worker ID -> nearby reserved targets
var blueprint_reservations: Dictionary = {} # target -> worker ID
var blueprint_scan_cursor := 0
var depot := Vector3i.ZERO
var capacity := DEFAULT_CAPACITY
var accepted_item := 0 # 0 = all; changes affect new claims, not stored/in-flight items
var delivery_claims: Dictionary = {} # worker ID -> {block, count}
var inventory: Dictionary = {} # block ID -> number of stored units, including reserved units
var stock_claims: Dictionary = {} # worker ID -> {block, count}; transient construction claims
var reservations: Dictionary = {} # drop cell -> assigned colonist ID
var assignments: Dictionary = {} # colonist ID -> drop cell
var carried: Dictionary = {} # colonist ID -> {block, count}
var scan_cursor := 0

func reset(spawn: Vector3i) -> void:
 depot = spawn
 blueprint_assignments.clear()
 blueprint_queues.clear()
 blueprint_reservations.clear()
 blueprint_scan_cursor = 0
 inventory.clear()
 capacity = DEFAULT_CAPACITY
 accepted_item = 0
 delivery_claims.clear()
 stock_claims.clear()
 reservations.clear()
 assignments.clear()
 carried.clear()
 scan_cursor = 0

# Stockpile cell is always traversable; inventory stays in place on relocation.
func set_depot(p: Vector3i) -> bool:
 if terrain == null or not Nav.standable(terrain,p):
  return false
 depot = p
 return true

# Generic item drop API for mining and woodcutting; never silently overwrite
# another resource type at the same position.
func add_drop(p: Vector3i, item_id: int, amount: int) -> bool:
 if mining == null or terrain == null or not Resources.is_valid(item_id) or amount <= 0:
  return false
 if p.y < 0 or p.y >= World.HEIGHT:
  return false
 return mining.add_drop(p,item_id,amount)

func stored_units() -> int:
 var result := 0
 for block in inventory:
  result += int(inventory[block])
 return result

# Claims never remove stock. Pending jobs are saved, active claims are rebuilt
# after load because worker routes/positions are not persisted.
func reserved_units(block: int) -> int:
 var total := 0
 for claim in stock_claims.values():
  if int(claim["block"]) == block:
   total += int(claim["count"])
 return total

func available_units(block: int) -> int:
 return maxi(0,int(inventory.get(block,0))-reserved_units(block))

func reserve_stock(worker: int, block: int, count: int) -> bool:
 if stock_claims.has(worker) or not Resources.is_valid(block) or count <= 0 or available_units(block) < count:
  return false
 stock_claims[worker] = {"block":block,"count":count}
 return true

func release_stock(worker: int) -> void:
 stock_claims.erase(worker)

func consume_stock(worker: int, block: int, count: int) -> bool:
 if not stock_claims.has(worker) or count <= 0:
  return false
 var claim: Dictionary = stock_claims[worker]
 if int(claim["block"]) != block or int(claim["count"]) != count or int(inventory.get(block,0)) < reserved_units(block):
  return false
 var remaining := int(inventory[block])-count
 if remaining == 0:
  inventory.erase(block)
 else:
  inventory[block] = remaining
 release_stock(worker)
 return true

func incoming_units() -> int:
 var total := 0
 for claim in delivery_claims.values():
  total += int(claim["count"])
 return total

func free_units() -> int:
 return maxi(0,capacity-stored_units()-incoming_units())

func accepts(block: int) -> bool:
 return Resources.is_valid(block) and (accepted_item == 0 or accepted_item == block)

func set_filter(block: int) -> bool:
 if block != 0 and not Resources.is_valid(block): return false
 accepted_item = block
 return true

func expand_capacity() -> bool:
 if capacity >= MAX_CAPACITY: return false
 capacity = mini(MAX_CAPACITY,maxi(capacity,stored_units()+incoming_units())+CAPACITY_STEP)
 return true

func unhauled_units() -> int:
 var result := 0
 if mining == null:
  return 0
 for item in mining.drops.values():
  if item is Dictionary:
   result += int(item.get("count", 0))
 return result

# Count physical resources exactly once. Incoming reservations for a drop
# are not another item; carried stacks have already left the drop registry.
func supply_units(item: int) -> int:
 var total := int(inventory.get(item,0))
 for entry in carried.values():
  if int(entry["block"]) == item: total += int(entry["count"])
 if mining != null:
  for entry in mining.drops.values():
   if int(entry["block"]) == item: total += int(entry["count"])
 return total

func has_job(worker: int) -> bool:
 return assignments.has(worker) or carried.has(worker) or blueprint_assignments.has(worker)

func _occupied(p: Vector3i, worker_id: int) -> bool:
 if mining == null: return false
 for worker in mining.workers:
  if worker.id != worker_id and worker.health > 0.0 and worker.position == p:
   return true
 return false

func release(worker: int, position: Vector3i) -> void:
 if blueprint_assignments.has(worker):
  for site in blueprint_queues.get(worker,[]):
   if int(blueprint_reservations.get(site,0)) == worker: blueprint_reservations.erase(site)
  var site: Vector3i = blueprint_assignments[worker]
  if int(blueprint_reservations.get(site,0)) == worker: blueprint_reservations.erase(site)
  blueprint_assignments.erase(worker)
  blueprint_queues.erase(worker)
  release_stock(worker)
 if assignments.has(worker):
  var drop: Vector3i = assignments[worker]
  reservations.erase(drop)
  assignments.erase(worker)
 if carried.has(worker):
  var item: Dictionary = carried[worker]
  if mining != null and mining.add_drop(position,int(item["block"]),int(item["count"])):
   carried.erase(worker)
 if not carried.has(worker): delivery_claims.erase(worker)

# Plan a local relocation before construction fills a drop's cell. Keep the
# original entries untouched until the terrain write succeeds.
func plan_build_drop_clearance(footprint: Array[Vector3i], stand: Vector3i) -> Variant:
 var moves: Dictionary = {}
 if mining == null: return moves
 var planned: Dictionary = {}
 var candidates: Array[Vector3i] = [stand]
 for direction in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
  for dy in [0,1,-1]:
   candidates.append(stand+direction+Vector3i.UP*dy)
 for source in footprint:
  if not mining.drops.has(source): continue
  var entry: Dictionary = mining.drops[source]
  var found := false
  for target in candidates:
   if target in footprint or not Nav.standable(terrain,target): continue
   var existing: Dictionary = planned.get(target,mining.drops.get(target,{}))
   if not existing.is_empty() and int(existing["block"]) != int(entry["block"]): continue
   planned[target] = {"block":int(entry["block"]),"count":int(existing.get("count",0))+int(entry["count"])}
   moves[source] = target
   found = true
   break
  if not found: return null
 return moves

func apply_build_drop_clearance(moves: Dictionary) -> void:
 if mining == null: return
 for source in moves:
  var target: Vector3i = moves[source]
  var entry: Dictionary = mining.drops[source]
  var existing: Dictionary = mining.drops.get(target,{"block":entry["block"],"count":0})
  existing["count"] = int(existing["count"])+int(entry["count"])
  mining.drops[target] = existing
  mining.drops.erase(source)
  # An outstanding pickup of the old cell will revalidate and release on
  # arrival. Never move its claim to another stack or duplicate resources.

func _add_drop(p: Vector3i, block: int, amount: int) -> void:
 if mining == null or amount <= 0:
  return
 if not mining.add_drop(p,block,amount):
  # Preserve legacy saved resources if a malformed save overfills the drop registry.
  inventory[block] = int(inventory.get(block,0)) + amount

func cancel_blueprint(site: Vector3i) -> void:
 if not blueprint_reservations.has(site): return
 var worker_id: int = blueprint_reservations[site]
 for c in mining.workers:
  if c.id == worker_id:
   release(worker_id,c.position)
   c.route.clear()
   return
 # Worker missing: preserve any carried material via normal drop recovery.
 release(worker_id,depot)

func _blueprint_route(start: Vector3i, site: Vector3i, worker_id: int) -> Array[Vector3i]:
 var builder = builder_ref.get_ref() if builder_ref != null else null
 var empty: Array[Vector3i] = []
 if builder == null or not builder.orders.has(site): return empty
 var work: Dictionary = builder.work_route(start,site,int(builder.orders[site]),worker_id,false)
 if work.is_empty(): return empty
 var route: Array[Vector3i] = work["route"]
 # Existing callers distinguish already-in-range from no route with [start].
 if route.is_empty(): route.append(start)
 return route

func reserve_blueprint(c: Colonist) -> bool:
 var builder = builder_ref.get_ref() if builder_ref != null else null
 if builder == null or terrain == null or has_job(c.id) or not Nav.standable(terrain,c.position): return false
 # Prefer processed stock, but use raw Wood if a complete plank recipe is unavailable.
 var material := Resources.PLANKS if available_units(Resources.PLANKS) >= builder.PLANK_COST else Resources.WOOD
 var cost: int = builder.material_cost(material)
 var limit: int = mini(MAX_BLUEPRINT_BATCH,floori(float(available_units(material))/float(cost)))
 if limit <= 0: return false
 var keys: Array = builder.ordered_sites()
 var checked := 0
 var chosen: Array[Vector3i] = []
 var depot_path: Array[Vector3i] = []
 if not _near_depot(c.position): depot_path = _depot_route(c.position,c.id)
 if depot_path.is_empty() and not _near_depot(c.position): return false
 var depot_stand: Vector3i = c.position if depot_path.is_empty() else depot_path[-1]
 for offset in mini(keys.size(),builder.MAX_SCAN):
  var p: Vector3i = keys[(blueprint_scan_cursor + offset) % keys.size()]
  checked += 1
  if not c.allows_work_at(p): continue
  if not builder.is_wood_job(int(builder.orders[p])) or builder.delivered_wood.has(p) or blueprint_reservations.has(p) or not builder._valid_site(p) or builder._job_occupied(p,int(builder.orders[p])): continue
  if not chosen.is_empty() and (absi(p.x-chosen[0].x)+absi(p.y-chosen[0].y)+absi(p.z-chosen[0].z) > 4): continue
  if _blueprint_route(depot_stand,p,c.id).is_empty(): continue
  chosen.append(p)
  if chosen.size() >= limit: break
 if not keys.is_empty(): blueprint_scan_cursor = (blueprint_scan_cursor + checked) % keys.size()
 if chosen.is_empty() or not reserve_stock(c.id,material,cost*chosen.size()): return false
 for p in chosen: blueprint_reservations[p] = c.id
 blueprint_assignments[c.id] = chosen[0]
 blueprint_queues[c.id] = chosen
 c.route = depot_path
 c.actions.clear()
 c.activity = "Getting wood for building" if material == Resources.WOOD else "Getting planks for building"
 return true
func _progress_blueprint(c: Colonist) -> bool:
 var builder = builder_ref.get_ref() if builder_ref != null else null
 var p: Vector3i = blueprint_assignments[c.id]
 if builder == null or not builder.orders.has(p) or not builder.is_wood_job(int(builder.orders[p])) or builder.delivered_wood.has(p) or not builder._valid_site(p):
  release(c.id,c.position)
  return false
 if not carried.has(c.id):
  if not _near_depot(c.position):
   c.route = _depot_route(c.position,c.id)
   if c.route.is_empty(): release(c.id,c.position)
   return not c.route.is_empty()
  var claim: Dictionary = stock_claims.get(c.id,{})
  var material := int(claim.get("block",0))
  if material not in [Resources.WOOD,Resources.PLANKS]:
   release(c.id,c.position)
   return false
  var count: int = builder.material_cost(material) * blueprint_queues.get(c.id,[]).size()
  if count <= 0 or not consume_stock(c.id,material,count):
   release(c.id,c.position)
   return false
  carried[c.id] = {"block":material,"count":count}
  # Pickup and delivery are separate simulation phases, even within reach.
  var outbound := _blueprint_route(c.position,p,c.id)
  if outbound.is_empty():
   release(c.id,c.position)
   return false
  if outbound.size() != 1 or outbound[0] != c.position: c.route = outbound
  c.activity = "Carrying wood to build"
  return true
 if builder.accept_wood_delivery(c,p):
  blueprint_reservations.erase(p)
  var pending: Array = blueprint_queues.get(c.id,[])
  if not pending.is_empty() and pending[0] == p: pending.pop_front()
  if not pending.is_empty() and carried.has(c.id):
   blueprint_assignments[c.id] = pending[0]
   c.activity = "Delivered building materials"
   return true
  blueprint_assignments.erase(c.id)
  blueprint_queues.erase(c.id)
  c.activity = "Delivered building materials"
  # Furniture may have only one legal Builder stand (e.g. a bed inside a
  # two-wide room). Vacate it after the final delivery instead of idling
  # there until the next job. Use normal walking and collision guards.
  if int(builder.orders[p]) in [builder.DOOR_JOB,builder.BED_JOB] and not _near_depot(c.position):
   c.route = _depot_route(c.position,c.id)
  return true
 var route := _blueprint_route(c.position,p,c.id)
 if route.is_empty() or (route.size() == 1 and route[0] == c.position):
  release(c.id,c.position)
  return false
 c.route = route
 c.activity = "Carrying wood to build"
 return true
func reserve(c: Colonist) -> bool:
 if mining == null or terrain == null or has_job(c.id) or not Nav.standable(terrain, c.position) or free_units() <= 0:
  return false
 var checked := 0
 var best_length := 1000000
 var best_drop := Vector3i.ZERO
 var best_route: Array[Vector3i] = []
 var found := false
 var keys := mining.drops.keys()
 for index_offset in mini(keys.size(),MAX_DROPS_SCAN):
  var key = keys[(scan_cursor + index_offset) % keys.size()]
  checked += 1
  var p: Vector3i = key
  if not c.allows_work_at(p): continue
  if reservations.has(p):
   continue
  var item: Dictionary = mining.drops[p]
  if int(item.get("count", 0)) <= 0 or not accepts(int(item.get("block",0))):
   continue
  for offset in PICKUP_OFFSETS:
   var target: Vector3i = p + offset
   if not Nav.standable(terrain, target) or _occupied(target,c.id):
    continue
   var path: Array[Vector3i] = Nav.route(terrain, c.position, target)
   if target != c.position and path.is_empty():
    continue
   if path.size() < best_length:
    best_length = path.size()
    best_drop = p
    best_route = path
    found = true
   if best_length == 0:
    break
  if best_length == 0:
   break
 if not keys.is_empty():
  scan_cursor = (scan_cursor + checked) % keys.size()
 if not found:
  return false
 var chosen: Dictionary = mining.drops[best_drop]
 delivery_claims[c.id] = {"block":int(chosen["block"]),"count":mini(c.hauling_capacity(),mini(free_units(),int(chosen["count"])))}
 reservations[best_drop] = c.id
 assignments[c.id] = best_drop
 c.actions.clear()
 c.route = best_route
 c.activity = "Collecting resources"
 return true

func _near_depot(p: Vector3i) -> bool:
 return absi(p.x - depot.x) + absi(p.z - depot.z) <= 1 and absi(p.y - depot.y) <= 1

func _depot_route(start: Vector3i, worker_id: int) -> Array[Vector3i]:
 var nearest: Array[Vector3i] = []
 var best_length := 1000000
 var found := false
 for offset in [Vector3i.ZERO, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]:
  var target: Vector3i = depot + offset
  if not Nav.standable(terrain, target) or _occupied(target,worker_id):
   continue
  var path: Array[Vector3i] = Nav.route(terrain, start, target)
  if target != start and path.is_empty():
   continue
  if path.size() < best_length:
   nearest = path
   best_length = path.size()
   found = true
 if found:
  return nearest
 return []

# Source collection (renewable shoreline) becomes an ordinary transport.
# Capacity is claimed before producing the carried item, so release/save and
# delivery use exactly the same conservation paths as drop hauling.
func collect_at_source(c: Colonist, item: int, count: int) -> bool:
 if terrain == null or has_job(c.id) or not accepts(item) or count <= 0 or free_units() < count or not Nav.standable(terrain,c.position):
  return false
 var route := _depot_route(c.position,c.id)
 if route.is_empty() and not _near_depot(c.position): return false
 delivery_claims[c.id] = {"block":item,"count":count}
 carried[c.id] = {"block":item,"count":count}
 c.route = route
 c.actions.clear()
 c.activity = "Carrying resources"
 return true

func progress(c: Colonist) -> bool:
 if mining == null or terrain == null or not has_job(c.id):
  return false
 if blueprint_assignments.has(c.id):
  return _progress_blueprint(c)
 if carried.has(c.id):
  if _near_depot(c.position):
   var item: Dictionary = carried[c.id]
   var block := int(item["block"])
   var count := int(item["count"])
   # Existing incoming claims are honored even if the filter changed.
   var claim: Dictionary = delivery_claims.get(c.id,{})
   var promised := int(claim.get("block",0)) == block and int(claim.get("count",0)) == count
   if not promised and (not accepts(block) or free_units() < count):
    release(c.id,c.position)
    c.activity = "Storage full or filtered"
    return false
   inventory[block] = int(inventory.get(block, 0)) + count
   carried.erase(c.id)
   delivery_claims.erase(c.id)
   c.activity = "Delivered resources"
   delivered.emit(block, count)
   return true
  c.route = _depot_route(c.position,c.id)
  c.activity = "Carrying resources"
  return true
 var p: Vector3i = assignments[c.id]
 if not mining.drops.has(p):
  release(c.id, c.position)
  return false
 if absi(c.position.x - p.x) + absi(c.position.z - p.z) > 1 or absi(c.position.y - p.y) > 1:
  release(c.id, c.position)
  return false
 var entry: Dictionary = mining.drops[p]
 var claim: Dictionary = delivery_claims.get(c.id,{})
 var amount := mini(int(entry["count"]),int(claim.get("count",0)))
 if amount <= 0 or int(entry["block"]) != int(claim.get("block",0)):
  release(c.id,c.position)
  return false
 carried[c.id] = {"block":int(entry["block"]),"count":amount}
 delivery_claims[c.id] = carried[c.id].duplicate()
 if amount == int(entry["count"]):
  mining.drops.erase(p)
 else:
  entry["count"] = int(entry["count"])-amount
  mining.drops[p] = entry
 reservations.erase(p)
 assignments.erase(c.id)
 c.activity = "Picked up resources"
 return true

func snapshot() -> Dictionary:
 var stock: Array = []
 for block in inventory:
  stock.append([int(block), int(inventory[block])])
 var remaining: Array = []
 if mining != null:
  for p in mining.drops:
   var entry: Dictionary = mining.drops[p]
   remaining.append([p.x, p.y, p.z, int(entry["block"]), int(entry["count"])])
 # Carried resources have no restored colonist positions; recover into depot stock.
 for item in carried.values():
  var entry: Dictionary = item
  stock.append([int(entry["block"]), int(entry["count"])])
 return {"depot": [depot.x, depot.y, depot.z], "inventory": stock, "drops": remaining, "capacity":capacity, "accepted_item":accepted_item}

func _integer(value: Variant) -> bool:
 return (value is int or value is float) and float(value) == floor(float(value))

func restore(data: Dictionary) -> void:
 blueprint_assignments.clear()
 blueprint_queues.clear()
 blueprint_reservations.clear()
 blueprint_scan_cursor = 0
 inventory.clear()
 capacity = DEFAULT_CAPACITY
 accepted_item = 0
 delivery_claims.clear()
 stock_claims.clear()
 reservations.clear()
 assignments.clear()
 carried.clear()
 scan_cursor = 0
 if mining == null:
  return
 mining.drops.clear()
 var coord = data.get("depot", [])
 if coord is Array and coord.size() == 3 and _integer(coord[0]) and _integer(coord[1]) and _integer(coord[2]):
  var p := Vector3i(int(coord[0]), int(coord[1]), int(coord[2]))
  if p.y > 0 and p.y < World.HEIGHT - 1:
   depot = p
 var stock = data.get("inventory", [])
 if stock is Array:
  for entry in stock:
   if not entry is Array or entry.size() != 2:
    continue
   if not _integer(entry[0]) or not _integer(entry[1]):
    continue
   var block := int(entry[0])
   var count := int(entry[1])
   if not Resources.is_valid(block) or count <= 0:
    continue
   inventory[block] = int(inventory.get(block, 0)) + count
 var saved_capacity = data.get("capacity",DEFAULT_CAPACITY)
 if _integer(saved_capacity): capacity = clampi(int(saved_capacity),DEFAULT_CAPACITY,MAX_CAPACITY)
 var saved_filter = data.get("accepted_item",0)
 if _integer(saved_filter): set_filter(int(saved_filter))
 # Old saves and recovered carried goods are never truncated, even if over capacity.
 var rows = data.get("drops", [])
 if rows is Array:
  for entry in rows:
   if mining.drops.size() >= MAX_DROPS:
    break
   if not entry is Array or entry.size() != 5:
    continue
   var valid := true
   for value in entry:
    if not _integer(value):
     valid = false
   if not valid:
    continue
   var p := Vector3i(int(entry[0]), int(entry[1]), int(entry[2]))
   var block := int(entry[3])
   var count := int(entry[4])
   if p.y < 0 or p.y >= World.HEIGHT or not Resources.is_valid(block) or count <= 0:
    continue
   _add_drop(p, block, count)
