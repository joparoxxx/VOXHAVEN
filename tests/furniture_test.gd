extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Save = preload("res://world/world_save.gd")
const Nav = preload("res://colony/navigation.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Builder = preload("res://colony/builder_jobs.gd")
const Resources = preload("res://colony/resource_types.gd")
const WorldView = preload("res://world/world_view.gd")

class FlatWorld extends "res://world/voxel_world.gd":
 func _init() -> void: super(42)
 func surface_at(_x: int, _z: int) -> int: return 49
 func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _initialize() -> void:
 var world := FlatWorld.new()
 for x in range(-2,7):
  for z in range(-2,5): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 var door := Vector3i(1,50,0)
 var bed := Vector3i(3,50,0)
 var ok: bool = world.place_furniture(door,"door") and world.place_furniture(bed,"bed")
 ok = ok and Nav.standable(world,door) and not Nav.standable(world,bed) and not Nav.standable(world,bed+Vector3i.BACK)
 ok = ok and not world.set_door_open(door,false,[door]) and bool(world.furniture[door]["open"])
 ok = ok and world.set_door_open(door,false) and not Nav.standable(world,door)
 ok = ok and not world.set_block(door+Vector3i.DOWN,World.Block.AIR)
 ok = ok and not world.set_block(bed+Vector3i.BACK+Vector3i.DOWN,World.Block.AIR)
 ok = ok and not world.set_block(bed,World.Block.STONE) and not world.place_furniture(bed,"bed")
 var path := "user://furniture_test.json"
 ok = ok and Save.save(world,path)
 var loaded = Save.restore(path)
 ok = ok and loaded != null and loaded.furniture.size() == 2
 if loaded != null:
  ok = ok and not bool(loaded.furniture[door]["open"]) and loaded.furniture_anchor(bed+Vector3i.BACK) == bed
  ok = ok and not Nav.standable(loaded,door) and loaded.set_door_open(door,true) and Nav.standable(loaded,door)
  ok = ok and loaded.remove_furniture(bed) and loaded.set_block(bed,World.Block.STONE)
 DirAccess.remove_absolute(path)
 # Version-1 saves from before furniture remain readable.
 var old_path := "user://furniture_legacy_test.json"
 var file := FileAccess.open(old_path,FileAccess.WRITE)
 file.store_string(JSON.stringify({"version":1,"seed":42,"edits":[]}))
 file.close()
 ok = ok and Save.restore(old_path) != null
 DirAccess.remove_absolute(old_path)
 ok = ok and _build_and_interact_test()
 ok = ok and _cancel_delivery_test()
 print("Door and bed persistence and navigation: ","PASS" if ok else "FAIL")
 quit(0 if ok else 1)

func _build_and_interact_test() -> bool:
 var world := FlatWorld.new()
 for x in range(-3,9):
  for z in range(-3,5): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(-2,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.logistics.terrain = world
 colony.builder.terrain = world
 colony.builder.woodcut = null
 colony.colonists[0].position = Vector3i(-2,50,0)
 colony.colonists[0].job_role = "Hauler"
 colony.colonists[1].position = Vector3i(-2,50,1)
 colony.colonists[1].job_role = "Builder"
 colony.colonists[2].health = 0
 var door := Vector3i(2,50,0)
 var bed := Vector3i(5,50,0)
 colony.logistics.inventory[Resources.WOOD] = 4
 var ok: bool = colony.builder.designate(door,Builder.DOOR_JOB) and colony.builder.designate(bed,Builder.BED_JOB)
 for step in 240:
  colony.advance(Colony.STEP)
  if colony.builder.orders.is_empty(): break
 ok = ok and colony.builder.orders.is_empty() and world.furniture.has(door) and world.furniture.has(bed)
 ok = ok and colony.logistics.inventory.get(Resources.WOOD,0) == 0
 var view := WorldView.new()
 view.world = world
 view.colony.initialize(Vector3i(-2,50,0))
 view.colony.terrain = world
 view.colony.mining.terrain = world
 view.status = Label.new()
 view.show_furniture(door)
 view.show_furniture(bed)
 ok = ok and view.furniture_nodes.has(door) and view.furniture_nodes.has(bed)
 ok = ok and view.colony.mining.is_protected(bed+Vector3i.DOWN)
 view.colony.colonists[0].position = door
 view._inspect_furniture(door)
 ok = ok and bool(world.furniture[door]["open"])
 view.colony.colonists[0].position = Vector3i(-2,50,0)
 view._inspect_furniture(door)
 ok = ok and not bool(world.furniture[door]["open"]) and not Nav.standable(world,door)
 view._inspect_furniture(door)
 ok = ok and bool(world.furniture[door]["open"]) and Nav.standable(world,door)
 # Removal is a Builder job; full drops must not destroy the bed.
 view.colony.mining.furniture_removed.connect(view._on_furniture_removed)
 for c in view.colony.colonists:
  c.position = Vector3i(-2,50,0)
  c.job_role = "Builder"
 var worker = view.colony.colonists[0]
 view._remove_furniture(bed)
 ok = ok and world.furniture.has(bed) and view.colony.mining.designations.has(bed)
 for i in view.colony.mining.MAX_DROPS:
  view.colony.mining.drops[Vector3i(1000+i,1,0)] = {"block":World.Block.STONE,"count":1}
 ok = ok and view.colony.mining.reserve(worker)
 worker.position = view.colony.mining.work_positions[worker.id]
 ok = ok and not view.colony.mining.complete(worker) and world.furniture.has(bed)
 view.colony.mining.drops.clear()
 ok = ok and view.colony.mining.reserve(worker)
 worker.position = view.colony.mining.work_positions[worker.id]
 ok = ok and view.colony.mining.complete(worker)
 var drop: Dictionary = view.colony.mining.drops.get(bed,{})
 ok = ok and not world.furniture.has(bed) and not view.furniture_nodes.has(bed) and int(drop.get("block",-1)) == Resources.WOOD and int(drop.get("count",0)) == 2
 view.status.free()
 view.free()
 return ok

func _cancel_delivery_test() -> bool:
 var world := FlatWorld.new()
 for x in range(-2,6):
  for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(0,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.logistics.terrain = world
 colony.builder.terrain = world
 colony.builder.woodcut = null
 var hauler = colony.colonists[0]
 hauler.position = Vector3i(0,50,0)
 hauler.job_role = "Hauler"
 colony.colonists[1].health = 0
 colony.colonists[2].health = 0
 var target := Vector3i(3,50,0)
 colony.logistics.inventory[Resources.WOOD] = 2
 var ok: bool = colony.builder.designate(target,Builder.DOOR_JOB)
 ok = ok and colony.logistics.reserve_blueprint(hauler) and colony.logistics.progress(hauler)
 ok = ok and colony.logistics.carried.has(hauler.id)
 ok = ok and colony.builder.cancel(target) and not world.furniture.has(target)
 var total := int(colony.logistics.inventory.get(Resources.WOOD,0))
 for item in colony.mining.drops.values():
  if int(item["block"]) == Resources.WOOD: total += int(item["count"])
 if colony.logistics.carried.has(hauler.id): total += int(colony.logistics.carried[hauler.id]["count"])
 return ok and total == 2 and colony.logistics.blueprint_reservations.is_empty()
