extends SceneTree
const Colony = preload("res://colony/colony_simulation.gd")
const World = preload("res://world/voxel_world.gd")
const Resources = preload("res://colony/resource_types.gd")
const Save = preload("res://world/world_save.gd")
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
	var outpost := _outpost_campaign()
	print("Journal promotions, real rank gates and Outpost save receipts: ","PASS" if outpost else "FAIL")
	quit(0 if survey and economy and outpost else 1)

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

func _outpost_campaign() -> bool:
	var c := _fixture()
	var q := c.quests
	if q.colony_level != 1 or q.state("establish_outpost") != "LOCKED": return false
	# Supply the harvest commit; woodcut_stockpile_test covers the originating job.
	c.woodcut.chopped.emit(Vector3i(4,50,0),3)
	if not q.claim_next(c.logistics,1,"Main").begins_with("First Timber reward"): return false
	if not c.start_survey(1).is_empty(): return false
	for tick in 150:
		c.advance(Colony.STEP)
		if c.settlement_progress.mission.is_empty(): break
	if not q.claim_next(c.logistics,1,"Exploration").begins_with("First Survey reward"): return false
	for worker in c.colonists: worker.health = 100.0
	if not c.promote_colony().contains("accessible bed"): return false
	# An enclosed room with a traversable door and a two-cell bed.
	for x in range(4):
		for z in range(4):
			c.terrain.set_block(Vector3i(x,52,z),World.Block.OAK_PLANK)
			if (x in [0,3] or z in [0,3]) and Vector2i(x,z) != Vector2i(1,0):
				for y in [50,51]: c.terrain.set_block(Vector3i(x,y,z),World.Block.OAK_PLANK)
	if not c.terrain.place_furniture(Vector3i(2,50,1),"bed") or not c.terrain.place_furniture(Vector3i(1,50,0),"door"): return false
	if not c.logistics.set_depot(Vector3i(1,50,-2)): return false
	if c.promote_colony() != "Promoted to Camp.": return false
	if not q.claim_next(c.logistics,1,"Main").begins_with("Found a Camp reward"): return false
	if not c.promote_colony().contains("satellite stockpile") or c.logistics.add_satellite(Vector3i(6,50,0)) == 0: return false
	if c.promote_colony() != "Promoted to Settlement.": return false
	if not q.claim_next(c.logistics,1,"Main").begins_with("Establish a Settlement reward"): return false
	c.terrain.land_claims.expanded.connect(c._record_land_claim)
	var chunks: Array[Vector2i] = [Vector2i.ZERO]
	c.terrain.land_claims.set_claims(chunks,true)
	if not q.claim_next(c.logistics,1,"Exploration").begins_with("Stake a Claim reward"): return false
	if not c.promote_colony().contains("Workshop methods research"): return false
	if not c.farm.designate(Vector3i(5,49,3)) or not c.craft.set_station(Vector3i(5,50,2)): return false
	# Four Planks and four Dressed Stone will be spent on the research chain.
	c.logistics.inventory[Resources.PLANKS] = 8
	c.logistics.inventory[Resources.DRESSED_STONE] = 10
	if not c.buy_research("irrigation") or not c.buy_research("workshop"): return false
	if not c.logistics.reserve_stock(91,Resources.DRESSED_STONE,1): return false
	if not c.promote_colony().contains("6 unreserved Dressed Stone"): return false
	c.logistics.release_stock(91)
	if c.promote_colony() != "Promoted to Outpost." or q.state("establish_outpost") != "COMPLETED": return false
	if c.logistics.available_units(Resources.DRESSED_STONE) != 6 or c.logistics.available_units(Resources.PLANKS) != 4: return false
	var path := "user://outpost-rank-test.json"
	var xp := q.colony_xp
	for paid in [false,true]:
		if not Save.save(c.terrain,path,[],c.logistics.snapshot(),{},{},[],{},{},{},false,[],[],{},c.clock.ticks,c.production_snapshot()): return false
		var restored_world := Save.restore(path)
		if restored_world == null: return false
		var loaded := Colony.new()
		loaded.initialize(c.logistics.depot)
		loaded.terrain = restored_world
		loaded.logistics.terrain = restored_world
		loaded.logistics.restore(Save.restore_logistics(path))
		loaded.restore_production(Save.restore_craft(path))
		DirAccess.remove_absolute(path)
		if loaded.logistics.satellites.size() != 1 or not loaded.settlement_progress.unlocked.has("workshop"): return false
		if loaded.quests.colony_level != 4 or loaded.promote_colony() != "Outpost is the highest available rank.": return false
		var payout := loaded.quests.claim_next(loaded.logistics,1,"Main")
		if paid and payout != "No mission reward to claim.": return false
		if not paid and not payout.begins_with("Establish an Outpost reward"): return false
		if loaded.quests.colony_xp != xp+5 or loaded.logistics.available_units(Resources.DRESSED_STONE) != 8: return false
		c = loaded
	var legacy := c.production_snapshot()
	for id in ["form_camp","establish_settlement","establish_outpost"]: legacy.quests.rows.erase(id)
	c.restore_production(legacy)
	return c.quests.state("establish_outpost") == "COMPLETED" and c.quests.colony_xp == xp+5
