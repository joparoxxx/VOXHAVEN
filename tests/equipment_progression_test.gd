extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Tools = preload("res://colony/tool_registry.gd")
const Resources = preload("res://colony/resource_types.gd")
const Recipes = preload("res://colony/recipe_registry.gd")
const Save = preload("res://world/world_save.gd")
const Atlas = preload("res://world/terrain_atlas.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void: super(42)
	func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _initialize() -> void:
	var equipment := _tools_and_recipes()
	var generation := _world_versions()
	print("Advanced equipment transactions and recipes: ","PASS" if equipment else "FAIL")
	print("Versioned ore generation and persistence: ","PASS" if generation else "FAIL")
	quit(0 if equipment and generation else 1)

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
		if not colony.craft.enqueue_recipe(recipe_id) or not colony.craft.reserve(c): return false
		for i in range(40):
			if not colony.craft.has_assignment(c.id): break
			colony.craft.progress(c,Colony.STEP)
		if stock.available_units(input) != 0 or stock.supply_units(output) != 1 or colony.craft.has_assignment(c.id): return false
		colony.mining.drops.clear()
	# Distinct durability and speed; gold is optional, not required.
	if Tools.max_durability(Tools.GOLD_PICKAXE) >= Tools.max_durability(Tools.IRON_PICKAXE): return false
	if Tools.duration_multiplier(Tools.GOLD_PICKAXE,"ore") >= Tools.duration_multiplier(Tools.HEAVENSTEEL_PICKAXE,"ore"): return false
	if Tools.can_mine_block(Tools.WOOD_PICKAXE,World.Block.IRON_ORE) or not Tools.can_mine_block(Tools.COPPER_PICKAXE,World.Block.IRON_ORE): return false
	if Tools.can_mine_block(Tools.GOLD_PICKAXE,World.Block.DIAMOND_ORE) or not Tools.can_mine_block(Tools.IRON_PICKAXE,World.Block.DIAMOND_ORE): return false
	if Tools.can_mine_block(Tools.IRON_PICKAXE,World.Block.HEAVENSTEEL_ORE) or not Tools.can_mine_block(Tools.DIAMOND_PICKAXE,World.Block.HEAVENSTEEL_ORE): return false
	colony.set_role(1,"Miner")
	stock.inventory[Resources.IRON_INGOT] = 2
	if not colony.set_tool(1,Tools.IRON_PICKAXE) or stock.available_units(Resources.IRON_INGOT) != 0: return false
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
