extends RefCounted
## Deterministic colony resources: recoverable drops, hauling reservations and depot stock.
## Stores block-type item counts; no cloud, physics pickup nodes or unbounded job scans.
const World = preload("res://world/voxel_world.gd")
const Nav = preload("res://colony/navigation.gd")
const Colonist = preload("res://colony/colonist_state.gd")
const MiningJobs = preload("res://colony/mining_jobs.gd")
const Resources = preload("res://colony/resource_types.gd")
const Balance = preload("res://colony/needs_balance.gd")

const MAX_DROPS_SCAN := 8
# Reserve one of every four successful drop assignments for queue fairness.
const PRIORITY_BURST := 3
const MAX_BLUEPRINT_BATCH := 2
const MAX_SATELLITES := 4
const SATELLITE_CAPACITY := 256
# Wide gap prevents automatic transfers from bouncing between buffers.
const BALANCE_HIGH_PERCENT := 80
const BALANCE_KEEP_PERCENT := 75
const BALANCE_TARGET_PERCENT := 50
const MAX_SATELLITE_ID := 1000000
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
signal gathered_delivered(item: int, count: int)

var terrain: World
var mining: MiningJobs
var builder_ref: WeakRef # avoid RefCounted ownership cycle
var blueprint_assignments: Dictionary = {} # worker ID -> current target
var blueprint_queues: Dictionary = {} # worker ID -> nearby reserved targets
var blueprint_reservations: Dictionary = {} # target -> worker ID
var blueprint_scan_cursor := 0
var blueprint_source_claims: Dictionary = {} # worker -> {site,block,count} before satellite pickup
var depot := Vector3i.ZERO
# Depot 0 retains the legacy main ledger. Satellite ledgers are physical
# buffers; only hauled transfers make their goods available to consumers.
var satellite_protection: Dictionary = {} # floor and body voxels
var satellites: Dictionary = {} # stable ID -> position/capacity/filter/priority/export/inventory
var next_satellite_id := 1
var transfer_sources: Dictionary = {} # worker -> satellite ID before pickup
var capacity := DEFAULT_CAPACITY
var accepted_item := 0 # 0 = all; changes affect new claims, not stored/in-flight items
var delivery_claims: Dictionary = {} # worker ID -> {block, count}
var inventory: Dictionary = {} # block ID -> number of stored units, including reserved units
var stock_claims: Dictionary = {} # worker ID -> {block, count}; transient construction claims
var reservations: Dictionary = {} # drop cell -> assigned colonist ID
var assignments: Dictionary = {} # colonist ID -> drop cell
var carried: Dictionary = {} # colonist ID -> {block, count}
var scan_cursor := 0
var priority_streak := 0

func reset(spawn: Vector3i) -> void:
 depot = spawn
 satellites.clear()
 satellite_protection.clear()
 next_satellite_id = 1
 transfer_sources.clear()
 blueprint_assignments.clear()
 blueprint_queues.clear()
 blueprint_reservations.clear()
 blueprint_source_claims.clear()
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
 priority_streak = 0

# Stockpile cell is always traversable; inventory stays in place on relocation.
func set_depot(p: Vector3i) -> bool:
 if terrain == null or not Nav.standable(terrain,p) or satellite_protection.has(p):
  return false
 depot = p
 return true

# Generic item drop API for mining and woodcutting; never silently overwrite
# another resource type at the same position.
func add_drop(p: Vector3i, item_id: int, amount: int, gathered: int = 0) -> bool:
 if mining == null or terrain == null or not Resources.is_valid(item_id) or amount <= 0:
  return false
 if p.y < 0 or p.y >= World.HEIGHT:
  return false
 return mining.add_drop(p,item_id,amount,gathered)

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

func incoming_units(site: int = 0) -> int:
 var total := 0
 for claim in delivery_claims.values():
  if int(claim.get("site",0)) == site: total += int(claim["count"])
 return total

func satellite_at(p: Vector3i) -> int:
 for id in satellites:
  if satellites[id]["position"] == p: return int(id)
 return 0

