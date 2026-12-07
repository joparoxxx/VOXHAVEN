extends SceneTree
const Colony = preload("res://colony/colony_simulation.gd")
const World = preload("res://world/voxel_world.gd")
const Save = preload("res://world/world_save.gd")
const Resources = preload("res://colony/resource_types.gd")
const Needs = preload("res://colony/needs_recovery.gd")
const Balance = preload("res://colony/needs_balance.gd")
const Clock = preload("res://colony/world_clock.gd")
const Wildlife = preload("res://colony/wildlife.gd")
const WildlifeView = preload("res://world/wildlife_view.gd")
const Farm = preload("res://colony/farm_jobs.gd")
const Water = preload("res://colony/water_jobs.gd")
const Craft = preload("res://colony/craft_jobs.gd")
const Recipes = preload("res://colony/recipe_registry.gd")
const Tools = preload("res://colony/tool_registry.gd")
class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void: super(42)
	func surface_at(_x: int, _z: int) -> int: return 49
	func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _interactive_step_budget_test() -> bool:
	var bounded := Colony.new()
	var reference := Colony.new()
	bounded.initialize(Vector3i(8,25,8))
	reference.initialize(Vector3i(8,25,8))
	bounded.advance(1.0,2)
	if bounded.elapsed != 2.0*Colony.STEP or bounded.accumulator != 2.0*Colony.STEP: return false
	bounded.advance(0.125,2)
	reference.advance(1.125)
	if bounded.elapsed != reference.elapsed or not is_equal_approx(bounded.accumulator,reference.accumulator): return false
	if bounded.clock.ticks != reference.clock.ticks: return false
	for i in bounded.colonists.size():
		if not is_equal_approx(bounded.colonists[i].hunger,reference.colonists[i].hunger): return false
	return true

func _initialize() -> void:
	if not _interactive_step_budget_test():
		printerr("FAIL: interactive catch-up budget or accumulated time")
		quit(1)
		return
	var colony := Colony.new()
	colony.initialize(Vector3i(8,25,8))
	if colony.colonists.size() != 3:
		quit(1)
		return
	colony.advance(0.125)
	if colony.elapsed != 0.0:
		quit(1)
		return
	colony.advance(0.125)
	if colony.elapsed != Colony.STEP or colony.colonists[0].hunger <= 0.0 or colony.colonists[0].thirst <= 0.0:
		quit(1)
		return
	colony.advance(20.0)
	if colony.elapsed != Colony.STEP * (Colony.MAX_STEPS + 1):
		quit(1)
		return
	colony.colonists[0].tick(10000.0)
	if colony.colonists[0].health != 0.0 or colony.colonists[0].hunger != 100.0:
		quit(1)
		return
	if not _recovery_test():
		printerr("FAIL: recovery, finite provisions or migration")
		quit(1)
		return
	if not _farm_test():
		printerr("FAIL: farming lifecycle, hauling or persistence")
		quit(1)
		return
	if not _water_test():
		printerr("FAIL: water collection, delivery or persistence")
		quit(1)
		return
	if not _rest_test():
		printerr("FAIL: rest, health, interruption or needs persistence")
		quit(1)
		return
	if not _balance_test():
		printerr("FAIL: sustained colony supply balance or recovery margin")
		quit(1)
		return
	if not _clock_test():
		printerr("FAIL: clock rollover, pause, speed, frame gap or save")
		quit(1)
		return
	if not _schedule_test():
		printerr("FAIL: work/rest timetable or supply override")
		quit(1)
		return
	if not _wildlife_test():
		printerr("FAIL: wildlife population, movement, streaming or visual prototype")
		quit(1)
		return
	if not _craft_test():
		printerr("FAIL: plank crafting, reservations, delivery or persistence")
		quit(1)
		return
	if not _plank_build_test():
		printerr("FAIL: crafted plank construction, delivery or refund")
		quit(1)
		return
	if not _workshop_test():
		printerr("FAIL: dedicated workshop delivery, processing or recovery")
		quit(1)
		return
	if not _stone_processing_test():
		printerr("FAIL: stone processing, recipe isolation or typed transit refund")
		quit(1)
		return
	if not _stone_build_test():
		printerr("FAIL: dressed stone construction, claims or persistence")
		quit(1)
		return
	if not _copper_processing_test():
		printerr("FAIL: copper processing, recipe isolation, repeat target or typed material recovery")
		quit(1)
		return
	if not _equipment_work_test():
		printerr("FAIL: completed-action equipment wear or emergency fallback")
		quit(1)
		return
	if not _quests_test():
		printerr("FAIL: quest job events, daily rollover or reward save")
		quit(1)
		return
	if not _rank_test():
		printerr("FAIL: colony ranks, XP or migration")
		quit(1)
		return
	print("Colony ranks, XP and migration: PASS")
	if not _daily_templates_test():
		printerr("FAIL: daily templates, rollover or reload")
		quit(1)
		return
	print("Daily template eligibility, rollover and reload: PASS")
	print("Quest job events, daily rollover and reward save: PASS")

	print("Colony simulation, needs, wildlife, crafting, construction, copper processing and equipment work wear passed")
	quit(0)

func _recovery_test() -> bool:
	var world := FlatWorld.new()
	for x in range(-2,7):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.enable_recovery()
	colony.enable_recovery()
	colony.set_role(1,"Hauler")
	colony.colonists[1].health = 0
	colony.colonists[2].health = 0
	var c = colony.colonists[0]
	c.position = Vector3i(5,50,0)
	c.hunger = 80.0
	c.thirst = 90.0
	var ok: bool = colony.logistics.inventory.get(Resources.FOOD,0) == Needs.START_FOOD
	ok = ok and colony.logistics.inventory.get(Resources.DRINKING_WATER,0) == Needs.START_WATER
	for tick in range(40):
		colony.advance(Colony.STEP)
		if c.hunger < 55.0 and c.thirst < 55.0: break
	ok = ok and c.hunger < 55.0 and c.thirst < 55.0
	ok = ok and colony.logistics.inventory.get(Resources.FOOD,0) == Needs.START_FOOD-1
	ok = ok and colony.logistics.inventory.get(Resources.DRINKING_WATER,0) == Needs.START_WATER-1
	ok = ok and colony.logistics.stock_claims.is_empty() and colony.active_job_count(c.id) == 0
	# Empty stock stays empty on reload; grace preserves health while supply
	# production is still pending. Legacy no-grace tests remain unchanged.
	colony.logistics.inventory.clear()
	c.hunger = 100.0
	c.thirst = 100.0
	var health: float = c.health
	colony.advance(1.0)
	ok = ok and c.health == health and colony.logistics.inventory.is_empty()
	var path := "user://voxhaven-recovery-test.json"
	ok = ok and Save.save(world,path,[],colony.logistics.snapshot(),{},{},[],{},{},{},true)
	ok = ok and Save.restore_recovery_started(path)
	var restored := Colony.new()
	restored.initialize(Vector3i(0,50,0))
	restored.logistics.restore(Save.restore_logistics(path))
	restored.enable_recovery(Save.restore_recovery_started(path))
	ok = ok and restored.recovery_enabled and restored.logistics.inventory.is_empty()
	ok = ok and Save.save(world,path) and not Save.restore_recovery_started(path)
	DirAccess.remove_absolute(path)
	return ok

