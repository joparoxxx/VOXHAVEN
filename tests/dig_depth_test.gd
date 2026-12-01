extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Save = preload("res://world/world_save.gd")
const Nav = preload("res://colony/navigation.gd")

class FlatWorld extends "res://world/voxel_world.gd":
 func surface_at(_x: int,_z: int) -> int: return 49
 func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

# Real job completion at depth one: neither old reservations nor autonomous
# mining may remove the remaining floor, including after a reload.
func _check_exact_stop() -> bool:
 var world := FlatWorld.new(42)
 for x in range(-2,4):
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
 var worker = colony.colonists[0]
 worker.job_role = "Builder"
 colony.colonists[1].health = 0.0
 colony.colonists[2].health = 0.0
 var ok := colony.mining.designate(below)
 # An older deep designation must be removed by the new x1 order.
 ok = ok and colony.dig.request_area(top,top,1) == 1
 ok = ok and not colony.mining.designations.has(below)
 ok = ok and colony.mining.reserve(worker)
 for step in worker.route:
  worker.position = step
 worker.route.clear()
 ok = ok and colony.mining.complete(worker)
 ok = ok and world.block_at(top) == World.Block.AIR and colony.dig.columns.is_empty()
 ok = ok and not colony.mining.designate(below)
 # Attempt autonomous discovery repeatedly across the entire search window.
 worker.job_role = "Miner"
 for i in range(24):
  colony.discovery.find_ore(worker,world,colony.mining)
 ok = ok and not colony.mining.designations.has(below)
 # A stale assignment must also fail at the final terrain mutation.
 colony.mining.designations[below] = worker.id
 colony.mining.assignments[worker.id] = below
 colony.mining.work_positions[worker.id] = worker.position
 ok = ok and not colony.mining.complete(worker) and not colony.mining.designations.has(below)
 ok = ok and world.block_at(below) == World.Block.COPPER
 var restored := Colony.new()
 restored.initialize(Vector3i(-1,50,0))
 restored.terrain = world
 restored.mining.terrain = world
 restored.dig.terrain = world
 restored.mining.restore_jobs([below])
 restored.dig.restore(colony.dig.snapshot())
 ok = ok and not restored.mining.designations.has(below) and not restored.mining.designate(below)
 # A fresh explicit order may deepen by one additional layer.
 ok = ok and restored.dig.request_area(below,below,1) == 1
 ok = ok and restored.mining.manual_bottoms.get(Vector2i.ZERO) == 48
 ok = ok and restored.mining.designations.has(below)
 ok = ok and not restored.mining.designate(below+Vector3i.DOWN)
 # Changing a still-pending x3 order to x1 must replace its old lower limit.
 var another := Vector3i(2,49,1)
 ok = ok and restored.dig.request_area(another,another,3) == 1
 ok = ok and restored.dig.request_area(another,another,1,true) == 1
 ok = ok and int(restored.dig.columns[Vector2i(2,1)]["bottom"]) == another.y
 ok = ok and restored.mining.manual_bottoms.get(Vector2i(2,1)) == 49
 ok = ok and not restored.mining.designate(another+Vector3i.DOWN)
 if not ok: printerr("Exact depth stop failed: columns=",restored.dig.columns," floors=",restored.mining.manual_bottoms)
 return ok

