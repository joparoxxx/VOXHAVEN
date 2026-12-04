extends RefCounted
## First processing station is the depot's legal adjacent work stand.
## Claims reserve inputs without consuming until the atomic completion.
const Recipes = preload("res://colony/recipe_registry.gd")
const Resources = preload("res://colony/resource_types.gd")
const Nav = preload("res://colony/navigation.gd")
const World = preload("res://world/voxel_world.gd")
const MAX_QUEUE := 16
const STOCK_TARGET := 12
signal batch_committed(input: int,input_count: int,output: int,output_count: int,fuel: int)
var logistics
var furnace_mode := false
var researched_methods := false
var fuel_paid := false # one Wood travels with the ore or remains in the buffer
var workers: Array = []
var recipe_id := Recipes.SAW_PLANKS
var queued := 0 # contiguous batches of current recipe
var pending: Array[int] = [] # FIFO tail, one ID per batch
var paused := false
var repeat := false
var repeat_recipe_id := 0
var repeat_target := STOCK_TARGET
var worker_id := 0
var stand := Vector3i.ZERO
var station: Variant = null # optional designated work cell
var buffered := 0 # one unit of current recipe input
var delivering := false
var in_transit := false

func reset() -> void:
	cancel()
	queued = 0
	repeat = false
	station = null
	recipe_id = Recipes.SMELT_COPPER if furnace_mode else Recipes.SAW_PLANKS
	fuel_paid = false

# Current recipe cannot change while a worker or material escrow owns it.
func _valid_recipe(id: int) -> bool:
	return not Recipes.recipe(id).is_empty() and Recipes.requires_furnace(id) == furnace_mode

func _locked() -> bool:
	return worker_id != 0 or buffered != 0 or in_transit or fuel_paid

func queue_size() -> int:
	return queued+pending.size()

func _advance_queue() -> void:
	if _locked() or queued > 0: return
	if not pending.is_empty():
		recipe_id = pending.pop_front()
		queued = 1
		while not pending.is_empty() and pending[0] == recipe_id:
			pending.pop_front()
			queued += 1
	elif repeat:
		if not _valid_recipe(repeat_recipe_id): repeat_recipe_id = recipe_id
		recipe_id = repeat_recipe_id

func enqueue_recipe(id: int) -> bool:
	if not _valid_recipe(id) or queue_size() >= MAX_QUEUE: return false
	if queued == 0 and pending.is_empty() and not _locked():
		recipe_id = id
		queued = 1
	elif queued > 0 and pending.is_empty() and id == recipe_id:
		queued += 1
	else:
		pending.append(id)
	return true

func enqueue() -> bool:
	return enqueue_recipe(recipe_id)

func toggle_repeat() -> void:
	if repeat:
		repeat = false
	else:
		repeat_recipe_id = recipe_id
		repeat = true

func set_repeat_target(target: int) -> bool:
	if target not in [4,8,12,24]: return false
	repeat_target = target
	return true

func cycle_repeat_target() -> void:
	var values := [4,8,12,24]
	set_repeat_target(int(values[(values.find(repeat_target)+1)%values.size()]))

# Only unstarted batches may be removed/reordered. Active/escrowed work
# must finish or be cancelled through the existing refund transaction.
func remove_next() -> bool:
	if _locked():
		# An automatic repeat can own a batch without an explicit head.
		# The tail is still unstarted and safe to edit.
		if queued > 1:
			queued -= 1
			return true
		if pending.is_empty(): return false
		pending.pop_front()
		return true
	_advance_queue()
	if queued == 0: return false
	queued -= 1
	_advance_queue()
	return true

func defer_next_recipe() -> bool:
	if _locked() or queued <= 0 or pending.is_empty(): return false
	for i in range(queued): pending.append(recipe_id)
	queued = 0
	_advance_queue()
	return true

func queue_label() -> String:
	var entries := PackedStringArray()
	if queued > 0: entries.append("%s ×%d" % [output_name(),queued])
	var last := 0
	var count := 0
	for id in pending:
		if count > 0 and id != last:
			entries.append("%s ×%d" % [Resources.display_name(int(Recipes.recipe(last)["output"])),count])
			count = 0
		last = id
		count += 1
	if count > 0: entries.append("%s ×%d" % [Resources.display_name(int(Recipes.recipe(last)["output"])),count])
	return "Empty" if entries.is_empty() else " → ".join(entries)

