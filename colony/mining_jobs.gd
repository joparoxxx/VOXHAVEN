extends RefCounted
## Offline mining designations, exclusive colonist reservations and unhauled drops.
const World = preload("res://world/voxel_world.gd")
const Nav = preload("res://colony/navigation.gd")
const Decor = preload("res://world/terrain_decor.gd")
const Colonist = preload("res://colony/colonist_state.gd")
const Resources = preload("res://colony/resource_types.gd")
const BUILDER_BREAK_STAMINA_COST := 1.0
const MINER_BREAK_STAMINA_COST := 4.0
const MAX_JOBS := 256
const MAX_DROPS := 512
const MAX_JOB_SCAN := 6
# Bounded abstraction for designated shafts: workers extract from a safe rim.
const SHAFT_DEPTH := 8
const SHAFT_RIM_RADIUS := 4
const ADJACENT := [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]

signal mined(position: Vector3i, block: int)
signal furniture_removed(position: Vector3i)

var terrain: World
var harvested_trees: Dictionary = {} # Shared live set of already-felled trees
var workers: Array[Colonist] = [] # Live colonist positions; owned by colony simulation
var designations: Dictionary = {} # Vector3i -> worker id (0 = available)
var assignments: Dictionary = {} # worker id -> Vector3i
var work_positions: Dictionary = {} # worker id -> safe adjacent standing cell
var drops: Dictionary = {} # Vector3i -> {block, count}; awaiting hauling
var scan_cursor := 0
# Updated by the simulation before each fixed step. Prefer stable work floors.
var clearance_targets: Dictionary = {}
var excavation_columns: Dictionary = {} # live planner bounds; not persisted separately
# Last player-authorized bottom per column; survives completion and save/load.
var manual_bottoms: Dictionary = {}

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

func is_protected(p: Vector3i) -> bool:
 return is_worker_above(p) or is_tree_above(p) or (terrain != null and terrain.furniture_support(p))

func below_manual_limit(p: Vector3i) -> bool:
 var key := Vector2i(p.x,p.z)
 return manual_bottoms.has(key) and p.y < int(manual_bottoms[key])

func authorize_column(key: Vector2i, bottom: int) -> void:
 manual_bottoms[key] = bottom
 # Remove previously queued deeper orders, including reserved jobs.
 for target in designations.keys():
  if target.x == key.x and target.z == key.y and target.y < bottom:
   cancel(target)

func designate(p: Vector3i) -> bool:
 if terrain == null or designations.has(p) or designations.size() >= MAX_JOBS or is_protected(p) or below_manual_limit(p):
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
 for p in positions:
  if designate(p):
   continue
  # Occupancy is temporary; keep valid jobs pending until the worker moves.
  if terrain != null and not designations.has(p) and designations.size() < MAX_JOBS and is_worker_above(p) and not is_tree_above(p) and (terrain.furniture.has(p) or terrain.block_at(p) not in [World.Block.AIR,World.Block.WATER]):
   designations[p] = 0

func has_assignment(worker: int) -> bool:
 return assignments.has(worker)

func _planned_target(p: Vector3i) -> bool:
 var key := Vector2i(p.x,p.z)
 if not excavation_columns.has(key): return false
 var bounds: Dictionary = excavation_columns[key]
 return p.y <= int(bounds["top"]) and p.y >= int(bounds["bottom"])

func _stable_shaft_stand(stand: Vector3i) -> bool:
 var key := Vector2i(stand.x,stand.z)
 return not excavation_columns.has(key) or stand.y <= int(excavation_columns[key]["bottom"])

# An open vertical shaft and a clear horizontal approach at rim height are
# required. Never work through solid cover, water or protected floors.
func _shaft_reach(p: Vector3i, stand: Vector3i) -> bool:
 if not _planned_target(p) or not _stable_shaft_stand(stand): return false
 var delta := stand-p
 var distance := absi(delta.x)+absi(delta.z)
 if distance < 1 or distance > SHAFT_RIM_RADIUS or (delta.x != 0 and delta.z != 0) or delta.y < 1 or delta.y > SHAFT_DEPTH: return false
 var direction := Vector3i(signi(delta.x),0,signi(delta.z))
 for y in range(p.y+1,stand.y+1):
  if terrain.block_at(Vector3i(p.x,y,p.z)) != World.Block.AIR: return false
 for step in range(1,distance):
  var cell := Vector3i(p.x,stand.y,p.z)+direction*step
  if terrain.block_at(cell) != World.Block.AIR or terrain.furniture_blocks(cell): return false
 return true

func _shaft_stand(c: Colonist,p: Vector3i) -> Dictionary:
 var best := {}
 var shortest := 1000000
 for direction in ADJACENT:
  for distance in range(1,SHAFT_RIM_RADIUS+1):
   for dy in range(1,SHAFT_DEPTH+1):
    var stand: Vector3i = p+direction*distance+Vector3i.UP*dy
    if not _stable_shaft_stand(stand) or not Nav.standable(terrain,stand) or not _shaft_reach(p,stand): continue
    if Nav.threatened(stand,clearance_targets): continue
    var occupied := false
    for worker in workers:
     if worker != c and worker.health > 0.0 and worker.position == stand:
      occupied = true
      break
    if occupied or (work_positions.values().has(stand) and stand != c.position): continue
    var path: Array[Vector3i] = Nav.route(terrain,c.position,stand)
    if stand != c.position and path.is_empty(): continue
    if path.size() < shortest:
     shortest = path.size()
     best = {"stand":stand,"route":path}
    if shortest == 0: return best
 return best

