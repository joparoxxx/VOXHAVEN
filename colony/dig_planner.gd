extends RefCounted
## Bounded, surface-first excavation planning. One mining designation per column.
## Deeper layers become jobs only after the higher block has been removed.
const World = preload("res://world/voxel_world.gd")
const MiningJobs = preload("res://colony/mining_jobs.gd")

const MAX_DEPTH := 8
const MAX_COLUMNS := 64
const MAX_ACTIVE := 12

signal queued(position: Vector3i)
signal unqueued(position: Vector3i)

var terrain: World
var mining: MiningJobs
var columns: Dictionary = {} # Vector2i(x,z) -> {top:int,bottom:int}
var active: Dictionary = {} # Vector2i(x,z) -> currently designated Vector3i
var owned: Dictionary = {} # only jobs inserted by this planner
# Highest pending layer, including temporarily occupied columns without a job.
var clearance_targets: Dictionary = {} # Vector2i -> target y
var sequences: Dictionary = {} # column -> {group,stage} for horizontal tunnel progression
var next_sequence_group := 1
var paused_columns: Dictionary = {}
var priority_columns: Dictionary = {}

func reset() -> void:
 columns.clear()
 active.clear()
 owned.clear()
 clearance_targets.clear()
 sequences.clear()
 paused_columns.clear()
 priority_columns.clear()
 next_sequence_group = 1

func request_area(first: Vector3i, last: Vector3i, depth: int, revise_depth: bool = false) -> int:
 if terrain == null or mining == null or depth < 1 or depth > MAX_DEPTH:
  return 0
 var min_x := mini(first.x,last.x)
 var max_x := maxi(first.x,last.x)
 var min_z := mini(first.z,last.z)
 var max_z := maxi(first.z,last.z)
 var width := max_x-min_x+1
 var height := max_z-min_z+1
 if width*height > MAX_COLUMNS:
  return 0
 var bounds := {}
 for z in range(min_z,max_z+1):
  for x in range(min_x,max_x+1):
   var key := Vector2i(x,z)
   var surface := actual_surface(terrain,x,z)
   bounds[key] = {"top":surface,"bottom":maxi(1,surface-depth+1),"requested":depth}
 return request_bounds(bounds,revise_depth)

# Advanced shapes and modes submit the exact inclusive Y bounds once.
# Legacy rectangular callers retain the same request_area contract.
# Stair/ramp submission is atomic: no partial staircase through an
# obstruction, existing excavation or exhausted queue.
func stair_issue(plan: Dictionary) -> String:
 if not str(plan.get("issue","")).is_empty(): return str(plan["issue"])
 if terrain == null or mining == null: return "Excavation unavailable"
 var treads: Dictionary = plan.get("treads",{})
 var bounds: Dictionary = plan.get("bounds",{})
 if bounds.is_empty(): return "Stair is already clear"
 if columns.size()+bounds.size() > MAX_COLUMNS: return "Not enough free excavation slots"
 for key in treads:
  if columns.has(key): return "Existing excavation in stair path; finish or cancel it first"
  var floor_cell := Vector3i(key.x,int(treads[key])-1,key.y)
  if mining.is_tree_above(floor_cell): return "Cut trees on the stair path first"
  if terrain.furniture_support(floor_cell): return "Furniture on stair path"
  if bounds.has(key):
   var limits: Dictionary = bounds[key]
   if _cuts_stockpile(key,int(limits["bottom"]),int(limits["top"])):
    return "Stair would remove a stockpile floor at " + str(key)
 return ""

func _cuts_stockpile(key: Vector2i, bottom: int, top: int) -> bool:
 if mining.storage_protection.is_empty(): return false
 for y in range(bottom,top+1):
  var cell := Vector3i(key.x,y,key.y)
  if mining.storage_protection.has(cell) and terrain.block_at(cell) not in [World.Block.AIR,World.Block.WATER]:
   return true
 return false