func _farm_test() -> bool:
	var world := FlatWorld.new()
	for x in range(-2,7):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var plot := Vector3i(3,49,0)
	world.set_block(plot,World.Block.DIRT)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.farm.terrain = world
	colony.set_role(1,"Farmer")
	colony.set_role(2,"Hauler")
	colony.set_role(3,"Builder") # persisted playable roles, even for inactive fixture worker
	colony.colonists[1].position = Vector3i(0,50,1)
	colony.colonists[2].health = 0
	var ok: bool = colony.farm.designate(plot) and not colony.farm.designate(plot)
	ok = ok and not colony.farm.designate(Vector3i(4,49,0))
	var grew := false
	var persisted := false
	var path := "user://voxhaven-farm-test.json"
	for tick in range(250):
		colony.advance(Colony.STEP)
		for c in colony.colonists: ok = ok and colony.active_job_count(c.id) <= 1
		if int(colony.farm.plots[plot]["stage"]) == Farm.GROWING and not grew:
			grew = true
			ok = ok and Save.save(world,path,[],{},{},{},colony.worker_roles(),{},{},{},false,colony.farm.snapshot())
			var restored := Colony.new()
			restored.initialize(Vector3i(0,50,0))
			restored.farm.terrain = world
			restored.farm.restore(Save.restore_farm(path))
			persisted = restored.farm.snapshot() == colony.farm.snapshot() and Save.restore_worker_roles(path).has("Farmer")
		if colony.logistics.inventory.get(Resources.FOOD,0) >= Farm.FOOD_YIELD: break
	ok = ok and colony.quests.state("first_harvest") == "COMPLETED"
	ok = ok and grew and persisted and colony.logistics.inventory.get(Resources.FOOD,0) == Farm.FOOD_YIELD
	ok = ok and colony.farm.cancel(plot) and colony.farm.plots.is_empty() and not colony.farm.has_assignment(1)
	ok = ok and colony.farm.designate(plot)
	world.set_block(plot,World.Block.AIR)
	colony.advance(Colony.STEP)
	ok = ok and not colony.farm.plots.has(plot) and not colony.farm.has_assignment(1)
	DirAccess.remove_absolute(path)
	return ok

func _water_test() -> bool:
	var world := FlatWorld.new()
	for x in range(-2,7):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var shore := Vector3i(4,50,0)
	var source := Vector3i(5,50,0)
	world.set_block(source,World.Block.WATER)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.water.terrain = world
	colony.set_role(1,"Hauler")
	colony.colonists[1].health = 0
	colony.colonists[2].health = 0
	colony.enable_recovery(true)
	var c = colony.colonists[0]
	var ok: bool = colony.water.designate(shore) and not colony.water.designate(source) and not colony.water.designate(Vector3i(0,50,0))
	# No source collection when depot rejects water or is full.
	colony.logistics.set_filter(Resources.WOOD)
	colony.advance(2.0)
	ok = ok and colony.logistics.inventory.is_empty() and not colony.water.has_assignment(1)
	colony.logistics.set_filter(0)
	colony.logistics.capacity = 0
	colony.advance(2.0)
	ok = ok and colony.logistics.inventory.is_empty() and not colony.water.has_assignment(1)
	colony.logistics.capacity = 1024
	c.thirst = 80.0
	var delivered := false
	for tick in range(400):
		colony.advance(Colony.STEP)
		ok = ok and colony.active_job_count(1) <= 1
		if colony.logistics.inventory.get(Resources.DRINKING_WATER,0) > 0: delivered = true
		if delivered and c.thirst < 55.0 and colony.logistics.inventory.get(Resources.DRINKING_WATER,0) == Water.TARGET_STOCK: break
	ok = ok and delivered and c.thirst < 55.0 and colony.logistics.inventory.get(Resources.DRINKING_WATER,0) == Water.TARGET_STOCK
	ok = ok and world.block_at(source) == World.Block.WATER
	var path := "user://voxhaven-water-test.json"
	ok = ok and Save.save(world,path,[],{},{},{},[],{},{},{},true,[],colony.water.snapshot())
	var restored := Colony.new()
	restored.initialize(Vector3i(0,50,0))
	restored.water.terrain = world
	restored.water.restore(Save.restore_water_sites(path))
	ok = ok and restored.water.snapshot() == colony.water.snapshot()
	# Removing the source invalidates the site and never deletes stored water.
	world.set_block(source,World.Block.AIR)
	colony.advance(Colony.STEP)
	ok = ok and colony.water.sites.is_empty() and not colony.water.has_assignment(1) and colony.logistics.inventory.get(Resources.DRINKING_WATER,0) == Water.TARGET_STOCK
	DirAccess.remove_absolute(path)
	return ok

func _rest_test() -> bool:
	var world := FlatWorld.new()
	for x in range(-3,8):
		for z in range(-3,4): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var bed := Vector3i(4,50,0)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.enable_recovery(true)
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0
	colony.colonists[2].health = 0
	var c = colony.colonists[0]
	var target := Vector3i(-1,50,0)
	world.set_block(target,World.Block.STONE)
	var ok: bool = world.place_furniture(bed,"bed")
	colony.mining.terrain = world
	ok = ok and colony.mining.designate(target) and colony.mining.reserve(c)
	c.stamina = 4.0
	c.health = 80.0
	var bed_rest := false
	for tick in range(240):
		colony.advance(Colony.STEP)
		if c.activity == "Resting by bed": bed_rest = true
		if world.block_at(target) == World.Block.AIR: break
	ok = ok and bed_rest and c.health > 80.0 and c.stamina >= 70.0 and world.block_at(target) == World.Block.AIR
	ok = ok and colony.active_job_count(1) == 0
	# Round-trip a stable-ID row without persisting a route or lethal state.
	c.hunger = 42.0
	c.thirst = 37.0
	c.stamina = 61.0
	c.health = 93.0
	c.happiness = 58.0
	var path := "user://voxhaven-needs-test.json"
	ok = ok and Save.save(world,path,[],{},{},{},[],{},{},{},true,[],[],colony.worker_needs())
	var restored := Colony.new()
	restored.initialize(Vector3i.ZERO)
	restored.restore_worker_needs(Save.restore_worker_needs(path))
	var saved_worker = restored.colonists[0]
	ok = ok and saved_worker.hunger == 42.0 and saved_worker.thirst == 37.0 and saved_worker.stamina == 61.0 and saved_worker.health == 93.0 and saved_worker.happiness == 58.0 and saved_worker.route.is_empty()
	restored.restore_worker_needs({"1":{"health":0,"hunger":-50,"stamina":"invalid","thirst":500}})
	ok = ok and saved_worker.health == 1.0 and saved_worker.hunger == 0.0 and saved_worker.thirst == 100.0 and saved_worker.stamina == 61.0
	# Without a bed, safe ground still restores stamina, not health.
	world.remove_furniture(bed)
	c.stamina = 10.0
	c.health = 80.0
	for tick in range(100): colony.advance(Colony.STEP)
	ok = ok and c.stamina >= 85.0 and c.health == 80.0
	DirAccess.remove_absolute(path)
	return ok

