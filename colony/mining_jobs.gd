extends RefCounted
## Offline mining designations, exclusive colonist reservations and unhauled drops.
const World = preload("res://world/voxel_world.gd")
const Tools = preload("res://colony/tool_registry.gd")
const Nav = preload("res://colony/navigation.gd")
const Decor = preload("res://world/terrain_decor.gd")
const Colonist = preload("res://colony/colonist_state.gd")
const Resources = preload("res://colony/resource_types.gd")
const BUILDER_BREAK_STAMINA_COST := 1.0
const MINER_BREAK_STAMINA_COST := 4.0
const MAX_JOBS := 256
const MAX_DROPS := 512
const MAX_JOB_SCAN := 6
const MINING_REACH := 4
const SHAFT_REACH := 8
const MAX_STAND_SEARCH := 192
const ADJACENT := [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]

signal mined(position: Vector3i, block: int)
signal furniture_removed(position: Vector3i)

var terrain: World
var harvested_trees: Dictionary = {} # Shared live set of already-felled trees
var workers: Array[Colonist] = [] # Live colonist positions; owned by colony simulation
var designations: Dictionary = {} # Vector3i -> worker id (0 = available)
var assignments: Dictionary = {} # worker id -> Vector3i
var work_positions: Dictionary = {} # worker id -> safe work stand
var build_stands: Dictionary = {} # live construction reservations
var chop_stands: Dictionary = {} # live woodcut reservations
var drops: Dictionary = {} # Vector3i -> {block, count}; awaiting hauling
var scan_cursor := 0
# Updated by the simulation before each fixed step. Prefer stable work floors.
var clearance_targets: Dictionary = {}
var excavation_columns: Dictionary = {} # live planner bounds
var priority_columns: Dictionary = {} # live explicit player priorities
var manual_bottoms: Dictionary = {} # lowest authorized removable Y per column
var storage_protection: Dictionary = {}
var scaffold_cleanup: Dictionary = {} # explicit temporary block cleanup only
var scaffold_builder_ref: WeakRef

func drop_cell(p: Vector3i, item_id: int) -> Variant:
 if not Resources.is_valid(item_id):
  return null
 for offset in [Vector3i.ZERO,Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK,Vector3i.UP]:
  var cell: Vector3i = p + offset
  if cell.y < 0 or cell.y >= World.HEIGHT:
   continue
  if drops.has(cell):
   if int(drops[cell].get("block",-1)) == item_id:
    return cell
  elif drops.size() < MAX_DROPS:
   return cell
 return null

func add_drop(p: Vector3i, item_id: int, amount: int) -> bool:
 if amount <= 0:
  return false
 var found = drop_cell(p,item_id)
 if found == null:
  return false
 var cell: Vector3i = found
 var entry: Dictionary = drops.get(cell,{"block":item_id,"count":0})
 entry["count"] = int(entry["count"]) + amount
 drops[cell] = entry
 return true

func reset() -> void:
 designations.clear()
 assignments.clear()
 work_positions.clear()
 drops.clear()
 scan_cursor = 0
 clearance_targets.clear()
 excavation_columns = {}
 manual_bottoms.clear()
 scaffold_cleanup.clear()

## A standing Cube World tree protects its entire vertical column below
## the tree, not just the surface grass block. The grid precheck avoids
## scanning decorative trees for most ordinary mining coordinates.
func is_tree_above(p: Vector3i) -> bool:
 if terrain == null:
  return false
 if posmod(p.x,World.CHUNK_SIZE) % 4 != 2 or posmod(p.z,World.CHUNK_SIZE) % 4 != 2:
  return false
 var top := terrain.surface_at(p.x,p.z)
 if p.y > top:
  return false
 var support := Vector3i(p.x,top,p.z)
 return Decor.tree_positions(terrain,terrain.chunk_of(support),harvested_trees).has(support+Vector3i.UP)

func is_tree_base(p: Vector3i) -> bool:
 return terrain != null and p.y == terrain.surface_at(p.x,p.z) and is_tree_above(p)

## Never remove a voxel at any depth below a living colonist. Include
## deep mining: cutting beneath the worker's feet can strand them later.
func is_worker_above(p: Vector3i) -> bool:
 for c in workers:
  if c.health > 0.0 and c.position.x == p.x and c.position.z == p.z and c.position.y > p.y:
   return true
 return false

func _protected_terrain(p: Vector3i) -> bool:
 if storage_protection.has(p): return true
 if scaffold_cleanup.has(p):
  var builder = scaffold_builder_ref.get_ref() if scaffold_builder_ref != null else null
  if builder == null or not builder.scaffold_removal_safe(p): return true
 return is_tree_above(p) or (terrain != null and (terrain.is_foundation(p) or terrain.furniture_support(p)))

