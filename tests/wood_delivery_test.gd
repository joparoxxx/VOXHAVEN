extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Resources = preload("res://colony/resource_types.gd")
class FlatWorld extends "res://world/voxel_world.gd":
 func _init() -> void: super(42)
 func surface_at(_x: int, _z: int) -> int: return 49
 func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))
class PlaceTestView extends "res://world/world_view.gd":
 var ray_position := Vector3(3.5,50.0,0.5)
 var ray_normal := Vector3.UP
 func _ray_hit(_screen: Vector2) -> Dictionary:
  return {"position":ray_position,"normal":ray_normal}
func _initialize() -> void:
 var world := FlatWorld.new()
 for x in range(-2,9):
  for z in range(-3,4): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(0,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.logistics.terrain = world
 colony.builder.terrain = world
 colony.colonists[0].position = Vector3i(0,50,0)
 colony.colonists[1].position = Vector3i(0,50,1)
 colony.colonists[2].health = 0
 colony.set_role(1,"Hauler")
 colony.set_role(2,"Builder")
 var target := Vector3i(5,50,0)
 var ok: bool = colony.builder.designate(target,World.Block.OAK_PLANK)
 colony.logistics.inventory[Resources.WOOD] = 1
 for step in 12: colony.advance(Colony.STEP)
 ok = ok and world.block_at(target) == World.Block.AIR and colony.logistics.inventory.get(Resources.WOOD,0) == 1
 colony.logistics.inventory[Resources.WOOD] = 2
 for step in 120:
  colony.advance(Colony.STEP)
  if world.block_at(target) == World.Block.OAK_PLANK: break
 ok = ok and world.block_at(target) == World.Block.OAK_PLANK and colony.logistics.inventory.get(Resources.WOOD,0) == 0
 ok = ok and colony.quests.tracker_text().contains("First Foundations · 1/3")
 ok = ok and not colony.builder.orders.has(target) and colony.logistics.carried.is_empty()
 if not ok: printerr("FAIL: initial wood pickup/build")
 var fixture_0 := _transaction_tests(world)
 if not fixture_0: printerr("FAIL: wood transaction fixtures")
 ok = ok and fixture_0
 var fixture_1 := _place_tool_test(world)
 if not fixture_1: printerr("FAIL: _place_tool_test(world)")
 ok = ok and fixture_1
 var fixture_2 := _role_release_test(world)
 if not fixture_2: printerr("FAIL: _role_release_test(world)")
 ok = ok and fixture_2
 var fixture_3 := _blocked_route_test()
 if not fixture_3: printerr("FAIL: _blocked_route_test()")
 ok = ok and fixture_3
 var fixture_4 := _relocated_depot_test()
 if not fixture_4: printerr("FAIL: _relocated_depot_test()")
 ok = ok and fixture_4
 var fixture_5 := _multiple_orders_test()
 if not fixture_5: printerr("FAIL: _multiple_orders_test()")
 ok = ok and fixture_5
 var fixture_6 := _side_build_test()
 if not fixture_6: printerr("FAIL: _side_build_test()")
 ok = ok and fixture_6
 var fixture_7 := _build_clearance_test()
 if not fixture_7: printerr("FAIL: _build_clearance_test()")
 ok = ok and fixture_7
 var fixture_8 := _batch_delivery_test()
 if not fixture_8: printerr("FAIL: _batch_delivery_test()")
 ok = ok and fixture_8
 var fixture_9 := _buried_drop_clearance_test()
 if not fixture_9: printerr("FAIL: _buried_drop_clearance_test()")
 ok = ok and fixture_9
 var fixture_10 := _furniture_delivery_stand_test()
 if not fixture_10: printerr("FAIL: _furniture_delivery_stand_test()")
 ok = ok and fixture_10
 print("Hauler-to-builder wood delivery: ","PASS" if ok else "FAIL")
 quit(0 if ok else 1)

func _transaction_tests(world: FlatWorld) -> bool:
 var colony := Colony.new()
 colony.initialize(Vector3i(0,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.logistics.terrain = world
 colony.builder.terrain = world
 var first = colony.colonists[0]
 var second = colony.colonists[1]
 first.position = Vector3i(0,50,0)
 second.position = Vector3i(0,50,1)
 first.job_role = "Hauler"
 second.job_role = "Hauler"
 colony.colonists[2].health = 0
 var a := Vector3i(4,50,-1)
 var b := Vector3i(4,50,1)
 var jobs = colony.builder
 var stock = colony.logistics
 var ok: bool = jobs.designate(a,World.Block.OAK_PLANK) and jobs.designate(b,World.Block.OAK_PLANK)
 ok = ok and jobs.order_status(a) == "Waiting for 2 Wood or 4 Planks in stockpile"
 stock.inventory[Resources.WOOD] = 2
 if not ok:
  printerr("FAIL: wood order designation or material shortage status")
  return false
 if not stock.reserve_blueprint(first) or not stock.blueprint_assignments.has(first.id):
  printerr("FAIL: initial wood delivery reservation")
  return false
 ok = not stock.reserve_blueprint(second) and stock.reserved_units(Resources.WOOD) == 2
 var chosen: Vector3i = stock.blueprint_assignments[first.id]
 ok = ok and jobs.order_status(chosen) == "Hauler assigned to deliver building materials"
 ok = ok and jobs.cancel(chosen) and stock.available_units(Resources.WOOD) == 2 and not stock.has_job(first.id)
 if not ok:
  printerr("FAIL: exclusive reservation, delivery status or cancellation refund")
  return false
 if not stock.reserve_blueprint(first) or not stock.blueprint_assignments.has(first.id):
  printerr("FAIL: wood delivery re-reservation after cancellation")
  return false
 var reserved: Vector3i = stock.blueprint_assignments[first.id]
 ok = ok and stock.progress(first) and stock.carried.has(first.id) and stock.inventory.get(Resources.WOOD,0) == 0
 # Recover an in-flight shipment from the ordinary logistics save snapshot.
 var saved_stock: Dictionary = stock.snapshot()
 var saved_jobs: Dictionary = jobs.snapshot()
 var restored := Colony.new()
 restored.initialize(Vector3i(0,50,0))
 restored.logistics.terrain = world
 restored.builder.terrain = world
 restored.logistics.restore(saved_stock)
 restored.builder.restore(saved_jobs)
 ok = ok and restored.logistics.inventory.get(Resources.WOOD,0) == 2 and restored.builder.orders.has(reserved)
 # With no free drop cells cancellation retains the load on the worker.
 for i in stock.MAX_DROPS:
  colony.mining.drops[Vector3i(1000+i,1,0)] = {"block":World.Block.STONE,"count":1}
 ok = ok and jobs.cancel(reserved) and stock.carried.has(first.id) and not stock.blueprint_assignments.has(first.id)
 var retained: Dictionary = stock.snapshot()
 restored.logistics.restore(retained)
 ok = ok and restored.logistics.inventory.get(Resources.WOOD,0) == 2
 return ok

func _place_tool_test(world: FlatWorld) -> bool:
 var view := PlaceTestView.new()
 view.world = world
 view.colony.initialize(Vector3i(0,50,0))
 view.colony.builder.terrain = world
 view.status = Label.new()
 view.place_material_selector = OptionButton.new()
 view.place_material_selector.add_item("Dirt",World.Block.DIRT)
 view.place_material_selector.add_item("Wood",World.Block.OAK_PLANK)
 view.camera_control_enabled = false
 view.select_action("Place")
 view._on_place_material_selected(1)
 view.pick_block(Vector2.ZERO)
 var target := Vector3i(3,50,0)
 var ok: bool = view.build_preview_active and view.build_preview_position == target and not view.colony.builder.orders.has(target) and "confirm to queue" in view.status.text
 view._confirm_hud_build()
 ok = ok and view.colony.builder.orders.get(target) == World.Block.OAK_PLANK and "2 Wood" in view.status.text and not view.build_preview_active
 view.select_action("Inspect")
 view.pick_block(Vector2.ZERO)
 ok = ok and "Waiting for 2 Wood" in view.status.text and view.colony.builder.orders.has(target)
 view.select_action("Place")
 view.pick_block(Vector2.ZERO)
 ok = ok and not view.colony.builder.orders.has(target)
 # A preview is cancelled without modifying the submitted orders.
 var other := Vector3i(4,50,0)
 ok = ok and view.colony.builder.designate(other,World.Block.DIRT)
 view.pick_block(Vector2.ZERO)
 ok = ok and view.build_preview_active
 view._on_place_material_selected(0)
 ok = ok and not view.build_preview_active and not view.colony.builder.orders.has(target)
 view._on_place_material_selected(1)
 view.pick_block(Vector2.ZERO)
 ok = ok and view.build_preview_active
 view._on_camera_control_toggled(true)
 ok = ok and not view.build_preview_active and not view.colony.builder.orders.has(target)
 view._on_camera_control_toggled(false)
 view.pick_block(Vector2.ZERO)
 view.select_action("Cancel")
 ok = ok and not view.build_preview_active and not view.colony.builder.orders.has(target) and view.colony.builder.orders.has(other)
 view.colony.builder.cancel(other)
 # The site is revalidated, including support changes between taps.
 view.pick_block(Vector2.ZERO)
 world.set_block(target+Vector3i.DOWN,World.Block.AIR)
 view.pick_block(Vector2.ZERO)
 ok = ok and not view.colony.builder.orders.has(target) and "solid support" in view.status.text
 world.set_block(target+Vector3i.DOWN,World.Block.STONE)
 view.clear_build_preview()
 # Mine can return early when an area selection is unfinished.
 view.pick_block(Vector2.ZERO)
 ok = ok and view.build_preview_active
 view.selection_stage = 1
 view.select_action("Mine")
 ok = ok and not view.build_preview_active and view.action_mode == "Select"
 view.selection_stage = 0
 view.status.free()
 view.place_material_selector.free()
 view.free()
 return ok

func _role_release_test(world: FlatWorld) -> bool:
 var colony := Colony.new()
 colony.initialize(Vector3i(0,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.logistics.terrain = world
 colony.builder.terrain = world
 var worker = colony.colonists[0]
 worker.position = Vector3i(0,50,0)
 worker.job_role = "Hauler"
 var target := Vector3i(6,50,0)
 colony.logistics.inventory[Resources.WOOD] = 2
 var ok: bool = colony.builder.designate(target,World.Block.OAK_PLANK)
 ok = ok and colony.logistics.reserve_blueprint(worker) and colony.logistics.progress(worker)
 ok = ok and colony.set_role(worker.id,"Miner")
 var item: Dictionary = colony.mining.drops.get(worker.position,{})
 ok = ok and int(item.get("block",-1)) == Resources.WOOD and int(item.get("count",0)) == 2
 ok = ok and colony.logistics.blueprint_assignments.is_empty() and colony.logistics.stock_claims.is_empty()
 ok = ok and colony.builder.orders.has(target)
 return ok

func _blocked_route_test() -> bool:
 var world := FlatWorld.new()
 for x in range(7):
  for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 for z in range(-2,3):
  for y in [50,51]: world.set_block(Vector3i(2,y,z),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(0,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.logistics.terrain = world
 colony.builder.terrain = world
 var hauler = colony.colonists[0]
 hauler.position = Vector3i(0,50,0)
 hauler.job_role = "Hauler"
 var builder = colony.colonists[1]
 builder.position = Vector3i(0,50,1)
 builder.job_role = "Builder"
 colony.colonists[2].health = 0
 var target := Vector3i(5,50,0)
 colony.logistics.inventory[Resources.WOOD] = 2
 var access: Dictionary = colony.builder.preview_access(target,World.Block.OAK_PLANK)
 var ok: bool = bool(access["warning"]) and "No Builder route" in str(access["message"])
 ok = ok and colony.builder.designate(target,World.Block.OAK_PLANK)
 ok = ok and not colony.logistics.reserve_blueprint(hauler)
 ok = ok and colony.logistics.available_units(Resources.WOOD) == 2 and colony.builder.orders.has(target)
 world.set_block(Vector3i(2,50,0),World.Block.AIR)
 world.set_block(Vector3i(2,51,0),World.Block.AIR)
 access = colony.builder.preview_access(target,World.Block.OAK_PLANK)
 ok = ok and not bool(access["warning"]) and "route found" in str(access["message"])
 ok = ok and colony.logistics.reserve_blueprint(hauler)
 ok = ok and colony.logistics.progress(hauler)
 ok = ok and colony.logistics.carried.has(hauler.id)
 # If the route becomes blocked after pickup, release keeps the wood recoverable.
 world.set_block(Vector3i(2,50,0),World.Block.STONE)
 world.set_block(Vector3i(2,51,0),World.Block.STONE)
 hauler.route.clear()
 colony.logistics.progress(hauler)
 var saved := colony.logistics.snapshot()
 var found := 0
 for item in saved.get("inventory",[]):
  if int(item[0]) == Resources.WOOD: found += int(item[1])
 for item in saved.get("drops",[]):
  if int(item[3]) == Resources.WOOD: found += int(item[4])
 ok = ok and found == 2 and colony.builder.orders.has(target)
 return ok

func _relocated_depot_test() -> bool:
 var world := FlatWorld.new()
 for x in range(-2,9):
  for z in range(-3,4): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(0,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.logistics.terrain = world
 colony.builder.terrain = world
 var hauler = colony.colonists[0]
 hauler.position = Vector3i(3,50,0)
 hauler.job_role = "Hauler"
 colony.colonists[1].position = Vector3i(0,50,1)
 colony.colonists[1].job_role = "Builder"
 colony.colonists[2].health = 0
 var target := Vector3i(6,50,-1)
 colony.logistics.inventory[Resources.WOOD] = 2
 var ok: bool = colony.builder.designate(target,World.Block.OAK_PLANK)
 ok = ok and colony.logistics.reserve_blueprint(hauler) and not hauler.route.is_empty()
 ok = ok and colony.logistics.set_depot(Vector3i(1,50,-1))
 for step in 120:
  colony.advance(Colony.STEP)
  if world.block_at(target) == World.Block.OAK_PLANK: break
 return ok and world.block_at(target) == World.Block.OAK_PLANK and colony.logistics.inventory.get(Resources.WOOD,0) == 0

func _multiple_orders_test() -> bool:
 var world := FlatWorld.new()
 for x in range(-2,11):
  for z in range(-4,5): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(0,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.logistics.terrain = world
 colony.builder.terrain = world
 colony.colonists[0].position = Vector3i(0,50,0)
 colony.colonists[0].job_role = "Hauler"
 colony.colonists[1].position = Vector3i(0,50,1)
 colony.colonists[1].job_role = "Hauler"
 colony.colonists[2].position = Vector3i(0,50,-1)
 colony.colonists[2].job_role = "Builder"
 colony.logistics.inventory[Resources.WOOD] = 8
 var targets := [Vector3i(6,50,-2),Vector3i(6,50,0),Vector3i(6,50,2),Vector3i(8,50,0)]
 for target in targets:
  if not colony.builder.designate(target,World.Block.OAK_PLANK): return false
 for step in 400:
  colony.advance(Colony.STEP)
  if colony.builder.orders.is_empty(): break
 var built := 0
 for target in targets:
  if world.block_at(target) == World.Block.OAK_PLANK: built += 1
 return built == 4 and colony.builder.orders.is_empty() and colony.logistics.inventory.get(Resources.WOOD,0) == 0 and colony.logistics.carried.is_empty()

func _side_build_test() -> bool:
 var world := FlatWorld.new()
 for x in range(-2,9):
  for z in range(-3,4): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 # An upright support allows the wood block to be attached at its side.
 world.set_block(Vector3i(3,50,0),World.Block.STONE)
 world.set_block(Vector3i(3,51,0),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(0,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.logistics.terrain = world
 colony.builder.terrain = world
 colony.colonists[0].position = Vector3i(0,50,0)
 colony.colonists[0].job_role = "Hauler"
 colony.colonists[1].position = Vector3i(0,50,1)
 colony.colonists[1].job_role = "Builder"
 colony.colonists[2].health = 0
 var target := Vector3i(4,51,0)
 var ok: bool = colony.builder.placement_issue(target,World.Block.DIRT) == "solid support required"
 var view := PlaceTestView.new()
 view.world = world
 view.colony = colony
 view.status = Label.new()
 view.select_action("Place")
 view.place_material = World.Block.OAK_PLANK
 var anchor := Vector3i(3,51,0)
 for normal: Vector3 in [Vector3.LEFT,Vector3.FORWARD,Vector3.BACK,Vector3.RIGHT]:
  view.ray_position = Vector3(anchor)+Vector3.ONE*0.5+normal*0.5
  view.ray_normal = normal
  view.pick_block(Vector2.ZERO)
  ok = ok and view.build_preview_active and view.build_preview_position == anchor+Vector3i(normal)
  ok = ok and colony.builder.orders.is_empty()
 view._confirm_hud_build()
 ok = ok and not view.build_preview_active and colony.builder.orders.get(target) == World.Block.OAK_PLANK
 view.status.free()
 view.free()
 colony.logistics.inventory[Resources.WOOD] = 2
 world.set_block(Vector3i(3,51,0),World.Block.AIR)
 ok = ok and "Blocked" in colony.builder.order_status(target)
 ok = ok and colony.builder.orders.has(target) and colony.logistics.inventory.get(Resources.WOOD,0) == 2
 world.set_block(Vector3i(3,51,0),World.Block.STONE)
 for step in 160:
  colony.advance(Colony.STEP)
  if world.block_at(target) == World.Block.OAK_PLANK: break
 ok = ok and world.block_at(target) == World.Block.OAK_PLANK
 ok = ok and colony.logistics.inventory.get(Resources.WOOD,0) == 0 and not colony.builder.orders.has(target)
 # An isolated floating block is not accepted.
 var isolated := Vector3i(7,55,0)
 ok = ok and colony.builder.placement_issue(isolated,World.Block.OAK_PLANK) == "solid support required"
 return ok

func _build_clearance_test() -> bool:
 var world := FlatWorld.new()
 for x in range(-2,6):
  for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(0,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.logistics.terrain = world
 colony.builder.terrain = world
 colony.colonists[0].position = Vector3i(-1,50,0)
 colony.colonists[1].position = Vector3i(-1,50,1)
 colony.colonists[2].health = 0
 colony.colonists[0].job_role = "Hauler"
 colony.colonists[1].job_role = "Builder"
 var a := Vector3i(2,50,0)
 var b := Vector3i(3,50,0)
 var ok: bool = colony.builder.designate(a,World.Block.OAK_PLANK) and colony.builder.designate(b,World.Block.OAK_PLANK)
 colony.colonists[0].position = a
 colony.colonists[1].position = b
 for step in 8: colony.advance(Colony.STEP)
 ok = ok and colony.colonists[0].position not in [a,b] and colony.colonists[1].position not in [a,b]
 ok = ok and colony.builder.orders.has(a) and colony.builder.orders.has(b)
 ok = ok and world.block_at(a) == World.Block.AIR and world.block_at(b) == World.Block.AIR
 # An isolated idle worker has no safe exit; the queued job remains intact.
 var isolated := FlatWorld.new()
 var floor := Vector3i(0,49,0)
 isolated.set_block(floor,World.Block.STONE)
 var stuck := Colony.new()
 stuck.initialize(Vector3i(0,50,0))
 stuck.terrain = isolated
 stuck.builder.terrain = isolated
 stuck.colonists[0].position = Vector3i(0,50,0)
 stuck.colonists[0].job_role = "Hauler"
 stuck.colonists[1].health = 0
 stuck.colonists[2].health = 0
 var blocked := Vector3i(0,50,0)
 stuck.builder.orders[blocked] = World.Block.OAK_PLANK
 for step in 8: stuck.advance(Colony.STEP)
 ok = ok and stuck.colonists[0].position == blocked and stuck.builder.orders.has(blocked)
 return ok

func _batch_delivery_test() -> bool:
 var world := FlatWorld.new()
 for x in range(-2,7):
  for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(0,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.logistics.terrain = world
 colony.builder.terrain = world
 var hauler = colony.colonists[0]
 hauler.position = Vector3i(0,50,0)
 hauler.job_role = "Hauler"
 colony.colonists[1].health = 0
 colony.colonists[2].health = 0
 var a := Vector3i(2,50,0)
 var b := Vector3i(3,50,0)
 var stock = colony.logistics
 var jobs = colony.builder
 stock.inventory[Resources.WOOD] = 4
 var ok: bool = jobs.designate(a,World.Block.OAK_PLANK) and jobs.designate(b,World.Block.OAK_PLANK)
 ok = ok and stock.reserve_blueprint(hauler)
 ok = ok and stock.blueprint_queues[hauler.id].size() == 2 and stock.reserved_units(Resources.WOOD) == 4
 ok = ok and stock.progress(hauler) and int(stock.carried[hauler.id]["count"]) == 4
 var first: Vector3i = stock.blueprint_assignments[hauler.id]
 hauler.position = first+Vector3i.LEFT
 hauler.route.clear()
 ok = ok and stock.progress(hauler)
 ok = ok and jobs.delivered_wood.get(first,0) == 2 and int(stock.carried[hauler.id]["count"]) == 2
 var pending: Vector3i = stock.blueprint_assignments[hauler.id]
 # A reload conserves both delivered and still-carried Wood.
 var restored := Colony.new()
 restored.initialize(Vector3i(0,50,0))
 restored.builder.terrain = world
 restored.logistics.restore(stock.snapshot())
 restored.builder.restore(jobs.snapshot())
 ok = ok and restored.logistics.inventory.get(Resources.WOOD,0) == 2 and restored.builder.delivered_wood.get(first,0) == 2
 # Cancelling the second target releases the bundle and keeps the first order.
 ok = ok and jobs.cancel(pending) and jobs.orders.has(first) and stock.blueprint_queues.is_empty()
 ok = ok and jobs.cancel(first)
 var total := int(stock.inventory.get(Resources.WOOD,0))
 for drop in colony.mining.drops.values():
  if int(drop["block"]) == Resources.WOOD: total += int(drop["count"])
 ok = ok and total == 4 and stock.blueprint_reservations.is_empty() and stock.stock_claims.is_empty()
 return ok

# Construction must not bury a cancelled delivery beneath a finished wall.
func _buried_drop_clearance_test() -> bool:
 var world := FlatWorld.new()
 for x in range(6):
  for z in range(3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 var colony := Colony.new()
 colony.initialize(Vector3i(0,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.logistics.terrain = world
 colony.builder.terrain = world
 colony.builder.woodcut = null
 var hauler = colony.colonists[0]
 var builder = colony.colonists[1]
 hauler.job_role = "Hauler"
 builder.job_role = "Builder"
 builder.position = Vector3i(2,50,1)
 colony.colonists[2].health = 0
 var target := Vector3i(3,50,1)
 var jobs = colony.builder
 var stock = colony.logistics
 var ok: bool = jobs.designate(target,World.Block.OAK_PLANK)
 jobs.delivered_wood[target] = 2
 ok = ok and colony.mining.add_drop(target,Resources.WOOD,4)
 ok = ok and jobs.reserve(builder)
 # The first work stand is already adjacent to the proposed wall.
 ok = ok and builder.route.is_empty() and jobs.complete(builder)
 ok = ok and world.block_at(target) == World.Block.OAK_PLANK and not colony.mining.drops.has(target)
 ok = ok and stock.unhauled_units() == 4 and colony.mining.drops.has(builder.position)
 # Pickup directly from a walkable drop cell, including a single-cell landing.
 hauler.position = builder.position
 builder.position = Vector3i(2,50,2)
 ok = ok and stock.reserve(hauler) and hauler.route.is_empty()
 ok = ok and stock.progress(hauler) and int(stock.carried.get(hauler.id,{}).get("count",0)) == 4
 ok = ok and stock.unhauled_units() == 0
 return ok

# A two-wide enclosed room leaves just one legal work stand at the bed's side.
# After delivering the last material, the Hauler must leave that stand.
func _furniture_delivery_stand_test() -> bool:
 var world := FlatWorld.new()
 for x in range(-3,6):
  for z in range(-3,6): world.set_block(Vector3i(x,49,z),World.Block.STONE)
 for x in range(4):
  for z in range(4):
   world.set_block(Vector3i(x,52,z),World.Block.OAK_PLANK)
   if x in [0,3] or z in [0,3]:
    if x == 1 and z == 0: continue
    for y in [50,51]: world.set_block(Vector3i(x,y,z),World.Block.OAK_PLANK)
 var colony := Colony.new()
 colony.initialize(Vector3i(-2,50,0))
 colony.terrain = world
 colony.mining.terrain = world
 colony.logistics.terrain = world
 colony.builder.terrain = world
 colony.builder.woodcut = null
 var hauler = colony.colonists[0]
 var builder = colony.colonists[1]
 hauler.job_role = "Hauler"
 builder.job_role = "Builder"
 hauler.position = Vector3i(1,50,1)
 builder.position = Vector3i(0,50,-2)
 colony.colonists[2].health = 0
 var bed := Vector3i(2,50,1)
 var jobs = colony.builder
 var stock = colony.logistics
 var ok: bool = world.place_furniture(Vector3i(1,50,0),"door") and jobs.designate(bed,jobs.BED_JOB)
 stock.blueprint_assignments[hauler.id] = bed
 stock.blueprint_queues[hauler.id] = [bed]
 stock.blueprint_reservations[bed] = hauler.id
 stock.carried[hauler.id] = {"block":Resources.WOOD,"count":2}
 ok = ok and stock.progress(hauler) and jobs.delivered_wood.get(bed,0) == 2
 ok = ok and not hauler.route.is_empty() and not stock.has_job(hauler.id)
 for tick in range(100):
  colony.advance(Colony.STEP)
  if world.furniture.has(bed): break
 ok = ok and world.furniture.has(bed) and jobs.orders.is_empty()
 ok = ok and stock.carried.is_empty() and stock.unhauled_units() == 0
 return ok