# Run real fixed-step jobs, not a mathematical supply-only model. Start
# low on supplies with three living workers and remove an idle worker
# for the second window, without changing production roles.
func _balance_test() -> bool:
	var world := FlatWorld.new()
	for x in range(-4,9):
		for z in range(-4,5): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var plot := Vector3i(3,49,0)
	var shore := Vector3i(-3,50,0)
	world.set_block(plot,World.Block.DIRT)
	world.set_block(Vector3i(-4,50,0),World.Block.WATER)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.farm.terrain = world
	colony.water.terrain = world
	colony.enable_recovery(true)
	colony.set_role(1,"Farmer")
	colony.set_role(2,"Hauler")
	colony.set_role(3,"Builder")
	colony.colonists[1].position = Vector3i(0,50,1)
	colony.colonists[2].position = Vector3i(0,50,-1)
	colony.logistics.inventory[Resources.FOOD] = 1
	colony.logistics.inventory[Resources.DRINKING_WATER] = 1
	var ok: bool = colony.farm.designate(plot) and colony.water.designate(shore)
	var delivered := {Resources.FOOD:0,Resources.DRINKING_WATER:0}
	colony.logistics.delivered.connect(func(item: int, count: int) -> void:
		if delivered.has(item): delivered[item] += count
	)
	var peak_food := 0.0
	var peak_water := 0.0
	var first_warning := -1.0
	var max_food := 0
	var max_water := 0
	var ticks := int(Balance.BENCHMARK_SECONDS/Colony.STEP)
	for tick in range(ticks+480):
		if tick == ticks: colony.colonists[2].health = 0.0
		colony.advance(Colony.STEP)
		for c in colony.colonists:
			if c.health <= 0.0: continue
			ok = ok and colony.active_job_count(c.id) <= 1 and c.health == 100.0
			peak_food = maxf(peak_food,c.hunger)
			peak_water = maxf(peak_water,c.thirst)
			if first_warning < 0.0 and (c.hunger >= Balance.WARNING or c.thirst >= Balance.WARNING): first_warning = colony.elapsed
		max_food = maxi(max_food,colony.logistics.supply_units(Resources.FOOD))
		max_water = maxi(max_water,colony.logistics.supply_units(Resources.DRINKING_WATER))
		if tick+1 == ticks:
			print("Balance 600s: delivered=",delivered," stored=",colony.logistics.inventory," consumed food=",1+int(delivered[Resources.FOOD])-int(colony.logistics.inventory.get(Resources.FOOD,0))," water=",1+int(delivered[Resources.DRINKING_WATER])-int(colony.logistics.inventory.get(Resources.DRINKING_WATER,0))," peak needs=",peak_food,"/",peak_water," first warning=",first_warning)
			ok = ok and int(delivered[Resources.FOOD]) >= 3 and int(delivered[Resources.DRINKING_WATER]) >= 6
			ok = ok and peak_food < Balance.WARNING and peak_water < Balance.WARNING
	ok = ok and colony.living_workers() == 2 and peak_food < Balance.WARNING and peak_water < Balance.WARNING
	ok = ok and max_food <= Balance.FOOD_TARGET and max_water <= Balance.WATER_TARGET
	print("Balance 720s: delivered=",delivered," stored=",colony.logistics.inventory," peak needs=",peak_food,"/",peak_water," max physical food/water=",max_food,"/",max_water," first warning=",first_warning)
	# An unavailable producer is a nonlethal shortage, not magic regeneration.
	colony.set_role(1,"Builder")
	colony.set_role(2,"Builder")
	colony.logistics.inventory.clear()
	var worker = colony.colonists[0]
	worker.hunger = 100.0
	worker.thirst = 100.0
	for tick in range(40): colony.advance(Colony.STEP)
	ok = ok and worker.health == 100.0 and colony.logistics.inventory.is_empty()
	return ok

func _clock_test() -> bool:
	var colony := Colony.new()
	colony.initialize(Vector3i.ZERO)
	var ok := colony.clock.clock_label() == "Day 1 | 08:00"
	colony.clock.restore(Clock.TICKS_PER_DAY-1)
	colony.advance(0.125)
	ok = ok and colony.clock.day() == 1 and colony.clock.clock_label() == "Day 1 | 23:59"
	colony.advance(0.0)
	ok = ok and colony.clock.ticks == Clock.TICKS_PER_DAY-1
	colony.advance(0.125)
	ok = ok and colony.clock.clock_label() == "Day 2 | 00:00" and colony.clock.daylight() == 0.0
	var start: int = colony.clock.ticks
	colony.advance(0.25*3.0)
	ok = ok and colony.clock.ticks == start+3
	start = colony.clock.ticks
	colony.advance(86400.0)
	ok = ok and colony.clock.ticks == start+Colony.MAX_STEPS and colony.accumulator < Colony.STEP
	colony.advance(0.25)
	ok = ok and colony.clock.ticks == start+Colony.MAX_STEPS+1
	colony.clock.restore(1200)
	ok = ok and colony.clock.daylight() == 1.0 and colony.clock.period() == "Daylight"
	colony.clock.restore(600)
	ok = ok and colony.clock.daylight() > 0.0 and colony.clock.daylight() < 1.0 and colony.clock.period() == "Dawn"
	var path := "user://voxhaven-clock-test.json"
	var world := World.new(42)
	colony.clock.restore(Clock.TICKS_PER_DAY)
	ok = ok and Save.save(world,path,[],{},{},{},[],{},{},{},false,[],[],{},colony.clock.ticks)
	var loaded := Clock.new()
	loaded.restore(Save.restore_clock_ticks(path))
	ok = ok and loaded.clock_label() == "Day 2 | 00:00"
	loaded.restore(-1)
	ok = ok and loaded.ticks == Clock.START_TICK
	loaded.restore("invalid")
	ok = ok and loaded.ticks == Clock.START_TICK
	loaded.restore(12.5)
	ok = ok and loaded.ticks == Clock.START_TICK
	DirAccess.remove_absolute(path)
	ok = ok and Save.restore_clock_ticks(path) == Clock.START_TICK
	return ok