func add_satellite(p: Vector3i) -> int:
 if terrain == null or not Nav.standable(terrain,p) or p == depot or satellite_protection.has(p) or satellites.size() >= MAX_SATELLITES or next_satellite_id > MAX_SATELLITE_ID: return 0
 for cell in [p-Vector3i.UP,p,p+Vector3i.UP]:
  if cell == depot or satellite_protection.has(cell) or (mining != null and mining.designations.has(cell)): return 0
 var id := next_satellite_id
 next_satellite_id += 1
 satellites[id] = {"position":p,"capacity":SATELLITE_CAPACITY,"filter":0,"priority":0,"export":false,"export_target":0,"auto_balance":false,"inventory":{}}
 _refresh_satellite_protection()
 return id

func satellite_stored(id: int) -> int:
 var total := 0
 if satellites.has(id):
  for count in satellites[id]["inventory"].values(): total += int(count)
 return total

func satellite_free(id: int) -> int:
 if not satellites.has(id): return 0
 return maxi(0,int(satellites[id]["capacity"])-satellite_stored(id)-incoming_units(id))

func configure_satellite(id: int,filter: int,priority: int,export_enabled: bool) -> bool:
 if not satellites.has(id) or filter in [Resources.FOOD,Resources.DRINKING_WATER] or (filter != 0 and not Resources.is_valid(filter)) or priority < -1 or priority > 1: return false
 satellites[id]["filter"] = filter
 satellites[id]["priority"] = priority
 satellites[id]["export"] = export_enabled
 return true

# Only explicit one-way export routes. Receiving satellites cannot export
# simultaneously, so newly reserved goods never bounce around a cycle.
func set_export_target(id: int,target: int) -> bool:
 if not satellites.has(id) or id == target or (target != 0 and (not satellites.has(target) or bool(satellites[target]["export"]))): return false
 satellites[id]["export_target"] = target
 return true

func set_auto_balance(id: int, enabled: bool) -> bool:
 if not satellites.has(id): return false
 satellites[id]["auto_balance"] = enabled
 return true

func expand_satellite(id: int) -> bool:
 if not satellites.has(id) or int(satellites[id]["capacity"]) >= MAX_CAPACITY: return false
 satellites[id]["capacity"] = mini(MAX_CAPACITY,maxi(int(satellites[id]["capacity"]),satellite_stored(id)+incoming_units(id))+CAPACITY_STEP)
 return true

func remove_satellite(id: int) -> bool:
 if not satellites.has(id) or satellite_stored(id) > 0 or incoming_units(id) > 0 or transfer_sources.values().has(id): return false
 satellites.erase(id)
 # A deleted destination must not silently redirect an export to main.
 for row in satellites.values():
  if int(row.get("export_target",0)) == id:
   row["export_target"] = 0
   row["export"] = false
 _refresh_satellite_protection()
 return true

func _refresh_satellite_protection() -> void:
 satellite_protection.clear()
 for row in satellites.values():
  var p: Vector3i = row["position"]
  for cell in [p-Vector3i.UP,p,p+Vector3i.UP]: satellite_protection[cell] = true

func storage_occupies(p: Vector3i) -> bool:
 return p == depot or satellite_protection.has(p)

func total_stored_units() -> int:
 var total := stored_units()
 for id in satellites: total += satellite_stored(int(id))
 return total

func _site_position(id: int) -> Vector3i:
 return satellites[id]["position"] if satellites.has(id) else depot

func _site_accepts(id: int,item: int) -> bool:
 if id == 0: return accepts(item)
 if not satellites.has(id) or not Resources.is_valid(item): return false
 # Exporting buffers drain instead of accepting more drops; avoid loops.
 # Food and drinking water always use the main consumption depot.
 if bool(satellites[id]["export"]) or item in [Resources.FOOD,Resources.DRINKING_WATER]: return false
 return int(satellites[id]["filter"]) in [0,item]

func _site_free(id: int) -> int:
 return free_units() if id == 0 else satellite_free(id)

func _has_delivery_space(item: int) -> bool:
 if accepts(item) and free_units() > 0: return true
 for id in satellites:
  if _site_accepts(int(id),item) and satellite_free(int(id)) > 0: return true
 return false

func _near_site(p: Vector3i,id: int) -> bool:
 var site := _site_position(id)
 return absi(p.x-site.x)+absi(p.z-site.z) <= 1 and (p.y == site.y if id != 0 else absi(p.y-site.y) <= 1)

