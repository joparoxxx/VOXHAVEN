extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Save = preload("res://world/world_save.gd")

class FlatWorld extends "res://world/voxel_world.gd":
 func surface_at(_x: int,_z: int) -> int: return 49
 func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

# Actual reservation, legal path, extraction and automatic next-layer
# scheduling. Do not fake success by deleting blocks in the test.
func _check_eight_layer_pit() -> bool:
 var world := FlatWorld.new(42)
 for x in range(-2,5):
  for z in range(-2,5):
   for y in range(41,50):
    world.set_block(Vector3i(x,y,z),World.Block.STONE)
 # Placed blocks higher than the procedural surface must be seen too.
 world.set_block(Vector3i(4,51,4),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(-1,50,1))
 colony.terrain = world
 colony.mining.terrain = world
 colony.dig.terrain = world
 var worker = colony.colonists[0]
 worker.job_role = "Builder"
 colony.colonists[1].health = 0.0
 colony.colonists[2].health = 0.0
 worker.position = Vector3i(1,50,1)
 var ok := colony.dig.request_area(Vector3i(0,49,0),Vector3i(2,49,2),8) == 9
 ok = ok and colony.dig.columns.size() == 9 and not colony.mining.designations.has(Vector3i(1,49,1))
 # Temporary occupancy retains the target and exact floor.
 worker.position = Vector3i(-1,50,1)
 colony.dig.schedule()
 var completed := 0
 var last_y := 50
 for attempt in range(72):
  if not colony.mining.reserve(worker):
   printerr("Deep excavation could not reserve step ",attempt," columns=",colony.dig.columns," jobs=",colony.mining.designations)
   return false
  var target: Vector3i = colony.mining.assignments[worker.id]
  ok = ok and target.y <= last_y and target.y >= 42
  last_y = target.y
  for step in worker.route:
   worker.position = step
  worker.route.clear()
  if not colony.mining.complete(worker):
   printerr("Deep extraction failed at ",target," stand=",worker.position)
   return false
  completed += 1
 ok = ok and completed == 72 and colony.dig.columns.is_empty() and colony.mining.designations.is_empty()
 for x in range(3):
  for z in range(3):
   for y in range(42,50):
    ok = ok and world.block_at(Vector3i(x,y,z)) == World.Block.AIR
   ok = ok and world.block_at(Vector3i(x,41,z)) == World.Block.STONE
 var resources := 0
 for p in colony.mining.drops:
  resources += int(colony.mining.drops[p]["count"])
  # All extracted resources should be reachable from the rim.
  ok = ok and p.y >= 49
 ok = ok and resources == 72
 ok = ok and colony.dig.request_area(Vector3i(4,49,4),Vector3i(4,49,4),3) == 1
 ok = ok and int(colony.dig.columns[Vector2i(4,4)]["top"]) == 51 and int(colony.dig.columns[Vector2i(4,4)]["bottom"]) == 49
 if not ok: printerr("Eight-layer excavation diagnostic: completed=",completed," resources=",resources," columns=",colony.dig.columns)
 return ok