func _schedule_test() -> bool:
	var world := FlatWorld.new()
	for x in range(-4,8):
		for z in range(-3,4): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.enable_recovery()
	colony.set_role(1,"Builder")
	colony.set_role(2,"Hauler")
	colony.set_role(3,"Farmer")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var c = colony.colonists[0]
	c.position = Vector3i(0,50,0)
	var first := Vector3i(-1,50,0)
	var next := Vector3i(1,50,0)
	world.set_block(first,World.Block.STONE)
	world.set_block(next,World.Block.STONE)
	colony.mining.terrain = world
	var ok := not colony.clock.rest_window()
	ok = ok and colony.mining.designate(first) and colony.mining.reserve(c)
	ok = ok and colony.mining.designate(next)
	# The reserved job crosses into night; it must finish before rest.
	colony.clock.restore(2100)
	c.stamina = 60.0
	ok = ok and colony.clock.rest_window() and colony.night_rest_preferred(c)
	for tick in range(12):
		colony.advance(Colony.STEP)
		if c.activity == "Night rest": break
	ok = ok and world.block_at(first) == World.Block.AIR and world.block_at(next) == World.Block.STONE
	ok = ok and c.activity == "Night rest" and colony.active_job_count(1) == 0
	# Dawn resumes queued work without waiting for the night target.
	colony.clock.restore(600)
	c.stamina = 90.0
	for tick in range(20):
		colony.advance(Colony.STEP)
		if world.block_at(next) == World.Block.AIR: break
	ok = ok and not colony.clock.rest_window() and world.block_at(next) == World.Block.AIR
	# Low supplies override the night preference, not critical fatigue.
	colony.clock.restore(2100)
	colony.set_role(1,"Hauler")
	colony.logistics.inventory.clear()
	ok = ok and not colony.night_rest_preferred(c)
	colony.set_role(1,"Farmer")
	ok = ok and not colony.night_rest_preferred(c)
	colony.set_role(1,"Builder")
	ok = ok and colony.night_rest_preferred(c)
	colony.clock.restore(599)
	ok = ok and colony.clock.rest_window()
	colony.clock.restore(600)
	ok = ok and not colony.clock.rest_window()
	ok = ok and colony.set_worker_shift(c.id,"night") and colony.night_rest_preferred(c)
	colony.clock.restore(2100)
	ok = ok and not colony.night_rest_preferred(c)
	ok = ok and not colony.set_worker_shift(c.id,"invalid")
	var shift_path := "user://work_shift_save_test.json"
	if not Save.save(world,shift_path,[],{},{},{},[],{},{},{},true,[],[],{},colony.clock.ticks,{},{},{},colony.worker_settings()):
		return false
	var saved_shifts := Save.restore_worker_settings(shift_path)
	var copy_shift := Colony.new()
	copy_shift.initialize(Vector3i(0,50,0))
	copy_shift.restore_worker_settings(saved_shifts)
	ok = ok and copy_shift.colonists[0].work_shift == "night" and copy_shift.colonists[1].work_shift == "day"
	copy_shift.clock.restore(Save.restore_clock_ticks(shift_path))
	copy_shift.enable_recovery(true)
	ok = ok and copy_shift.clock.ticks == 2100 and not copy_shift.night_rest_preferred(copy_shift.colonists[0])
	var legacy: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(shift_path))
	legacy.erase("worker_settings")
	var file := FileAccess.open(shift_path,FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(legacy))
	file.close()
	var old_colony := Colony.new()
	old_colony.initialize(Vector3i(0,50,0))
	old_colony.restore_worker_settings(Save.restore_worker_settings(shift_path))
	DirAccess.remove_absolute(shift_path)
	ok = ok and old_colony.colonists[0].work_shift == "day"
	copy_shift.restore_worker_settings({"1":{"shift":"invalid"}})
	ok = ok and copy_shift.colonists[0].work_shift == "day"
	colony.clock.restore(600)
	colony.set_role(c.id,"Farmer")
	ok = ok and not colony.night_rest_preferred(c)
	return ok

func _wildlife_test() -> bool:
	var world := FlatWorld.new()
	var keys: Array[Vector2i] = []
	for x in range(4):
		for z in range(4): keys.append(Vector2i(x,z))
	for x in range(64):
		for z in range(64): world.set_block(Vector3i(x,49,z),World.Block.GRASS)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	var wildlife := Wildlife.new()
	wildlife.terrain = world
	wildlife.sync_chunks(keys,Vector2i.ZERO,colony.colonists)
	var other := Wildlife.new()
	other.terrain = world
	other.sync_chunks(keys,Vector2i.ZERO,colony.colonists)
	var ok := wildlife.animals == other.animals and wildlife.animals.size() > 0 and wildlife.animals.size() <= Wildlife.MAX_ANIMALS
	if wildlife.animals.is_empty(): return false
	var key: Vector2i = wildlife.animals.keys()[0]
	var p: Vector3i = wildlife.animals[key]["position"]
	colony.colonists[0].position = p+Vector3i.LEFT
	wildlife.advance(0.0,colony.colonists)
	ok = ok and wildlife.animals[key]["position"] == p
	wildlife.advance(0.5,colony.colonists)
	var moved: Vector3i = wildlife.animals[key]["position"]
	ok = ok and moved != p and world.chunk_of(moved) == key
	ok = ok and wildlife.animals[key]["activity"] == "Fleeing"
	var view := WildlifeView.new()
	view._ready()
	view.sync(wildlife.animals[key],0.5)
	ok = ok and view.get_child_count() == 9 and view.position == Vector3(moved)+Vector3(0.5,0,0.5)
	view.free()
	var ray_center := Vector3(0,0.37,0)
	ok = ok and WildlifeView.inspect_distance(Vector3(0,0.37,-3),Vector3.BACK,ray_center) > 2.0
	ok = ok and WildlifeView.inspect_distance(Vector3(0,0.37,-3),Vector3.FORWARD,ray_center) < 0.0
	ok = ok and WildlifeView.inspect_distance(Vector3(2,0.37,-3),Vector3.BACK,ray_center) < 0.0
	world.set_block(moved,World.Block.STONE)
	wildlife.advance(0.5,colony.colonists)
	ok = ok and not wildlife.animals.has(key)
	wildlife.sync_chunks([],Vector2i.ZERO,colony.colonists)
	ok = ok and wildlife.animals.is_empty()
	return ok