func repeat_label() -> String:
	var id := repeat_recipe_id if _valid_recipe(repeat_recipe_id) else recipe_id
	return "OFF" if not repeat else "%s to %d" % [Resources.display_name(int(Recipes.recipe(id)["output"])),repeat_target]

func has_assignment(id: int) -> bool:
	return worker_id != 0 and worker_id == id

func release(id: int) -> void:
	if not has_assignment(id): return
	worker_id = 0
	if logistics != null:
		logistics.release_stock(id)
		if in_transit:
			_refund_input(1)
			_refund_fuel()
	in_transit = false
	delivering = false
	for c in workers:
		if c.id == id:
			c.route.clear()
			c.work_progress = 0.0
			break

func cancel() -> void:
	if worker_id != 0: release(worker_id)
	queued = 0
	pending.clear()
	paused = false
	repeat = false
	repeat_recipe_id = 0
	repeat_target = STOCK_TARGET
	_refund_buffer()

func _refund_buffer() -> void:
	_refund_input(buffered)
	buffered = 0
	_refund_fuel()

func _refund_fuel() -> void:
	if fuel_paid and logistics != null:
		logistics.inventory[Resources.WOOD] = int(logistics.inventory.get(Resources.WOOD,0))+1
	fuel_paid = false

func _refund_input(count: int) -> void:
	if count <= 0 or logistics == null: return
	var item := int(_recipe()["input"])
	logistics.inventory[item] = int(logistics.inventory.get(item,0))+count

func valid_station(p: Vector3i) -> bool:
	return logistics != null and logistics.terrain != null and Nav.standable(logistics.terrain,p) and not logistics._near_depot(p) and not logistics.storage_occupies(p)

func set_station(p: Variant) -> bool:
	if p != null and (not p is Vector3i or not valid_station(p)): return false
	if worker_id != 0: release(worker_id)
	_refund_buffer()
	station = p
	return true

func tick() -> void:
	if station != null and not valid_station(station):
		if worker_id != 0: release(worker_id)
		_refund_buffer()
	_advance_queue()

func _recipe() -> Dictionary:
	return Recipes.recipe(recipe_id)

func input_name() -> String:
	return Resources.display_name(int(_recipe()["input"]))

func output_name() -> String:
	return Resources.display_name(int(_recipe()["output"]))

func recipe_label() -> String:
	var r := _recipe()
	return ("%d %s → %d %s | %.1f simulation seconds" % [r["input_count"],input_name(),r["output_count"],output_name(),r["seconds"]]) + (" | 1 Wood fuel" if furnace_mode else "")

func wants_work() -> bool:
	if logistics == null: return false
	if _locked(): return true
	if queued > 0 or not pending.is_empty(): return true
	var id := repeat_recipe_id if _valid_recipe(repeat_recipe_id) else recipe_id
	var r := Recipes.recipe(id)
	return repeat and logistics.supply_units(int(r["output"]))+int(r["output_count"]) <= repeat_target

func issue() -> String:
	if paused and not _locked(): return "Paused — resume to start next batch"
	if not wants_work(): return "Target reached or no orders"
	if furnace_mode and station == null: return "Designate a furnace first"
	if station != null and not valid_station(station): return "Production site blocked — choose another site"
	if worker_id != 0: return "Hauler delivering " + input_name() if delivering else "Processing assigned"
	var r := _recipe()
	if buffered == 0 and logistics.available_units(int(r["input"])) < int(r["input_count"]): return "Waiting for " + input_name()
	if furnace_mode and buffered == 0 and logistics.available_units(Resources.WOOD) < 1: return "Waiting for Wood fuel"
	if not logistics.accepts(int(r["output"])): return "Storage filter blocks " + output_name()
	if logistics.free_units()+(int(r["input_count"]) if buffered == 0 else 0) < int(r["output_count"]): return "Waiting for storage capacity"
	if station != null and buffered == 0: return "Waiting for " + input_name() + " delivery"
	return "Waiting for available Builder with mallet and reachable workshop"

