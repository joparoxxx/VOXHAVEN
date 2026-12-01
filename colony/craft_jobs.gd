extends RefCounted
## First processing station is the depot's legal adjacent work stand.
## Claims reserve inputs without consuming until the atomic completion.
const Recipes = preload("res://colony/recipe_registry.gd")
const Resources = preload("res://colony/resource_types.gd")
const Nav = preload("res://colony/navigation.gd")
const MAX_QUEUE := 16
const STOCK_TARGET := 12
var logistics
var workers: Array = []
var queued := 0
var repeat := false
var worker_id := 0
var stand := Vector3i.ZERO

func reset() -> void:
	cancel()
	queued = 0
	repeat = false

func enqueue() -> bool:
	if queued >= MAX_QUEUE: return false
	queued += 1
	return true

func has_assignment(id: int) -> bool:
	return worker_id != 0 and worker_id == id

func release(id: int) -> void:
	if not has_assignment(id): return
	worker_id = 0
	if logistics != null: logistics.release_stock(id)
	for c in workers:
		if c.id == id:
			c.route.clear()
			c.work_progress = 0.0
			break

func cancel() -> void:
	if worker_id != 0: release(worker_id)
	queued = 0
	repeat = false

func _recipe() -> Dictionary:
	return Recipes.recipe(Recipes.SAW_PLANKS)

func wants_work() -> bool:
	if logistics == null: return false
	return queued > 0 or (repeat and logistics.supply_units(Resources.PLANKS)+int(_recipe()["output_count"]) <= STOCK_TARGET)

func issue() -> String:
	if not wants_work(): return "Target reached or no orders"
	if worker_id != 0: return "Processing assigned"
	var r := _recipe()
	if logistics.available_units(int(r["input"])) < int(r["input_count"]): return "Waiting for Wood"
	if not logistics.accepts(int(r["output"])): return "Storage filter blocks Planks"
	if logistics.free_units()+int(r["input_count"]) < int(r["output_count"]): return "Waiting for storage capacity"
	return "Waiting for available Builder with mallet and reachable stockpile"

func reserve(c) -> bool:
	if worker_id != 0 or not wants_work() or logistics.terrain == null or logistics.has_job(c.id): return false
	var r := _recipe()
	if c.job_role != r["role"] or not c.can_work(str(r["work"])): return false
	if logistics.available_units(int(r["input"])) < int(r["input_count"]) or not logistics.accepts(int(r["output"])) or logistics.free_units()+int(r["input_count"]) < int(r["output_count"]): return false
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
	var r := _recipe()
	if c.job_role != r["role"] or not c.can_work(str(r["work"])) or c.position != stand or not logistics._near_depot(stand) or not Nav.standable(logistics.terrain,stand) or not wants_work():
		release(c.id)
		return false
	var input_id := int(r["input"])
	var output_id := int(r["output"])
	var input_count := int(r["input_count"])
	var output_count := int(r["output_count"])
	if not logistics.accepts(output_id) or logistics.free_units()+input_count < output_count:
		release(c.id)
		c.activity = "Crafting blocked: storage"
		return false
	c.activity = "Processing planks"
	c.work_progress += seconds
	if c.work_progress < float(r["seconds"]): return true
	# Consume and create output in the same fixed tick. If the bounded drop
	# registry cannot accept the output, refund exactly the consumed input.
	if not logistics.consume_stock(c.id,input_id,input_count):
		release(c.id)
		return false
	if not logistics.add_drop(stand,output_id,output_count):
		logistics.inventory[input_id] = int(logistics.inventory.get(input_id,0))+input_count
		release(c.id)
		c.activity = "Crafting blocked: output"
		return false
	if queued > 0: queued -= 1
	release(c.id)
	c.stamina = maxf(0.0,c.stamina-2.0)
	c.activity = "Planks ready for hauling"
	return true

func snapshot() -> Dictionary:
	return {"queued":queued,"repeat":repeat}

func restore(data: Dictionary) -> void:
	reset()
	var count = data.get("queued",0)
	if (count is int or count is float) and is_finite(float(count)) and float(count) == floor(float(count)):
		queued = clampi(int(count),0,MAX_QUEUE)
	var saved_repeat = data.get("repeat",false)
	repeat = saved_repeat is bool and saved_repeat