func _craft_test() -> bool:
	var world := FlatWorld.new()
	for x in range(-3,8):
		for z in range(-3,4): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.set_role(1,"Builder")
	colony.set_role(2,"Hauler")
	colony.colonists[1].position = Vector3i(0,50,1)
	colony.colonists[2].health = 0
	var c = colony.colonists[0]
	c.position = Vector3i(3,50,0)
	var ok: bool = colony.craft.enqueue()
	colony.advance(2.0)
	ok = ok and colony.craft.queued == 1 and not colony.craft.has_assignment(1)
	colony.logistics.inventory[Resources.WOOD] = 8
	colony.logistics.set_filter(Resources.WOOD)
	colony.advance(2.0)
	ok = ok and colony.craft.worker_id == 0 and colony.logistics.inventory[Resources.WOOD] == 8
	colony.logistics.set_filter(0)
	colony.logistics.capacity = 8
	colony.advance(2.0)
	ok = ok and colony.craft.worker_id == 0
	colony.logistics.capacity = 1024
	for tick in range(30):
		colony.advance(Colony.STEP)
		if colony.craft.has_assignment(1): break
	ok = ok and colony.craft.has_assignment(1) and colony.logistics.reserved_units(Resources.WOOD) == 1
	colony.craft.cancel()
	ok = ok and colony.logistics.inventory[Resources.WOOD] == 8 and colony.logistics.reserved_units(Resources.WOOD) == 0
	ok = ok and colony.daily_economy.count(Resources.WOOD,false) == 0 and colony.daily_economy.count(Resources.PLANKS,true) == 0
	ok = ok and colony.craft.enqueue()
	for tick in range(150):
		colony.advance(Colony.STEP)
		if colony.logistics.inventory.get(Resources.PLANKS,0) == 2: break
	ok = ok and colony.craft.queued == 0 and colony.logistics.inventory.get(Resources.WOOD,0) == 7 and colony.logistics.inventory.get(Resources.PLANKS,0) == 2
	ok = ok and colony.daily_economy.count(Resources.WOOD,false) == 1 and colony.daily_economy.count(Resources.PLANKS,true) == 2
	colony.craft.repeat = true
	for tick in range(480):
		colony.advance(Colony.STEP)
		for worker in colony.colonists: ok = ok and colony.active_job_count(worker.id) <= 1
		if colony.logistics.inventory.get(Resources.PLANKS,0) == Craft.STOCK_TARGET: break
	ok = ok and colony.logistics.supply_units(Resources.PLANKS) == Craft.STOCK_TARGET and colony.logistics.inventory.get(Resources.WOOD,0) == 2
	# Persist committed daily counters with the existing production state.
	colony.clock.restore(Clock.TICKS_PER_DAY-1)
	colony.daily_economy.roll(colony.clock.day())
	var economy_saved: Dictionary = JSON.parse_string(JSON.stringify(colony.production_snapshot()))
	ok = ok and colony.quests.state("workshop_order") == "COMPLETED"
	var economy_copy := Colony.new()
	economy_copy.initialize(Vector3i.ZERO)
	economy_copy.clock.restore(colony.clock.ticks)
	economy_copy.restore_production(economy_saved)
	ok = ok and economy_copy.daily_economy.count(Resources.PLANKS,true) == Craft.STOCK_TARGET
	economy_copy.advance(Colony.STEP)
	ok = ok and economy_copy.daily_economy.count(Resources.PLANKS,true) == 0 and economy_copy.daily_economy.count(Resources.PLANKS,true,true) == Craft.STOCK_TARGET and not economy_copy.daily_economy.previous_complete
	var path := "user://voxhaven-craft-test.json"
	ok = ok and colony.craft.enqueue() and Save.save(world,path,[],colony.logistics.snapshot(),{},{},[],{},{},{},false,[],[],{},Clock.START_TICK,colony.craft.snapshot())
	var restored := Colony.new()
	restored.initialize(Vector3i.ZERO)
	restored.logistics.restore(Save.restore_logistics(path))
	restored.craft.restore(Save.restore_craft(path))
	ok = ok and restored.craft.queued == 1 and restored.craft.repeat and restored.craft.worker_id == 0 and restored.logistics.inventory.get(Resources.PLANKS,0) == Craft.STOCK_TARGET
	ok = ok and restored.logistics.stock_claims.is_empty()
	restored.craft.restore({"queued":1000,"repeat":"invalid"})
	ok = ok and restored.craft.queued == Craft.MAX_QUEUE and not restored.craft.repeat
	for invalid in [null,1,[],{}]:
		restored.craft.restore({"queued":"invalid","repeat":invalid})
		ok = ok and restored.craft.queued == 0 and not restored.craft.repeat
	restored.restore_worker_needs({"1":{"resting":"invalid","stamina":20.0}})
	ok = ok and not restored.colonists[0].resting
	restored.restore_worker_needs({"1":{"resting":true,"stamina":20.0}})
	ok = ok and restored.colonists[0].resting
	DirAccess.remove_absolute(path)
	return ok

func _plank_build_test() -> bool:
	var world := FlatWorld.new()
	for x in range(-4,9):
		for z in range(-4,5): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.set_role(1,"Builder")
	colony.set_role(2,"Hauler")
	colony.colonists[0].position = Vector3i(2,50,0)
	colony.colonists[1].position = Vector3i(0,50,1)
	colony.colonists[2].health = 0.0
	colony.advance(Colony.STEP)
	colony.logistics.inventory[Resources.WOOD] = 4
	var first := Vector3i(5,50,0)
	var second := Vector3i(5,50,2)
	var ok: bool = colony.craft.enqueue() and colony.craft.enqueue()
	for tick in range(200):
		colony.advance(Colony.STEP)
		if colony.logistics.inventory.get(Resources.PLANKS,0) == 4: break
	ok = ok and colony.logistics.inventory.get(Resources.WOOD,0) == 2 and colony.logistics.inventory.get(Resources.PLANKS,0) == 4
	ok = ok and colony.builder.designate(first,World.Block.OAK_PLANK)
	# Isolate delivery from placement to verify exact material persistence.
	colony.set_role(1,"Miner")
	for tick in range(120):
		colony.advance(Colony.STEP)
		if colony.builder.delivered_wood.has(first): break
	ok = ok and colony.builder.delivered_material.get(first,0) == Resources.PLANKS and colony.logistics.inventory.get(Resources.PLANKS,0) == 0
	var path := "user://voxhaven-plank-build-test.json"
	ok = ok and Save.save(world,path,[],colony.logistics.snapshot(),{},{},[],colony.builder.snapshot())
	var restored := Colony.new()
	restored.initialize(Vector3i(0,50,0))
	restored.terrain = world
	restored.builder.terrain = world
	restored.logistics.restore(Save.restore_logistics(path))
	restored.builder.restore(Save.restore_build_orders(path))
	ok = ok and restored.builder.delivered_material.get(first,0) == Resources.PLANKS
	ok = ok and restored.builder.cancel(first) and restored.logistics.inventory.get(Resources.PLANKS,0) == 4 and restored.logistics.inventory.get(Resources.WOOD,0) == 2
	DirAccess.remove_absolute(path)
	colony.set_role(1,"Builder")
	for tick in range(160):
		colony.advance(Colony.STEP)
		if world.block_at(first) == World.Block.OAK_PLANK: break
	ok = ok and world.block_at(first) == World.Block.OAK_PLANK and colony.logistics.inventory.get(Resources.WOOD,0) == 2 and not colony.builder.delivered_material.has(first)
	ok = ok and colony.builder.designate(second,World.Block.OAK_PLANK)
	for tick in range(160):
		colony.advance(Colony.STEP)
		if world.block_at(second) == World.Block.OAK_PLANK: break
	ok = ok and world.block_at(second) == World.Block.OAK_PLANK and colony.logistics.inventory.get(Resources.WOOD,0) == 0
	return ok

