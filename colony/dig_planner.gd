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

func reset() -> void:
 columns.clear()
 active.clear()
 owned.clear()
 clearance_targets.clear()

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
 var extra := 0
 for z in range(min_z,max_z+1):
  for x in range(min_x,max_x+1):
   if not columns.has(Vector2i(x,z)):
    extra += 1
 if columns.size()+extra > MAX_COLUMNS:
  return 0
 var planned := 0
 for z in range(min_z,max_z+1):
  for x in range(min_x,max_x+1):
   var key := Vector2i(x,z)
   # Ordinary overlapping orders retain depth. A new explicit confirmation
   # with a different depth replaces the pending plan from the current surface.
   if columns.has(key):
    var existing: Dictionary = columns[key]
    if not revise_depth or int(existing["top"])-int(existing["bottom"])+1 == depth:
     continue
   # Actual solid surface, including placed blocks and previous excavation.
   var surface := actual_surface(terrain,x,z)
   var top := Vector3i(x,surface,z)
   if surface <= 0 or mining.is_tree_above(top) or terrain.furniture_support(top):
    continue
   # Living workers are temporary blockers, not a reason to discard depth.
   var floor_y := maxi(1,surface-depth+1)
   if columns.has(key):
    cancel_area(top,top)
   columns[key] = {"top":surface,"bottom":floor_y}
   authorize_bottom(key,floor_y)
   _discard_other_layers(key,top)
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
 for key in columns.keys():
  var next := _next_solid(key)
  if next.y < 0 or mining.is_tree_above(next):
   if active.has(key):
    var job: Vector3i = active[key]
    if owned.has(job):
     mining.cancel(job)
     owned.erase(job)
     unqueued.emit(job)
    active.erase(key)
   columns.erase(key)
   continue
  highest_remaining = maxi(highest_remaining,next.y)
  pending.append({"key":key,"next":next})
 for entry in pending:
  var target: Vector3i = entry["next"]
  if target.y == highest_remaining:
   clearance_targets[entry["key"]] = target.y
 # Pause lower unassigned jobs; let workers finish jobs already reserved.
 for key in active.keys():
  if not columns.has(key):
   active.erase(key)
   continue
  var target: Vector3i = active[key]
  if target.y < highest_remaining and owned.has(target) and int(mining.designations.get(target,0)) == 0:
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
   if target.y == highest_remaining and not active.has(entry["key"]) and not mining.is_protected(target): waiting += 1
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
  if Vector3i(entry["next"]).y != highest_remaining:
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

func cancel_area(first: Vector3i,last: Vector3i) -> int:
 var count := 0
 for key in columns.keys():
  if key.x < mini(first.x,last.x) or key.x > maxi(first.x,last.x):
   continue
  if key.y < mini(first.z,last.z) or key.y > maxi(first.z,last.z):
   continue
  if active.has(key):
   var p: Vector3i = active[key]
   mining.cancel(p)
   owned.erase(p)
   unqueued.emit(p)
   active.erase(key)
  columns.erase(key)
  clearance_targets.erase(key)
  var surface := actual_surface(terrain,key.x,key.y)
  if surface >= 0: authorize_bottom(key,surface+1)
  count += 1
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
 return {"columns":records,"manual_bottoms":floors}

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
 schedule()