# A bounded site search returns both a found flag and the route: an empty
# path is a valid result when the worker is already in delivery range.
func _site_route(start: Vector3i,worker: int,id: int) -> Dictionary:
 if terrain == null or (id != 0 and (not satellites.has(id) or not Nav.standable(terrain,_site_position(id)))): return {}
 if _near_site(start,id) and Nav.standable(terrain,start): return {"route":[]}
 var site := _site_position(id)
 var best: Array[Vector3i] = []
 var length := 1000000
 for offset in [Vector3i.ZERO,Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
  var p: Vector3i = site+offset
  if Nav.heuristic(start,p) >= length: continue
  if not Nav.standable(terrain,p) or _occupied(p,worker): continue
  var path := Nav.route(terrain,start,p)
  if p != start and path.is_empty(): continue
  if path.size() < length:
   length = path.size()
   best = path
 return {} if length == 1000000 else {"route":best}

func _delivery_site(start: Vector3i,worker: int,item: int,count: int) -> Dictionary:
 var selected := {}
 var best_priority := -2
 var best_length := 1000000
 var ids := [0]
 ids.append_array(satellites.keys())
 for raw_id in ids:
  var id := int(raw_id)
  if not _site_accepts(id,item) or _site_free(id) <= 0: continue
  var priority := 0 if id == 0 else int(satellites[id]["priority"])
  if priority < best_priority: continue
  var result := _site_route(start,worker,id)
  if result.is_empty(): continue
  var length: int = result["route"].size()
  if priority > best_priority or length < best_length:
   best_priority = priority
   best_length = length
   selected = {"site":id,"count":mini(count,_site_free(id))}
 return selected

# Exports reserve source goods and destination capacity, then physically fetch.
# A buffer remains independently stored until the actual pickup.
func _transfer_reserved(id: int,item: int) -> int:
 var total := 0
 for worker in transfer_sources:
  if int(transfer_sources[worker]) != id: continue
  var claim: Dictionary = delivery_claims.get(worker,{})
  if int(claim.get("block",0)) == item: total += int(claim.get("count",0))
 for claim in blueprint_source_claims.values():
  if int(claim["site"]) == id and int(claim["block"]) == item: total += int(claim["count"])
 return total

func reserve_transfer(c: Colonist) -> bool:
 if terrain == null or has_job(c.id) or not Nav.standable(terrain,c.position): return false
 for id in satellites:
  var row: Dictionary = satellites[id]
  if not bool(row["export"]) or not c.allows_work_at(row["position"]): continue
  var destination := int(row.get("export_target",0))
  if destination == int(id) or (destination != 0 and not satellites.has(destination)): continue
  if _site_free(destination) <= 0: continue
  for item in row["inventory"]:
   if not _site_accepts(destination,int(item)): continue
   var count := mini(c.hauling_capacity(),mini(_site_free(destination),int(row["inventory"][item])-_transfer_reserved(int(id),int(item))))
   if count <= 0: continue
   var pickup := _site_route(c.position,c.id,int(id))
   if pickup.is_empty(): continue
   var path: Array = pickup["route"]
   var stand: Vector3i = c.position if path.is_empty() else path[-1]
   if _site_route(stand,c.id,destination).is_empty(): continue
   delivery_claims[c.id] = {"block":int(item),"count":count,"site":destination}
   transfer_sources[c.id] = int(id)
   c.route.assign(path)
   c.actions.clear()
   c.activity = "Collecting satellite stock"
   return true
 return false

# Project outgoing reservations as well as incoming ones. This is advisory
# only: actual stock is debited at pickup, and destination claims remain
# authoritative. Blueprint claims share the same source accounting.
func _balance_source_units(id: int) -> int:
 var count := satellite_stored(id)
 for item in satellites[id]["inventory"]:
  count -= _transfer_reserved(id,int(item))
 return maxi(0,count)

func _balance_target_room(id: int) -> int:
 var cap := capacity if id == 0 else int(satellites[id]["capacity"])
 var used := stored_units() if id == 0 else satellite_stored(id)
 var limit := floori(float(cap)*BALANCE_TARGET_PERCENT/100.0)
 return maxi(0,mini(_site_free(id),limit-used-incoming_units(id)))

# Optional idle work, below explicit exports, blueprint supply and normal
# drops. Receiving sites can send overflow without turning off collection.
# At most four sources and five destinations; route only viable candidates.
func reserve_balance(c: Colonist) -> bool:
 if terrain == null or has_job(c.id) or not Nav.standable(terrain,c.position): return false
 for raw_source in satellites:
  var source := int(raw_source)
  var row: Dictionary = satellites[source]
  if not bool(row.get("auto_balance",false)) or bool(row["export"]) or not c.allows_work_at(row["position"]): continue
  var cap := int(row["capacity"])
  var projected := _balance_source_units(source)
  if projected*100 < cap*BALANCE_HIGH_PERCENT: continue
  var excess := projected-ceili(float(cap)*BALANCE_KEEP_PERCENT/100.0)
  if excess <= 0: continue
  var pickup := _site_route(c.position,c.id,source)
  if pickup.is_empty(): continue
  var path: Array = pickup["route"]
  var stand: Vector3i = c.position if path.is_empty() else path[-1]
  var ids := [0]
  ids.append_array(satellites.keys())
  for raw_target in ids:
   var target := int(raw_target)
   if target == source: continue
   var room := _balance_target_room(target)
   if room <= 0: continue
   for item in row["inventory"]:
    if not _site_accepts(target,int(item)): continue
    var count := mini(mini(c.hauling_capacity(),excess),mini(room,int(row["inventory"][item])-_transfer_reserved(source,int(item))))
    if count <= 0: continue
    if _site_route(stand,c.id,target).is_empty(): continue
    delivery_claims[c.id] = {"block":int(item),"count":count,"site":target}
    transfer_sources[c.id] = source
    c.route.assign(path)
    c.actions.clear()
    c.activity = "Balancing stockpiles"
    return true
 return false

func _pickup_transfer(c: Colonist) -> bool:
 var id := int(transfer_sources[c.id])
 var claim: Dictionary = delivery_claims.get(c.id,{})
 if not satellites.has(id) or claim.is_empty() or not Nav.standable(terrain,_site_position(id)) or not _near_site(c.position,id):
  release(c.id,c.position)
  return false
 var stock: Dictionary = satellites[id]["inventory"]
 var item := int(claim["block"])
 var count := int(claim["count"])
 if int(stock.get(item,0)) < count:
  release(c.id,c.position)
  return false
 var remaining := int(stock[item])-count
 if remaining == 0: stock.erase(item)
 else: stock[item] = remaining
 carried[c.id] = {"block":item,"count":count}
 transfer_sources.erase(c.id)
 c.activity = "Carrying satellite stock"
 return true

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
 for row in satellites.values(): total += int(row["inventory"].get(item,0))
 for entry in carried.values():
  if int(entry["block"]) == item: total += int(entry["count"])
 if mining != null:
  for entry in mining.drops.values():
   if int(entry["block"]) == item: total += int(entry["count"])
 return total

func has_job(worker: int) -> bool:
 return assignments.has(worker) or carried.has(worker) or blueprint_assignments.has(worker) or transfer_sources.has(worker)

func _occupied(p: Vector3i, worker_id: int) -> bool:
 if mining == null: return false
 for worker in mining.workers:
  if worker.id != worker_id and worker.health > 0.0 and worker.position == p:
   return true
 return false

func release(worker: int, position: Vector3i) -> void:
 transfer_sources.erase(worker)
 blueprint_source_claims.erase(worker)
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
  if mining != null and mining.add_drop(position,int(item["block"]),int(item["count"]),int(item.get("gathered",0))):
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
  if entry.has("gathered"):
   existing["gathered"] = int(existing.get("gathered",0))+int(entry["gathered"])
  mining.drops[target] = existing
  mining.drops.erase(source)
  # An outstanding pickup of the old cell will revalidate and release on
  # arrival. Never move its claim to another stack or duplicate resources.

func _add_drop(p: Vector3i, block: int, amount: int, gathered: int = 0) -> void:
 if mining == null or amount <= 0:
  return
 if not mining.add_drop(p,block,amount,gathered):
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

func _blueprint_available(source: int,item: int) -> int:
 if source == 0: return available_units(item)
 if not satellites.has(source) or bool(satellites[source]["export"]): return 0
 return maxi(0,int(satellites[source]["inventory"].get(item,0))-_transfer_reserved(source,item))

func has_blueprint_recipe() -> bool:
 var ids := [0]
 ids.append_array(satellites.keys())
 var builder = builder_ref.get_ref() if builder_ref != null else null
 if builder == null: return false
 for raw_id in ids:
  var id := int(raw_id)
  if _blueprint_available(id,Resources.WOOD) >= builder.WOOD_COST or _blueprint_available(id,Resources.PLANKS) >= builder.PLANK_COST: return true
 return false

func reserve_blueprint(c: Colonist) -> bool:
 var builder = builder_ref.get_ref() if builder_ref != null else null
 if builder == null or terrain == null or has_job(c.id) or stock_claims.has(c.id) or not Nav.standable(terrain,c.position): return false
 # Preserve main-depot preference; fall back to receiving satellites with
 # a complete recipe and reachable source/site. At most four extra sources.
 if _reserve_blueprint_from(c,builder,0): return true
 for id in satellites:
  if _reserve_blueprint_from(c,builder,int(id)): return true
 return false

func _reserve_blueprint_from(c: Colonist,builder,source: int) -> bool:
 var material := Resources.PLANKS if _blueprint_available(source,Resources.PLANKS) >= builder.PLANK_COST else Resources.WOOD
 var cost: int = builder.material_cost(material)
 var limit: int = mini(MAX_BLUEPRINT_BATCH,floori(float(_blueprint_available(source,material))/float(cost)))
 if limit <= 0: return false
 var keys: Array = builder.ordered_sites()
 var checked := 0
 var chosen: Array[Vector3i] = []
 var depot_path: Array[Vector3i] = []
 if source == 0:
  if not _near_depot(c.position): depot_path = _depot_route(c.position,c.id)
  if depot_path.is_empty() and not _near_depot(c.position): return false
 else:
  var pickup := _site_route(c.position,c.id,source)
  if pickup.is_empty(): return false
  depot_path.assign(pickup["route"])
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
 if chosen.is_empty(): return false
 var count := cost*chosen.size()
 if source == 0:
  if not reserve_stock(c.id,material,count): return false
 else:
  if _blueprint_available(source,material) < count: return false
  blueprint_source_claims[c.id] = {"site":source,"block":material,"count":count}
 for p in chosen: blueprint_reservations[p] = c.id
 blueprint_assignments[c.id] = chosen[0]
 blueprint_queues[c.id] = chosen
 c.route = depot_path
 c.actions.clear()
 c.activity = "Getting satellite building materials" if source != 0 else ("Getting wood for building" if material == Resources.WOOD else "Getting planks for building")
 return true
func _progress_blueprint(c: Colonist) -> bool:
 var builder = builder_ref.get_ref() if builder_ref != null else null
 var p: Vector3i = blueprint_assignments[c.id]
 if builder == null or not builder.orders.has(p) or not builder.is_wood_job(int(builder.orders[p])) or builder.delivered_wood.has(p) or not builder._valid_site(p):
  release(c.id,c.position)
  return false
 if not carried.has(c.id):
  var satellite_claim: Dictionary = blueprint_source_claims.get(c.id,{})
  var source := int(satellite_claim.get("site",0))
  if source != 0:
   if not satellites.has(source) or not Nav.standable(terrain,_site_position(source)):
    release(c.id,c.position)
    return false
   if not _near_site(c.position,source):
    var pickup := _site_route(c.position,c.id,source)
    if pickup.is_empty():
     release(c.id,c.position)
     return false
    c.route.assign(pickup["route"])
    return not c.route.is_empty()
  elif not _near_depot(c.position):
   c.route = _depot_route(c.position,c.id)
   if c.route.is_empty(): release(c.id,c.position)
   return not c.route.is_empty()
  var claim: Dictionary = satellite_claim if source != 0 else stock_claims.get(c.id,{})
  var material := int(claim.get("block",0))
  if material not in [Resources.WOOD,Resources.PLANKS]:
   release(c.id,c.position)
   return false
  var count: int = builder.material_cost(material) * blueprint_queues.get(c.id,[]).size()
  if count <= 0 or int(claim.get("count",0)) != count:
   release(c.id,c.position)
   return false
  if source == 0:
   if not consume_stock(c.id,material,count):
    release(c.id,c.position)
    return false
  else:
   # Honor the reservation even if the source was reconfigured meanwhile.
   var ledger: Dictionary = satellites[source]["inventory"]
   if int(ledger.get(material,0)) < _transfer_reserved(source,material):
    release(c.id,c.position)
    return false
   var left := int(ledger[material])-count
   if left == 0: ledger.erase(material)
   else: ledger[material] = left
   blueprint_source_claims.erase(c.id)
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
  c.award_work("Hauling",4)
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
  # Furniture and elevated work often share a narrow approach with the
  # Builder. Clear that approach after the last delivery.
  var needs_clearance: bool = int(builder.orders[p]) in [builder.DOOR_JOB,builder.BED_JOB] or c.position.y > depot.y + 1
  if needs_clearance and not _near_depot(c.position):
   c.route = _depot_route(c.position,c.id)
  return true
 var route := _blueprint_route(c.position,p,c.id)
 if route.is_empty() or (route.size() == 1 and route[0] == c.position):
  release(c.id,c.position)
  return false
 c.route = route
 c.activity = "Carrying wood to build"
 return true
# Demand is bounded by the existing build queue and worker list. Incoming
# main-depot claims count toward supply so several Haulers do not all chase
# the same shortfall. Satellite goods are not available to main consumers.
func _main_incoming(item: int) -> int:
 var count := 0
 for claim in delivery_claims.values():
  if int(claim.get("site",0)) == 0 and int(claim.get("block",0)) == item:
   count += int(claim.get("count",0))
 return count

func _collection_demand() -> Dictionary:
 var priority := {}
 var living := 0
 if mining != null:
  for worker in mining.workers:
   if worker.health > 0.0: living += 1
 for item in [Resources.FOOD,Resources.DRINKING_WATER]:
  if available_units(item)+_main_incoming(item) < living*Balance.LOW_PER_WORKER:
   priority[item] = 2
 var builder = builder_ref.get_ref() if builder_ref != null else null
 if builder == null: return priority
 var demand := {}
 var wood_jobs := 0
 for p in builder.orders:
  if builder.paused_orders.has(p): continue
  var block := int(builder.orders[p])
  if builder.is_direct_job(block):
   # Existing reservations already cover their individual orders.
   if builder.reservations.has(p): continue
   var item := int(builder.stock_item(block))
   demand[item] = int(demand.get(item,0))+1
  elif builder.is_wood_job(block) and not builder.delivered_wood.has(p) and not blueprint_reservations.has(p):
   wood_jobs += 1
 for item in demand:
  if available_units(int(item))+_main_incoming(int(item)) < int(demand[item]):
   priority[item] = 1
 if wood_jobs > 0:
  var wood := available_units(Resources.WOOD)+_main_incoming(Resources.WOOD)
  var planks := available_units(Resources.PLANKS)+_main_incoming(Resources.PLANKS)
  var covered := floori(float(wood)/float(builder.WOOD_COST))+floori(float(planks)/float(builder.PLANK_COST))
  if covered < wood_jobs:
   priority[Resources.WOOD] = 1
   priority[Resources.PLANKS] = 1
 return priority

func reserve(c: Colonist) -> bool:
 if mining == null or terrain == null or has_job(c.id) or not Nav.standable(terrain, c.position) or (free_units() <= 0 and satellites.is_empty()):
  return false
 var checked := 0
 var best_length := 1000000
 var best_priority := -1
 var demand := _collection_demand()
 var fair_turn := priority_streak >= PRIORITY_BURST
 var best_drop := Vector3i.ZERO
 var best_route: Array[Vector3i] = []
 var best_site := {}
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
  if int(item.get("count", 0)) <= 0 or not _has_delivery_space(int(item.get("block",0))):
   continue
  # A farther resource can be more urgent than the current best.
  var pickup_length := 1000000
  var pickup_path: Array[Vector3i] = []
  var pickup_stand := Vector3i.ZERO
  var pickup_found := false
  for offset in PICKUP_OFFSETS:
   var target: Vector3i = p + offset
   if Nav.heuristic(c.position,target) >= pickup_length: continue
   if not Nav.standable(terrain, target) or _occupied(target,c.id):
    continue
   var path: Array[Vector3i] = Nav.route(terrain, c.position, target)
   if target != c.position and path.is_empty():
    continue
   if path.size() < pickup_length:
    pickup_length = path.size()
    pickup_path = path
    pickup_stand = target
    pickup_found = true
   if pickup_length == 0: break
  if pickup_found:
   # Evaluate storage routes once per drop, not for every pickup stand.
   var site := _delivery_site(pickup_stand,c.id,int(item["block"]),mini(c.hauling_capacity(),int(item["count"])))
   if not site.is_empty():
    # Only main-depot deliveries actually satisfy main-consumer demand.
    var priority := int(demand.get(int(item["block"]),0)) if int(site["site"]) == 0 else 0
    if fair_turn or priority > best_priority or (priority == best_priority and pickup_length < best_length):
     best_site = site
     best_length = pickup_length
     best_priority = priority
     best_drop = p
     best_route = pickup_path
     found = true
    if fair_turn: break
  if best_priority == 2 and best_length == 0: break
 if not keys.is_empty():
  scan_cursor = (scan_cursor + checked) % keys.size()
 if not found:
  return false
 priority_streak = 0 if fair_turn else priority_streak+1
 var chosen: Dictionary = mining.drops[best_drop]
 delivery_claims[c.id] = {"block":int(chosen["block"]),"count":int(best_site["count"]),"site":int(best_site["site"])}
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
  if Nav.heuristic(start,target) >= best_length: continue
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
 if transfer_sources.has(c.id): return _pickup_transfer(c)
 if carried.has(c.id):
  var site := int(delivery_claims.get(c.id,{}).get("site",0))
  if site != 0 and not satellites.has(site):
   release(c.id,c.position)
   return false
  if _near_site(c.position,site) and (site == 0 or Nav.standable(terrain,_site_position(site))):
   var item: Dictionary = carried[c.id]
   var block := int(item["block"])
   var count := int(item["count"])
   # Existing incoming claims are honored even if the filter changed.
   var claim: Dictionary = delivery_claims.get(c.id,{})
   var promised := int(claim.get("block",0)) == block and int(claim.get("count",0)) == count
   if not promised and (not _site_accepts(site,block) or _site_free(site) < count):
    release(c.id,c.position)
    c.activity = "Storage full or filtered"
    return false
   var ledger: Dictionary = inventory if site == 0 else satellites[site]["inventory"]
   ledger[block] = int(ledger.get(block,0))+count
   carried.erase(c.id)
   delivery_claims.erase(c.id)
   c.activity = "Delivered resources"
   c.award_work("Hauling",mini(10,maxi(2,count)))
   if int(item.get("gathered",0)) > 0:
    gathered_delivered.emit(block,int(item["gathered"]))
   delivered.emit(block, count)
   return true
  if site == 0:
   c.route = _depot_route(c.position,c.id)
   if c.route.is_empty():
    release(c.id,c.position)
    c.activity = "Delivery route blocked"
    return false
  else:
   var result := _site_route(c.position,c.id,site)
   if result.is_empty():
    release(c.id,c.position)
    c.activity = "Delivery route blocked"
    return false
   c.route.assign(result["route"])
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
 var gathered := mini(amount,int(entry.get("gathered",0)))
 if gathered > 0:
  carried[c.id]["gathered"] = gathered
  entry["gathered"] = int(entry["gathered"])-gathered
 delivery_claims[c.id] = carried[c.id].duplicate()
 delivery_claims[c.id]["site"] = int(claim.get("site",0))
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
   var row := [p.x,p.y,p.z,int(entry["block"]),int(entry["count"])]
   if int(entry.get("gathered",0)) > 0: row.append(int(entry["gathered"]))
   remaining.append(row)
 # Recover in-flight cargo exactly once at its promised destination.
 # Source reservations are transient; unpicked exports stay in the buffer.
 var sites: Array = []
 var saved_stocks := {}
 for id in satellites:
  var row: Dictionary = satellites[id]
  var p: Vector3i = row["position"]
  var items: Array = []
  for item in row["inventory"]: items.append([int(item),int(row["inventory"][item])])
  saved_stocks[id] = items
  sites.append({"id":int(id),"position":[p.x,p.y,p.z],"capacity":int(row["capacity"]),"filter":int(row["filter"]),"priority":int(row["priority"]),"export":bool(row["export"]),"export_target":int(row.get("export_target",0)),"auto_balance":bool(row.get("auto_balance",false)),"inventory":items})
 for worker in carried:
  var entry: Dictionary = carried[worker]
  var id := int(delivery_claims.get(worker,{}).get("site",0))
  var items: Array = saved_stocks.get(id,stock)
  items.append([int(entry["block"]),int(entry["count"])])
 return {"depot": [depot.x, depot.y, depot.z], "inventory": stock, "drops": remaining, "capacity":capacity, "accepted_item":accepted_item,"satellites":sites,"next_satellite_id":next_satellite_id}

func _integer(value: Variant) -> bool:
 return (value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value))