# A furniture order is anchored at one cell, but removal affects both.
# Apply the same protected-floor rules and check body/head occupancy on
# every affected cell, including the second cell of a bed or door.
func _furniture_protected(p: Vector3i) -> bool:
 if terrain == null or not terrain.furniture.has(p): return false
 for cell in terrain.furniture_footprint(p,terrain.furniture[p]["kind"]):
  if is_worker_above(cell) or _protected_terrain(cell): return true
  for worker in workers:
   if worker.health > 0.0 and (worker.position == cell or worker.position+Vector3i.UP == cell): return true
 return false

func is_protected(p: Vector3i) -> bool:
 if terrain != null and terrain.furniture.has(p): return _furniture_protected(p)
 return is_worker_above(p) or _protected_terrain(p)

func respects_excavation_floor(p: Vector3i) -> bool:
 var key := Vector2i(p.x,p.z)
 return not manual_bottoms.has(key) or p.y >= int(manual_bottoms[key])

func below_manual_limit(p: Vector3i) -> bool:
 return not respects_excavation_floor(p)

func authorize_column(key: Vector2i,bottom: int) -> void:
 manual_bottoms[key] = bottom
 for target in designations.keys():
  if target.x == key.x and target.z == key.y and target.y < bottom:
   cancel(target)

func designate(p: Vector3i) -> bool:
 if terrain != null and terrain.furniture.has(p) and _furniture_protected(p): return false
 return not is_worker_above(p) and _queue_designation(p)

func _queue_designation(p: Vector3i) -> bool:
 if terrain == null or designations.has(p) or designations.size() >= MAX_JOBS or _protected_terrain(p) or not respects_excavation_floor(p):
  return false
 if not terrain.furniture.has(p) and terrain.block_at(p) in [World.Block.AIR,World.Block.WATER]:
  return false
 designations[p] = 0
 return true

func cancel(p: Vector3i) -> bool:
 if not designations.has(p):
  return false
 var worker := int(designations[p])
 if worker != 0:
  release(worker)
 designations.erase(p)
 return true

func release(worker: int) -> void:
 if assignments.has(worker):
  var p: Vector3i = assignments[worker]
  if designations.has(p):
   designations[p] = 0
  assignments.erase(worker)
  for c in workers:
   if c.id == worker:
    c.route.clear()
    c.work_progress = 0.0
    break
 work_positions.erase(worker)

func jobs_snapshot() -> Array[Vector3i]:
 var result: Array[Vector3i] = []
 for p in designations:
  result.append(p)
 return result

func restore_jobs(positions: Array[Vector3i]) -> void:
 designations.clear()
 assignments.clear()
 work_positions.clear()
 scan_cursor = 0
 # Occupancy is temporary. Keep valid jobs pending until the worker moves.
 for p in positions:
  _queue_designation(p)

func has_assignment(worker: int) -> bool:
 return assignments.has(worker)

# Extended reach is only for player-authorized work, never automatic ore
# discovery. A deep target requires an open shaft and an open rim approach.
func _planned(p: Vector3i) -> bool:
 var key := Vector2i(p.x,p.z)
 if not excavation_columns.has(key): return false
 var bounds: Dictionary = excavation_columns[key]
 return p.y >= int(bounds["bottom"]) and p.y <= int(bounds["top"])

func _stable_stand(stand: Vector3i) -> bool:
 var key := Vector2i(stand.x,stand.z)
 if excavation_columns.has(key) and stand.y > int(excavation_columns[key]["bottom"]): return false
 return not Nav.threatened(stand,clearance_targets)

func _open_corridor(from_point: Vector3,to_point: Vector3,target: Vector3i) -> bool:
 var samples := maxi(1,ceili(from_point.distance_to(to_point)*4.0))
 for i in range(1,samples+1):
  var cell := Vector3i(from_point.lerp(to_point,float(i)/float(samples)).floor())
  if cell == target: continue
  if terrain.block_at(cell) != World.Block.AIR or terrain.furniture_blocks(cell): return false
 return true