func _workshop_test() -> bool:
	var world := FlatWorld.new()
	for x in range(-4,10):
		for z in range(-4,5): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.set_role(1,"Builder")
	colony.set_role(2,"Hauler")
	colony.colonists[0].position = Vector3i(2,50,0)
	colony.colonists[1].position = Vector3i(0,50,1)
	colony.colonists[2].health = 0.0
	colony.advance(Colony.STEP)
	var site := Vector3i(5,50,2)
	colony.logistics.inventory[Resources.WOOD] = 3
	var ok: bool = not colony.craft.set_station(Vector3i(0,50,0)) and colony.craft.set_station(site) and colony.craft.enqueue()
	var saw_delivery := false
	var saw_processing := false
	for tick in range(280):
		colony.advance(Colony.STEP)
		saw_delivery = saw_delivery or colony.craft.in_transit
		saw_processing = saw_processing or (colony.craft.buffered == 1 and colony.craft.has_assignment(1))
		for worker in colony.colonists: ok = ok and colony.active_job_count(worker.id) <= 1
		if colony.logistics.inventory.get(Resources.PLANKS,0) == 2: break
	ok = ok and saw_delivery and saw_processing and colony.craft.queued == 0 and colony.logistics.inventory.get(Resources.WOOD,0) == 2 and colony.logistics.inventory.get(Resources.PLANKS,0) == 2
	ok = ok and colony.craft.enqueue()
	for tick in range(120):
		colony.advance(Colony.STEP)
		if colony.craft.in_transit: break
	ok = ok and colony.craft.in_transit
	var copy := Colony.new()
	copy.initialize(Vector3i(0,50,0))
	copy.logistics.restore(colony.logistics.snapshot())
	copy.craft.restore(colony.craft.snapshot())
	ok = ok and copy.craft.station == site and copy.craft.queued == 1 and copy.logistics.inventory.get(Resources.WOOD,0) == 2 and not copy.craft.in_transit
	colony.craft.cancel()
	ok = ok and colony.logistics.inventory.get(Resources.WOOD,0) == 2 and colony.craft.worker_id == 0
	ok = ok and colony.craft.set_station(null)
	return ok

func _stone_processing_test() -> bool:
	var world := FlatWorld.new()
	for x in range(-4,10):
		for z in range(-4,5): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.set_role(1,"Builder")
	colony.set_role(2,"Hauler")
	colony.colonists[0].position = Vector3i(2,50,0)
	colony.colonists[1].position = Vector3i(0,50,1)
	colony.colonists[2].health = 0.0
	colony.advance(Colony.STEP)
	var site := Vector3i(5,50,2)
	colony.logistics.inventory[World.Block.STONE] = 3
	colony.logistics.inventory[Resources.WOOD] = 5
	if not colony.craft.set_station(site) or not colony.craft.enqueue_recipe(Recipes.DRESS_STONE): return false
	var ok := true
	for tick in range(120):
		colony.advance(Colony.STEP)
		if colony.craft.in_transit: break
	# Mixed recipes may queue, but the picked-up Stone must stay locked to its recipe.
	if not colony.craft.in_transit or colony.logistics.inventory.get(World.Block.STONE,0) != 2: return false
	if not colony.craft.enqueue_recipe(Recipes.SAW_PLANKS): return false
	if colony.craft.recipe_id != Recipes.DRESS_STONE or colony.craft.queue_size() != 2 or colony.craft.pending.size() != 1 or colony.craft.pending[0] != Recipes.SAW_PLANKS or colony.craft.defer_next_recipe(): return false
	var copy := Colony.new()
	copy.initialize(Vector3i(0,50,0))
	copy.logistics.restore(colony.logistics.snapshot())
	copy.craft.restore(JSON.parse_string(JSON.stringify(colony.craft.snapshot())))
	ok = ok and copy.craft.recipe_id == Recipes.DRESS_STONE and copy.craft.queued == 1 and copy.logistics.inventory.get(World.Block.STONE,0) == 3 and copy.logistics.inventory.get(Resources.WOOD,0) == 5
	if copy.craft.pending.size() != 1 or copy.craft.pending[0] != Recipes.SAW_PLANKS or copy.craft.queue_size() != 2: return false
	# Remove only the unstarted plank batch; the active Stone delivery survives.
	if not colony.craft.remove_next() or not colony.craft.in_transit or colony.craft.recipe_id != Recipes.DRESS_STONE or colony.craft.queue_size() != 1: return false
	for tick in range(320):
		colony.advance(Colony.STEP)
		if colony.logistics.inventory.get(Resources.DRESSED_STONE,0) == 1: break
	ok = ok and colony.craft.queued == 0 and colony.logistics.inventory.get(World.Block.STONE,0) == 2 and colony.logistics.inventory.get(Resources.DRESSED_STONE,0) == 1 and colony.logistics.inventory.get(Resources.WOOD,0) == 5
	if not colony.craft.enqueue_recipe(Recipes.DRESS_STONE): return false
	for tick in range(160):
		colony.advance(Colony.STEP)
		if colony.craft.in_transit: break
	if not colony.craft.in_transit or not colony.craft.enqueue_recipe(Recipes.SAW_PLANKS): return false
	colony.craft.cancel()
	ok = ok and colony.craft.queue_size() == 0 and not colony.craft.in_transit
	ok = ok and colony.logistics.inventory.get(World.Block.STONE,0) == 2 and colony.logistics.inventory.get(Resources.WOOD,0) == 5
	ok = ok and colony.craft.enqueue_recipe(Recipes.SAW_PLANKS) and colony.craft.recipe_id == Recipes.SAW_PLANKS
	return ok

func _stone_build_test() -> bool:
	var world := FlatWorld.new()
	for x in range(-4,10):
		for z in range(-4,5): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.set_role(1,"Builder")
	colony.set_role(2,"Hauler")
	colony.colonists[0].position = Vector3i(2,50,0)
	colony.colonists[1].position = Vector3i(0,50,1)
	colony.colonists[2].health = 0.0
	colony.advance(Colony.STEP)
	var target := Vector3i(5,50,-2)
	colony.logistics.inventory[World.Block.STONE] = 2
	if not colony.builder.designate(target,World.Block.STONE): return false
	for tick in range(20): colony.advance(Colony.STEP)
	if world.block_at(target) != World.Block.AIR or colony.logistics.available_units(World.Block.STONE) != 2: return false
	if not colony.craft.enqueue_recipe(Recipes.DRESS_STONE): return false
	for tick in range(320):
		colony.advance(Colony.STEP)
		if world.block_at(target) == World.Block.STONE: break
	if world.block_at(target) != World.Block.STONE or colony.logistics.supply_units(Resources.DRESSED_STONE) != 0 or colony.logistics.available_units(World.Block.STONE) != 1: return false
	var second := Vector3i(6,50,2)
	if not colony.builder.designate(second,World.Block.STONE): return false
	colony.logistics.inventory[Resources.DRESSED_STONE] = 1
	for tick in range(60):
		colony.advance(Colony.STEP)
		if colony.builder.has_assignment(1): break
	if not colony.builder.has_assignment(1) or colony.logistics.reserved_units(Resources.DRESSED_STONE) != 1: return false
	var path := "user://voxhaven-stone-build-test.json"
	if not Save.save(world,path,[],colony.logistics.snapshot(),{},{},[],colony.builder.snapshot()): return false
	var copy := Colony.new()
	copy.initialize(Vector3i(0,50,0))
	copy.builder.terrain = world
	copy.logistics.restore(Save.restore_logistics(path))
	copy.builder.restore(Save.restore_build_orders(path))
	DirAccess.remove_absolute(path)
	if copy.builder.orders.get(second,0) != World.Block.STONE or copy.logistics.available_units(Resources.DRESSED_STONE) != 1: return false
	if not colony.builder.cancel(second) or colony.logistics.available_units(Resources.DRESSED_STONE) != 1: return false
	return world.block_at(second) == World.Block.AIR and not colony.builder.has_assignment(1)