func restore(data: Dictionary) -> void:
 satellites.clear()
 satellite_protection.clear()
 transfer_sources.clear()
 next_satellite_id = 1
 blueprint_assignments.clear()
 blueprint_queues.clear()
 blueprint_reservations.clear()
 blueprint_source_claims.clear()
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
 priority_streak = 0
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
 _restore_satellites(data)
 _refresh_satellite_protection()
 # Old saves and recovered carried goods are never truncated, even if over capacity.
 var rows = data.get("drops", [])
 if rows is Array:
  for entry in rows:
   if mining.drops.size() >= MAX_DROPS:
    break
   if not entry is Array or entry.size() not in [5,6]:
    continue
   var valid := true
   for index in 5:
    if not _integer(entry[index]):
     valid = false
   if not valid:
    continue
   var p := Vector3i(int(entry[0]), int(entry[1]), int(entry[2]))
   var block := int(entry[3])
   var count := int(entry[4])
   if p.y < 0 or p.y >= World.HEIGHT or not Resources.is_valid(block) or count <= 0:
    continue
   var gathered := 0
   if entry.size() == 6 and _integer(entry[5]) and entry[5] >= 0 and entry[5] <= count:
    gathered = int(entry[5])
   _add_drop(p,block,count,gathered)

# Optional version-1 extension. Invalid satellite geometry recovers its
# valid item rows into the main ledger rather than deleting stock.
func _restore_satellites(data: Dictionary) -> void:
 var rows = data.get("satellites",[])
 if not rows is Array: return
 for row in rows:
  if not row is Dictionary: continue
  var items := {}
  var saved = row.get("inventory",[])
  if saved is Array:
   for entry in saved:
    if not entry is Array or entry.size() != 2 or not _integer(entry[0]) or not _integer(entry[1]): continue
    var item := int(entry[0])
    var amount := int(entry[1])
    if Resources.is_valid(item) and amount > 0: items[item] = int(items.get(item,0))+amount
  var coord = row.get("position",[])
  var id_value = row.get("id",0)
  var valid: bool = _integer(id_value) and int(id_value) > 0 and int(id_value) <= MAX_SATELLITE_ID and not satellites.has(int(id_value)) and satellites.size() < MAX_SATELLITES
  valid = valid and coord is Array and coord.size() == 3
  if valid:
   for value in coord:
    if not _integer(value) or absf(float(value)) > 1000000.0: valid = false; break
  var p := Vector3i.ZERO
  if valid:
   p = Vector3i(int(coord[0]),int(coord[1]),int(coord[2]))
   valid = p.y > 0 and p.y < World.HEIGHT-1 and p != depot and satellite_at(p) == 0 and (terrain == null or Nav.standable(terrain,p))
  if not valid:
   for item in items: inventory[item] = int(inventory.get(item,0))+int(items[item])
   continue
  var id := int(id_value)
  var cap = row.get("capacity",SATELLITE_CAPACITY)
  var filter = row.get("filter",0)
  var priority = row.get("priority",0)
  satellites[id] = {"position":p,"capacity":clampi(int(cap),SATELLITE_CAPACITY,MAX_CAPACITY) if _integer(cap) else SATELLITE_CAPACITY,"filter":int(filter) if _integer(filter) and Resources.is_valid(int(filter)) else 0,"priority":clampi(int(priority),-1,1) if _integer(priority) else 0,"export":row.get("export",false) == true,"export_target":0,"auto_balance":row.get("auto_balance",false) == true,"inventory":items}
  next_satellite_id = maxi(next_satellite_id,id+1)
 # Resolve references after every stable ID has been restored. Invalid
 # explicit routes stop exporting instead of silently choosing main.
 for row in rows:
  if not row is Dictionary or not _integer(row.get("id",0)): continue
  var id := int(row["id"])
  if not satellites.has(id): continue
  var target = row.get("export_target",0)
  if _integer(target) and int(target) != id and (int(target) == 0 or satellites.has(int(target))):
   satellites[id]["export_target"] = int(target)
  else:
   satellites[id]["export"] = false
 var next_id = data.get("next_satellite_id",1)
 if _integer(next_id): next_satellite_id = maxi(next_satellite_id,clampi(int(next_id),1,MAX_SATELLITE_ID+1))