func request_stairs(plan: Dictionary) -> int:
 if not stair_issue(plan).is_empty(): return 0
 var bounds: Dictionary = plan["bounds"]
 var planned := request_bounds(bounds,false)
 if planned == bounds.size():
  # Already excavated treads also need their floors protected from ore jobs.
  for key in plan["treads"]:
   authorize_bottom(key,int(plan["treads"][key]))
 return planned

func request_bounds(bounds: Dictionary, revise_depth: bool = false) -> int:
 if terrain == null or mining == null or bounds.is_empty() or bounds.size() > MAX_COLUMNS: return 0
 var extra := 0
 for key in bounds:
  if key is Vector2i and not columns.has(key): extra += 1
 if columns.size()+extra > MAX_COLUMNS: return 0
 var planned := 0
 var sequence_group := 0
 for key in bounds:
  if not key is Vector2i or not bounds[key] is Dictionary: continue
  var limits: Dictionary = bounds[key]
  var top := int(limits.get("top",-1))
  var bottom := int(limits.get("bottom",-1))
  var stage := int(limits.get("stage",-1))
  if top < 1 or top >= World.HEIGHT-1 or bottom < 1 or bottom > top or top-bottom+1 > MAX_DEPTH: continue
  var point := Vector3i(key.x,top,key.y)
  if mining.is_tree_above(point) or _cuts_stockpile(key,bottom,top): continue
  var valid := true
  var solid := false
  for y in range(bottom,top+1):
   var cell := Vector3i(key.x,y,key.y)
   if terrain.furniture_support(cell): valid = false
   if terrain.block_at(cell) not in [World.Block.AIR,World.Block.WATER]: solid = true
  if not valid or not solid: continue
  if columns.has(key):
   var existing: Dictionary = columns[key]
   if not revise_depth: continue
   if not sequences.has(key) and stage < 0:
    var requested := int(limits.get("requested",0))
    if (requested > 0 and int(existing["top"])-int(existing["bottom"])+1 == requested) or int(existing["bottom"]) == bottom: continue
   if stage >= 0 and sequences.has(key) and int(existing["top"]) == top and int(existing["bottom"]) == bottom: continue
   cancel_columns([key])
  columns[key] = {"top":top,"bottom":bottom}
  if stage >= 0:
   if sequence_group == 0:
    sequence_group = next_sequence_group
    next_sequence_group += 1
   sequences[key] = {"group":sequence_group,"stage":stage,"stair":bool(limits.get("stair",false))}
  authorize_bottom(key,bottom)
  _discard_other_layers(key,_next_solid(key))
  planned += 1
 schedule()
 return planned

# Keep the authorized floor after the last layer completes. A new explicit
# excavation can lower it; automatic ore discovery cannot.
func authorize_bottom(key: Vector2i,bottom: int) -> void:
 if mining == null: return
 var removed: Array[Vector3i] = []
 for p in mining.designations:
  if p.x == key.x and p.z == key.y and p.y < bottom: removed.append(p)
 mining.authorize_column(key,bottom)
 for p in removed: unqueued.emit(p)

func _discard_other_layers(key: Vector2i,next: Vector3i) -> void:
 if mining == null: return
 for target in mining.designations.keys():
  if target.x == key.x and target.z == key.y and target != next and not terrain.furniture.has(target):
   mining.cancel(target)
   unqueued.emit(target)

static func actual_surface(world: World,x: int,z: int) -> int:
 # Fixed world height bounds the scan; water is not a mineable layer.
 for y in range(World.HEIGHT-2,0,-1):
  if world.block_at(Vector3i(x,y,z)) not in [World.Block.AIR,World.Block.WATER]:
   return y
 return -1

func _next_solid(key: Vector2i) -> Vector3i:
 if not columns.has(key) or terrain == null:
  return Vector3i(key.x,-1,key.y)
 var limits: Dictionary = columns[key]
 for y in range(int(limits["top"]),int(limits["bottom"])-1,-1):
  var p := Vector3i(key.x,y,key.y)
  if terrain.block_at(p) not in [World.Block.AIR,World.Block.WATER]:
   return p
 return Vector3i(key.x,-1,key.y)