func can_reach_target(stand: Vector3i,p: Vector3i) -> bool:
 if terrain == null: return false
 if scaffold_cleanup.has(p):
  var builder = scaffold_builder_ref.get_ref() if scaffold_builder_ref != null else null
  if builder == null or stand.y > builder.scaffold_entry.y: return false
 var delta := stand-p
 var horizontal := absi(delta.x)+absi(delta.z)
 if horizontal == 1 and delta.y >= -1 and delta.y <= 2: return true
 if terrain.furniture.has(p) or horizontal < 1 or horizontal > MINING_REACH: return false
 var key := Vector2i(p.x,p.z)
 if (not manual_bottoms.has(key) and not scaffold_cleanup.has(p)) or not respects_excavation_floor(p): return false
 var origin := Vector3(stand)+Vector3(0.5,1.4,0.5)
 if absi(delta.y) <= MINING_REACH and _open_corridor(origin,Vector3(p)+Vector3.ONE*0.5,p): return true
 if not _planned(p) or delta.y < 1 or delta.y > SHAFT_REACH or not _stable_stand(stand): return false
 for y in range(p.y+1,stand.y+2):
  var cell := Vector3i(p.x,y,p.z)
  if terrain.block_at(cell) != World.Block.AIR or terrain.furniture_blocks(cell): return false
 return _open_corridor(origin,Vector3(p.x,stand.y,p.z)+Vector3(0.5,1.4,0.5),p)

func _blocked_stands(c: Colonist) -> Dictionary:
 var blocked := {}
 for other in workers:
  if other != c and other.health > 0.0: blocked[other.position] = true
 for stands in [work_positions,build_stands,chop_stands]:
  for id in stands:
   if int(id) != c.id: blocked[stands[id]] = true
 return blocked

# Search walkable cells, not every possible target/stand pair. A bounded
# search prefers a stable rim and can work without entering a deep pit.
func _extended_stand(c: Colonist,p: Vector3i,blocked: Dictionary) -> Dictionary:
 if not manual_bottoms.has(Vector2i(p.x,p.z)) and not scaffold_cleanup.has(p): return {}
 var open: Array[Vector3i] = [c.position]
 var costs := {c.position:0}
 var parent := {}
 for iteration in MAX_STAND_SEARCH:
  if open.is_empty(): break
  open.sort_custom(func(a: Vector3i,b: Vector3i) -> bool:
   return int(costs[a])+maxi(0,Nav.heuristic(a,p)-MINING_REACH) < int(costs[b])+maxi(0,Nav.heuristic(b,p)-MINING_REACH))
  var cell: Vector3i = open.pop_front()
  if not blocked.has(cell) and _stable_stand(cell) and can_reach_target(cell,p):
   var route: Array[Vector3i] = []
   var cursor := cell
   while cursor != c.position:
    route.push_front(cursor)
    cursor = parent[cursor]
   return {"stand":cell,"route":route}
  for direction in ADJACENT:
   for dy in [0,1,-1]:
    var next: Vector3i = cell+direction+Vector3i.UP*dy
    if blocked.has(next) or not Nav.can_step(terrain,cell,next): continue
    var cost := int(costs[cell])+1
    if cost >= int(costs.get(next,1000000)): continue
    if not costs.has(next) and costs.size() >= MAX_STAND_SEARCH: continue
    costs[next] = cost
    parent[next] = cell
    if not open.has(next): open.append(next)
 return {}

