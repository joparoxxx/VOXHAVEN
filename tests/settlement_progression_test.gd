extends SceneTree
const Colony = preload("res://colony/colony_simulation.gd")
const World = preload("res://world/voxel_world.gd")
const Resources = preload("res://colony/resource_types.gd")
const Progression = preload("res://colony/settlement_progression.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void: super(42)
	func surface_at(_x: int,_z: int) -> int: return 49
	func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _initialize() -> void:
	var survey := _survey()
	var economy := _economy()
	print("Nearby expedition return, cancellation and save: ","PASS" if survey else "FAIL")
	print("Atomic barter and prerequisite research: ","PASS" if economy else "FAIL")
	quit(0 if survey and economy else 1)

func _fixture() -> Colony:
	var world := FlatWorld.new()
	for x in range(-9,10):
		for z in range(-9,10): world.set_block(Vector3i(x,49,z),World.Block.DIRT)
	var c := Colony.new()
	c.initialize(Vector3i(0,50,0))
	c.terrain = world
	c.farm.terrain = world
	c.logistics.terrain = world
	c.builder.terrain = world
	for i in range(1,3): c.colonists[i].health = 0.0
	c.colonists[0].job_role = "Builder"
	return c

func _survey() -> bool:
	var c := _fixture()
	if not c.start_survey(1).is_empty() or not c.cancel_survey(): return false
	if not c.quests.summary().contains("First Survey — Return home from a nearby survey (0/1)"): return false
	if not c.start_survey(1).is_empty(): return false
	for i in range(100):
		c.advance(Colony.STEP)
		if c.settlement_progress.mission.get("leg") == "return": break
	if c.settlement_progress.mission.get("leg") != "return" or c.quests.tracker_text().contains("Reward ready"): return false
	if c.start_survey(1).is_empty() or not c.settlement_progress.surveys.is_empty(): return false
	var data: Dictionary = JSON.parse_string(JSON.stringify(c.production_snapshot()))
	var restored := _fixture()
	restored.colonists[0].position = c.colonists[0].position
	restored.restore_production(data)
	if restored.settlement_progress.mission.is_empty() or not restored.settlement_progress.mission["paused"]: return false
	if not restored.resume_survey().is_empty(): return false
	for i in range(100):
		restored.advance(Colony.STEP)
		if restored.settlement_progress.mission.is_empty(): break
	if restored.settlement_progress.surveys.size() != 1 or restored.colonists[0].position != Vector3i(0,50,0): return false
	if not restored.start_survey(1).is_empty() or not restored.cancel_survey() or restored.cancel_survey(): return false
	if restored.settlement_progress.surveys.size() != 1 or restored.manual_moves.has(1): return false
	if not restored.quests.tracker_text().contains("First Survey · Reward ready"): return false

	# Old worlds with a verified survey can also collect the new reward.
	var legacy := restored.production_snapshot()
	legacy.erase("quests")
	var loaded := _fixture()
	loaded.restore_production(legacy)
	if not loaded.quests.summary().contains("Exploration · First Survey — Reward ready"): return false
	loaded.logistics.set_filter(Resources.PLANKS)
	if not loaded.quests.claim_next(loaded.logistics,1).begins_with("Allow Wood"): return false
	if loaded.quests.colony_xp != 0 or loaded.logistics.inventory.has(Resources.WOOD): return false
	loaded.quests.record("chop",Resources.WOOD,3)
	loaded.logistics.set_filter(Resources.WOOD)
	if not loaded.quests.claim_next(loaded.logistics,1).begins_with("First Survey reward claimed"): return false
	var claimed: Dictionary = JSON.parse_string(JSON.stringify(loaded.production_snapshot()))
	loaded.restore_production(claimed)
	if not loaded.quests.claim_next(loaded.logistics,1).begins_with("Allow Planks"): return false
	if not loaded.quests.summary().contains("First Survey — Reward claimed"): return false
	if loaded.quests.colony_xp != 10 or loaded.logistics.inventory.get(Resources.WOOD) != 2: return false
	claimed.erase("settlement_progress")
	loaded.restore_production(claimed)
	return loaded.quests.summary().contains("First Survey — Return home from a nearby survey (0/1)")

func _economy() -> bool:
	var c := _fixture()
	if c.accept_local_trade() or c.buy_research("irrigation"): return false
	c.settlement_progress.start(1,Vector3i(0,50,0),Vector3i(6,50,0))
	c.settlement_progress.finish(c.terrain,c.clock.ticks)
	var l = c.logistics
	l.inventory[Resources.WOOD] = 8
	if not l.reserve_stock(99,Resources.WOOD,5): return false
	if c.accept_local_trade() or l.inventory[Resources.WOOD] != 8: return false
	l.release_stock(99)
	l.set_filter(Resources.WOOD)
	if c.accept_local_trade(): return false
	l.set_filter(0)
	if not c.accept_local_trade() or c.accept_local_trade(): return false
	if l.inventory[Resources.WOOD] != 4 or l.inventory[Resources.DRESSED_STONE] != 2: return false
	if c.daily_economy.count(Resources.DRESSED_STONE,true) != 0: return false
	l.inventory[Resources.PLANKS] = 4
	l.inventory[Resources.DRESSED_STONE] = 4
	if c.buy_research("workshop") or c.buy_research("irrigation"): return false
	var soil := Vector3i(2,49,2)
	if not c.farm.designate(soil): return false
	if not c.buy_research("irrigation") or c.buy_research("irrigation") or not c.farm.researched_irrigation: return false
	c.craft.station = Vector3i(2,50,0)
	if not c.buy_research("workshop") or not c.craft.researched_methods: return false
	if l.inventory.has(Resources.PLANKS) or l.inventory.has(Resources.DRESSED_STONE): return false
	var data: Dictionary = JSON.parse_string(JSON.stringify(c.production_snapshot()))
	var restored := _fixture()
	restored.restore_production(data)
	return restored.farm.researched_irrigation and restored.craft.researched_methods and restored.settlement_progress.trade_count == 1 and restored.settlement_progress.trade_day == c.clock.day() and not restored.accept_local_trade() and not restored.buy_research("irrigation")