func schedule(rotate_pending: bool = false) -> void:
 if terrain == null or mining == null:
  return
 clearance_targets.clear()
 # Share live bounds with mining for autonomous-ore exclusion.
 mining.excavation_columns = columns
 # Remove fulfilled or externally cancelled active designations.
 for key in active.keys():
  var p: Vector3i = active[key]
  if not mining.designations.has(p):
   active.erase(key)
   owned.erase(p)
 # Strict upper-layer barrier across the entire selected area:
 # do not issue deeper mining jobs while any shallow block remains.
 var pending: Array[Dictionary] = []
 var highest_remaining := -1
 var sequence_heads := {}
 for key in columns.keys():
  var next := _next_solid(key)
  if next.y < 0 or (mining.is_tree_above(next) and not bool(sequences.get(key,{}).get("stair",false))):
   if active.has(key):
    var job: Vector3i = active[key]
    if owned.has(job):
     mining.cancel(job)
     owned.erase(job)
     unqueued.emit(job)
    active.erase(key)
   columns.erase(key)
   sequences.erase(key)
   paused_columns.erase(key)
   priority_columns.erase(key)
   continue
  if sequences.has(key):
   var group := int(sequences[key]["group"])
   var stage := int(sequences[key]["stage"])
   sequence_heads[group] = mini(int(sequence_heads.get(group,stage)),stage)
  elif not paused_columns.has(key) and not mining.storage_protection.has(next):
   highest_remaining = maxi(highest_remaining,next.y)
  pending.append({"key":key,"next":next})
 for entry in pending:
  var target: Vector3i = entry["next"]
  var key: Vector2i = entry["key"]
  if _eligible(key,target,highest_remaining,sequence_heads):
   clearance_targets[key] = target.y
  elif (sequences.has(key) or paused_columns.has(key)) and mining.designations.has(target):
   mining.cancel(target)
   owned.erase(target)
   active.erase(key)
   unqueued.emit(target)
 pending.sort_custom(func(a: Dictionary,b: Dictionary) -> bool: return priority_columns.has(a["key"]) and not priority_columns.has(b["key"]))
 # Pause lower unassigned jobs; let workers finish jobs already reserved.
 for key in active.keys():
  if not columns.has(key):
   active.erase(key)
   continue
  var target: Vector3i = active[key]
  if not _eligible(key,target,highest_remaining,sequence_heads) and owned.has(target) and int(mining.designations.get(target,0)) == 0:
   mining.cancel(target)
   owned.erase(target)
   active.erase(key)
   unqueued.emit(target)
 # Rotate a few unreachable/unassigned slots at the existing one-second
 # refresh, never release a worker's reservation or exceed the active cap.
 var deferred := {}
 if rotate_pending and active.size() >= MAX_ACTIVE:
  var waiting := 0
  for entry in pending:
   var target: Vector3i = entry["next"]
   if _eligible(entry["key"],target,highest_remaining,sequence_heads) and not active.has(entry["key"]) and not mining.is_protected(target): waiting += 1
  var slots := mini(4,waiting)
  for key in active.keys():
   if slots <= 0: break
   var target: Vector3i = active[key]
   if int(mining.designations.get(target,-1)) != 0: continue
   mining.cancel(target)
   owned.erase(target)
   active.erase(key)
   unqueued.emit(target)
   deferred[key] = true
   slots -= 1
 for entry in pending:
  if active.size() >= MAX_ACTIVE:
   break
  if deferred.has(entry["key"]): continue
  if not _eligible(entry["key"],entry["next"],highest_remaining,sequence_heads):
   continue
  var key: Vector2i = entry["key"]
  var next: Vector3i = entry["next"]
  if active.has(key):
   continue
  if mining.designations.has(next):
   active[key] = next
   owned[next] = true
   continue
  if mining.designate(next):
   active[key] = next
   owned[next] = true
   queued.emit(next)