func _check_deep_area() -> bool:
 var world := FlatWorld.new(42)
 for x in range(-3,6):
  for z in range(-3,7):
   for y in range(41,50): world.set_block(Vector3i(x,y,z),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(-1,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.dig.terrain = world
 colony.set_role(1,"Builder")
 colony.set_role(2,"Builder")
 colony.colonists[1].position = Vector3i(3,50,3)
 colony.colonists[2].health = 0.0
 var mined_layers: Array[int] = []
 colony.mining.mined.connect(func(p: Vector3i,_block: int) -> void: mined_layers.append(p.y))
 if colony.dig.request_area(Vector3i(0,49,0),Vector3i(2,49,3),8) != 12: return false
 var safe := true
 for tick in range(1600):
  colony.advance(Colony.STEP)
  var first = colony.colonists[0]
  var second = colony.colonists[1]
  safe = safe and first.position != second.position and Nav.standable(world,first.position) and Nav.standable(world,second.position)
  if colony.dig.columns.is_empty(): break
 var ok := safe and mined_layers.size() == 96 and colony.dig.columns.is_empty() and colony.mining.designations.is_empty()
 for i in range(1,mined_layers.size()):
  ok = ok and mined_layers[i] <= mined_layers[i-1]
 for x in range(3):
  for z in range(4):
   for y in range(42,50): ok = ok and world.block_at(Vector3i(x,y,z)) == World.Block.AIR
   ok = ok and world.block_at(Vector3i(x,41,z)) == World.Block.STONE
 var total := 0
 for cell in colony.mining.drops:
  total += int(colony.mining.drops[cell]["count"])
  ok = ok and Nav.standable(world,cell)
 ok = ok and total == 96
 if not ok: printerr("FAIL: 3x4 x8 actual excavation: mined=",mined_layers.size()," safe=",safe," drops=",total," pending=",colony.dig.columns)
 return ok

func _check_fair_rotation() -> bool:
 var world := FlatWorld.new(42)
 for x in range(-2,5):
  for z in range(-2,5): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(-1,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.dig.terrain = world
 colony.colonists[1].health = 0.0
 colony.colonists[2].health = 0.0
 if colony.dig.request_area(Vector3i(0,49,0),Vector3i(3,49,3),1) != 16: return false
 if not colony.mining.reserve(colony.colonists[0]): return false
 var assigned: Vector3i = colony.mining.assignments[1]
 var later := Vector3i(3,49,3)
 var ok := not colony.mining.designations.has(later)
 colony.dig.schedule(true)
 ok = ok and colony.mining.designations.has(later) and colony.mining.assignments.get(1) == assigned and colony.dig.active.size() <= colony.dig.MAX_ACTIVE
 if not ok: printerr("FAIL: bounded excavation slot rotation")
 return ok

func _initialize() -> void:
 var deep_ok := _check_exact_stop()
 var actual_deep_ok := _check_deep_area()
 var fair_ok := _check_fair_rotation()
 var sequence_ok := _check_tunnel_controls()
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
 ok = ok and deep_ok and actual_deep_ok and fair_ok and sequence_ok
 if not ok:
  print("Dig diagnostic: columns=",colony.dig.columns," jobs=",colony.mining.designations," restored=",another.dig.columns," removed=",removed)
 print("Area selection excavation depth and persistence: ","PASS" if ok else "FAIL")
 quit(0 if ok else 1)

func _check_tunnel_controls() -> bool:
 var world := FlatWorld.new(42)
 for x in range(3):
  for y in range(48,52): world.set_block(Vector3i(x,y,0),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(-1,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.dig.terrain = world
 var bounds := {}
 for x in range(3): bounds[Vector2i(x,0)] = {"top":51,"bottom":50,"stage":x}
 var head := Vector3i(0,51,0)
 var next := Vector3i(1,51,0)
 var ok: bool = colony.dig.request_bounds(bounds) == 3 and colony.mining.designations.has(head) and not colony.mining.designations.has(next)
 ok = ok and colony.dig.set_column_state([Vector2i.ZERO],"pause") == 1
 ok = ok and not colony.mining.designations.has(head) and not colony.mining.designations.has(next)
 colony.dig.set_column_state([Vector2i.ZERO],"high")
 var copy := Colony.new()
 copy.initialize(Vector3i(-1,50,0))
 copy.terrain = world
 copy.mining.terrain = world
 copy.dig.terrain = world
 copy.dig.restore(colony.dig.snapshot())
 ok = ok and copy.dig.paused_columns.has(Vector2i.ZERO) and copy.dig.priority_columns.has(Vector2i.ZERO)
 copy.dig.set_column_state([Vector2i.ZERO],"resume")
 ok = ok and copy.mining.designations.has(head) and not copy.mining.designations.has(next)
 copy.mining.cancel(head)
 world.set_block(head,World.Block.AIR)
 copy.dig.schedule()
 var foot := head+Vector3i.DOWN
 ok = ok and copy.mining.designations.has(foot) and not copy.mining.designations.has(next)
 copy.mining.cancel(foot)
 world.set_block(foot,World.Block.AIR)
 copy.dig.schedule()
 ok = ok and copy.mining.designations.has(next) and copy.dig.remaining_blocks() == 4
 if not ok: printerr("FAIL: staged tunnel and persisted order controls")
 return ok
