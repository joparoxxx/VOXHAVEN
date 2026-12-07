extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const House = preload("res://colony/house_shell.gd")
const Resources = preload("res://colony/resource_types.gd")
const Save = preload("res://world/world_save.gd")
const Nav = preload("res://colony/navigation.gd")
const WorldView = preload("res://world/world_view.gd")

class FlatWorld extends "res://world/voxel_world.gd":
 func _init() -> void: super(42)
 func surface_at(_x: int, _z: int) -> int: return 49
 func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _initialize() -> void:
 var world := FlatWorld.new()
 for x in range(-6,12):
  for z in range(-6,9): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(-4,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.logistics.terrain = world
 colony.builder.terrain = world
 colony.builder.woodcut = null # deterministic flat fixture, no decorative trees
 colony.colonists[0].position = Vector3i(-4,50,0)
 colony.colonists[0].job_role = "Hauler"
 colony.colonists[1].position = Vector3i(-4,50,1)
 colony.colonists[1].job_role = "Builder"
 colony.colonists[2].health = 0
 var origin := Vector3i(3,50,-1)
 var cells := House.cells(origin)
 var transit_ok := _occupied_entrance_test()
 if not transit_ok: printerr("FAIL: occupied entrance transit")
 var ui_ok := _ui_preview_test(world,origin)
 if not ui_ok:
  printerr("House preview UI regression")
  quit(1)
  return
 var unique := {}
 for p in cells: unique[p] = true
 var ok: bool = ui_ok and transit_ok and cells.size() == House.BLOCK_COUNT and unique.size() == House.BLOCK_COUNT and House.WOOD_COST == 124
 # Insufficient queue capacity must not partially add the house.
 for i in 5: colony.builder.orders[Vector3i(100+i,50,100)] = World.Block.DIRT
 ok = ok and not House.queue(colony.builder,origin) and colony.builder.orders.size() == 5
 colony.builder.orders.clear()
 # Invalid support must reject the whole batch without mutating orders.
 var support := origin + Vector3i.DOWN
 world.set_block(support,World.Block.AIR)
 ok = ok and not House.queue(colony.builder,origin) and colony.builder.orders.is_empty()
 world.set_block(support,World.Block.STONE)
 colony.logistics.inventory[Resources.WOOD] = House.WOOD_COST
 ok = ok and House.queue(colony.builder,origin) and colony.builder.orders.size() == House.BLOCK_COUNT
 ok = ok and colony.logistics.inventory.get(Resources.WOOD,0) == House.WOOD_COST
 ok = ok and not colony.quests.is_complete(colony.quests.HOUSE)
 var roof_gate := origin+Vector3i(0,3,0)
 ok = ok and colony.builder.prerequisites.has(roof_gate) and not colony.builder._prerequisites_met(roof_gate)
 # Queued unsupported upper components survive the existing v1 save format.
 var path := "user://house_shell_test.json"
 ok = ok and Save.save(world,path,[],colony.logistics.snapshot(),{},{},[],colony.builder.snapshot())
 var saved := Save.restore_build_orders(path)
 var restored := Colony.new()
 restored.initialize(Vector3i(-4,50,0))
 restored.builder.terrain = world
 restored.builder.woodcut = null
 restored.builder.restore(saved)
 ok = ok and restored.builder.orders.size() == House.BLOCK_COUNT and restored.builder.prerequisites.has(roof_gate)
 ok = ok and not restored.builder._prerequisites_met(roof_gate)
 var door_gate := origin+Vector3i(1,1,0)
 var bed_gate := origin+Vector3i(2,1,1)
 ok = ok and restored.builder.prerequisites.get(door_gate,[]).size() == 16 and restored.builder.prerequisites.get(bed_gate,[]).size() == 16
 DirAccess.remove_absolute(path)
 for tick in 4000:
  # Isolate construction/pathing; survival recovery is a later roadmap phase.
  for c in colony.colonists:
   c.stamina = 100.0
   c.hunger = 0.0
   c.thirst = 0.0
  colony.advance(Colony.STEP)
  if colony.builder.orders.is_empty(): break
 var door := origin+Vector3i(1,1,0)
 var bed := origin+Vector3i(2,1,1)
 var placed := 0
 for p in cells:
  if p == door or p == bed:
   if world.furniture.has(p): placed += 1
  elif world.block_at(p) == World.Block.OAK_PLANK: placed += 1
 if placed != House.BLOCK_COUNT:
  printerr("Incomplete shell: ",placed,"/",House.BLOCK_COUNT," pending ",colony.builder.orders.keys(),
   " hauler ",colony.colonists[0].position," ",colony.colonists[0].activity,
   " builder ",colony.colonists[1].position," ",colony.colonists[1].activity,
   " stock ",colony.logistics.inventory," drops ",colony.mining.drops)
  for p in colony.builder.orders:
   printerr("Pending shell component: ",p," ",colony.builder.order_status(p))
 ok = ok and colony.quests.is_complete(colony.quests.HOUSE) and House.completed_at(world,origin)
 world.set_block(origin,World.Block.AIR)
 ok = ok and not House.completed_by(world,bed,colony.builder.BED_JOB)
 world.set_block(origin,World.Block.OAK_PLANK)
 ok = ok and House.completed_by(world,origin,World.Block.OAK_PLANK)
 ok = ok and placed == House.BLOCK_COUNT and colony.builder.orders.is_empty()
 ok = ok and colony.logistics.inventory.get(Resources.WOOD,0) == 0 and colony.logistics.carried.is_empty()
 # A two-high open doorway reaches the interior, and the scaffold reaches the roof.
 var outside := origin+Vector3i(1,0,-1)
 var interior := origin+Vector3i(1,1,1)
 var roof := origin+Vector3i(0,4,1)
 ok = ok and world.furniture.has(door) and world.furniture.has(bed)
 ok = ok and bool(world.furniture.get(door,{}).get("open",false)) and not Nav.standable(world,bed)
 ok = ok and Nav.standable(world,outside) and Nav.standable(world,interior)
 ok = ok and not Nav.route(world,outside,interior).is_empty()
 var stair_start := origin+Vector3i(-4,0,1)
 ok = ok and Nav.standable(world,roof) and not Nav.route(world,stair_start,roof).is_empty()
 print("House shell build and access: ","PASS" if ok else "FAIL")
 quit(0 if ok else 1)

func _ui_preview_test(world: FlatWorld, origin: Vector3i) -> bool:
 var view := WorldView.new()
 view.world = world
 view.colony.initialize(Vector3i(-4,50,0))
 view.colony.builder.terrain = world
 view.colony.builder.woodcut = null
 view.status = Label.new()
 view.place_material_selector = OptionButton.new()
 view.place_material_selector.add_item("Dirt",World.Block.DIRT)
 view.place_material_selector.add_item("Wood",World.Block.OAK_PLANK)
 view.place_material_selector.add_item("House shell",view.HOUSE_SHELL)
 view.select_action("Place")
 view._on_place_material_selected(2)
 view._place_house_shell(origin)
 var ok: bool = view.build_preview_active and view.house_preview != null and view.house_preview.multimesh.instance_count == House.PREVIEW_COUNT
 ok = ok and view.colony.builder.orders.is_empty() and "including door and bed" in view.status.text
 ok = ok and "124 Wood or 248 Planks" in view.status.text
 view.select_action("Cancel")
 ok = ok and not view.build_preview_active and view.colony.builder.orders.is_empty()
 view._place_house_shell(origin)
 view._place_house_shell(origin)
 ok = ok and view.colony.builder.orders.size() == House.BLOCK_COUNT and view.build_marker_batch.multimesh.instance_count == House.BLOCK_COUNT
 view.status.free()
 view.place_material_selector.free()
 view.free()
 return ok

# A temporarily occupied one-cell entrance is traversable in planning,
# but the actual job stand must remain exclusive. The simulation yields
# before walking through the blocker rather than intersecting workers.
func _occupied_entrance_test() -> bool:
 var world := FlatWorld.new()
 for x in range(-3,6):
  for z in range(-2,5): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 for x in range(4):
  for z in range(4):
   world.set_block(Vector3i(x,52,z),World.Block.STONE)
   if (x in [0,3] or z in [0,3]) and not (x == 1 and z == 0):
    for y in [50,51]: world.set_block(Vector3i(x,y,z),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(1,50,-2))
 colony.terrain = world
 colony.builder.terrain = world
 colony.builder.woodcut = null
 colony.colonists[0].job_role = "Hauler"
 colony.colonists[1].job_role = "Builder"
 var entrance := Vector3i(1,50,0)
 colony.colonists[1].position = entrance
 colony.colonists[2].health = 0.0
 var bed := Vector3i(2,50,1)
 var work: Dictionary = colony.builder.work_route(colony.colonists[0].position,bed,colony.builder.BED_JOB,1,false)
 return not work.is_empty() and work["stand"] != entrance and entrance in work["route"]