func _eligible(key: Vector2i,target: Vector3i,highest: int,heads: Dictionary) -> bool:
 if paused_columns.has(key) or mining.storage_protection.has(target): return false
 if not sequences.has(key): return target.y == highest
 var group := int(sequences[key]["group"])
 return int(sequences[key]["stage"]) == int(heads.get(group,-1))

func cancel_area(first: Vector3i,last: Vector3i) -> int:
 var keys: Array[Vector2i] = []
 for key in columns.keys():
  if key.x >= mini(first.x,last.x) and key.x <= maxi(first.x,last.x) and key.y >= mini(first.z,last.z) and key.y <= maxi(first.z,last.z): keys.append(key)
 return cancel_columns(keys)

func cancel_columns(keys: Array) -> int:
 # Cutting a hole in the middle of an unfinished staircase would strand
 # later treads. Cancel its dependent suffix, not unrelated orders.
 var expanded := keys.duplicate()
 for key in keys:
  if not bool(sequences.get(key,{}).get("stair",false)): continue
  var group: int = sequences[key]["group"]
  var stage: int = sequences[key]["stage"]
  for later in sequences:
   if int(sequences[later]["group"]) == group and int(sequences[later]["stage"]) >= stage and not expanded.has(later): expanded.append(later)
 var count := 0
 for key in expanded:
  if not columns.has(key): continue
  if active.has(key):
   var p: Vector3i = active[key]
   mining.cancel(p)
   owned.erase(p)
   unqueued.emit(p)
   active.erase(key)
  columns.erase(key)
  sequences.erase(key)
  paused_columns.erase(key)
  priority_columns.erase(key)
  clearance_targets.erase(key)
  var surface := actual_surface(terrain,key.x,key.y)
  if surface >= 0: authorize_bottom(key,surface+1)
  count += 1
 return count

# Area controls change only still-pending plans, not completed terrain.
func set_column_state(keys: Array,mode: String) -> int:
 var changed := 0
 for key in keys:
  if not columns.has(key): continue
  match mode:
   "pause": paused_columns[key] = true
   "resume": paused_columns.erase(key)
   "high": priority_columns[key] = true
   "normal": priority_columns.erase(key)
   _: continue
  changed += 1
 if changed > 0: schedule(true)
 return changed

# Read-only diagnosis for the HUD. No path search, reservation, or terrain
# mutation: derive the reason from the same live planner state.
func column_status(key: Vector2i) -> String:
 if not columns.has(key): return ""
 if paused_columns.has(key): return "Paused"
 if terrain == null or mining == null: return "Excavation unavailable"
 var p := _next_solid(key)
 if p.y < 0: return "Complete"
 if sequences.has(key):
  var seq: Dictionary = sequences[key]
  for other in sequences:
   if other != key and columns.has(other) and int(sequences[other]["group"]) == int(seq["group"]) and int(sequences[other]["stage"]) < int(seq["stage"]):
    return "Waiting for earlier tunnel stage"
 if active.has(key) and int(mining.designations.get(active[key],0)) > 0: return "Worker assigned"
 if mining.storage_protection.has(p): return "Blocked by stockpile: remove the storage site or cancel this excavation"
 if mining.is_protected(p): return "Waiting for safe clearance or protected block"
 if not clearance_targets.has(key): return "Waiting for upper excavation layer"
 if active.has(key): return "Ready: waiting for eligible worker or route"
 return "Waiting for excavation slot"

func remaining_blocks() -> int:
 if terrain == null: return 0
 var count := 0
 for key in columns:
  var limits: Dictionary = columns[key]
  for y in range(int(limits["bottom"]),int(limits["top"])+1):
   if terrain.block_at(Vector3i(key.x,y,key.y)) not in [World.Block.AIR,World.Block.WATER]: count += 1
 return count

