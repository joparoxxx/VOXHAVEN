extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const View = preload("res://colony/colonist_view.gd")
const Defenders = preload("res://colony/defender_loadout.gd")
const Tools = preload("res://colony/tool_registry.gd")
const Resources = preload("res://colony/resource_types.gd")
const Recipes = preload("res://colony/recipe_registry.gd")
const Save = preload("res://world/world_save.gd")
const Atlas = preload("res://world/terrain_atlas.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void: super(42)
	func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var equipment := _tools_and_recipes()
	var generation := _world_versions()
	var enhancement := _enhancement()
	var fuel := _furnace_escrow()
	var queues := _mixed_production()
	print("Mixed production queue, pause, targets and persistence: ","PASS" if queues else "FAIL")
	print("Furnace fuel escrow and legacy migration: ","PASS" if fuel else "FAIL")
	print("Tool enhancement transactions, timing and persistence: ","PASS" if enhancement else "FAIL")
	print("Advanced equipment transactions and recipes: ","PASS" if equipment else "FAIL")
	print("Versioned ore generation and persistence: ","PASS" if generation else "FAIL")
	var defenders := _defenders()
	var animation := _defender_walk_transition()
	print("Defender and Medic arm transforms across animation transitions: ","PASS" if animation else "FAIL")
	print("Defender role, equipment, ranks and save: ","PASS" if defenders else "FAIL")
	quit(0 if animation and defenders and equipment and generation and enhancement and fuel and queues else 1)

func _tools_and_recipes() -> bool:
	var world := FlatWorld.new()
	for x in range(-3,6):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.logistics.terrain = world
	colony.mining.terrain = world
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var c = colony.colonists[0]
	var stock = colony.logistics
	# Registry lists must preserve stable ID order, exact membership and no duplicates.
	if Tools.IDS != range(-1,25) or Tools.ADVANCED_IDS != range(13,25): return false
	if Tools.PAID_IDS != [10,11,12,4,5,6,13,14,15,16,17,18,19,20,21,22,23,24]: return false
	if Tools.valid(-2) or Tools.valid(25): return false
	if Tools.IDS.size() != 26 or Tools.asset_id(Tools.HEAVENSTEEL_MALLET) != "heavensteel_mallet": return false
	for recipe_id in [Recipes.SMELT_IRON,Recipes.SMELT_GOLD,Recipes.CUT_DIAMOND,Recipes.REFINE_HEAVENSTEEL]:
		var recipe := Recipes.recipe(recipe_id)
		var input := int(recipe["input"])
		var output := int(recipe["output"])
		stock.inventory[input] = 1
		c.position = stock.depot
		c.route.clear()
		var processor = colony.furnace if Recipes.requires_furnace(recipe_id) else colony.craft
		if not processor.enqueue_recipe(recipe_id): return false
		if Recipes.requires_furnace(recipe_id):
			if colony.craft.enqueue_recipe(recipe_id) or processor.reserve(c): return false
			if not processor.set_station(Vector3i(3,50,0)): return false
			var hauler = colony.colonists[1]
			hauler.health = 100.0
			hauler.job_role = "Hauler"
			hauler.position = Vector3i(0,50,1)
			hauler.route.clear()
			if processor.reserve_delivery(hauler): return false
			stock.inventory[Resources.WOOD] = 1
			if not processor.reserve_delivery(hauler): return false
			if not hauler.route.is_empty(): hauler.position = hauler.route[-1]
			hauler.route.clear()
			if not processor.progress(hauler,Colony.STEP): return false
			hauler.position = processor.station
			hauler.route.clear()
			if not processor.progress(hauler,Colony.STEP): return false
			hauler.health = 0.0
			if stock.available_units(Resources.WOOD) != 0 or not processor.fuel_paid: return false
		if not processor.reserve(c): return false
		if not c.route.is_empty(): c.position = c.route[-1]
		c.route.clear()
		for i in range(40):
			if not processor.has_assignment(c.id): break
			processor.progress(c,Colony.STEP)
		if stock.available_units(input) != 0 or stock.supply_units(output) != 1 or processor.has_assignment(c.id) or processor.fuel_paid: return false
		colony.mining.drops.clear()
	# Distinct durability and speed; gold is optional, not required.
	if Tools.max_durability(Tools.GOLD_PICKAXE) >= Tools.max_durability(Tools.IRON_PICKAXE): return false
	if Tools.duration_multiplier(Tools.GOLD_PICKAXE,"ore") >= Tools.duration_multiplier(Tools.HEAVENSTEEL_PICKAXE,"ore"): return false
	if Tools.can_mine_block(Tools.WOOD_PICKAXE,World.Block.IRON_ORE) or not Tools.can_mine_block(Tools.COPPER_PICKAXE,World.Block.IRON_ORE): return false
	if Tools.can_mine_block(Tools.GOLD_PICKAXE,World.Block.DIAMOND_ORE) or not Tools.can_mine_block(Tools.IRON_PICKAXE,World.Block.DIAMOND_ORE): return false
	if Tools.can_mine_block(Tools.IRON_PICKAXE,World.Block.HEAVENSTEEL_ORE) or not Tools.can_mine_block(Tools.DIAMOND_PICKAXE,World.Block.HEAVENSTEEL_ORE): return false
	colony.set_role(1,"Miner")
	stock.inventory[Resources.IRON_INGOT] = 2
	if colony.quests.is_complete("toolmaker"): return false
	if not colony.set_tool(1,Tools.IRON_PICKAXE) or stock.available_units(Resources.IRON_INGOT) != 0: return false
	if not colony.quests.is_complete("toolmaker"): return false
	c.paid_remaining = 211
	if not colony.set_tool(1,Tools.IRON_AXE) or c.paid_remaining != 211: return false
	var saved := colony.worker_tools()
	var wear := colony.worker_equipment()
	var copy := Colony.new()
	copy.initialize(Vector3i.ZERO)
	copy.restore_worker_tools(saved)
	copy.restore_worker_equipment(wear)
	if copy.colonists[0].tool_id != Tools.IRON_AXE or copy.colonists[0].paid_remaining != 211: return false
	if not colony.set_tool(1,Tools.IRON_PICKAXE): return false
	var target := Vector3i(2,50,0)
	world.set_block(target,World.Block.DIAMOND_ORE)
	if not colony.mining.designate(target): return false
	for i in range(100):
		colony.advance(Colony.STEP)
		if world.block_at(target) == World.Block.AIR: break
	return world.block_at(target) == World.Block.AIR and stock.supply_units(World.Block.DIAMOND_ORE) == 1

func _enhancement() -> bool:
	var colony := Colony.new()
	colony.initialize(Vector3i.ZERO)
	colony.set_role(1,"Miner")
	colony.enable_equipment_progression()
	var c = colony.colonists[0]
	var stock = colony.logistics
	if not colony.set_tool(1,Tools.WOOD_PICKAXE): return false
	stock.inventory[Resources.WOOD] = 1
	if not stock.reserve_stock(99,Resources.WOOD,1) or colony.enhance_tool(1): return false
	stock.release_stock(99)
	var wood_time: float = c.tool_duration("ore",2.0)
	if not colony.enhance_tool(1) or c.wood_rank != 1 or stock.available_units(Resources.WOOD) != 0: return false
	if not is_equal_approx(c.tool_duration("ore",2.0),wood_time*0.975) or c.wood_remaining != Tools.WOOD_DURABILITY: return false
	stock.inventory[Resources.IRON_INGOT] = 24
	if not colony.set_tool(1,Tools.IRON_PICKAXE): return false
	var base_time: float = c.tool_duration("ore",2.0)
	c.paid_remaining = 200
	for rank in range(10):
		var before: int = stock.available_units(Resources.IRON_INGOT)
		if not colony.enhance_tool(1) or c.paid_rank != rank+1 or stock.available_units(Resources.IRON_INGOT) != before-Tools.enhancement_cost(rank): return false
	if c.paid_remaining != 200 or c.equipment_glint_rank() != 10 or not is_equal_approx(c.tool_duration("ore",2.0),base_time*0.75): return false
	var left: int = stock.available_units(Resources.IRON_INGOT)
	if colony.enhance_tool(1) or stock.available_units(Resources.IRON_INGOT) != left: return false
	if not colony.set_tool(1,Tools.IRON_AXE) or c.paid_rank != 10: return false
	var copy := Colony.new()
	copy.initialize(Vector3i.ZERO)
	copy.restore_worker_tools(colony.worker_tools())
	var encoded = JSON.parse_string(JSON.stringify(colony.worker_equipment()))
	copy.restore_worker_equipment(encoded)
	if copy.colonists[0].paid_rank != 10 or copy.colonists[0].wood_rank != 1 or copy.colonists[0].paid_remaining != 200: return false
	copy.restore_worker_equipment({"1":{"paid_rank":"bad","wood_rank":-2,"paid":200}})
	if copy.colonists[0].paid_rank != 0 or copy.colonists[0].wood_rank != 0: return false
	c.paid_remaining = 1
	c.wear_tool()
	if c.paid_rank != 0 or c.wood_rank != 1 or c.effective_tool() != Tools.WOOD_AXE: return false
	stock.inventory[Resources.WOOD] = 10
	c.route.append(Vector3i(1,0,0))
	if colony.enhance_tool(1) or stock.available_units(Resources.WOOD) != 10: return false
	c.route.clear()
	c.wood_remaining = 0
	if colony.enhance_tool(1) or c.equipment_glint_rank() != 0: return false
	if not colony.repair_wood_tool(1) or c.wood_rank != 1: return false
	return true

func _world_versions() -> bool:
	var old := World.new(123,World.GENERATOR_V2,{"ore":2})
	var fresh := World.new(123,World.GENERATOR_V3,{"ore":2})
	var repeat := World.new(123,World.GENERATOR_V3,{"ore":2})
	var seen := {}
	for cx in range(-3,4):
		for cz in range(-3,4):
			var key := Vector2i(cx,cz)
			var a := old.generate_chunk(key)
			var b := fresh.generate_chunk(key)
			if b != repeat.generate_chunk(key): return false
			for i in range(b.size()):
				if int(a[i]) >= World.Block.IRON_ORE: return false
				if int(b[i]) >= World.Block.IRON_ORE:
					seen[int(b[i])] = true
				elif a[i] != b[i]: return false
	var p := Vector3i(0,World.START_HEIGHT+4,0)
	if fresh.find_spawn() != old.find_spawn() or not fresh.set_block(p,World.Block.DIAMOND_ORE): return false
	var path := "user://voxhaven-equipment-v3.json"
	var ok := Save.save(fresh,path)
	var loaded := Save.restore(path)
	DirAccess.remove_absolute(path)
	ok = ok and loaded != null and loaded.generator_version == World.GENERATOR_V3 and loaded.block_at(p) == World.Block.DIAMOND_ORE
	var lookup := Atlas.build_lookup()
	for block in [World.Block.IRON_ORE,World.Block.DIAMOND_ORE,World.Block.HEAVENSTEEL_ORE]:
		ok = ok and seen.has(block) and lookup.has(Vector2i(block,0))
	if not ok: printerr("FAIL: ore generation seen=",seen)
	return ok

func _furnace_escrow() -> bool:
	var world := FlatWorld.new()
	for x in range(8):
		for z in range(-1,2): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.logistics.terrain = world
	var stock = colony.logistics
	var furnace = colony.furnace
	var c = colony.colonists[0]
	c.job_role = "Hauler"
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	if not furnace.set_station(Vector3i(4,50,0)) or not furnace.enqueue_recipe(Recipes.SMELT_IRON): return false
	stock.inventory[World.Block.IRON_ORE] = 1
	stock.inventory[Resources.WOOD] = 1
	if not furnace.reserve_delivery(c) or not furnace.progress(c,Colony.STEP): return false
	var saved := colony.production_snapshot()
	var copy := Colony.new()
	copy.initialize(Vector3i(0,50,0))
	copy.logistics.terrain = world
	copy.logistics.restore(stock.snapshot())
	copy.restore_production(saved)
	if copy.logistics.available_units(Resources.WOOD) != 1 or copy.logistics.available_units(World.Block.IRON_ORE) != 1 or copy.furnace.queued != 1: return false
	furnace.cancel()
	if stock.available_units(Resources.WOOD) != 1 or stock.available_units(World.Block.IRON_ORE) != 1: return false
	stock.inventory.clear()
	colony.restore_production({"recipe":Recipes.SMELT_IRON,"queued":2,"station":[4,50,0],"buffered":1})
	return colony.furnace.queued == 2 and colony.furnace.buffered == 0 and stock.available_units(World.Block.IRON_ORE) == 1 and stock.available_units(Resources.WOOD) == 0 and colony.craft.queued == 0

func _mixed_production() -> bool:
	var world := FlatWorld.new()
	for x in range(9):
		for z in range(-2,3): world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.logistics.terrain = world
	colony.mining.terrain = world
	var stock = colony.logistics
	var workshop = colony.craft
	var furnace = colony.furnace
	var c = colony.colonists[0]
	colony.set_role(1,"Builder")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	if not workshop.enqueue_recipe(Recipes.SAW_PLANKS) or not workshop.enqueue_recipe(Recipes.DRESS_STONE) or not workshop.enqueue_recipe(Recipes.SAW_PLANKS):
		printerr("FAIL: mixed queue stage 1; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	if workshop.queue_size() != 3 or workshop.pending.size() != 2 or workshop.pending[0] != Recipes.DRESS_STONE or workshop.pending[1] != Recipes.SAW_PLANKS:
		printerr("FAIL: mixed queue stage 2; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	if not workshop.defer_next_recipe() or workshop.recipe_id != Recipes.DRESS_STONE:
		printerr("FAIL: mixed queue stage 3; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	if not workshop.remove_next() or workshop.recipe_id != Recipes.SAW_PLANKS or workshop.queued != 2:
		printerr("FAIL: mixed queue stage 4; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	workshop.toggle_repeat()
	if not workshop.set_repeat_target(4) or workshop.set_repeat_target(7):
		printerr("FAIL: mixed queue stage 5; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	if not workshop.enqueue_recipe(Recipes.DRESS_STONE):
		printerr("FAIL: mixed queue stage 6; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	workshop.paused = true
	stock.inventory[Resources.WOOD] = 2
	stock.inventory[World.Block.STONE] = 1
	if workshop.reserve(c):
		printerr("FAIL: mixed queue stage 7; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	var saved := colony.production_snapshot()
	var copy := Colony.new()
	copy.initialize(Vector3i(0,50,0))
	copy.restore_production(JSON.parse_string(JSON.stringify(saved)))
	if copy.craft.queue_size() != 3 or not copy.craft.paused or copy.craft.repeat_target != 4 or copy.craft.repeat_recipe_id != Recipes.SAW_PLANKS:
		printerr("FAIL: mixed queue stage 8; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	workshop.paused = false
	for i in range(3):
		c.position = stock.depot
		c.route.clear()
		if not workshop.reserve(c) or workshop.defer_next_recipe():
			printerr("FAIL: mixed queue stage 9; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
			return false
		if not c.route.is_empty(): c.position = c.route[-1]
		c.route.clear()
		for tick in range(60):
			if not workshop.has_assignment(c.id): break
			workshop.progress(c,Colony.STEP)
		if workshop.has_assignment(c.id):
			printerr("FAIL: mixed queue stage 10; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
			return false
	if workshop.queue_size() != 0 or workshop.recipe_id != Recipes.SAW_PLANKS or workshop.wants_work():
		printerr("FAIL: mixed queue stage 11; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	if stock.supply_units(Resources.PLANKS) != 4 or stock.supply_units(Resources.DRESSED_STONE) != 1:
		printerr("FAIL: mixed queue stage 12; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	# Independent metal queue and immutable escrow recipe.
	if not furnace.set_station(Vector3i(4,50,0)) or not furnace.enqueue_recipe(Recipes.SMELT_IRON) or not furnace.enqueue_recipe(Recipes.SMELT_GOLD):
		printerr("FAIL: mixed queue stage 13; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	var h = colony.colonists[1]
	h.health = 100.0
	h.job_role = "Hauler"
	h.position = Vector3i(0,50,1)
	stock.inventory[World.Block.IRON_ORE] = 1
	stock.inventory[Resources.WOOD] = 1
	if not furnace.reserve_delivery(h):
		printerr("FAIL: mixed queue stage 14; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	if not h.route.is_empty(): h.position = h.route[-1]
	h.route.clear()
	if not furnace.progress(h,Colony.STEP) or not furnace.fuel_paid:
		printerr("FAIL: mixed queue stage 15; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	if furnace.defer_next_recipe() or furnace.recipe_id != Recipes.SMELT_IRON:
		printerr("FAIL: mixed queue stage 16; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	if not furnace.remove_next() or furnace.queue_size() != 1 or not furnace.fuel_paid:
		printerr("FAIL: mixed queue stage 17; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	furnace.cancel()
	if stock.available_units(World.Block.IRON_ORE) != 1 or stock.available_units(Resources.WOOD) != 1:
		printerr("FAIL: mixed queue stage 18; workshop=",workshop.snapshot()," furnace=",furnace.snapshot()," stock=",stock.inventory," drops=",colony.mining.drops)
		return false
	# Old scalar counts survive; malformed/mismatched tail entries are ignored.
	copy.craft.restore({"recipe":Recipes.DRESS_STONE,"queued":15,"pending":[Recipes.SMELT_IRON,"bad",Recipes.SAW_PLANKS,Recipes.CUT_DIAMOND]})
	return copy.craft.queue_size() == 16 and copy.craft.pending.size() == 1 and copy.craft.pending[0] == Recipes.SAW_PLANKS and not copy.craft.enqueue_recipe(Recipes.DRESS_STONE)

func _defenders() -> bool:
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	var worker := colony.colonists[0]
	var worker_id: int = worker.id
	var stock = colony.logistics
	if not colony.set_role(worker_id,"Shield Guard"): return false
	stock.inventory[Resources.WOOD] = 1
	if not stock.reserve_stock(99,Resources.WOOD,1): return false
	if colony.upgrade_defender(worker_id,false): return false
	stock.release_stock(99)
	if not colony.upgrade_defender(worker_id,false) or stock.available_units(Resources.WOOD) != 0: return false
	if colony.upgrade_defender(worker_id,true): return false
	for tier in range(1,Defenders.TIERS.size()):
		var item: int = Defenders.MATERIALS[tier]
		stock.inventory[item] = Defenders.TIER_COST
		if not colony.upgrade_defender(worker_id,true) or worker.defender_tier != tier or stock.available_units(item) != 0: return false
	for rank in range(1,Tools.MAX_ENHANCEMENT):
		stock.inventory[Resources.HEAVENSTEEL_INGOT] = Tools.enhancement_cost(rank)
		if not colony.upgrade_defender(worker_id,false) or worker.defender_rank != rank+1: return false
	if colony.upgrade_defender(worker_id,false) or colony.upgrade_defender(worker_id,true): return false
	var path := "user://defender_equipment_test.json"
	if not Save.save(FlatWorld.new(),path,[],{},{},{},colony.worker_roles(),{},{},{},false,[],[],{},800,{},colony.worker_equipment()): return false
	var roles := Save.restore_worker_roles(path)
	var saved_equipment := Save.restore_worker_equipment(path)
	DirAccess.remove_absolute(path)
	if roles.is_empty() or roles[0] != "Shield Guard": return false
	var restored := Colony.new()
	restored.initialize(Vector3i(0,50,0))
	if not restored.set_role(worker_id,roles[0]): return false
	restored.restore_worker_equipment(saved_equipment)
	if restored.colonists[0].defender_tier != 5 or restored.colonists[0].defender_rank != 10: return false
	var view := View.new()
	root.add_child(view)
	view.setup(worker)
	var shield := view.model.find_child("VoxhavenShield",true,false)
	var sword := view.model.find_child("heavensteal_sword",true,false)
	var valid := shield != null and shield.get_parent().name == "socket_hand_l" and sword != null and sword.get_parent().name == "socket_hand_r"
	var face := view.model.find_child("FaceDetails",true,false) as MeshInstance3D
	var identity := face.mesh
	var rig := view.model
	valid = valid and colony.set_role(worker_id,"Lookout Archer")
	view.sync_state(worker,0.0)
	valid = valid and view.model == rig and face.mesh == identity and not is_instance_valid(view.model.find_child("VoxhavenShield",true,false))
	var bow := view.model.find_child("heavensteal_bow",true,false)
	valid = valid and bow != null and bow.get_parent().name == "socket_hand_l"
	valid = valid and colony.set_role(worker_id,"Sword Guard")
	view.sync_state(worker,0.0)
	valid = valid and view.model == rig and face.mesh == identity and view.model.find_child("heavensteal_sword",true,false) != null
	valid = valid and colony.set_role(worker_id,"Generalist")
	view.sync_state(worker,0.0)
	valid = valid and view.defender_gear.is_empty() and worker.defender_rank == 10
	view.free()
	restored.restore_worker_equipment({})
	return valid and restored.colonists[0].defender_rank == 0 and restored.colonists[0].defender_tier == 0

func _defender_walk_transition() -> bool:
	var colony := Colony.new()
	var spawn := Vector3i(0,50,0)
	colony.initialize(spawn)
	var valid := true
	# Both CL1 body rigs must keep their arm offsets through the crossfade.
	for worker_index in [0,1]:
		var worker := colony.colonists[worker_index]
		var view := View.new()
		root.add_child(view)
		colony.set_role(worker.id,"Medic")
		view.setup(worker)
		var left := view.model.find_child("arm_l",true,false) as Node3D
		var right := view.model.find_child("arm_r",true,false) as Node3D
		var left_rest := left.position
		var right_rest := right.position
		var player := view.animation_players[0]
		player.advance(0.2)
		valid = _arms_attached(view,left,right,left_rest,right_rest) and valid
		for role in Defenders.ROLES:
			colony.set_role(worker.id,role)
			view.sync_state(worker,0.05)
			player.advance(0.2)
			worker.position += Vector3i.RIGHT
			view.sync_state(worker,0.05)
			for step in 8:
				player.advance(0.05)
				valid = _arms_attached(view,left,right,left_rest,right_rest) and valid
				for gear in view.defender_gear:
					var hand := gear.get_parent() as Node3D
					var arm := left if hand.name == "socket_hand_l" else right
					valid = valid and arm.is_ancestor_of(hand)
					valid = valid and hand.global_position.y > (arm.get_parent() as Node3D).global_position.y
			valid = valid and player.current_animation == &"Defender/Walk"
			for step in 8:
				view.sync_state(worker,0.05)
				player.advance(0.05)
				valid = _arms_attached(view,left,right,left_rest,right_rest) and valid
			valid = valid and player.current_animation == &"Defender/Ready"
		colony.set_role(worker.id,"Medic")
		view.sync_state(worker,0.05)
		for step in 6:
			player.advance(0.05)
			valid = _arms_attached(view,left,right,left_rest,right_rest) and valid
		valid = valid and player.current_animation == &"Idle" and view.defender_gear.is_empty()
		worker.position += Vector3i.RIGHT
		view.sync_state(worker,0.05)
		player.advance(0.2)
		valid = valid and player.current_animation == &"Walk"
		valid = _arms_attached(view,left,right,left_rest,right_rest) and valid
		view.free()
	return valid

func _arms_attached(view: Node3D, left: Node3D, right: Node3D, left_rest: Vector3, right_rest: Vector3) -> bool:
	for name in ["Rustic_arm_l","Rustic_arm_r"]:
		var arm := view.find_child(name,true,false) as MeshInstance3D
		if arm == null or arm.mesh == null or not arm.is_visible_in_tree():
			return false
	return left.position.is_equal_approx(left_rest) and right.position.is_equal_approx(right_rest)