# A one-layer command must stop even if a Miner discovers ore immediately
# beneath it. Exercise the real break, stale order and save/reload guards.
func _check_one_layer_limit() -> bool:
 var world := FlatWorld.new(42)
 for x in range(-2,3):
  for z in range(-2,3):
   for y in range(46,50):
    world.set_block(Vector3i(x,y,z),World.Block.STONE)
 var top := Vector3i(0,49,0)
 var below := top+Vector3i.DOWN
 world.set_block(below,World.Block.COPPER)
 var colony := Colony.new()
 colony.initialize(Vector3i(-1,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.dig.terrain = world
 colony.colonists[1].health = 0.0
 colony.colonists[2].health = 0.0
 var worker = colony.colonists[0]
 worker.job_role = "Builder"
 var ok := colony.mining.designate(below)
 ok = ok and colony.dig.request_area(top,top,3) == 1
 # Reconfirming a changed depth replaces the old plan, not the terrain.
 ok = ok and colony.dig.request_area(top,top,1,true) == 1
 ok = ok and int(colony.dig.columns[Vector2i.ZERO]["bottom"]) == top.y
 ok = ok and not colony.mining.designations.has(below)
 if not colony.mining.reserve(worker): return false
 for step in worker.route: worker.position = step
 worker.route.clear()
 if not colony.mining.complete(worker): return false
 ok = ok and world.block_at(top) == World.Block.AIR and world.block_at(below) == World.Block.COPPER
 ok = ok and colony.dig.columns.is_empty() and not colony.mining.designate(below)
 # A stale job that somehow bypasses designation must still not be broken.
 colony.mining.designations[below] = worker.id
 colony.mining.assignments[worker.id] = below
 colony.mining.work_positions[worker.id] = worker.position
 ok = ok and not colony.mining.complete(worker) and not colony.mining.designations.has(below)
 worker.job_role = "Miner"
 for attempt in range(20):
  colony.discovery.find_ore(worker,world,colony.mining)
 ok = ok and not colony.mining.designations.has(below) and world.block_at(below) == World.Block.COPPER
 var clone := Colony.new()
 clone.initialize(worker.position)
 clone.terrain = world
 clone.mining.terrain = world
 clone.dig.terrain = world
 clone.mining.restore_jobs([below])
 clone.dig.restore(colony.dig.snapshot())
 ok = ok and not clone.mining.designations.has(below) and not clone.mining.designate(below)
 ok = ok and clone.dig.request_area(below,below,1) == 1 and clone.mining.designations.has(below)
 if not ok: printerr("One-layer depth guard failed")
 return ok

func _initialize() -> void:
 var one_layer_ok := _check_one_layer_limit()
 var deep_ok := _check_eight_layer_pit()
 var world := World.new(912)
 for x in range(1,5):
  for z in range(1,5):
   for y in range(45,50):
    world.set_block(Vector3i(x,y,z),World.Block.STONE)
   world.set_block(Vector3i(x,50,z),World.Block.AIR)
   world.set_block(Vector3i(x,51,z),World.Block.AIR)
 var colony := Colony.new()
 colony.initialize(Vector3i(0,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.dig.terrain = world
 var ok := colony.dig.request_area(Vector3i(2,49,2),Vector3i(3,49,3),3) == 4
 ok = ok and colony.dig.columns.size() == 4 and colony.mining.designations.size() == 4
 ok = ok and colony.dig.request_area(Vector3i(0,49,0),Vector3i(20,49,20),2) == 0
 ok = ok and colony.dig.request_area(Vector3i(2,49,2),Vector3i(2,49,2),9) == 0
 # Higher blocks across the WHOLE excavation are cleared before any
 # colonist gets an order to descend to the lower stratum.
 var top := Vector3i(2,49,2)
 ok = ok and colony.mining.designations.has(top)
 colony.mining.cancel(top)
 world.set_block(top,World.Block.AIR)
 colony.dig.schedule()
 var second := Vector3i(2,48,2)
 ok = ok and not colony.mining.designations.has(second)
 for x in range(2,4):
  for z in range(2,4):
   var p := Vector3i(x,49,z)
   if p == top:
    continue
   colony.mining.cancel(p)
   world.set_block(p,World.Block.AIR)
 colony.dig.schedule()
 ok = ok and colony.mining.designations.has(second)
 colony.mining.cancel(second)
 world.set_block(second,World.Block.AIR)
 colony.dig.schedule()
 ok = ok and not colony.mining.designations.has(Vector3i(2,47,2))
 for x in range(2,4):
  for z in range(2,4):
   var p := Vector3i(x,48,z)
   if p == second:
    continue
   colony.mining.cancel(p)
   world.set_block(p,World.Block.AIR)
 colony.dig.schedule()
 ok = ok and colony.mining.designations.has(Vector3i(2,47,2))
 # Planner must keep the request bounded and preserve lower tiers for later.
 ok = ok and colony.dig.active.size() <= colony.dig.MAX_ACTIVE
 # Different column heights must be detected from the actual topmost block.
 world.set_block(Vector3i(3,49,2),World.Block.AIR)
 world.set_block(Vector3i(3,48,2),World.Block.AIR)
 colony.dig.cancel_area(Vector3i(3,49,2),Vector3i(3,49,2))
 ok = ok and colony.dig.request_area(Vector3i(3,49,2),Vector3i(3,49,2),3) == 1
 ok = ok and int(colony.dig.columns[Vector2i(3,2)]["top"]) == 47
 var path := "user://voxhaven-depth-test.json"
 ok = ok and Save.save(world,path,colony.mining.jobs_snapshot(),{}, {},colony.dig.snapshot())
 var restored := Save.restore(path)
 var restored_jobs := Save.restore_mining_jobs(path)
 var saved_dig := Save.restore_dig(path)
 var another := Colony.new()
 another.initialize(Vector3i(0,50,0))
 another.terrain = restored
 another.mining.terrain = restored
 another.dig.terrain = restored
 another.mining.restore_jobs(restored_jobs)
 another.dig.restore(saved_dig)
 ok = ok and restored != null and another.dig.columns.size() == 4
 ok = ok and another.mining.designations.has(Vector3i(2,47,2))
 var removed := another.dig.cancel_area(Vector3i(2,49,2),Vector3i(3,49,3))
 ok = ok and removed == 4 and another.dig.columns.is_empty()
 DirAccess.remove_absolute(path)
 ok = ok and deep_ok and one_layer_ok
 if not ok:
  print("Dig diagnostic: columns=",colony.dig.columns," jobs=",colony.mining.designations," restored=",another.dig.columns," removed=",removed)
 print("Area selection excavation depth and persistence: ","PASS" if ok else "FAIL")
 quit(0 if ok else 1)