func snapshot() -> Dictionary:
 var records: Array = []
 for key in columns:
  var limits: Dictionary = columns[key]
  records.append([key.x,key.y,int(limits["top"]),int(limits["bottom"])])
 var floors: Array = []
 if mining != null:
  for key in mining.manual_bottoms:
   floors.append([key.x,key.y,int(mining.manual_bottoms[key])])
 var sequence_rows: Array = []
 for key in sequences:
  if columns.has(key): sequence_rows.append([key.x,key.y,int(sequences[key]["group"]),int(sequences[key]["stage"]),bool(sequences[key].get("stair",false))])
 var controls: Array = []
 for key in columns:
  if paused_columns.has(key) or priority_columns.has(key): controls.append([key.x,key.y,paused_columns.has(key),priority_columns.has(key)])
 return {"columns":records,"manual_bottoms":floors,"sequences":sequence_rows,"controls":controls}

func restore(data: Dictionary) -> void:
 reset()
 if terrain == null:
  return
 if mining != null:
  mining.manual_bottoms.clear()
  var floors = data.get("manual_bottoms",[])
  if floors is Array:
   for row in floors:
    if not row is Array or row.size() != 3: continue
    var valid_floor := true
    for value in row:
     if not (value is int or value is float) or not is_finite(float(value)) or float(value) != floor(float(value)):
      valid_floor = false
    if not valid_floor: continue
    var bottom := int(row[2])
    if bottom < 0 or bottom >= World.HEIGHT: continue
    authorize_bottom(Vector2i(int(row[0]),int(row[1])),bottom)
 var records = data.get("columns",[])
 if not records is Array:
  return
 for row in records:
  if columns.size() >= MAX_COLUMNS:
   break
  if not row is Array or row.size() != 4:
   continue
  var valid := true
  for item in row:
   if not (item is int or item is float) or float(item) != floor(float(item)):
    valid = false
  if not valid:
   continue
  var top := int(row[2])
  var bottom := int(row[3])
  if top < 1 or top > World.HEIGHT-2 or bottom < 1 or bottom > top or top-bottom+1 > MAX_DEPTH:
   continue
  var key := Vector2i(int(row[0]),int(row[1]))
  if mining != null and mining.is_tree_above(Vector3i(key.x,top,key.y)):
   continue
  columns[key] = {"top":top,"bottom":bottom}
  authorize_bottom(key,bottom)
  _discard_other_layers(key,_next_solid(key))
 var sequence_rows = data.get("sequences",[])
 var group_ids := {}
 if sequence_rows is Array:
  for row in sequence_rows:
   if not row is Array or row.size() not in [4,5]: continue
   if row.size() == 5 and not row[4] is bool: continue
   var valid_sequence := true
   for value in row.slice(0,4):
    if not (value is int or value is float) or not is_finite(float(value)) or float(value) != floor(float(value)): valid_sequence = false
   if not valid_sequence: continue
   var key := Vector2i(int(row[0]),int(row[1]))
   var group := int(row[2])
   var stage := int(row[3])
   if not columns.has(key) or sequences.has(key) or group <= 0 or stage < 0 or stage >= MAX_COLUMNS: continue
   if not group_ids.has(group):
    group_ids[group] = next_sequence_group
    next_sequence_group += 1
   sequences[key] = {"group":group_ids[group],"stage":stage,"stair":row.size() == 5 and bool(row[4])}
 var controls = data.get("controls",[])
 if controls is Array:
  for row in controls:
   if not row is Array or row.size() != 4: continue
   if not (row[0] is int or row[0] is float) or not (row[1] is int or row[1] is float) or not row[2] is bool or not row[3] is bool: continue
   var key := Vector2i(int(row[0]),int(row[1]))
   if not columns.has(key): continue
   if row[2]: paused_columns[key] = true
   if row[3]: priority_columns[key] = true
 schedule()