func reserve(c: Colonist) -> bool:
 if terrain == null or assignments.has(c.id) or not Nav.standable(terrain, c.position):
  return false
 var inspected := 0
 var keys := designations.keys()
 var blocked := _blocked_stands(c)
 var candidates: Array[Vector3i] = []
 var next_cursor := scan_cursor
 for offset in keys.size():
  if inspected >= MAX_JOB_SCAN: break
  var index := (scan_cursor + offset) % keys.size()
  var key = keys[index]
  # Advance the next search even when the current candidate is unreachable.
  next_cursor = (index + 1) % keys.size()
  var p: Vector3i = key
  if not c.allows_work_at(p) or not c.can_retry_work("mine",p,terrain.edit_revision): continue
  if int(designations[p]) != 0:
   continue
  if not respects_excavation_floor(p):
   cancel(p)
   continue
  if not terrain.furniture.has(p) and terrain.block_at(p) in [World.Block.AIR,World.Block.WATER]:
   cancel(p)
   continue
  var is_ore: bool = Tools.is_ore(terrain.block_at(p))
  if (c.job_role == "Miner" and not is_ore) or (c.job_role == "Builder" and is_ore):
   continue
  if not Tools.can_mine_block(c.effective_tool(),terrain.block_at(p)):
   continue
  # Keep saved/pending jobs, but do not reserve them while occupied.
  if is_protected(p):
   continue
  inspected += 1
  candidates.append(p)
 if not keys.is_empty(): scan_cursor = next_cursor
 # Search at most MAX_JOB_SCAN eligible targets. Priority first, then
 # proximity, with the rotating window protecting distant queued jobs.
 candidates.sort_custom(func(a: Vector3i,b: Vector3i) -> bool:
  var pa := priority_columns.has(Vector2i(a.x,a.z))
  var pb := priority_columns.has(Vector2i(b.x,b.z))
  if pa != pb: return pa
  return Nav.heuristic(c.position,a)+absi(c.position.y-a.y) < Nav.heuristic(c.position,b)+absi(c.position.y-b.y))
 for p in candidates:
  var chosen := Vector3i.ZERO
  var route: Array[Vector3i] = []
  var found := false
  var shortest := 1000000
  if not blocked.has(c.position) and _stable_stand(c.position) and can_reach_target(c.position,p):
   chosen = c.position
   found = true
   shortest = 0
  if shortest > 0 and (manual_bottoms.has(Vector2i(p.x,p.z)) or scaffold_cleanup.has(p)) and not terrain.furniture.has(p):
   # One bounded multi-goal search for manual excavation; no 16 separate A* calls.
   var extended := _extended_stand(c,p,blocked)
   if not extended.is_empty():
    chosen = extended["stand"]
    route = extended["route"]
    found = true
  elif shortest > 0:
   for direction in ADJACENT:
    for height_offset in [2,1,0,-1]:
     var stand: Vector3i = p+direction+Vector3i.UP*height_offset
     if blocked.has(stand) or not Nav.standable(terrain,stand): continue
     var candidate: Array[Vector3i] = Nav.route(terrain,c.position,stand,blocked)
     if stand != c.position and candidate.is_empty(): continue
     var score := candidate.size()+(1000 if Nav.threatened(stand,clearance_targets) else 0)
     if score < shortest:
      chosen = stand
      route = candidate
      shortest = score
      found = true
     if shortest == 0: break
    if shortest == 0: break
  if found:
   designations[p] = c.id
   assignments[c.id] = p
   work_positions[c.id] = chosen
   c.route = route
   c.actions.clear()
   return true
 return false

func complete(c: Colonist) -> bool:
 if terrain == null or not assignments.has(c.id):
  return false
 var p: Vector3i = assignments[c.id]
 if not respects_excavation_floor(p):
  cancel(p)
  return false
 if not designations.has(p) or c.position != work_positions[c.id] or not Nav.standable(terrain, c.position):
  release(c.id)
  return false
 var is_ore: bool = Tools.is_ore(terrain.block_at(p))
 if not Tools.can_mine_block(c.effective_tool(),terrain.block_at(p)):
  release(c.id)
  return false
 if terrain.furniture.has(p):
  # A route or occupied footprint may change while the removal animation
  # runs. Keep the order pending, release the worker, and do not pay salvage.
  if is_protected(p) or not can_reach_target(c.position,p) or (_planned(p) and not _stable_stand(c.position)):
   release(c.id)
   return false
  if drop_cell(p,Resources.WOOD) == null or not terrain.remove_furniture(p):
   release(c.id)
   return false
  add_drop(p,Resources.WOOD,2)
  cancel(p)
  c.stamina = maxf(0.0,c.stamina - (BUILDER_BREAK_STAMINA_COST if c.job_role == "Builder" else MINER_BREAK_STAMINA_COST)*c.energy_multiplier())
  c.activity = "Mining"
  furniture_removed.emit(p)
  return true
 var block := terrain.block_at(p)
 if block in [World.Block.AIR,World.Block.WATER]:
  cancel(p)
  return false
 # Last-moment guard: an occupant may have walked onto the block
 # after this mining job was reserved or while the mining animation ran.
 if is_protected(p) or not can_reach_target(c.position,p) or (_planned(p) and not _stable_stand(c.position)):
  release(c.id)
  return false
 var item_id: int = Resources.WOOD if block == World.Block.OAK_PLANK else block
 var amount := 2 if block == World.Block.OAK_PLANK else 1
 var delta := c.position-p
 var remote := absi(delta.x)+absi(delta.z) != 1 or delta.y < -1 or delta.y > 2
 var deep_plan := _planned(p) and int(excavation_columns[Vector2i(p.x,p.z)]["top"])-int(excavation_columns[Vector2i(p.x,p.z)]["bottom"]) > 0
 var drop_origin := c.position if remote or deep_plan or scaffold_cleanup.has(p) else p
 if drop_cell(drop_origin,item_id) == null:
  release(c.id)
  return false
 if not terrain.set_block(p, World.Block.AIR):
  release(c.id)
  return false
 add_drop(drop_origin,item_id,amount)
 cancel(p)
 c.stamina = maxf(0.0, c.stamina - (BUILDER_BREAK_STAMINA_COST if c.job_role == "Builder" else MINER_BREAK_STAMINA_COST)*c.energy_multiplier())
 c.activity = "Mining"
 mined.emit(p, block)
 return true
