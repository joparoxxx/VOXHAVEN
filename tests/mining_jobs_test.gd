extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Save = preload("res://world/world_save.gd")
const Resources = preload("res://colony/resource_types.gd")

class FlatWorld extends "res://world/voxel_world.gd":
 func _init() -> void: super(42)
 func surface_at(_x: int,_z: int) -> int: return 49
 func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _initialize() -> void:
 var world := World.new(42)
 for x in range(6):
  for z in range(-1, 2):
   world.set_block(Vector3i(x, 49, z), World.Block.STONE)
   world.set_block(Vector3i(x, 50, z), World.Block.AIR)
   world.set_block(Vector3i(x, 51, z), World.Block.AIR)
 var colony := Colony.new()
 colony.initialize(Vector3i(0, 50, 0))
 colony.terrain = world
 colony.mining.terrain = world
 # Keep the test deterministic by disabling the other two simulated workers.
 colony.colonists[1].health = 0.0
 colony.colonists[2].health = 0.0
 var target := Vector3i(3, 49, 0)
 var events: Array = []
 colony.mining.mined.connect(func(p: Vector3i, block: int) -> void: events.append([p, block]))
 var ok := colony.mining.designate(target)
 ok = ok and not colony.mining.designate(target)
 ok = ok and not colony.mining.designate(Vector3i(0, 55, 0))
 # Stop on the mining signal before the logistics system collects the drop.
 # Mining must produce the correct resource immediately, independently of hauling.
 # Advance exactly one locomotion tick at a time; observe the resource
 # immediately when mined, before the later hauling transaction can claim it.
 for step in range(80):
  colony.advance(Colony.STEP)
  if not events.is_empty():
   break
 var mined := world.block_at(target) == World.Block.AIR
 var drop_created := colony.mining.drops.has(target)
 ok = ok and mined
 ok = ok and colony.mining.designations.is_empty()
 ok = ok and colony.mining.assignments.is_empty()
 ok = ok and events.size() == 1
 ok = ok and drop_created
 if drop_created:
  ok = ok and int(colony.mining.drops[target]["block"]) == World.Block.STONE
  ok = ok and int(colony.mining.drops[target]["count"]) == 1

 # Hauling runs on later ticks and should transfer the item into depot stock.
 for step in range(30):
  if colony.logistics.stored_units() >= 1:
   break
  colony.advance(1.0)
 var delivered: bool = int(colony.logistics.inventory.get(World.Block.STONE, 0)) == 1
 ok = ok and delivered
 ok = ok and colony.logistics.unhauled_units() == 0
 ok = ok and colony.logistics.carried.is_empty()
 if not ok:
  print("Mining diagnostic: mined=", mined, " events=", events.size(), " immediate_drop=", drop_created, " stored=", colony.logistics.stored_units(), " unhauled=", colony.logistics.unhauled_units(), " worker=", colony.colonists[0].activity, " position=", colony.colonists[0].position)

 var pending := Vector3i(4, 49, 0)
 ok = ok and colony.mining.designate(pending)
 var path := "user://voxhaven-mining-test.json"
 ok = ok and Save.save(world, path, colony.mining.jobs_snapshot())
 var restored := Save.restore(path)
 var pending_jobs := Save.restore_mining_jobs(path)
 ok = ok and restored != null and pending_jobs.size() == 1 and pending_jobs.has(pending)
 ok = ok and colony.mining.cancel(pending)
 ok = ok and colony.mining.designations.is_empty()
 DirAccess.remove_absolute(path)
 if not ok:
  print("Mining persistence diagnostic: pending_jobs=", pending_jobs, " saved=", restored != null, " target_block=", world.block_at(target), " mining_jobs=", colony.mining.designations)
 var demolition_ok := _demolition_safety()
 print("Furniture demolition safety and salvage: ","PASS" if demolition_ok else "FAIL")
 print("Mining jobs, resources and persistence: ", "PASS" if ok else "FAIL")
 quit(0 if ok and demolition_ok else 1)

# Exercise real reservations and the final mutation boundary, not merely
# the terrain furniture deletion API.
func _demolition_safety() -> bool:
 var world := FlatWorld.new()
 for x in range(-3,9):
  for z in range(-3,6): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(2,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 var jobs = colony.mining
 var worker = colony.colonists[0]
 var other = colony.colonists[1]
 colony.set_role(worker.id,"Builder")
 worker.position = Vector3i(2,50,0)
 other.health = 0.0
 colony.colonists[2].health = 0.0
 var bed := Vector3i(3,50,0)
 var tail := bed+Vector3i.BACK
 if not world.place_furniture(bed,"bed"): return false
 # Neither furniture floor may be removed while the bed exists.
 if jobs.designate(bed+Vector3i.DOWN) or jobs.designate(tail+Vector3i.DOWN): return false
 if not jobs.designate(bed) or not jobs.reserve(worker): return false
 # A living colonist enters the second footprint column after assignment.
 other.health = 100.0
 other.position = tail+Vector3i.UP
 if jobs.complete(worker) or not world.furniture.has(bed) or not jobs.designations.has(bed) or jobs.has_assignment(worker.id) or not jobs.drops.is_empty(): return false
 if jobs.reserve(worker): return false
 other.health = 0.0
 worker.position = bed+Vector3i.LEFT
 if not jobs.reserve(worker): return false
 # Revalidation rejects a stale stand that is now outside work reach.
 worker.position = Vector3i(-2,50,-2)
 jobs.work_positions[worker.id] = worker.position
 if jobs.complete(worker) or not jobs.designations.has(bed) or not jobs.drops.is_empty(): return false
 worker.position = bed+Vector3i.LEFT
 if not jobs.reserve(worker): return false
 jobs.storage_protection[tail] = true
 if jobs.complete(worker) or not world.furniture.has(bed): return false
 jobs.storage_protection.erase(tail)
 if not jobs.reserve(worker): return false
 # Full unhauled-drop ledger must not delete the bed or its refund.
 for i in jobs.MAX_DROPS: jobs.drops[Vector3i(1000+i,49,0)] = {"block":World.Block.STONE,"count":1}
 if jobs.complete(worker) or not world.furniture.has(bed) or not jobs.designations.has(bed) or jobs.drops.size() != jobs.MAX_DROPS: return false
 jobs.drops.clear()
 if not jobs.reserve(worker) or not jobs.complete(worker): return false
 if world.furniture.has(bed) or world.furniture_cells.has(tail) or jobs.designations.has(bed) or jobs.complete(worker): return false
 if jobs.drops.size() != 1 or jobs.drops.get(bed,{}).get("count",0) != 2 or jobs.drops.get(bed,{}).get("block",-1) != Resources.WOOD: return false
 # A door can be walked through while open; final removal must still
 # wait for a worker who entered the doorway after reservation.
 var door := Vector3i(5,50,2)
 worker.position = door+Vector3i.LEFT
 if not world.place_furniture(door,"door") or not jobs.designate(door) or not jobs.reserve(worker): return false
 other.health = 100.0
 other.position = door
 if jobs.complete(worker) or not world.furniture.has(door) or not jobs.designations.has(door): return false
 other.health = 0.0
 if not jobs.reserve(worker) or not jobs.complete(worker): return false
 return not world.furniture.has(door) and not world.furniture_cells.has(door+Vector3i.UP) and jobs.drops.size() == 2 and jobs.drops.get(door,{}).get("block",-1) == Resources.WOOD and jobs.drops.get(door,{}).get("count",0) == 2 and not jobs.complete(worker)
