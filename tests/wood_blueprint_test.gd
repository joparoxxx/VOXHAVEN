extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Resources = preload("res://colony/resource_types.gd")
const Save = preload("res://world/world_save.gd")

class FlatWorld extends "res://world/voxel_world.gd":
 func _init() -> void: super(42)
 func surface_at(_x: int, _z: int) -> int: return 49
 func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _initialize() -> void:
 var world := FlatWorld.new()
 for x in range(5):
  for z in range(-1,2): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(0,50,0))
 colony.terrain = world
 colony.builder.terrain = world
 colony.logistics.terrain = world
 var hauler = colony.colonists[0]
 hauler.job_role = "Hauler"
 var p := Vector3i(3,50,0)
 hauler.position = p + Vector3i.LEFT
 var jobs = colony.builder
 var stock = colony.logistics
 var ok: bool = jobs.designate(p,World.Block.OAK_PLANK)
 ok = ok and not jobs.reserve(hauler)
 stock.carried[hauler.id] = {"block":Resources.WOOD,"count":1}
 ok = ok and not jobs.accept_wood_delivery(hauler,p)
 hauler.job_role = "Builder"
 stock.carried[hauler.id] = {"block":Resources.WOOD,"count":2}
 ok = ok and not jobs.accept_wood_delivery(hauler,p)
 hauler.job_role = "Hauler"
 hauler.position = Vector3i(0,50,0)
 ok = ok and not jobs.accept_wood_delivery(hauler,p)
 hauler.position = p + Vector3i.LEFT
 stock.carried[hauler.id] = {"block":Resources.WOOD,"count":2}
 ok = ok and jobs.accept_wood_delivery(hauler,p)
 ok = ok and not stock.carried.has(hauler.id) and jobs.delivered_wood.get(p,0) == 2
 ok = ok and not jobs.accept_wood_delivery(hauler,p)
 var saved: Dictionary = jobs.snapshot()
 var dirt := Vector3i(4,50,0)
 ok = ok and jobs.designate(dirt,World.Block.DIRT)
 var rows: Array = jobs.snapshot()["orders"]
 ok = ok and rows[1].size() == 4
 var path := "user://wood_blueprint_test.json"
 ok = ok and Save.save(world,path,[],stock.snapshot(),{},{},[],saved)
 var loaded_orders := Save.restore_build_orders(path)
 var loaded_stock := Save.restore_logistics(path)
 DirAccess.remove_absolute(path)
 var restored := Colony.new()
 restored.initialize(Vector3i(0,50,0))
 restored.builder.terrain = world
 restored.logistics.restore(loaded_stock)
 restored.builder.restore(loaded_orders)
 ok = ok and restored.builder.orders.get(p) == World.Block.OAK_PLANK and restored.builder.delivered_wood.get(p,0) == 2
 restored.logistics.capacity = 1
 restored.logistics.inventory[World.Block.STONE] = 1
 ok = ok and restored.builder.cancel(p)
 ok = ok and int(restored.logistics.inventory.get(Resources.WOOD,0)) == 2
 ok = ok and restored.logistics.stored_units() == 3 and not restored.builder.cancel(p)
 # A Builder must finish the delivered order without withdrawing another recipe.
 ok = ok and jobs.cancel(p)
 var target := Vector3i(2,50,1)
 ok = ok and jobs.designate(target,World.Block.OAK_PLANK)
 hauler.position = target + Vector3i.LEFT
 stock.carried[hauler.id] = {"block":Resources.WOOD,"count":2}
 ok = ok and jobs.accept_wood_delivery(hauler,target)
 hauler.job_role = "Builder"
 jobs.workers = [hauler]
 ok = ok and jobs.reserve(hauler)
 var second = colony.colonists[1]
 second.job_role = "Builder"
 ok = ok and not jobs.reserve(second)
 jobs.release(hauler.id)
 ok = ok and jobs.delivered_wood.get(target,0) == 2
 ok = ok and jobs.reserve(hauler)
 hauler.position = jobs.work_positions.get(hauler.id,Vector3i.ZERO)
 hauler.route.clear()
 for step in 5: colony.execute(hauler)
 ok = ok and world.block_at(target) == World.Block.AIR and jobs.has_assignment(hauler.id)
 colony.execute(hauler)
 ok = ok and world.block_at(target) == World.Block.OAK_PLANK and not jobs.delivered_wood.has(target)
 ok = ok and int(stock.inventory.get(Resources.WOOD,0)) == 2 and stock.stock_claims.is_empty()
 ok = ok and not jobs.complete(hauler)
 # Demolition must produce the same two Wood, with no second output.
 colony.mining.terrain = world
 for i in range(1,colony.colonists.size()): colony.colonists[i].health = 0.0
 colony.mining.designations[target] = hauler.id
 colony.mining.assignments[hauler.id] = target
 colony.mining.work_positions[hauler.id] = hauler.position
 ok = ok and colony.mining.complete(hauler)
 var reclaimed: Dictionary = colony.mining.drops.get(target,{})
 ok = ok and int(reclaimed.get("block",-1)) == Resources.WOOD and int(reclaimed.get("count",0)) == 2
 # Reinitializing a colony must not carry escrow from the old world into fresh stock.
 var fresh_target := Vector3i(4,50,1)
 hauler.position = fresh_target + Vector3i.LEFT
 hauler.job_role = "Hauler"
 stock.carried[hauler.id] = {"block":Resources.WOOD,"count":2}
 ok = ok and jobs.designate(fresh_target,World.Block.OAK_PLANK)
 ok = ok and jobs.accept_wood_delivery(hauler,fresh_target)
 colony.initialize(Vector3i(0,50,0))
 ok = ok and colony.logistics.stored_units() == 0 and colony.builder.orders.is_empty()
 print("Wood blueprint material ledger: ","PASS" if ok else "FAIL")
 quit(0 if ok else 1)