func reserve_delivery(c) -> bool:
	_advance_queue()
	if paused: return false
	if station == null or worker_id != 0 or buffered != 0 or not wants_work() or c.job_role != "Hauler" or logistics.has_job(c.id): return false
	var r := _recipe()
	if not c.allows_work_at(station) or not valid_station(station) or logistics._occupied(station,c.id) or not logistics.accepts(int(r["output"])): return false
	if logistics.available_units(int(r["input"])) < 1 or logistics.free_units()+1 < int(r["output_count"]): return false
	if furnace_mode and logistics.available_units(Resources.WOOD) < 1: return false
	var route: Array[Vector3i] = logistics._depot_route(c.position,c.id)
	if route.is_empty() and not logistics._near_depot(c.position): return false
	var from: Vector3i = c.position if route.is_empty() else route[-1]
	var delivery_route := Nav.route(logistics.terrain,from,station)
	if delivery_route.is_empty(): return false
	if not logistics.reserve_stock(c.id,int(r["input"]),1): return false
	worker_id = c.id
	delivering = true
	in_transit = false
	c.route = route
	c.actions.clear()
	c.work_progress = 0.0
	c.activity = "Getting workshop " + input_name()
	return true

func _finish_delivery(c) -> bool:
	if station == null or not valid_station(station) or c.job_role != "Hauler" or not wants_work():
		release(c.id)
		return false
	if not in_transit:
		if not logistics._near_depot(c.position):
			release(c.id)
			return false
		var route := Nav.route(logistics.terrain,c.position,station)
		if route.is_empty() or (furnace_mode and logistics.available_units(Resources.WOOD) < 1) or not logistics.consume_stock(c.id,int(_recipe()["input"]),1):
			release(c.id)
			return false
		if furnace_mode:
			var left := int(logistics.inventory.get(Resources.WOOD,0))-1
			if left == 0: logistics.inventory.erase(Resources.WOOD)
			else: logistics.inventory[Resources.WOOD] = left
			fuel_paid = true
		in_transit = true
		c.route = route
		c.activity = "Carrying workshop " + input_name()
		return true
	if c.position != station:
		release(c.id)
		return false
	buffered = 1
	in_transit = false
	release(c.id)
	c.route = logistics._depot_route(c.position,c.id)
	c.activity = "Delivered workshop " + input_name()
	c.award_work("Hauling",4)
	return true

func reserve(c) -> bool:
	_advance_queue()
	# Paused queues finish already delivered batches, but start no new ones.
	if paused and buffered == 0: return false
	if worker_id != 0 or not wants_work() or logistics.terrain == null or logistics.has_job(c.id): return false
	if furnace_mode and (station == null or not fuel_paid): return false
	var r := _recipe()
	if c.job_role != r["role"] or not c.can_work(str(r["work"])): return false
	if not logistics.accepts(int(r["output"])): return false
	if not c.allows_work_at(station if station != null else logistics.depot): return false
	if station != null:
		if buffered != 1 or not valid_station(station) or logistics._occupied(station,c.id) or logistics.free_units() < int(r["output_count"]): return false
		var path := Nav.route(logistics.terrain,c.position,station)
		if path.is_empty() and c.position != station: return false
		worker_id = c.id
		stand = station
		c.route = path
		c.actions.clear()
		c.work_progress = 0.0
		return true
	if logistics.available_units(int(r["input"])) < int(r["input_count"]) or logistics.free_units()+int(r["input_count"]) < int(r["output_count"]): return false
	var route: Array[Vector3i] = logistics._depot_route(c.position,c.id)
	if route.is_empty() and not logistics._near_depot(c.position): return false
	var target: Vector3i = c.position if route.is_empty() else route[-1]
	if not Nav.standable(logistics.terrain,target): return false
	if not logistics.reserve_stock(c.id,int(r["input"]),int(r["input_count"])): return false
	worker_id = c.id
	stand = target
	c.route = route
	c.actions.clear()
	c.work_progress = 0.0
	return true

func progress(c, seconds: float) -> bool:
	if not has_assignment(c.id): return false
	if delivering: return _finish_delivery(c)
	var r := _recipe()
	if c.job_role != r["role"] or not c.can_work(str(r["work"])) or c.position != stand or (not logistics._near_depot(stand) if station == null else (stand != station or buffered != 1)) or not Nav.standable(logistics.terrain,stand) or not wants_work():
		release(c.id)
		return false
	var input_id := int(r["input"])
	var output_id := int(r["output"])
	var input_count := int(r["input_count"])
	var output_count := int(r["output_count"])
	if not logistics.accepts(output_id) or logistics.free_units()+(input_count if station == null else 0) < output_count:
		release(c.id)
		c.activity = "Crafting blocked: storage"
		return false
	c.activity = "Processing " + output_name()
	c.work_progress += seconds
	if c.work_progress < c.tool_duration(str(r["work"]),float(r["seconds"])*(0.9 if researched_methods and not furnace_mode else 1.0)): return true
	# Consume and create output in the same fixed tick. If the bounded drop
	# registry cannot accept the output, refund exactly the consumed input.
	if station == null and not logistics.consume_stock(c.id,input_id,input_count):
		release(c.id)
		return false
	if not logistics.add_drop(stand,output_id,output_count):
		if station == null: logistics.inventory[input_id] = int(logistics.inventory.get(input_id,0))+input_count
		release(c.id)
		c.activity = "Crafting blocked: output"
		return false
	var used_fuel := 1 if fuel_paid else 0
	if station != null: buffered = 0
	fuel_paid = false # successful smelt consumes escrow, never refund it
	batch_committed.emit(input_id,input_count,output_id,output_count,used_fuel)
	if queued > 0: queued -= 1
	release(c.id)
	if station != null: c.route = logistics._depot_route(c.position,c.id)
	c.stamina = maxf(0.0,c.stamina-2.0*c.energy_multiplier())
	c.award_work("Building",6)
	c.activity = output_name() + " ready for hauling"
	c.wear_tool()
	_advance_queue()
	return true

