extends SceneTree
const Colony = preload("res://colony/colony_simulation.gd")
const Clock = preload("res://colony/world_clock.gd")
const World = preload("res://world/voxel_world.gd")
const Resources = preload("res://colony/resource_types.gd")
const Quests = preload("res://colony/quest_progress.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _initialize() -> void:
	_catalog_and_claims()
	_nights()
	_filters_and_history()
	print("Quest catalog, eligibility, receipts, optional objectives and watch lifecycle: ","PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)

func _colony() -> Colony:
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	return colony

func _catalog_and_claims() -> void:
	var colony := _colony()
	var quests := colony.quests
	check(Quests.catalog_issue(Quests.DEFINITIONS).is_empty(),"valid built-in catalog")
	var invalid := Quests.DEFINITIONS.duplicate(true)
	invalid[Quests.MAIN]["prerequisites"] = [Quests.CAPSTONE]
	check(not Quests.catalog_issue(invalid).is_empty(),"cyclic prerequisite rejected")
	invalid[Quests.MAIN].erase("prerequisites")
	invalid[Quests.MAIN]["reward_item"] = -4
	check(not Quests.catalog_issue(invalid).is_empty(),"invalid reward rejected")
	var bad_rank := Quests.DEFINITIONS.duplicate(true)
	bad_rank["establish_outpost"]["rank_goal"] = 5
	check(not Quests.catalog_issue(bad_rank).is_empty(),"unavailable rank rejected")
	var forged := quests.snapshot()
	forged.rows["establish_outpost"] = {"progress":1,"claimed":true}
	quests.restore(forged,1)
	check(quests.state("establish_outpost") == "LOCKED" and quests.colony_xp == 0,"unearned rank receipt cannot grant progress or XP")
	for id in Quests.DEFINITIONS:
		var def: Dictionary = Quests.DEFINITIONS[id]
		check(def.category in Quests.CATEGORIES and def.category != "All","known category for "+id)
		check(Resources.is_valid(def.reward_item) and def.reward_count > 0 and def.xp > 0 and def.target > 0,"valid payout for "+id)
		for dependency in def.get("prerequisites",[])+def.get("requires",[]):
			check(dependency in quests.quest_ids and dependency != id,"real prerequisite for "+id)
	var territory := World.LandClaims.new()
	territory.expanded.connect(colony._record_land_claim)
	var keys: Array[Vector2i] = [Vector2i(2,3)]
	check(territory.restore([[1,1]]) and quests.state("first_claim") == "AVAILABLE","land restore does not emit a claim")
	check(territory.set_claims(keys,true) and quests.is_complete("first_claim"),"new land reaches quest ledger")
	check(territory.set_claims(keys,true),"repeating a claim is harmless")
	var notices: Array[String] = []
	quests.completed.connect(func(title: String): notices.append(title))
	quests.record("mine",World.Block.STONE,1)
	check(quests.state("copper_vein") == "AVAILABLE","stone cannot advance an ore mission")
	quests.record("mine",World.Block.COPPER,2)
	quests.record("mine",World.Block.COPPER,2)
	check(notices.count("Copper Vein") == 1,"complete notification fires once")
	quests.record("transport",Resources.WOOD,6)
	check(quests.state("camp_stores") == "LOCKED","locked deliveries are ignored")
	quests.record("chop",Resources.WOOD,3)
	quests.record("place_block",World.Block.DIRT,3)
	check(quests.is_complete(Quests.CAPSTONE),"main objective derives from three distinct quest completions")
	quests.claim_next(colony.logistics,1,"Main")
	check(quests.promote(3,1,1,4) == "Promoted to Camp.","rank prerequisite")
	quests.begin_night(1)
	check(quests.state("camp_stores") == "AVAILABLE","colony level, night and prerequisite unlock")
	quests.record("transport",Resources.WOOD,5)
	check(quests.state("camp_stores") == "ACTIVE","only new events count after unlocking")
	quests.record("transport",Resources.WOOD)
	check(quests.is_complete("camp_stores"),"gated mission completes")
	var stock_before := colony.logistics.stored_units()
	check(quests.claim_next(colony.logistics,1,"Exploration").begins_with("Stake a Claim reward"),"filtered claim pays displayed category")
	var xp_before := quests.colony_xp
	colony.restore_production(JSON.parse_string(JSON.stringify(colony.production_snapshot())))
	check(quests.claim_next(colony.logistics,1,"Exploration") == "No mission reward to claim.","reload retains receipt")
	check(quests.colony_xp == xp_before and colony.logistics.stored_units() == stock_before+2,"no duplicate resource or XP")
	quests.generate_test_quest()
	quests.fail_test_quest()
	check(quests.state(Quests.TEST) == "FAILED","sandbox failure observable")
	quests.generate_test_quest()
	quests.record("sandbox_delivery")
	check(quests.is_complete(Quests.TEST) and not quests.snapshot().rows.has(Quests.TEST),"test quest excluded from persistence")

func _nights() -> void:
	var colony := _colony()
	var quests := colony.quests
	colony.clock.restore(Clock.SUNRISE_TICK-1)
	colony.advance(Colony.STEP)
	check(quests.state(Quests.NIGHT) == "LOCKED","no sunrise reward without nightfall")
	colony.clock.restore(Clock.SUNSET_TICK-1)
	colony.advance(Colony.STEP)
	check(quests.state(Quests.NIGHT) == "ACTIVE","clock activates first watch")
	colony.water.collected_water.emit(Resources.DRINKING_WATER,1)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(colony.production_snapshot()))
	var loaded := _colony()
	loaded.clock.restore(colony.clock.ticks)
	loaded.restore_production(saved)
	check(loaded.quests.summary("Night").contains("✓"),"overnight optional objective survives reload")
	loaded.clock.restore(Clock.TICKS_PER_DAY+Clock.SUNRISE_TICK-1)
	loaded.advance(Colony.STEP)
	check(loaded.quests.claim_next(loaded.logistics,2,"Night").contains("8 Colony XP"),"sunrise pays base and optional XP once")
	loaded.quests.finish_night(2,true)
	check(loaded.quests.state(Quests.NIGHT) == "REWARDED","repeated sunrise does not reset receipt")
	check(quests.cancel_watch(),"active watch can be cancelled")
	quests.finish_night(2,true)
	check(quests.state(Quests.NIGHT) == "CANCELLED","cancelled watch cannot pay")
	quests.begin_night(2)
	quests.finish_night(3,false)
	check(quests.state(Quests.NIGHT) == "FAILED","loss fails only the watch")
	quests.begin_night(3)
	quests.finish_night(4,true)
	check(quests.claim_next(colony.logistics,4,"Night").contains("5 Colony XP"),"fresh attempt clears optional progress")
	saved.quests.rows[Quests.NIGHT] = {"progress":1,"claimed":false}
	loaded.restore_production(saved)
	check(not loaded.quests.is_complete(Quests.NIGHT),"inconsistent night reference rejected")

func _filters_and_history() -> void:
	var quests := Quests.new()
	quests.reset(1)
	for day in range(2,20): quests.advance_day(day)
	var saved := quests.snapshot()
	check(saved.expired_dailies.size() == Quests.HISTORY_LIMIT,"expired instance history stays bounded")
	quests.restore(JSON.parse_string(JSON.stringify(saved)),19)
	check(quests.summary("Daily").contains("Day 18 · Stone Supply — Expired"),"expired daily is visible after reload")
	check(not quests.summary("Daily").contains("First Timber"),"daily view excludes main quests")