func _copper_processing_test() -> bool:
	var world := FlatWorld.new()
	for x in range(-4,10):
		for z in range(-4,5): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.set_role(1,"Builder")
	colony.set_role(2,"Hauler")
	colony.colonists[0].position = Vector3i(2,50,0)
	colony.colonists[1].position = Vector3i(0,50,1)
	colony.colonists[2].health = 0.0
	colony.advance(Colony.STEP)
	var site := Vector3i(5,50,2)
	colony.logistics.inventory[World.Block.COPPER] = 14
	colony.logistics.inventory[Resources.WOOD] = 5
	colony.logistics.inventory[World.Block.STONE] = 3
	# Metal recipes belong to the separately fueled furnace.
	if colony.craft.enqueue_recipe(Recipes.SMELT_COPPER): return false
	if not colony.furnace.set_station(site) or not colony.furnace.enqueue_recipe(Recipes.SMELT_COPPER): return false
	if colony.furnace.enqueue_recipe(Recipes.DRESS_STONE): return false
	colony.logistics.set_filter(Resources.WOOD)
	for tick in range(20): colony.advance(Colony.STEP)
	if colony.furnace.worker_id != 0 or colony.logistics.available_units(World.Block.COPPER) != 14: return false
	colony.logistics.set_filter(0)
	for tick in range(120):
		colony.advance(Colony.STEP)
		if colony.furnace.in_transit: break
	if not colony.furnace.in_transit or not colony.furnace.fuel_paid or colony.logistics.inventory.get(World.Block.COPPER,0) != 13 or colony.logistics.inventory.get(Resources.WOOD,0) != 4: return false
	var copy := Colony.new()
	copy.initialize(Vector3i(0,50,0))
	copy.logistics.restore(colony.logistics.snapshot())
	copy.restore_production(JSON.parse_string(JSON.stringify(colony.production_snapshot())))
	if copy.furnace.recipe_id != Recipes.SMELT_COPPER or copy.furnace.queued != 1 or copy.furnace.in_transit or copy.furnace.fuel_paid or copy.logistics.inventory.get(World.Block.COPPER,0) != 14 or copy.logistics.inventory.get(Resources.WOOD,0) != 5 or copy.craft.queue_size() != 0: return false
	colony.furnace.cancel()
	if colony.logistics.inventory.get(World.Block.COPPER,0) != 14 or colony.logistics.inventory.get(Resources.WOOD,0) != 5 or colony.furnace.fuel_paid: return false
	if not colony.furnace.enqueue_recipe(Recipes.SMELT_COPPER): return false
	for tick in range(320):
		colony.advance(Colony.STEP)
		if colony.logistics.inventory.get(Resources.COPPER_INGOT,0) == 1: break
	if colony.furnace.queued != 0 or colony.logistics.inventory.get(Resources.COPPER_INGOT,0) != 1 or colony.logistics.inventory.get(World.Block.COPPER,0) != 13 or colony.logistics.inventory.get(Resources.WOOD,0) != 4: return false
	# Begin repeat near target to test exact cap without a long fixture.
	colony.logistics.inventory[Resources.COPPER_INGOT] = Craft.STOCK_TARGET-1
	colony.furnace.toggle_repeat()
	for tick in range(360):
		colony.advance(Colony.STEP)
		if colony.logistics.inventory.get(Resources.COPPER_INGOT,0) == Craft.STOCK_TARGET: break
	for tick in range(40): colony.advance(Colony.STEP)
	if colony.logistics.supply_units(Resources.COPPER_INGOT) != Craft.STOCK_TARGET or colony.logistics.inventory.get(World.Block.COPPER,0) != 12 or colony.furnace.wants_work(): return false
	if colony.logistics.inventory.get(Resources.WOOD,0) != 3 or colony.logistics.inventory.get(World.Block.STONE,0) != 3 or colony.craft.queue_size() != 0: return false
	copy.furnace.restore({"recipe":999,"queued":5,"transit":true})
	return copy.furnace.queued == 0 and copy.furnace.recipe_id == Recipes.SMELT_COPPER and copy.logistics.inventory.get(World.Block.COPPER,0) == 14 and copy.logistics.inventory.get(Resources.WOOD,0) == 5

func _equipment_work_test() -> bool:
	var world := FlatWorld.new()
	for x in range(-4,10):
		for z in range(-4,5): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.set_role(1,"Builder")
	colony.set_role(2,"Hauler")
	colony.enable_equipment_progression()
	var builder = colony.colonists[0]
	builder.position = Vector3i(2,50,0)
	colony.colonists[1].position = Vector3i(0,50,1)
	colony.colonists[2].health = 0.0
	builder.wood_remaining = 2
	colony.advance(Colony.STEP)
	var target := Vector3i(5,50,-2)
	colony.logistics.inventory[World.Block.STONE] = 1
	if Tools.asset_id(builder.effective_tool()) != "wood_mallet": return false
	if not colony.builder.designate(target,World.Block.STONE): return false
	# Raw material cannot satisfy a processed construction order; waiting
	# and failed searches do not use durability.
	for tick in range(20): colony.advance(Colony.STEP)
	if builder.wood_remaining != 2 or world.block_at(target) != World.Block.AIR: return false
	if not colony.craft.enqueue_recipe(Recipes.DRESS_STONE): return false
	for tick in range(320):
		colony.advance(Colony.STEP)
		if world.block_at(target) == World.Block.STONE: break
	# One successful craft plus one placement = exactly two wear.
	if world.block_at(target) != World.Block.STONE or colony.craft.queued != 0 or builder.wood_remaining != 0: return false
	if colony.logistics.supply_units(Resources.DRESSED_STONE) != 0 or not builder.can_work("build"): return false
	colony.logistics.inventory[Resources.WOOD] = 2
	if not colony.repair_wood_tool(1) or builder.wood_remaining != Tools.WOOD_DURABILITY: return false
	colony.logistics.inventory[Resources.DRESSED_STONE] = 2
	if not colony.set_tool(1,Tools.STONE_MALLET): return false
	if Tools.asset_id(builder.effective_tool()) != "stone_mallet": return false
	builder.paid_remaining = 1
	var second := Vector3i(6,50,2)
	colony.logistics.inventory[World.Block.DIRT] = 1
	if not colony.builder.designate(second,World.Block.DIRT): return false
	for tick in range(160):
		colony.advance(Colony.STEP)
		if world.block_at(second) == World.Block.DIRT: break
	if world.block_at(second) != World.Block.DIRT or builder.tool_id != Tools.WOOD_MALLET or builder.paid_remaining != 0: return false
	return builder.wood_remaining == Tools.WOOD_DURABILITY and colony.logistics.available_units(Resources.DRESSED_STONE) == 0 and colony.logistics.available_units(World.Block.DIRT) == 0