func snapshot() -> Dictionary:
	var data := {"recipe":recipe_id,"queued":queued,"repeat":repeat,"buffered":buffered,"transit":in_transit,"fuel_paid":fuel_paid,"pending":pending.duplicate(),"paused":paused,"repeat_recipe":repeat_recipe_id,"repeat_target":repeat_target}
	if station != null: data["station"] = [station.x,station.y,station.z]
	return data

func restore(data: Dictionary) -> void:
	reset()
	var saved_recipe = data.get("recipe",Recipes.SMELT_COPPER if furnace_mode else Recipes.SAW_PLANKS)
	if not (saved_recipe is int or saved_recipe is float) or not is_finite(float(saved_recipe)) or float(saved_recipe) != floor(float(saved_recipe)) or float(saved_recipe) < 1.0 or float(saved_recipe) > 2147483647.0: return
	if Recipes.recipe(int(saved_recipe)).is_empty() or Recipes.requires_furnace(int(saved_recipe)) != furnace_mode: return
	recipe_id = int(saved_recipe)
	var count = data.get("queued",0)
	if (count is int or count is float) and is_finite(float(count)) and float(count) == floor(float(count)):
		queued = clampi(int(count),0,MAX_QUEUE)
	var saved_repeat = data.get("repeat",false)
	repeat = saved_repeat is bool and saved_repeat
	var repeat_id = data.get("repeat_recipe",recipe_id)
	if (repeat_id is int or repeat_id is float) and is_finite(float(repeat_id)) and float(repeat_id) == floor(float(repeat_id)) and float(repeat_id) >= 1.0 and float(repeat_id) <= 2147483647.0 and _valid_recipe(int(repeat_id)):
		repeat_recipe_id = int(repeat_id)
	else: repeat_recipe_id = recipe_id
	var target = data.get("repeat_target",STOCK_TARGET)
	# JSON numbers may be floats. Normalize only finite integral values;
	# membership checks against integer variants must not reject valid saves.
	if (target is int or target is float) and is_finite(float(target)) and float(target) == floor(float(target)) and float(target) >= 4.0 and float(target) <= 24.0:
		set_repeat_target(int(target))
	paused = data.get("paused",false) == true
	var tail = data.get("pending",[])
	if tail is Array:
		for value in tail:
			if queue_size() >= MAX_QUEUE: break
			if (value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value)) and float(value) >= 1.0 and float(value) <= 2147483647.0 and _valid_recipe(int(value)):
				pending.append(int(value))
	var coords = data.get("station",[])
	if coords is Array and coords.size() == 3:
		var valid := true
		for value in coords:
			if not (value is int or value is float) or not is_finite(float(value)) or float(value) != floor(float(value)) or absf(float(value)) > 1000000.0: valid = false
		if valid and int(coords[1]) > 0 and int(coords[1]) < World.HEIGHT-1:
			station = Vector3i(int(coords[0]),int(coords[1]),int(coords[2]))
	var stock = data.get("buffered",0)
	if (stock is int or stock is float) and float(stock) == 1.0:
		buffered = 1
	var transit = data.get("transit",false)
	var travelling: bool = transit is bool and transit and buffered == 0
	fuel_paid = furnace_mode and (buffered > 0 or travelling) and data.get("fuel_paid",false) == true
	if buffered > 0 and (station == null or (furnace_mode and not fuel_paid)): _refund_buffer()
	if travelling:
		_refund_input(1)
		_refund_fuel()
	_advance_queue()