func reserve(c: Colonist) -> bool:
 if terrain == null or assignments.has(c.id) or not Nav.standable(terrain, c.position):
  return false
 var inspected := 0
 var keys := designations.keys()
 for offset in keys.size():
  if inspected >= MAX_JOB_SCAN:
   break
  var index := (scan_cursor + offset) % keys.size()
  var key = keys[index]
  # Advance the next search even when the current candidate is unreachable.
  var next_cursor := (index + 1) % keys.size()
  var p: Vector3i = key
  if below_manual_limit(p):
   cancel(p)
   continue
  if int(designations[p]) != 0:
   continue
  if not terrain.furniture.has(p) and terrain.block_at(p) in [World.Block.AIR,World.Block.WATER]:
   cancel(p)
   continue
  var is_ore: bool = terrain.block_at(p) in [World.Block.COPPER,World.Block.SILVER,World.Block.GOLD]
  if (c.job_role == "Miner" and not is_ore) or (c.job_role == "Builder" and is_ore):
   continue
  if not c.can_work("ore" if is_ore else "dig"):
   continue
  # Keep saved/pending jobs, but do not reserve them while occupied.
  if is_protected(p):
   continue
  inspected += 1
  var chosen := Vector3i.ZERO
  var route: Array[Vector3i] = []
  var found := false
  var shortest := 1000000
  for direction in ADJACENT:
   for height_offset in [2, 1, 0, -1]:
    var stand: Vector3i = p + direction + Vector3i.UP * height_offset
    if not Nav.standable(terrain, stand):
     continue
    var candidate: Array[Vector3i] = Nav.route(terrain, c.position, stand)
    if stand != c.position and candidate.is_empty():
     continue
    # Do not select another marked floor if a safe standing cell is reachable.
    # A marked stand remains a fallback when no safe work position exists.
    var unsafe := Nav.threatened(stand,clearance_targets) or (_planned_target(p) and not _stable_shaft_stand(stand))
    var score := candidate.size() + (1000 if unsafe else 0)
    if score < shortest:
     chosen = stand
     route = candidate
     shortest = score
     found = true
    if shortest == 0:
     break
   if shortest == 0:
    break
  # A deep flat pit can have no adjacent reachable stand. Prefer its safe
  # rim over entering a floor scheduled for later removal.
  if _planned_target(p) and (not found or shortest >= 1000):
   var rim := _shaft_stand(c,p)
   if not rim.is_empty():
    chosen = rim["stand"]
    route = rim["route"]
    found = true
  if found:
   designations[p] = c.id
   assignments[c.id] = p
   work_positions[c.id] = chosen
   c.route = route
   c.actions.clear()
   scan_cursor = next_cursor
   return true
  if inspected >= MAX_JOB_SCAN:
   scan_cursor = next_cursor
   return false
 if not keys.is_empty():
  scan_cursor = (scan_cursor + 1) % keys.size()
 return false

func complete(c: Colonist) -> bool:
 if terrain == null or not assignments.has(c.id):
  return false
 var p: Vector3i = assignments[c.id]
 if below_manual_limit(p):
  cancel(p)
  return false
 if not designations.has(p) or c.position != work_positions[c.id] or not Nav.standable(terrain, c.position):
  release(c.id)
  return false
 var is_ore: bool = terrain.block_at(p) in [World.Block.COPPER,World.Block.SILVER,World.Block.GOLD]
 if not c.can_work("ore" if is_ore else "dig"):
  release(c.id)
  return false
 if terrain.furniture.has(p):
  for cell in terrain.furniture_footprint(p,terrain.furniture[p]["kind"]):
   for worker in workers:
    if worker.health > 0.0 and (worker.position == cell or worker.position + Vector3i.UP == cell):
     release(c.id)
     return false
  if drop_cell(p,Resources.WOOD) == null or not terrain.remove_furniture(p):
   release(c.id)
   return false
  add_drop(p,Resources.WOOD,2)
  cancel(p)
  c.stamina = maxf(0.0,c.stamina - (BUILDER_BREAK_STAMINA_COST if c.job_role == "Builder" else MINER_BREAK_STAMINA_COST))
  c.activity = "Mining"
  furniture_removed.emit(p)
  return true
 var block := terrain.block_at(p)
 var offset := c.position-p
 var local_stand := absi(offset.x)+absi(offset.z) == 1 and offset.y >= -1 and offset.y <= 2
 if not local_stand and not _shaft_reach(p,c.position):
  release(c.id)
  return false
 if block in [World.Block.AIR,World.Block.WATER]:
  cancel(p)
  return false
 # Last-moment guard: an occupant may have walked onto the block
 # after this mining job was reserved or while the mining animation ran.
 if is_protected(p):
  release(c.id)
  return false
 var item_id: int = Resources.WOOD if block == World.Block.OAK_PLANK else block
 var amount := 2 if block == World.Block.OAK_PLANK else 1
 var delivery_cell := c.position if _planned_target(p) and _stable_shaft_stand(c.position) else p
 if drop_cell(delivery_cell,item_id) == null:
  release(c.id)
  return false
 if not terrain.set_block(p, World.Block.AIR):
  release(c.id)
  return false
 add_drop(delivery_cell,item_id,amount)
 cancel(p)
 c.stamina = maxf(0.0, c.stamina - (BUILDER_BREAK_STAMINA_COST if c.job_role == "Builder" else MINER_BREAK_STAMINA_COST))
 c.activity = "Mining"
 mined.emit(p, block)
 return true