func _quests_test() -> bool:
	var world := FlatWorld.new()
	var spawn := Vector3i(0,50,0)
	world.set_block(spawn+Vector3i.DOWN,World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(spawn)
	colony.terrain = world
	colony.mining.terrain = world
	var worker := colony.colonists[0]
	colony.set_role(worker.id,"Miner")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var target := spawn+Vector3i.RIGHT
	# Exercise real mining reservations and completion on three successive blocks.
	for i in 3:
		world.set_block(target,World.Block.STONE)
		if not colony.mining.designate(target) or not colony.mining.reserve(worker): return false
		if not colony.mining.complete(worker): return false
	if not colony.quests.summary().contains("Stone Supply — Reward ready"): return false
	if not colony.quests.summary().contains("First Timber — Harvest Wood from trees (0/3)"): return false
	colony.logistics.inventory[Resources.WOOD] = colony.logistics.capacity
	if not colony.quests.claim_next(colony.logistics,1).begins_with("Make room"): return false
	colony.logistics.inventory.clear()
	colony.clock.restore(Clock.TICKS_PER_DAY-1)
	colony.advance(Colony.STEP)
	if not colony.quests.summary().contains("Daily (Day 1)"): return false
	if not colony.quests.claim_next(colony.logistics,2).begins_with("Stone Supply reward claimed"): return false
	if colony.logistics.inventory.get(Resources.WOOD,0) != 2: return false
	if not colony.quests.summary().contains("Daily (Day 2)"): return false
	var path := "user://quest-claim-roundtrip.json"
	# Claim another daily on the same day and verify the paid state on reload.
	colony.quests.record("mine",World.Block.STONE,3)
	colony.quests.claim_next(colony.logistics,2)
	if not Save.save(world,path,[],colony.logistics.snapshot(),{},{},[],{},{},{},false,[],[],{},colony.clock.ticks,colony.production_snapshot()): return false
	var restored := Colony.new()
	restored.initialize(spawn)
	restored.clock.restore(Save.restore_clock_ticks(path))
	restored.logistics.restore(Save.restore_logistics(path))
	restored.restore_production(Save.restore_craft(path))
	DirAccess.remove_absolute(path)
	if restored.quests.claim_next(restored.logistics,2) != "No mission reward to claim.": return false
	if restored.logistics.inventory.get(Resources.WOOD,0) != 4: return false
	restored.quests.advance_day(3)
	restored.quests.record("mine",World.Block.STONE,1)
	restored.quests.advance_day(4)
	return restored.quests.summary().contains("Daily (Day 4) · Stone Supply — Mine Stone blocks (0/3)")

func _rank_test() -> bool:
	var colony := Colony.new()
	colony.initialize(Vector3i.ZERO)
	var quests := colony.quests
	var stock = colony.logistics
	if quests.colony_level != 1 or quests.colony_xp != 0: return false
	quests.record("chop",Resources.WOOD,3)
	quests.claim_next(stock,1)
	quests.claim_next(stock,1)
	if quests.colony_xp != 20 or not colony.promote_colony().contains("accessible bed"): return false
	if not quests.promote(1,1,0,0).contains("living colonists"): return false
	if quests.promote(2,1,0,0) != "Promoted to Camp.": return false
	for day in range(1,4):
		quests.advance_day(day)
		quests.record("mine",World.Block.STONE,3)
		quests.claim_next(stock,day)
	if quests.colony_xp != 35: return false
	if not quests.promote(3,1,0,3).contains("satellite stockpile"): return false
	if not quests.promote(3,1,1,3).contains("unreserved Planks"): return false
	if quests.promote(3,1,1,4) != "Promoted to Settlement.": return false
	for day in [4,5]:
		quests.advance_day(day)
		quests.record("mine",World.Block.STONE,3)
		quests.claim_next(stock,day)
	if not quests.promote(3,1,1,4,6,false).contains("Workshop methods research"): return false
	if not quests.promote(3,1,1,4,5,true).contains("unreserved Dressed Stone"): return false
	if quests.promote(3,1,1,4,6,true) != "Promoted to Outpost.": return false
	if quests.promote(3,1,1,4,6,true) != "Outpost is the highest available rank.": return false
	var saved: Dictionary = JSON.parse_string(JSON.stringify(colony.production_snapshot()))
	var copy := Colony.new()
	copy.initialize(Vector3i.ZERO)
	copy.clock.restore(Clock.TICKS_PER_DAY*4)
	copy.restore_production(saved)
	if copy.quests.colony_level != 4 or copy.quests.colony_xp != 45: return false
	saved["quests"].erase("colony_level")
	saved["quests"].erase("colony_xp")
	copy.restore_production(saved)
	return copy.quests.colony_level == 1 and copy.quests.colony_xp == 25

func _daily_templates_test() -> bool:
	var colony := Colony.new()
	colony.initialize(Vector3i.ZERO)
	if not colony.set_role(colony.colonists[0].id,"Woodcutter"): return false
	colony.quests.record("mine",World.Block.STONE,3)
	colony.clock.restore(Clock.TICKS_PER_DAY-1)
	colony.advance(Colony.STEP)
	if not colony.quests.summary().contains("Daily (Day 1) · Stone Supply — Reward ready"): return false
	var saved: Dictionary = JSON.parse_string(JSON.stringify(colony.production_snapshot()))
	var restored := Colony.new()
	restored.initialize(Vector3i.ZERO)
	restored.clock.restore(colony.clock.ticks)
	restored.restore_production(saved)
	if not restored.quests.claim_next(restored.logistics,2).begins_with("Stone Supply reward claimed"): return false
	if not restored.quests.summary().contains("Daily (Day 2) · Timber Supply — Harvest Wood from trees (0/6)"): return false
	restored.quests.record("mine",World.Block.STONE,3)
	restored.quests.record("chop",Resources.WOOD,3)
	if not restored.quests.summary().contains("Daily (Day 2) · Timber Supply — Harvest Wood from trees (3/6)"): return false
	var timber_save: Dictionary = JSON.parse_string(JSON.stringify(restored.production_snapshot()))
	restored.restore_production(timber_save)
	restored.quests.record("chop",Resources.WOOD,3)
	if not restored.quests.summary().contains("Timber Supply — Reward ready"): return false
	if not restored.quests.claim_next(restored.logistics,2).begins_with("First Timber reward claimed"): return false
	if not restored.quests.claim_next(restored.logistics,2).begins_with("Timber Supply reward claimed"): return false
	if restored.quests.colony_xp != 30 or restored.logistics.available_units(Resources.PLANKS) != 4: return false
	restored.clock.restore(Clock.TICKS_PER_DAY*3-1)
	restored.advance(Colony.STEP)
	return restored.quests.summary().contains("Daily (Day 4) · Stone Supply")
