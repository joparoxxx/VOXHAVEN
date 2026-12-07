extends RefCounted
const Defenders = preload("res://colony/defender_loadout.gd")
const Colonist = preload("res://colony/colonist_state.gd")
const Tools = preload("res://colony/tool_registry.gd")
const Needs = preload("res://colony/needs_recovery.gd")
const Balance = preload("res://colony/needs_balance.gd")
const Clock = preload("res://colony/world_clock.gd")
const FarmJobs = preload("res://colony/farm_jobs.gd")
const WaterJobs = preload("res://colony/water_jobs.gd")
const CraftJobs = preload("res://colony/craft_jobs.gd")
const Recipes = preload("res://colony/recipe_registry.gd")
const ColonyBeacon = preload("res://colony/colony_beacon.gd")
const Resources = preload("res://colony/resource_types.gd")
const Names = preload("res://colony/colonist_names.gd")
const World = preload("res://world/voxel_world.gd")
const Nav = preload("res://colony/navigation.gd")
const Decision = preload("res://colony/decision.gd")
const MiningJobs = preload("res://colony/mining_jobs.gd")
const ResourceLogistics = preload("res://colony/resource_logistics.gd")
const WoodcutJobs = preload("res://colony/woodcut_jobs.gd")
const DigPlanner = preload("res://colony/dig_planner.gd")
const ResourceDiscovery = preload("res://colony/resource_discovery.gd")
const BuilderJobs = preload("res://colony/builder_jobs.gd")
const DailyEconomy = preload("res://colony/daily_economy.gd")
const Climate = preload("res://colony/climate.gd")
const Events = preload("res://colony/event_director.gd")
const Progression = preload("res://colony/settlement_progression.gd")
var settlement_progress := Progression.new()
const Haven = preload("res://ai/objective_manager.gd")
var haven := Haven.new()
const ColonyHousing = preload("res://colony/housing.gd")
const HouseShell = preload("res://colony/house_shell.gd")
const QuestProgress = preload("res://colony/quest_progress.gd")
var quests := QuestProgress.new()
var events := Events.new()
var _last_event_tick := -1
var environment_enabled := false
var climate_state: Dictionary = {}
var climate_seed := 0
var daily_economy := DailyEconomy.new()
const SOCIAL_INTERVAL := 40 # ten simulated seconds
const SOCIAL_WORKER_CAP := 16
var terrain: World
# Four navigable cells per second. Rendering catches up over each 0.25 s tick.
const STEP := 0.25
const MAX_STEPS := 16
const MINING_DURATION := 0.75
# Builders clear common blocks briskly; ore mining retains its existing timing.
const BUILDER_BREAK_DURATION := 0.5
const WOODCUT_DURATION := 1.5
const WOOD_BUILD_DURATION := 1.5
const YIELD_TIMEOUT := 0.75
const REPATH_DELAY := 0.5
# A negotiated retreat has a separate bounded wait, rather than cancelling
# both jobs on the same tick while one worker is moving out of the lane.
const PASSAGE_TIMEOUT := 4.0
var colonists: Array[Colonist] = []
var mining := MiningJobs.new()
var logistics := ResourceLogistics.new()
var woodcut := WoodcutJobs.new()
var dig := DigPlanner.new()
var discovery := ResourceDiscovery.new()
var builder := BuilderJobs.new()
var farm := FarmJobs.new()
var wildlife := preload("res://colony/wildlife.gd").new()
var water := WaterJobs.new()
var craft := CraftJobs.new()
var furnace := CraftJobs.new()
var beacon := ColonyBeacon.new()
signal auto_mine_queued(position: Vector3i)
signal auto_tree_queued(position: Vector3i)
var clock := Clock.new()
var elapsed := 0.0
var accumulator := 0.0
# Excavation planner needs changes, not four full area scans each second.
var planner_refresh_elapsed := 0.0
var scaffold_refresh_elapsed := 0.0
# Ground support depends only on the worker's cell and terrain edit revision.
# Re-checking identical cells twice every tick was wasted work on idle phones.
var _ground_cache: Dictionary = {}
var _gravity_world: World
var gravity_probe_count := 0
var _fall_no_landing: Dictionary = {}
# Avoid repeated expensive A* job searches on an unchanged idle worker.
var _next_job_search: Dictionary = {}
var job_search_count := 0
var _clearance_retry: Dictionary = {}
var _build_clearance_retry: Dictionary = {}
var _passages: Dictionary = {}
var _idle_yields: Dictionary = {}
var recovery_enabled := false
var _needs_retry: Dictionary = {}
var _rest_retry: Dictionary = {}
var _next_bed_search := 0.0 # colony-wide staggered search budget
var bed_search_count := 0 # diagnostic counter, not persisted
var _maintenance_retry: Dictionary = {}
const MAX_MOVE_GROUP := 6
const MEDIC_SEARCH_RADIUS := 8
const MEDIC_TREATMENT_SECONDS := 2.0
const MEDIC_HEAL := 20.0
const MEDIC_STAMINA_COST := 10.0
const MEDIC_DIRECTIONS := [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]
var medic_patients: Dictionary = {} # medic ID -> patient
var manual_moves: Dictionary = {} # worker ID -> transient destination
# At most one explicitly requested rescue opening; the excavation itself
# persists through the normal dig planner, automatic return intent does not.
var rescue_requests: Dictionary = {}
var _route_revisions: Dictionary = {} # worker ID -> last attempted terrain revision

func initialize(spawn: Vector3i, name_seed: int = 0) -> void:
	wildlife.restore({})
	# Release old transports before clearing their drops and depot stock.
	builder.reset()
	farm.reset()
	water.reset()
	craft.reset()
	furnace.furnace_mode = true
	furnace.reset()
	mining.reset()
	if not mining.mined.is_connected(_on_mining_completed):
		mining.mined.connect(_on_mining_completed)
	logistics.reset(spawn)
	logistics.mining = mining
	mining.storage_protection = logistics.satellite_protection
	beacon.position = null
	beacon.logistics = logistics
	woodcut.reset()
	woodcut.logistics = logistics
	mining.harvested_trees = woodcut.harvested
	dig.reset()
	discovery.reset()
	builder.logistics = logistics
	logistics.builder_ref = weakref(builder)
	builder.woodcut = woodcut
	builder.mining = mining
	mining.scaffold_builder_ref = weakref(builder)
	mining.build_stands = builder.work_positions
	mining.chop_stands = woodcut.work_positions
	dig.mining = mining
	mining.priority_columns = dig.priority_columns
	colonists.clear()
	elapsed = 0.0
	clock.restore(Clock.START_TICK)
	daily_economy.reset(clock.day())
	events.reset(clock.ticks)
	settlement_progress.reset()
	haven.reset()
	quests.reset(clock.day())
	_apply_research()
	_last_event_tick = -1
	environment_enabled = false
	climate_state.clear()
	farm.irrigation_enabled = false
	farm.climate_growth = 1.0
	water.collection_rate = 1.0
	if not mining.furniture_removed.is_connected(_record_furniture_salvage):
		mining.furniture_removed.connect(_record_furniture_salvage)
	if not logistics.gathered_delivered.is_connected(_record_gathered_delivery):
		logistics.gathered_delivered.connect(_record_gathered_delivery)
	if not woodcut.chopped.is_connected(_record_wood_harvest):
		woodcut.chopped.connect(_record_wood_harvest)
	if not builder.built.is_connected(_record_block_placement):
		builder.built.connect(_record_block_placement)
	if not builder.material_spent.is_connected(_record_consumption):
		builder.material_spent.connect(_record_consumption)
	if not farm.harvested_food.is_connected(_record_production):
		farm.harvested_food.connect(_record_production)
	if not water.collected_water.is_connected(_record_production):
		water.collected_water.connect(_record_production)
	for processor in [craft,furnace]:
		if not processor.batch_committed.is_connected(_record_recipe):
			processor.batch_committed.connect(_record_recipe)
	accumulator = 0.0
	planner_refresh_elapsed = 0.0
	scaffold_refresh_elapsed = 0.0
	_ground_cache.clear()
	_gravity_world = null
	_fall_no_landing.clear()
	gravity_probe_count = 0
	_next_job_search.clear()
	_clearance_retry.clear()
	_build_clearance_retry.clear()
	_passages.clear()
	_idle_yields.clear()
	_needs_retry.clear()
	_rest_retry.clear()
	_next_bed_search = 0.0
	bed_search_count = 0
	_maintenance_retry.clear()
	manual_moves.clear()
	medic_patients.clear()
	rescue_requests.clear()
	_route_revisions.clear()
	recovery_enabled = false
	job_search_count = 0
	var starting_names := Names.initial_names(name_seed,3)
	for i in 3:
		colonists.append(Colonist.new(i+1,starting_names[i],spawn))
	# Preserve live colonist occupancy from the no-gravity mining safety system.
	mining.workers = colonists
	builder.workers = colonists
	farm.workers = colonists
	water.workers = colonists
	craft.workers = colonists
	craft.logistics = logistics
	furnace.workers = colonists
	furnace.logistics = logistics

func production_snapshot() -> Dictionary:
	var saved := craft.snapshot()
	saved["furnace"] = furnace.snapshot()
	saved["daily_economy"] = daily_economy.snapshot()
	saved["events"] = events.snapshot()
	saved["settlement_progress"] = settlement_progress.snapshot()
	saved["haven"] = haven.snapshot()
	saved["quests"] = quests.snapshot()
	saved["wildlife"] = wildlife.snapshot()
	return saved

func restore_production(saved: Dictionary) -> void:
	daily_economy.restore(saved.get("daily_economy",{}),clock.day())
	events.restore(saved.get("events",{}),clock.ticks)
	settlement_progress.restore(saved.get("settlement_progress",{}),clock.day())
	haven.restore(saved.get("haven",{}))
	quests.restore(saved.get("quests",{}),clock.day(),not settlement_progress.surveys.is_empty())
	if terrain != null and not terrain.land_claims.owned.is_empty(): _record_land_claim(terrain.land_claims.owned.size())
	wildlife.restore(saved.get("wildlife",{}))
	_apply_research()
	_last_event_tick = -1
	var legacy_recipe = saved.get("recipe",0)
	var nested = saved.get("furnace",{})
	if not saved.has("furnace") and (legacy_recipe is int or legacy_recipe is float) and is_finite(float(legacy_recipe)) and float(legacy_recipe) == floor(float(legacy_recipe)) and Recipes.requires_furnace(int(legacy_recipe)):
		craft.restore({})
		furnace.restore(saved)
	else:
		craft.restore(saved)
		furnace.restore(nested if nested is Dictionary else {})

# Called once after the playable world's stockpile has been restored.
# A persisted marker prevents reloading an empty pantry to regenerate supplies.
func enable_recovery(already_provisioned: bool = false) -> void:
	if recovery_enabled: return
	recovery_enabled = true
	if not already_provisioned:
		logistics.inventory[Resources.FOOD] = int(logistics.inventory.get(Resources.FOOD,0))+Needs.START_FOOD
		logistics.inventory[Resources.DRINKING_WATER] = int(logistics.inventory.get(Resources.DRINKING_WATER,0))+Needs.START_WATER

# Recovery never interrupts a claimed delivery or active work. A bounded
# depot search runs at most every two seconds per idle, hungry worker.
func _try_recover(c: Colonist) -> bool:
	if not recovery_enabled or active_job_count(c.id) != 0: return false
	var item := Needs.next_item(c,logistics)
	if item == 0: return false
	if logistics._near_depot(c.position):
		if Needs.consume(c,logistics,item):
			_record_consumption(item,1)
			_needs_retry.erase(c.id)
			c.actions.clear()
			return true
		return false
	if elapsed < float(_needs_retry.get(c.id,0.0)): return false
	_needs_retry[c.id] = elapsed+Needs.RETRY_SECONDS
	var route := logistics._depot_route(c.position,c.id)
	if route.is_empty(): return false
	c.route = route
	c.actions.clear()
	c.activity = "Going for food" if item == Resources.FOOD else "Going for water"
	return true

# Critical exhaustion releases ordinary work through existing job managers.
# Never discard in-flight cargo or blueprint deliveries to start a rest.
func _interrupt_exhausted(c: Colonist) -> void:
	if not recovery_enabled or c.stamina > Needs.REST_CRITICAL or logistics.has_job(c.id) or active_job_count(c.id) == 0: return
	mining.release(c.id)
	woodcut.release(c.id)
	builder.release(c.id)
	farm.release(c.id)
	wildlife.release(c.id)
	medic_patients.erase(c.id)
	water.release(c.id)
	craft.release(c.id)
	furnace.release(c.id)
	c.route.clear()
	c.actions.clear()
	c.work_progress = 0.0
	c.path_wait = 0.0
	_passages.erase(c.id)
	_idle_yields.erase(c.id)
	c.resting = true

# Prefer overnight rest only at job boundaries. A farmer or hauler may
# replenish scarce supplies, but ordinary exhaustion recovery still applies.
func night_rest_preferred(c: Colonist) -> bool:
	if not recovery_enabled: return false
	if (not clock.rest_window() if c.work_shift == "night" else clock.rest_window()) == false: return false
	if c.job_role in ["Farmer","Hauler"]:
		var low := living_workers()*Balance.LOW_PER_WORKER
		if logistics.available_units(Resources.FOOD) < low or logistics.available_units(Resources.DRINKING_WATER) < low:
			return false
	return true

func _try_rest(c: Colonist) -> bool:
	if not recovery_enabled or active_job_count(c.id) != 0: return false
	var bed := Needs.beside_bed(terrain,c.position)
	var night := night_rest_preferred(c)
	var start_threshold := Needs.NIGHT_REST_START if night else Needs.REST_START
	var end_threshold := Needs.NIGHT_REST_END if night else Needs.REST_END
	if c.stamina <= start_threshold or (bed and Needs.nourished(c) and c.health < Needs.HEALTH_GOAL):
		c.resting = true
	if not c.resting: return false
	if c.stamina >= end_threshold and (not bed or not Needs.nourished(c) or c.health >= Needs.HEALTH_GOAL):
		c.resting = false
		_rest_retry.erase(c.id)
		_next_job_search.erase(c.id)
		return false
	# Spread rest planning across ticks; a failed local search should not
	# keep interrupting safe ground recovery. A successful route retains
	# the ordinary short retry for a temporary traffic obstruction.
	if not bed and not terrain.furniture.is_empty() and elapsed >= _next_bed_search and elapsed >= float(_rest_retry.get(c.id,0.0)):
		_next_bed_search = elapsed+Needs.BED_SEARCH_SPACING
		bed_search_count += 1
		var route := Needs.bed_route(terrain,c.position,_occupied_cells(c))
		_rest_retry[c.id] = elapsed+(Needs.BED_MISS_RETRY if route.is_empty() else Needs.RETRY_SECONDS)
		if not route.is_empty():
			c.route = route
			c.actions.clear()
			c.activity = "Going to rest"
			return true
	c.actions.clear()
	Needs.rest_tick(c,bed,STEP)
	if night:
		if c.work_shift == "night": c.activity = "Day rest by bed" if bed else "Day rest"
		else: c.activity = "Night rest by bed" if bed else "Night rest"
	return true

# Stable worker IDs and optional v1 data; paths/claims are rebuilt on load.
func promote_colony() -> String:
	var housing := ColonyHousing.assess(terrain,logistics.depot)
	return quests.promote(
		living_workers(),int(housing["accessible"]),logistics.satellites.size(),
		logistics.available_units(Resources.PLANKS),logistics.available_units(Resources.DRESSED_STONE),
		settlement_progress.unlocked.has("workshop")
	)

func living_workers() -> int:
	var total := 0
	for c in colonists:
		if c.health > 0.0: total += 1
	return total

# Read-only snapshot; reservations are already included in stored quantities.
func inventory_ledger() -> Dictionary:
	var rows := {}
	for item in Resources.ITEMS:
		var main := int(logistics.inventory.get(item,0))
		var satellite := 0
		var reserved: int = logistics.reserved_units(item)
		for id in logistics.satellites:
			satellite += int(logistics.satellites[id]["inventory"].get(item,0))
			reserved += logistics._transfer_reserved(int(id),item)
		rows[item] = {"main":main,"satellite":satellite,"reserved":reserved,"available_main":logistics.available_units(item),"ground":0,"cargo":0,"build":0,"production":0}
	for entry in mining.drops.values():
		var item := int(entry["block"])
		if rows.has(item): rows[item]["ground"] += int(entry["count"])
	for entry in logistics.carried.values():
		var item := int(entry["block"])
		if rows.has(item): rows[item]["cargo"] += int(entry["count"])
	for p in builder.delivered_wood:
		var item := int(builder.delivered_material.get(p,Resources.WOOD))
		if rows.has(item): rows[item]["build"] += builder.material_cost(item)
	for processor in [craft,furnace]:
		var recipe := Recipes.recipe(processor.recipe_id)
		var item := int(recipe.get("input",0))
		if rows.has(item): rows[item]["production"] += int(processor.buffered)+(1 if processor.in_transit else 0)
		if processor.fuel_paid: rows[Resources.WOOD]["production"] += 1
	for row in rows.values():
		row["total"] = int(row["main"])+int(row["satellite"])+int(row["ground"])+int(row["cargo"])+int(row["build"])+int(row["production"])
	return rows

func set_worker_shift(id: int,shift: String) -> bool:
	if shift not in ["day","night"]: return false
	for c in colonists:
		if c.id == id and c.health > 0.0:
			c.work_shift = shift
			return true
	return false

func _record_production(item: int,amount: int) -> void:
	daily_economy.record(clock.day(),item,amount,true)
	if item in [Resources.FOOD,Resources.DRINKING_WATER]: quests.record("gather",item,amount)

func _record_consumption(item: int,amount: int) -> void:
	daily_economy.record(clock.day(),item,amount,false)

func _record_furniture_salvage(_p: Vector3i) -> void:
	_record_production(Resources.WOOD,2)

func _record_land_claim(new_chunks: int) -> void:
	quests.record("claim_land",0,new_chunks)

func _record_block_placement(cell: Vector3i,block: int) -> void:
	if builder.scaffold_cells.has(cell): return
	if not quests.is_complete(QuestProgress.HOUSE) and HouseShell.completed_by(builder.terrain,cell,block):
		quests.record("build_house")
	if not builder.is_direct_job(block) and block != World.Block.OAK_PLANK: return
	if builder.terrain.block_at(cell) == block:
		quests.record("place_block",block)

func _record_gathered_delivery(item: int,amount: int) -> void:
	quests.record("transport",item,amount)

func _record_wood_harvest(_p: Vector3i,amount: int) -> void:
	quests.record("chop",Resources.WOOD,amount)
	_record_production(Resources.WOOD,amount)

func _record_recipe(input: int,input_count: int,output: int,output_count: int,fuel: int) -> void:
	_record_consumption(input,input_count)
	_record_production(output,output_count)
	quests.record("craft",output,output_count)
	if fuel > 0: _record_consumption(Resources.WOOD,fuel)

# No new tasks or movement. Familiarity is observational, capped and
# symmetric; a nearby resting/idle pair accrues one point per 10s.
func _social_tick() -> void:
	if terrain == null or not recovery_enabled: return
	var limit := mini(colonists.size(),SOCIAL_WORKER_CAP)
	for i in limit:
		var a = colonists[i]
		if a.health <= 0.0 or active_job_count(a.id) > 0 or not a.route.is_empty() or (not a.resting and a.activity != "Idle"): continue
		for j in range(i+1,limit):
			var b = colonists[j]
			if b.health <= 0.0 or active_job_count(b.id) > 0 or not b.route.is_empty() or (not b.resting and b.activity != "Idle"): continue
			if a.position.y != b.position.y or a.position == b.position or Nav.heuristic(a.position,b.position) > 1: continue
			if not Nav.standable(terrain,a.position) or not Nav.standable(terrain,b.position): continue
			var score := mini(Colonist.MAX_FAMILIARITY,mini(a.familiarity_with(b.id),b.familiarity_with(a.id))+1)
			a.set_familiarity(b.id,score)
			b.set_familiarity(a.id,score)

func worker_needs() -> Dictionary:
	var result := {}
	for c in colonists:
		result[str(c.id)] = {"hunger":c.hunger,"thirst":c.thirst,"stamina":c.stamina,"health":maxf(1.0,c.health),"happiness":c.happiness,"resting":c.resting}
	return result

func restore_worker_needs(saved: Dictionary) -> void:
	for c in colonists:
		var row = saved.get(str(c.id),{})
		if not row is Dictionary: continue
		for key in ["hunger","thirst","stamina","health","happiness"]:
			var value = row.get(key,null)
			if (value is int or value is float) and is_finite(float(value)):
				c.set(key,clampf(float(value),1.0 if key == "health" else 0.0,100.0))
		var saved_resting = row.get("resting",false)
		c.resting = saved_resting is bool and saved_resting and c.stamina < Needs.NIGHT_REST_END
		c.activity = "Idle"

func enable_environment() -> void:
	environment_enabled = true
	climate_state.clear()
	_update_environment()

func _update_environment() -> void:
	if not environment_enabled or terrain == null: return
	var slot := clock.ticks/Climate.WINDOW_TICKS
	if not climate_state.is_empty() and int(climate_state["slot"]) == slot and climate_seed == terrain.world_seed: return
	climate_seed = terrain.world_seed
	climate_state = Climate.sample(climate_seed,clock.ticks)
	farm.irrigation_enabled = true
	_apply_event_rates()

func _apply_event_rates() -> void:
	if climate_state.is_empty(): return
	farm.climate_growth = Climate.growth_rate(climate_state)*events.multiplier("growth")
	water.collection_rate = Climate.collection_rate(climate_state)*events.multiplier("water")

func _update_events() -> void:
	if not environment_enabled or not recovery_enabled or terrain == null or _last_event_tick == clock.ticks or clock.ticks % Events.EVALUATE_INTERVAL != 0: return
	_last_event_tick = clock.ticks
	var living := living_workers()
	var safe := living > 0 and logistics.available_units(Resources.FOOD) >= living*2 and logistics.available_units(Resources.DRINKING_WATER) >= living*2
	for worker in colonists:
		if worker.health > 0.0 and (worker.health < 50.0 or worker.hunger >= Balance.WARNING or worker.thirst >= Balance.WARNING): safe = false
	events.evaluate(clock.ticks,terrain.world_seed,living,not farm.plots.is_empty(),not water.sites.is_empty(),safe,int(climate_state.get("season",0)))
	_apply_event_rates()

func respond_event(accept: bool) -> bool:
	if not events.respond(clock.ticks,accept): return false
	_apply_event_rates()
	return true

func toggle_event_mode() -> void:
	events.toggle_mode(clock.ticks)
	_apply_event_rates()

func _apply_research() -> void:
	farm.researched_irrigation = settlement_progress.unlocked.has("irrigation")
	craft.researched_methods = settlement_progress.unlocked.has("workshop")

func research_issue(id: String) -> String:
	var consumer := not farm.plots.is_empty() if id == "irrigation" else craft.station != null
	return settlement_progress.research_issue(logistics,id,consumer)

func buy_research(id: String) -> bool:
	if not research_issue(id).is_empty(): return false
	if not settlement_progress.research(logistics,id,true): return false
	var def: Dictionary = Progression.TECH[id]
	_record_consumption(int(def["item"]),int(def["cost"]))
	_apply_research()
	return true

func research_summary() -> String:
	var lines := PackedStringArray(["Local technology tree | No currency or external services"])
	for id in Progression.TECH:
		var def: Dictionary = Progression.TECH[id]
		var issue := research_issue(id)
		lines.append("%s — %d %s | %s" % [def["label"],def["cost"],Resources.display_name(int(def["item"])),"Available" if issue.is_empty() else issue])
	lines.append("Irrigation: +5 percentage points on wet plots. Workshop: 10% shorter processing duration. No recipe/asset IDs changed.")
	return "\n".join(lines)

func accept_local_trade() -> bool:
	if not settlement_progress.trade(logistics,clock.day()): return false
	# Imports are not crop production; exchange cost is a committed outflow.
	_record_consumption(Resources.WOOD,4)
	return true

func _survey_worker(id: int):
	for worker in colonists:
		if worker.id == id and worker.health > 0.0: return worker
	return null

func _survey_ready(worker) -> bool:
	return worker != null and worker.health >= 50.0 and worker.stamina >= 40.0 and worker.hunger < Balance.WARNING and worker.thirst < Balance.WARNING and active_job_count(worker.id) == 0 and not manual_moves.has(worker.id) and worker.route.is_empty()

# Explicit player request, one nearby round trip on the current map. Use
# the normal manual movement safety rules; never teleport or clear cargo.
func start_survey(id: int) -> String:
	if terrain == null or not settlement_progress.mission.is_empty(): return "Finish or cancel the existing expedition"
	var worker = _survey_worker(id)
	if not _survey_ready(worker): return "Choose an idle healthy colonist"
	if Nav.heuristic(worker.position,logistics.depot) > 3: return "Return near the depot before surveying"
	var home: Vector3i = worker.position
	for direction in [Vector3i.RIGHT,Vector3i.BACK,Vector3i.LEFT,Vector3i.FORWARD]:
		var target: Vector3i = home+direction*6
		target.y = terrain.surface_at(target.x,target.z)+1
		if settlement_progress.known(target) or not Nav.standable(terrain,target): continue
		if Nav.route(terrain,target,home,_occupied_cells(worker)).is_empty(): continue
		var issue := request_move(id,target)
		if issue.is_empty():
			settlement_progress.start(id,home,target)
			return ""
	return "No new reachable nearby survey point"

func resume_survey() -> String:
	if settlement_progress.mission.is_empty() or not bool(settlement_progress.mission["paused"]): return "No paused expedition"
	var id := int(settlement_progress.mission["worker"])
	var worker = _survey_worker(id)
	if not _survey_ready(worker): return "Expedition worker is unavailable or busy"
	var issue := request_move(id,settlement_progress.goal())
	if issue.is_empty(): settlement_progress.mission["paused"] = false
	return issue

func cancel_survey() -> bool:
	if settlement_progress.mission.is_empty(): return false
	var id := int(settlement_progress.mission["worker"])
	if manual_moves.get(id) == settlement_progress.goal(): cancel_move(id)
	settlement_progress.abort()
	return true

func _update_survey() -> void:
	if settlement_progress.mission.is_empty() or bool(settlement_progress.mission["paused"]): return
	var id := int(settlement_progress.mission["worker"])
	var worker = _survey_worker(id)
	if worker == null:
		settlement_progress.abort()
		return
	var goal := settlement_progress.goal()
	if manual_moves.has(id):
		if manual_moves[id] != goal: settlement_progress.abort()
		return
	if worker.position != goal or active_job_count(id) != 0:
		settlement_progress.abort()
		return
	if settlement_progress.mission["leg"] == "return":
		if settlement_progress.finish(terrain,clock.ticks):
			quests.record("survey_return")
		return
	settlement_progress.mission["leg"] = "return"
	var issue := request_move(id,settlement_progress.goal())
	if not issue.is_empty():
		settlement_progress.mission["paused"] = true
		settlement_progress.last_survey = "Return route blocked; resume when safe"

func environment_summary() -> String:
	if not environment_enabled or terrain == null: return "Climate inactive"
	return Climate.summary(terrain.world_seed,clock.ticks)

func advance(delta: float, step_budget: int = MAX_STEPS) -> void:
	mining.terrain = terrain
	logistics.terrain = terrain
	woodcut.terrain = terrain
	mining.harvested_trees = woodcut.harvested
	dig.terrain = terrain
	builder.terrain = terrain
	farm.terrain = terrain
	water.terrain = terrain
	# Discard excessive frame gaps rather than simulating an unlimited backlog.
	if not is_finite(delta) or delta <= 0.0: return
	accumulator = minf(accumulator+delta,STEP*MAX_STEPS)
	var steps := 0
	var budget := clampi(step_budget,1,MAX_STEPS)
	# Interactive callers may drain accumulated time over several frames.
	# Fixed-step order and the existing maximum backlog remain unchanged.
	while accumulator >= STEP and steps < budget:
		_update_environment()
		_update_events()
		haven.tick(self)
		farm.tick(STEP)
		water.tick()
		craft.tick()
		furnace.tick()
		# Existing jobs continue every 0.25 s; only poll for stale external
		# excavation edits once a second. New mined blocks schedule immediately.
		if not dig.columns.is_empty():
			planner_refresh_elapsed += STEP
			if planner_refresh_elapsed >= 1.0:
				planner_refresh_elapsed = 0.0
				dig.schedule(true)
		else:
			planner_refresh_elapsed = 0.0
		scaffold_refresh_elapsed += STEP
		if scaffold_refresh_elapsed >= 1.0:
			scaffold_refresh_elapsed = 0.0
			builder.reconcile_replaced_sites()
			builder.tick_scaffold()
		var targets := _mining_clearance_targets()
		mining.clearance_targets = targets
		# One bounded snapshot shared by all workers in this fixed step.
		var build_targets: Dictionary = {}
		for p in builder.orders:
			if builder.paused_orders.has(p): continue
			for cell in builder.job_footprint(p,int(builder.orders[p])): build_targets[cell] = true
		for colonist in colonists:
			colonist.tick(STEP,recovery_enabled)
			if terrain != null and colonist.health>0.0:
				if not _settle_unsupported(colonist) and not _clear_mining_floor(colonist,targets) and not _clear_build_site(colonist,build_targets):
					execute(colonist)
			elif colonist.health <= 0.0:
				manual_moves.erase(colonist.id)
				medic_patients.erase(colonist.id)
				rescue_requests.erase(colonist.id)
				_route_revisions.erase(colonist.id)
				mining.release(colonist.id)
				woodcut.release(colonist.id)
				builder.release(colonist.id)
				farm.release(colonist.id)
				wildlife.release(colonist.id)
				water.release(colonist.id)
				craft.release(colonist.id)
				furnace.release(colonist.id)
				logistics.release(colonist.id, colonist.position)
				colonist.work_progress = 0.0
		# A worker can remove another worker's floor during this very tick.
		# Resolve support a second time so no one remains hovering.
		for colonist in colonists:
			if terrain != null and colonist.health > 0.0:
				_settle_unsupported(colonist)
		accumulator -= STEP
		elapsed += STEP
		clock.advance_tick()
		var day_tick := clock.ticks % Clock.TICKS_PER_DAY
		if day_tick == Clock.SUNSET_TICK and living_workers() > 0:
			quests.begin_night(clock.day())
		elif day_tick == Clock.SUNRISE_TICK:
			quests.finish_night(clock.day(),living_workers() > 0)
		if day_tick == 0:
			var timber_eligible := false
			for worker in colonists:
				if worker.health > 0.0 and worker.job_role == "Woodcutter" and worker.can_work("chop"):
					timber_eligible = true
					break
			quests.advance_day(clock.day(),timber_eligible)
		_update_survey()
		_update_environment()
		_update_events()
		daily_economy.roll(clock.day())
		if clock.ticks % SOCIAL_INTERVAL == 0: _social_tick()
		steps += 1

## Pending designations plus excavation columns awaiting their current top layer.
func _mining_clearance_targets() -> Dictionary:
	var targets: Dictionary = dig.clearance_targets.duplicate()
	# A saved excavation can be blocked by a satellite floor. Do not
	# resurrect its clearance request when expanding future column depths.
	# Probe only the bounded storage protection footprint, not every column.
	var protected_columns := {}
	for p in mining.storage_protection:
		var key := Vector2i(p.x,p.z)
		if not dig.columns.has(key): continue
		var limits: Dictionary = dig.columns[key]
		if p.y < int(limits["bottom"]) or p.y > int(limits["top"]): continue
		if dig._next_solid(key) != p: continue
		protected_columns[key] = true
		targets.erase(key)
	# Avoid entering a future excavation floor, not just this tick's active layer.
	for key in dig.columns:
		if dig.paused_columns.has(key) or protected_columns.has(key): continue
		var bottom := int(dig.columns[key]["bottom"])
		targets[key] = mini(int(targets.get(key,bottom)),bottom)
	for p in mining.designations:
		if mining.storage_protection.has(p): continue
		var key := Vector2i(p.x,p.z)
		targets[key] = mini(int(targets.get(key,p.y)),p.y)
	return targets

func _clear_mining_floor(c: Colonist, targets: Dictionary) -> bool:
	if not Nav.threatened(c.position,targets):
		_clearance_retry.erase(c.id)
		return false
	# An existing route that ends safely can already evacuate the worker.
	# Let its ordinary collision/route guards run rather than interrupting it.
	if not c.route.is_empty() and not Nav.threatened(c.route[-1],targets):
		return false
	var retry: Dictionary = _clearance_retry.get(c.id,{})
	if retry.get("position") == c.position and retry.get("revision") == terrain.edit_revision and elapsed < float(retry.get("until",0.0)):
		return false
	var occupied := {}
	var reserved := {}
	for other in colonists:
		if other != c and other.health > 0.0:
			occupied[other.position] = true
	for worker_id in mining.work_positions:
		if worker_id != c.id:
			reserved[mining.work_positions[worker_id]] = true
	for worker_id in woodcut.work_positions:
		if worker_id != c.id:
			reserved[woodcut.work_positions[worker_id]] = true
	for worker_id in builder.work_positions:
		if worker_id != c.id:
			reserved[builder.work_positions[worker_id]] = true
	# A failed search must not spin every tick or prevent ordinary work that
	# might open an escape path. Recheck after terrain edits or one second.
	var step = Nav.clearance_step(terrain,c.position,targets,occupied,reserved)
	if step == null:
		_clearance_retry[c.id] = {"position":c.position,"revision":terrain.edit_revision,"until":elapsed+1.0}
		return false
	_clearance_retry.erase(c.id)
	manual_moves.erase(c.id)
	# Release reservations through their normal conservation-aware APIs.
	# Orders remain queued and any carried resource is returned as a drop.
	mining.release(c.id)
	woodcut.release(c.id)
	builder.release(c.id)
	farm.release(c.id)
	wildlife.release(c.id)
	medic_patients.erase(c.id)
	water.release(c.id)
	craft.release(c.id)
	furnace.release(c.id)
	logistics.release(c.id,c.position)
	c.route.clear()
	c.actions.clear()
	c.work_progress = 0.0
	c.path_wait = 0.0
	_next_job_search.erase(c.id)
	_move_clearance_step(c,step)
	return true

# An idle worker can otherwise stand in the final pending build cell forever.
# Active jobs and carried resources are left alone; an inaccessible site stays queued.
func _clear_build_site(c: Colonist, targets: Dictionary) -> bool:
	if builder.escape_requests.has(c.id):
		var site: Vector3i = builder.escape_requests[c.id]
		if not builder.orders.has(site) or builder.paused_orders.has(site) or Nav.heuristic(c.position,site) >= 4 or c.position.y >= site.y+3:
			builder.escape_requests.erase(c.id)
		elif active_job_count(c.id) == 0 and c.route.is_empty():
			var retry: Dictionary = _build_clearance_retry.get(c.id,{})
			if retry.get("position") == c.position and retry.get("revision") == terrain.edit_revision and elapsed < float(retry.get("until",0.0)): return false
			var occupied := _occupied_cells(c)
			var escape := Nav.local_escape(terrain,c.position,site,{},occupied)
			if escape.has("step") and escape["step"] != c.position:
				_build_clearance_retry.erase(c.id)
				_next_job_search.erase(c.id)
				_move_clearance_step(c,escape["step"])
				return true
			_build_clearance_retry[c.id] = {"position":c.position,"revision":terrain.edit_revision,"until":elapsed+1.0}
			return false
	if not targets.has(c.position) and not targets.has(c.position+Vector3i.UP):
		_build_clearance_retry.erase(c.id)
		return false
	if active_job_count(c.id) > 0 or not c.route.is_empty(): return false
	var retry: Dictionary = _build_clearance_retry.get(c.id,{})
	if retry.get("position") == c.position and retry.get("revision") == terrain.edit_revision and elapsed < float(retry.get("until",0.0)):
		return false
	var occupied := {}
	for other in colonists:
		if other != c and other.health > 0.0: occupied[other.position] = true
	var step = Nav.build_clearance_step(terrain,c.position,targets,occupied)
	if step == null:
		_build_clearance_retry[c.id] = {"position":c.position,"revision":terrain.edit_revision,"until":elapsed+1.0}
		return false
	_build_clearance_retry.erase(c.id)
	_move_clearance_step(c,step)
	return true

func _move_clearance_step(c: Colonist, step: Vector3i) -> void:
	var rising := step.y > c.position.y
	c.position = step
	c.stamina = maxf(0.0,c.stamina-2.0*STEP)
	c.activity = "Jumping" if rising else "Walking"
	c.remember(c.position)

# Player movement orders are transient. Validate before releasing any job.
# A carried delivery must finish rather than be discarded by a manual move.
func request_move(worker_id: int, destination: Vector3i) -> String:
	if terrain == null or not Nav.standable(terrain,destination): return "Destination is not walkable"
	for c in colonists:
		if c.id != worker_id: continue
		if c.health <= 0.0: return "Colonist unavailable"
		if logistics.has_job(c.id) or logistics.carried.has(c.id): return "Finish current delivery first"
		if recovery_enabled and c.stamina <= Needs.REST_CRITICAL: return "Colonist needs rest"
		if _occupied_cells(c).has(destination): return "Destination occupied"
		for other_id in manual_moves:
			if other_id != worker_id and manual_moves[other_id] == destination: return "Destination reserved by another colonist"
		if Nav.threatened(destination,_mining_clearance_targets()): return "Destination is marked for excavation"
		for p in builder.orders:
			if builder.paused_orders.has(p): continue
			var footprint: Array[Vector3i] = builder.job_footprint(p,int(builder.orders[p]))
			if destination in footprint or destination+Vector3i.UP in footprint: return "Destination is a construction site"
		var route := Nav.route(terrain,c.position,destination,_occupied_cells(c))
		if destination != c.position and route.is_empty(): return "No safe route found"
		mining.release(c.id)
		woodcut.release(c.id)
		builder.release(c.id)
		farm.release(c.id)
		wildlife.release(c.id)
		medic_patients.erase(c.id)
		water.release(c.id)
		craft.release(c.id)
		furnace.release(c.id)
		c.actions.clear()
		c.route = route
		c.work_progress = 0.0
		c.path_wait = 0.0
		_passages.erase(c.id)
		_idle_yields.erase(c.id)
		_route_revisions.erase(c.id)
		rescue_requests.erase(c.id)
		manual_moves[c.id] = destination
		c.activity = "Moving to marker"
		return ""
	return "Colonist unavailable"

# Group orders are best-effort, not teleportation. Use only the tapped
# elevation and nine nearby cells; no hidden destination on another level.
# A failed worker keeps its previous order, including any carried resources.
# An explicit return command uses the same movement contract as a world
# tap. No terrain edits, free blocks, teleportation or delivery interruption.
func request_return_to_depot(worker_id: int) -> String:
	if terrain == null: return "World unavailable"
	var member: Colonist = null
	for c in colonists:
		if c.id == worker_id:
			member = c
			break
	if member == null or member.health <= 0.0: return "Colonist unavailable"
	if logistics.has_job(worker_id) or logistics.carried.has(worker_id): return "Finish current delivery first"
	if recovery_enabled and member.stamina <= Needs.REST_CRITICAL: return "Colonist needs rest"
	var candidates: Array[Vector3i] = []
	for offset in [Vector3i.ZERO,Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
		candidates.append(logistics.depot+offset)
	# Prefer nearby depot stands; at most five bounded route searches.
	candidates.sort_custom(func(a: Vector3i,b: Vector3i) -> bool:
		return Nav.heuristic(member.position,a)+absi(member.position.y-a.y) < Nav.heuristic(member.position,b)+absi(member.position.y-b.y))
	for p in candidates:
		if request_move(worker_id,p).is_empty(): return ""
	return "No safe return route found. Inspect the tunnel and designate access stairs."

# A conservative rescue opens at most one natural, two-voxel-high wall.
# The far side must already have a real route to a safe depot stand.
# No auto-dig through arbitrary terrain, buildings, ores or protected floors.
func request_rescue_access(worker_id: int) -> String:
	if terrain == null: return "World unavailable"
	if not rescue_requests.is_empty(): return "A rescue is already active"
	var member: Colonist = null
	for c in colonists:
		if c.id == worker_id: member = c; break
	if member == null or member.health <= 0.0: return "Colonist unavailable"
	if logistics.has_job(worker_id) or logistics.carried.has(worker_id): return "Finish current delivery first"
	if recovery_enabled and member.stamina <= Needs.REST_CRITICAL: return "Colonist needs rest"
	if active_job_count(worker_id) != 0 or not member.route.is_empty() or manual_moves.has(worker_id): return "Stop current movement or finish work before rescue"
	if not Nav.standable(terrain,member.position): return "Colonist needs a stable floor"
	if request_return_to_depot(worker_id).is_empty(): return "Existing exit found; returning to stockpile"
	# Planning occurs only on the explicit player command, not per frame.
	mining.terrain = terrain
	dig.terrain = terrain
	var occupied := _occupied_cells(member)
	var threatened := _mining_clearance_targets()
	var builds := {}
	for target in builder.orders:
		for cell in builder.job_footprint(target,int(builder.orders[target])):
			builds[cell] = true
			builds[cell+Vector3i.DOWN] = true
	var goals: Array[Vector3i] = []
	for offset in [Vector3i.ZERO,Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
		var goal: Vector3i = logistics.depot+offset
		if Nav.standable(terrain,goal) and not occupied.has(goal) and not Nav.threatened(goal,threatened) and not builds.has(goal) and not builds.has(goal+Vector3i.UP) and not manual_moves.values().has(goal): goals.append(goal)
	if goals.is_empty(): return "No free safe depot stand"
	for direction in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
		var opening: Vector3i = member.position+direction
		var exit: Vector3i = opening+direction
		var key := Vector2i(opening.x,opening.z)
		if opening.y >= World.HEIGHT-2 or dig.columns.has(key) or mining.manual_bottoms.has(key) or Nav.threatened(member.position,threatened) or Nav.threatened(exit,threatened): continue
		if not Nav.standable(terrain,exit) or occupied.has(exit) or occupied.has(opening): continue
		var floor_cell := opening+Vector3i.DOWN
		if terrain.block_at(floor_cell) in [World.Block.AIR,World.Block.WATER] or builds.has(floor_cell): continue
		var valid := true
		for p in mining.designations:
			if p.x == opening.x and p.z == opening.z: valid = false; break
		if not valid: continue
		var cells: Array[Vector3i] = []
		for p in [opening,opening+Vector3i.UP]:
			var block := terrain.block_at(p)
			if builds.has(p) or terrain.furniture_cells.has(p) or mining.is_protected(p): valid = false; break
			if block == World.Block.AIR: continue
			if terrain.edits.has(p) or block not in [World.Block.GRASS,World.Block.DIRT,World.Block.STONE,World.Block.SAND,World.Block.SNOW,World.Block.DARK_STONE]:
				valid = false
				break
			cells.append(p)
		if not valid or cells.is_empty(): continue
		var returns := false
		for goal in goals:
			if exit == goal or not Nav.route(terrain,exit,goal,occupied).is_empty():
				returns = true
				break
		if not returns: continue
		# A qualified builder on either side must be able to reach the
		# opening before we queue it. Existing reservations are not stolen.
		var builder_available := false
		for worker in colonists:
			if worker.health <= 0.0 or worker.stamina < 15.0 or worker.job_role not in ["Builder","Generalist"] or not worker.can_work("dig"): continue
			var eligible := true
			for p in cells:
				if not worker.allows_work_at(p): eligible = false; break
			if not eligible: continue
			var blocked := _occupied_cells(worker)
			for stand in [member.position,exit]:
				if blocked.has(stand) or Nav.threatened(stand,threatened): continue
				if worker.position == stand or not Nav.route(terrain,worker.position,stand,blocked).is_empty():
					builder_available = true
					break
			if builder_available: break
		if not builder_available: continue
		var bounds := {key:{"top":opening.y+1,"bottom":opening.y,"stage":0,"stair":true}}
		if dig.request_bounds(bounds) != 1: continue
		dig.set_column_state([key],"high")
		rescue_requests[worker_id] = {"key":key,"opening":opening}
		return "Rescue queued: %d blocks, then return to stockpile" % cells.size()
	return "No safe short rescue opening found. Designate access stairs manually."

func _finish_rescue(c: Colonist) -> bool:
	if not rescue_requests.has(c.id): return false
	var row: Dictionary = rescue_requests[c.id]
	var key: Vector2i = row["key"]
	if dig.columns.has(key): return false
	var opening: Vector3i = row["opening"]
	rescue_requests.erase(c.id)
	if not Nav.standable(terrain,opening):
		c.activity = "Rescue interrupted — inspect access"
		return true
	var issue := request_return_to_depot(c.id)
	if not issue.is_empty(): c.activity = "Rescue opened — "+issue
	return true

func request_group_move(worker_ids: Array, destination: Vector3i) -> Dictionary:
	var accepted := {}
	var refused := {}
	if terrain == null or not Nav.standable(terrain,destination):
		return {"accepted":accepted,"refused":refused,"issue":"Choose walkable ground"}
	var candidates: Array[Vector3i] = [destination]
	# Cardinal slots precede diagonals to keep the group compact.
	for offset in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK,Vector3i(-1,0,-1),Vector3i(1,0,-1),Vector3i(-1,0,1),Vector3i(1,0,1)]:
		candidates.append(destination+offset)
	var seen := {}
	for raw_id in worker_ids:
		if not raw_id is int or seen.has(raw_id): continue
		if seen.size() >= MAX_MOVE_GROUP: break
		var worker_id: int = raw_id
		seen[worker_id] = true
		var issue := "No free reachable group slot"
		# Do not repeat a route search for workers who cannot accept orders.
		var member: Colonist = null
		for c in colonists:
			if c.id == worker_id: member = c; break
		if member == null or member.health <= 0.0: issue = "Colonist unavailable"
		elif logistics.has_job(worker_id) or logistics.carried.has(worker_id): issue = "Finish current delivery first"
		elif recovery_enabled and member.stamina <= Needs.REST_CRITICAL: issue = "Colonist needs rest"
		else:
			for p in candidates:
				if accepted.values().has(p): continue
				var result := request_move(worker_id,p)
				if result.is_empty():
					accepted[worker_id] = p
					break
				issue = result
		if not accepted.has(worker_id): refused[worker_id] = issue
	return {"accepted":accepted,"refused":refused,"issue":""}

func cancel_move(worker_id: int) -> bool:
	if not manual_moves.has(worker_id): return false
	manual_moves.erase(worker_id)
	_route_revisions.erase(worker_id)
	_passages.erase(worker_id)
	_idle_yields.erase(worker_id)
	for c in colonists:
		if c.id != worker_id: continue
		c.route.clear()
		c.actions.clear()
		c.path_wait = 0.0
		c.activity = "Idle"
		_next_job_search.erase(worker_id)
		break
	return true

# Do not repeat an expensive failed route search at each frame. A changed
# terrain revision allows one attempt at preserving the original destination.
func _repair_route(c: Colonist) -> bool:
	if c.route.is_empty() or int(_route_revisions.get(c.id,-1)) == terrain.edit_revision: return false
	_route_revisions[c.id] = terrain.edit_revision
	var goal: Vector3i = c.route[-1]
	var replacement := Nav.route(terrain,c.position,goal,_occupied_cells(c))
	if replacement.is_empty(): return false
	c.route = replacement
	c.path_wait = 0.0
	c.activity = "Finding another path"
	return true

func work_target(worker_id: int) -> Variant:
	for assignments in [mining.assignments,woodcut.assignments,builder.assignments]:
		if assignments.has(worker_id): return assignments[worker_id]
	return null

# One duration calculation serves the real simulation and read-only profile.
func current_work_duration(c: Colonist) -> float:
	if terrain == null: return 0.0
	var bonus := beacon.work_multiplier(c.position)
	if mining.has_assignment(c.id):
		var target: Vector3i = mining.assignments[c.id]
		return Tools.mining_duration(c.effective_tool(),terrain.block_at(target),BUILDER_BREAK_DURATION if c.job_role == "Builder" else MINING_DURATION)*c.wear_multiplier()*bonus*c.work_multiplier("Mining" if Tools.is_ore(terrain.block_at(target)) else "Building")
	if woodcut.has_assignment(c.id): return c.tool_duration("chop",WOODCUT_DURATION)*bonus
	if builder.has_assignment(c.id):
		var p: Vector3i = builder.assignments[c.id]
		var is_wood: bool = builder.is_wood_job(int(builder.orders.get(p,World.Block.AIR)))
		return c.tool_duration("build",WOOD_BUILD_DURATION if is_wood else MINING_DURATION)*bonus
	return 0.0

func worker_progress(c: Colonist) -> float:
	if c.health <= 0.0 or not c.route.is_empty(): return -1.0
	if medic_patients.has(c.id) and c.activity.begins_with("Treating "): return clampf(c.work_progress/MEDIC_TREATMENT_SECONDS,0.0,1.0)
	if c.activity not in ["Mining","Chopping","Building"]: return -1.0
	var duration := current_work_duration(c)
	if duration <= 0.0: return -1.0
	return clampf(c.work_progress/duration,0.0,1.0)

func worker_status(c: Colonist) -> String:
	if c.health <= 0.0: return "Unavailable"
	if manual_moves.has(c.id): return "Moving to "+str(manual_moves[c.id])
	if rescue_requests.has(c.id): return "Rescue access queued • "+c.activity
	var target = work_target(c.id)
	if target != null: return c.activity+" • "+str(target)
	if active_job_count(c.id) > 0 or not c.route.is_empty() or c.activity not in ["Idle","Searching for ore","Searching for trees"]: return c.activity
	if c.work_zone_radius > 0: return "Waiting for eligible work in assigned zone"
	if c.stamina < 15.0: return "Waiting for stamina"
	match c.job_role:
		"Miner":
			if not c.can_work("ore"): return "Equip a pickaxe"
			return "No reachable mining order or ore nearby"
		"Woodcutter":
			if not c.can_work("chop"): return "Equip an axe"
			return "No reachable tree found nearby"
		"Builder":
			if not c.can_work("build") and not c.can_work("dig"): return "Equip a building tool"
			if builder.orders.is_empty() and mining.designations.is_empty() and dig.columns.is_empty(): return "No construction or excavation orders"
			return "Waiting for eligible work, access or materials"
		"Hauler":
			if logistics.free_units() <= 0 and logistics.satellites.is_empty(): return "Stockpile full / claimed"
			return "Waiting for drops or material delivery"
		"Farmer": return "Waiting for a reachable farm task"
	return c.activity

# Release claims without cancelling queued designations. A failed target
# remains available to other workers and is retried after cooldown or edit.
func _defer_current_job(c: Colonist,reason: String) -> void:
	for pair in [["mine",mining.assignments],["build",builder.assignments],["chop",woodcut.assignments]]:
		var jobs: Dictionary = pair[1]
		if jobs.has(c.id):
			c.defer_work(str(pair[0]),jobs[c.id],terrain.edit_revision,reason)
			break

func _abort_route(c: Colonist,reason: String) -> void:
	_defer_current_job(c,reason)
	manual_moves.erase(c.id)
	_route_revisions.erase(c.id)
	_passages.erase(c.id)
	_idle_yields.erase(c.id)
	mining.release(c.id)
	woodcut.release(c.id)
	builder.release(c.id)
	farm.release(c.id)
	wildlife.release(c.id)
	medic_patients.erase(c.id)
	water.release(c.id)
	craft.release(c.id)
	furnace.release(c.id)
	logistics.release(c.id,c.position)
	c.route.clear()
	c.actions.clear()
	c.work_progress = 0.0
	c.path_wait = 0.0
	c.activity = reason
	_next_job_search.erase(c.id)

func _medic_adjacent(medic: Colonist, patient: Colonist) -> bool:
	return patient.position - medic.position in MEDIC_DIRECTIONS

func _start_treatment(medic: Colonist) -> bool:
	if medic.stamina <= MEDIC_STAMINA_COST or medic_patients.values().has(medic):
		return false
	var patients: Array[Colonist] = []
	for candidate in colonists:
		if candidate == medic or candidate.health <= 0.0 or candidate.health > 100.0-MEDIC_HEAL:
			continue
		if not candidate.route.is_empty() or manual_moves.has(candidate.id) or medic_patients.values().has(candidate) or medic_patients.has(candidate.id):
			continue
		if (candidate.position-medic.position).length_squared() <= MEDIC_SEARCH_RADIUS*MEDIC_SEARCH_RADIUS:
			patients.append(candidate)
	patients.sort_custom(func(a: Colonist,b: Colonist) -> bool: return a.health < b.health or (a.health == b.health and a.id < b.id))
	for patient in patients:
		if not _medic_adjacent(medic,patient) and not _approach_patient(medic,patient):
			continue
		medic_patients[medic.id] = patient
		quests.offer_emergency()
		medic.work_progress = 0.0
		medic.activity = "Going to treat " + patient.display_name
		return true
	return false

func _approach_patient(medic: Colonist, patient: Colonist) -> bool:
	for direction in MEDIC_DIRECTIONS:
		var stand: Vector3i = patient.position + direction
		if request_move(medic.id,stand).is_empty():
			manual_moves.erase(medic.id)
			return true
	return false

func _continue_treatment(medic: Colonist) -> bool:
	var patient := medic_patients.get(medic.id) as Colonist
	if patient == null:
		return false
	var stand := medic.position if medic.route.is_empty() else medic.route[-1]
	var patient_in_reach: bool = patient.position - stand in MEDIC_DIRECTIONS
	if patient.health <= 0.0 or patient.health >= 100.0 or medic.stamina < MEDIC_STAMINA_COST or not patient_in_reach:
		_abort_route(medic,"Treatment interrupted")
		return true
	if not _medic_adjacent(medic,patient) or not medic.route.is_empty():
		return false
	medic.activity = "Treating " + patient.display_name
	medic.work_progress += STEP
	if medic.work_progress >= MEDIC_TREATMENT_SECONDS:
		patient.health = minf(100.0,patient.health+MEDIC_HEAL)
		medic.stamina -= MEDIC_STAMINA_COST
		medic_patients.erase(medic.id)
		medic.work_progress = 0.0
		medic.activity = "Treated " + patient.display_name
		quests.record("treat")
	return true

func execute(c: Colonist) -> void:
	if not _has_ground_support(c):
		manual_moves.erase(c.id)
		mining.release(c.id)
		woodcut.release(c.id)
		builder.release(c.id)
		farm.release(c.id)
		wildlife.release(c.id)
		medic_patients.erase(c.id)
		water.release(c.id)
		craft.release(c.id)
		furnace.release(c.id)
		logistics.release(c.id, c.position)
		c.activity="Blocked"
		c.work_progress = 0.0
		c.path_wait = 0.0
		c.route.clear()
		c.actions.clear()
		return
	_interrupt_exhausted(c)
	if manual_moves.has(c.id) and recovery_enabled and c.stamina <= Needs.REST_CRITICAL:
		cancel_move(c.id)
	if _continue_treatment(c): return
	if _resume_passage(c): return
	if c.route.is_empty() and _wait_after_idle_yield(c): return
	if not c.route.is_empty():
		var p: Vector3i = c.route[0]
		if not Nav.can_step(terrain,c.position,p):
			if _repair_route(c): return
			_abort_route(c,"Path blocked")
			return
		for other in colonists:
			if other != c and other.health>0.0 and other.position==p:
				# A fellow worker can vacate this cell on the next 0.25 s tick.
				# Do not cancel the job and force replanning on every brief overlap.
				var previous_wait := c.path_wait
				c.path_wait += STEP
				c.activity = "Yielding path"
				if previous_wait < REPATH_DELAY and c.path_wait >= REPATH_DELAY:
					if not other.route.is_empty() and other.route[0] == c.position:
						if _negotiate_passage(c,other): return
					else:
						# A moving blocker can itself be stuck in traffic. Try a
						# bounded detour once before giving up the current job.
						var alternative := Nav.route(terrain,c.position,c.route[-1],_occupied_cells(c))
						if not alternative.is_empty():
							c.route = alternative
							c.path_wait = 0.0
							c.activity = "Finding another path"
							return
						if other.route.is_empty() and _make_idle_room(other,c):
							c.path_wait = 0.0
							return
				if c.path_wait >= YIELD_TIMEOUT:
					_abort_route(c,"Traffic blocked")
				return
		c.path_wait = 0.0
		c.move_credit += c.movement_rate()
		if c.move_credit < 1.0: return
		c.move_credit -= 1.0
		c.work_progress = 0.0
		var rising := p.y > c.position.y
		c.position=c.route.pop_front()
		_route_revisions.erase(c.id)
		c.stamina=maxf(0.0,c.stamina-2.0*STEP*c.energy_multiplier())
		if logistics.carried.has(c.id):
			c.activity="Carrying resources"
		elif manual_moves.has(c.id):
			c.activity="Moving to marker"
		elif medic_patients.has(c.id):
			c.activity = "Going to treat " + medic_patients[c.id].display_name
		elif mining.has_assignment(c.id):
			c.activity="Walking to mine"
		elif woodcut.has_assignment(c.id):
			c.activity="Walking to chop"
		elif builder.has_assignment(c.id):
			c.activity="Walking to build"
		elif farm.has_assignment(c.id):
			c.activity="Walking to farm"
		elif wildlife.jobs.has(c.id):
			wildlife.farmer_moved(c)
		elif water.has_assignment(c.id):
			c.activity="Walking to water"
		elif craft.has_assignment(c.id):
			c.activity="Carrying workshop " + craft.input_name() if craft.in_transit else "Walking to workshop"
		elif furnace.has_assignment(c.id):
			c.activity="Carrying ore and fuel" if furnace.in_transit else "Walking to furnace"
		else:
			c.activity="Walking"
		if rising and not logistics.carried.has(c.id): c.activity = "Jumping"
		c.remember(c.position)
		return
	c.move_credit = 0.0
	if manual_moves.has(c.id):
		var destination: Vector3i = manual_moves[c.id]
		manual_moves.erase(c.id)
		_route_revisions.erase(c.id)
		c.activity = "Arrived" if c.position == destination else "Move interrupted"
		_next_job_search.erase(c.id)
		return
	if logistics.has_job(c.id):
		logistics.progress(c)
		return
	if mining.has_assignment(c.id):
		# Hold a real work phase at the target: no instantaneous one-step mining.
		c.activity = "Mining"
		c.work_progress += STEP
		var target: Vector3i = mining.assignments[c.id]
		var skill := "Mining" if Tools.is_ore(terrain.block_at(target)) else "Building"
		var break_duration := current_work_duration(c)
		if c.work_progress < break_duration:
			return
		c.work_progress = 0.0
		if mining.complete(c):
			c.completed_work("mine",target)
			c.award_work(skill,5)
			c.wear_tool()
			# The one-second idle retry limit is for failed searches, not completed work.
			_next_job_search.erase(c.id)
			return
	if woodcut.has_assignment(c.id):
		var tree_target: Vector3i = woodcut.assignments[c.id]
		c.activity = "Chopping"
		c.work_progress += STEP
		if c.work_progress < current_work_duration(c):
			return
		c.work_progress = 0.0
		if woodcut.complete(c):
			c.completed_work("chop",tree_target)
			c.award_work("Timber",10)
			c.wear_tool()
			_next_job_search.erase(c.id)
			return
	if builder.has_assignment(c.id):
		c.activity = "Building"
		var build_pos: Vector3i = builder.assignments[c.id]
		var is_wood: bool = builder.is_wood_job(int(builder.orders.get(build_pos,World.Block.AIR)))
		if is_wood: c.work_progress = float(builder.wood_progress.get(build_pos,0.0))
		c.work_progress += STEP
		var duration := current_work_duration(c)
		if is_wood: builder.wood_progress[build_pos] = c.work_progress
		if c.work_progress < duration:
			return
		c.work_progress = 0.0
		if builder.complete(c):
			c.completed_work("build",build_pos)
			c.award_work("Building",6)
			c.wear_tool()
			_next_job_search.erase(c.id)
			return
	if wildlife.jobs.has(c.id):
		if wildlife.progress_farmer(c,farm.plots,_occupied_cells(c)): return
	if farm.has_assignment(c.id):
		farm.progress(c,logistics,STEP)
		return
	if water.has_assignment(c.id):
		water.progress(c,logistics,STEP)
		return
	if craft.has_assignment(c.id):
		craft.progress(c,STEP)
		return
	if furnace.has_assignment(c.id):
		furnace.progress(c,STEP)
		return
	if _finish_rescue(c): return
	if _try_recover(c): return
	if _try_rest(c): return
	if _try_maintain_tool(c): return
	if c.stamina >= 15.0 and active_job_count(c.id) == 0 and elapsed >= float(_next_job_search.get(c.id,0.0)):
		# Unreachable orders previously triggered A* route attempts 4 times/s
		# per idle worker, even while the camera and world were stationary.
		_next_job_search[c.id] = elapsed + 1.0
		job_search_count += 1
		match c.job_role:
			"Miner":
				if not c.can_work("ore"):
					c.activity = "Equip a pickaxe"
					return
				if mining.reserve(c):
					c.activity = "Going to mine"
					return
				var ore = discovery.find_ore(c,terrain,mining)
				if ore != null:
					auto_mine_queued.emit(ore)
				if mining.has_assignment(c.id):
					c.activity = "Going to mine"
					return
				if c.stamina >= 70.0:
					c.activity = "Searching for ore"
					return
			"Woodcutter":
				if not c.can_work("chop"):
					c.activity = "Equip an axe"
					return
				if woodcut.reserve(c):
					c.activity = "Going to chop"
					return
				var tree = discovery.find_tree(c,terrain,woodcut)
				if tree != null:
					auto_tree_queued.emit(tree)
				if woodcut.has_assignment(c.id):
					return
				if c.stamina >= 70.0:
					c.activity = "Searching for trees"
					return
			"Builder":
				if furnace.reserve(c):
					c.activity = "Going to furnace"
					return
				if craft.reserve(c):
					c.activity = "Going to workshop"
					return
				if not c.can_work("build") and not c.can_work("dig"):
					c.activity = "Equip a building mallet"
					return
				if builder.reserve(c):
					c.activity = "Going to build"
					return
				if _leave_finished_scaffold(c): return
				if mining.reserve(c):
					c.activity = "Going to dig"
					return
				if builder.try_scaffold(c):
					c.activity = "Planning temporary access"
					return
			"Farmer":
				if farm.reserve(c,logistics):
					c.activity = "Going to farm"
					return
				if wildlife.reserve_farmer(c,farm.plots,_occupied_cells(c)):
					return
			"Hauler":
				# Low water gets a bounded priority before ordinary cargo; existing jobs finish first.
				if not water.sites.is_empty() and logistics.available_units(Resources.DRINKING_WATER) < living_workers()*Balance.LOW_PER_WORKER and water.reserve(c,logistics):
					c.activity = "Going to collect water"
					return
				if furnace.reserve_delivery(c) or craft.reserve_delivery(c): return
				if logistics.reserve_blueprint(c) or logistics.reserve_transfer(c) or logistics.reserve(c) or logistics.reserve_balance(c):
					return
				if water.reserve(c,logistics):
					c.activity = "Going to collect water"
					return
			"Medic":
				if _start_treatment(c): return
			"Shield Guard", "Sword Guard", "Lookout Archer":
				pass
			_:
				# Preserve existing standalone simulation tests and old generalist AI.
				if logistics.reserve_transfer(c) or logistics.reserve(c) or _reserve_work(c):
					return
	# The playable colony has specialized workers: while no task exists,
	# they observe/rest instead of generating repeated exploratory A* routes.
	if c.job_role != "Generalist":
		if c.stamina < 70.0:
			c.activity = "Resting"
			c.stamina = minf(100.0,c.stamina+2.0*STEP)
		else:
			c.activity = "Idle"
		return
	if c.actions.is_empty():
		if elapsed<c.next_decision: return
		c.next_decision=elapsed+3.0
		c.actions=Decision.plan(Decision.goal(c))
	if c.actions.is_empty(): return
	match c.actions.pop_front():
		"rest":
			c.activity="Resting"
			c.stamina=minf(100.0,c.stamina+12.0)
		"observe":
			c.activity="Observing"
			c.remember(c.position)
		"wander":
			c.activity="Exploring"
			for attempt in 8:
				var angle := float(c.id*7+int(elapsed)*3+attempt)*2.399963
				var x := c.position.x+roundi(cos(angle)*4.0)
				var z := c.position.z+roundi(sin(angle)*4.0)
				for y in range(World.HEIGHT-2,0,-1):
					var target := Vector3i(x,y,z)
					if not Nav.standable(terrain,target): continue
					if not c.memory.has(target):
						c.route=Nav.route(terrain,c.position,target)
					break
				if not c.route.is_empty(): break

# A head-on pair agrees on one detouring worker before either times out.
# Prefer the higher ID, but let the other retreat if only their side is open.
func _occupied_cells(c: Colonist) -> Dictionary:
	var occupied := {}
	for worker in colonists:
		if worker != c and worker.health > 0.0: occupied[worker.position] = true
	return occupied

# A stationary worker at the top of a staircase may block the only route.
# Only idle workers may give up their current stand; working jobs remain intact.
func _make_idle_room(blocker: Colonist, mover: Colonist) -> bool:
	if active_job_count(blocker.id) != 0 or _passages.has(blocker.id) or not blocker.route.is_empty(): return false
	var targets := {}
	for cell in mover.route: targets[cell] = true
	var occupied := _occupied_cells(blocker)
	# Do not push the blocker through the mover's actual destination.
	# A sealed corridor therefore retains the existing timeout behavior.
	occupied[mover.route[-1]] = true
	var step = Nav.build_clearance_step(terrain,blocker.position,targets,occupied)
	if step == null: return false
	blocker.route.append(step)
	blocker.actions.clear()
	blocker.path_wait = 0.0
	_idle_yields[blocker.id] = {"other":mover.id,"until":elapsed+2.0,"role":blocker.job_role}
	return true

func _wait_after_idle_yield(c: Colonist) -> bool:
	if not _idle_yields.has(c.id): return false
	var state: Dictionary = _idle_yields[c.id]
	if c.job_role == state["role"] and active_job_count(c.id) == 0 and elapsed < float(state["until"]):
		for worker in colonists:
			if worker.id == int(state["other"]) and worker.health > 0.0 and not worker.route.is_empty():
				c.activity = "Making room"
				return true
	_idle_yields.erase(c.id)
	return false

func _negotiate_passage(a: Colonist, b: Colonist) -> bool:
	if _passages.has(a.id) or _passages.has(b.id): return false
	var high: Colonist = a if a.id > b.id else b
	var low: Colonist = b if high == a else a
	for candidate in [high,low]:
		var c: Colonist = candidate
		var other: Colonist = low if c == high else high
		var goal: Vector3i = c.route[-1]
		var occupied := _occupied_cells(c)
		var alternative := Nav.route(terrain,c.position,goal,occupied)
		if not alternative.is_empty():
			c.route = alternative
			c.path_wait = 0.0
			other.path_wait = 0.0
			c.activity = "Finding another path"
			return true
		var passing := Nav.passing_route(terrain,c.position,goal,occupied,other.route)
		if passing.is_empty(): continue
		# Stop at the first refuge outside the opposing route. Do not
		# immediately walk back into the same occupied staircase.
		var retreat: Array[Vector3i] = []
		for cell in passing:
			retreat.append(cell)
			if not other.route.has(cell):
				_passages[c.id] = {"goal":goal,"refuge":cell,"other":other.id,
					"role":c.job_role,"jobs":active_job_count(c.id),"until":elapsed+PASSAGE_TIMEOUT,"retry":elapsed}
				c.route = retreat
				c.path_wait = 0.0
				other.path_wait = 0.0
				c.activity = "Making room"
				return true
	return false

# Only resume the original job after reaching the refuge and obtaining an
# unoccupied route. A failed handoff uses the usual conservation-aware release.
func _resume_passage(c: Colonist) -> bool:
	if not _passages.has(c.id): return false
	var passage: Dictionary = _passages[c.id]
	if c.job_role != passage["role"] or active_job_count(c.id) != int(passage["jobs"]):
		_passages.erase(c.id)
		return false
	if not c.route.is_empty(): return false
	if c.position != passage["refuge"]:
		_passages.erase(c.id)
		return false
	var goal: Vector3i = passage["goal"]
	if c.position == goal:
		_passages.erase(c.id)
		return false
	if elapsed >= float(passage["until"]):
		_abort_route(c,"Path blocked")
		return true
	if elapsed >= float(passage["retry"]):
		passage["retry"] = elapsed+REPATH_DELAY
		var occupied := _occupied_cells(c)
		for worker in colonists:
			if worker.id == int(passage["other"]) and worker.health > 0.0:
				for cell in worker.route: occupied[cell] = true
		var onward := Nav.route(terrain,c.position,goal,occupied)
		if not onward.is_empty():
			_passages.erase(c.id)
			c.route = onward
			c.path_wait = 0.0
			return false
	c.activity = "Waiting for passage"
	return true

# Divide mining/woodcut priority between colonists so neither job type starves.
# Return an idle builder from its temporary access before cleaning it.
# Never interrupt an active assignment, manual move, or carried resource.
func _leave_finished_scaffold(c: Colonist) -> bool:
	if not builder.scaffold_finished() or not builder.scaffold_cells.has(c.position+Vector3i.DOWN): return false
	if active_job_count(c.id) != 0 or not c.route.is_empty() or manual_moves.has(c.id): return false
	var entry: Vector3i = builder.scaffold_entry
	var route := Nav.route(terrain,c.position,entry,_occupied_cells(c))
	if route.is_empty(): return false
	c.route = route
	c.actions.clear()
	c.activity = "Leaving temporary access"
	return true

func _reserve_work(c: Colonist) -> bool:
	var assigned := false
	if c.id % 2 == 0:
		assigned = woodcut.reserve(c) or mining.reserve(c)
	else:
		assigned = mining.reserve(c) or woodcut.reserve(c)
	if assigned:
		c.activity = "Going to chop" if woodcut.has_assignment(c.id) else "Going to mine"
	return assigned

## Centralized job ownership. Work reservations may never overlap.
func active_job_count(worker_id: int) -> int:
	return int(medic_patients.has(worker_id)) + int(mining.has_assignment(worker_id)) + int(woodcut.has_assignment(worker_id)) + int(logistics.has_job(worker_id)) + int(builder.has_assignment(worker_id)) + int(farm.has_assignment(worker_id)) + int(wildlife.jobs.has(worker_id)) + int(water.has_assignment(worker_id)) + int(craft.has_assignment(worker_id)) + int(furnace.has_assignment(worker_id))

func set_role(worker_id: int, new_role: String) -> bool:
	if new_role not in ["Miner","Woodcutter","Hauler","Builder","Farmer","Generalist","Medic"] and new_role not in Defenders.ROLES:
		return false
	for c in colonists:
		if c.id != worker_id:
			continue
		if c.job_role == new_role:
			return true
		cancel_move(c.id)
		# Release the current reservation before taking a different occupation.
		# Logistics.release puts any carried item back on the ground.
		mining.release(c.id)
		woodcut.release(c.id)
		builder.release(c.id)
		farm.release(c.id)
		wildlife.release(c.id)
		medic_patients.erase(c.id)
		water.release(c.id)
		craft.release(c.id)
		furnace.release(c.id)
		logistics.release(c.id,c.position)
		c.route.clear()
		c.actions.clear()
		c.work_progress = 0.0
		c.path_wait = 0.0
		_next_job_search.erase(c.id)
		_passages.erase(c.id)
		_idle_yields.erase(c.id)
		# Recover paid equipment before the existing role-starter reset.
		_reclaim_paid_tool(c)
		c.paid_remaining = 0
		c.paid_rank = 0
		c.clear_interrupted_work()
		c.job_role = new_role
		_maintenance_retry.erase(c.id)
		c.preferred_tool = Tools.AUTO
		c.tool_id = Tools.AUTO
		c.activity = "Idle"
		return true
	return false

# Changing a tool releases the old work through normal reservation APIs.
func _reclaim_paid_tool(c: Colonist) -> void:
	var item := Tools.material(c.tool_id)
	if item == 0: return
	# Salvage only intact material-equivalent units; spent wear is never reset
	# by switching to a cheaper tool or changing jobs.
	var count := floori(float(Tools.cost(c.tool_id)*c.paid_remaining)/float(Tools.max_durability(c.tool_id)))
	if count > 0: logistics.inventory[item] = int(logistics.inventory.get(item,0))+count

func enable_equipment_progression() -> void:
	for c in colonists: c.tiered_equipment = true

func repair_wood_tool(worker_id: int) -> bool:
	for c in colonists:
		if c.id != worker_id: continue
		if c.health <= 0.0 or not Tools.is_wood(c.effective_tool()) or c.wood_remaining >= Tools.WOOD_DURABILITY: return false
		if logistics.available_units(Resources.WOOD) < Tools.WOOD_REPAIR_COST: return false
		var remaining := int(logistics.inventory.get(Resources.WOOD,0))-Tools.WOOD_REPAIR_COST
		if remaining == 0: logistics.inventory.erase(Resources.WOOD)
		else: logistics.inventory[Resources.WOOD] = remaining
		c.wood_remaining = Tools.WOOD_DURABILITY
		return true
	return false

func set_tool(worker_id: int, tool: int) -> bool:
	if not _change_tool(worker_id,tool,false): return false
	for c in colonists:
		if c.id == worker_id:
			c.preferred_tool = tool if Tools.material(tool) != 0 else Tools.AUTO
			break
	return true

func enable_colonist_progression() -> void:
	for c in colonists: c.progression_enabled = true

# Maintenance is a normal idle task, not an interruption. Resources are
# rechecked at the main depot before any debit; worn wood stays usable.
func _try_maintain_tool(c: Colonist) -> bool:
	if c.health <= 0.0 or not c.progression_enabled or not c.auto_maintain or terrain == null or active_job_count(c.id) != 0 or manual_moves.has(c.id) or rescue_requests.has(c.id) or not c.route.is_empty(): return false
	if not Tools.is_wood(c.effective_tool()): return false
	if elapsed < float(_maintenance_retry.get(c.id,0.0)): return false
	_maintenance_retry[c.id] = elapsed+3.0
	var preferred := c.preferred_tool
	var material := Tools.material(preferred)
	var replace := material != 0 and Tools.base_tool(preferred) == Tools.base_tool(c.effective_tool()) and logistics.available_units(material) >= Tools.cost(preferred)
	var repair := c.wood_remaining == 0 and logistics.available_units(Resources.WOOD) >= Tools.WOOD_REPAIR_COST
	if not replace and not repair: return false
	if not logistics._near_depot(c.position):
		var route := logistics._depot_route(c.position,c.id)
		if route.is_empty(): return false
		c.route = route
		c.actions.clear()
		c.activity = "Going for tool maintenance"
		return true
	if replace and set_tool(c.id,preferred):
		c.activity = "Replaced worn tool"
		return true
	if repair and repair_wood_tool(c.id):
		c.activity = "Repaired wood tool"
		return true
	return false

# Restore only applies the persisted equipment ID; its cost was already paid.
func _change_tool(worker_id: int, tool: int, restoring: bool) -> bool:
	if not Tools.valid(tool): return false
	for c in colonists:
		if c.id != worker_id: continue
		if c.tool_id == tool: return true
		if not restoring:
			var old_material := Tools.material(c.tool_id)
			var new_material := Tools.material(tool)
			if new_material != 0 and c.health <= 0.0: return false
			# Same-material variants exchange without resetting their wear.
			if old_material != new_material:
				if new_material != 0:
					var cost := Tools.cost(tool)
					if logistics.available_units(new_material) < cost: return false
					var remaining := int(logistics.inventory.get(new_material,0))-cost
					if remaining == 0: logistics.inventory.erase(new_material)
					else: logistics.inventory[new_material] = remaining
				_reclaim_paid_tool(c)
				c.paid_rank = 0
				c.paid_remaining = Tools.max_durability(tool) if new_material != 0 else 0
		else:
			c.paid_rank = 0
			c.paid_remaining = Tools.max_durability(tool) if Tools.material(tool) != 0 else 0
		cancel_move(c.id)
		mining.release(c.id)
		woodcut.release(c.id)
		builder.release(c.id)
		farm.release(c.id)
		wildlife.release(c.id)
		medic_patients.erase(c.id)
		water.release(c.id)
		craft.release(c.id)
		furnace.release(c.id)
		logistics.release(c.id,c.position)
		c.route.clear()
		c.actions.clear()
		c.work_progress = 0.0
		c.path_wait = 0.0
		_next_job_search.erase(c.id)
		_passages.erase(c.id)
		_idle_yields.erase(c.id)
		var crafted := not restoring and Tools.material(tool) != 0 and Tools.material(c.tool_id) != Tools.material(tool)
		c.tool_id = tool
		c.activity = "Idle"
		if crafted: quests.record("make_tool",tool)
		return true
	return false

# Instant main-stock transaction, like existing equipment selection. No job
# cancellation, free repair, refund of enhancement materials or rank transfer.
func tool_enhancement_issue(c: Colonist) -> String:
	if c.health <= 0.0: return "Colonist unavailable"
	var material := Tools.enhancement_material(c.effective_tool())
	if material == 0: return "Equip a material tool"
	var rank := c.enhancement_rank()
	if rank >= Tools.MAX_ENHANCEMENT: return "Maximum enhancement"
	if c.durability() <= 0: return "Repair or replace worn tool first"
	if active_job_count(c.id) != 0 or manual_moves.has(c.id) or rescue_requests.has(c.id) or not c.route.is_empty() or logistics.carried.has(c.id) or c.resting:
		return "Wait until colonist is idle"
	if logistics.available_units(material) < Tools.enhancement_cost(rank): return "Insufficient available materials"
	return ""

func enhance_tool(worker_id: int) -> bool:
	for c in colonists:
		if c.id != worker_id: continue
		if not tool_enhancement_issue(c).is_empty(): return false
		var tool := c.effective_tool()
		var material := Tools.enhancement_material(tool)
		var cost := Tools.enhancement_cost(c.enhancement_rank())
		var remaining := int(logistics.inventory.get(material,0))-cost
		if remaining == 0: logistics.inventory.erase(material)
		else: logistics.inventory[material] = remaining
		if Tools.is_wood(tool): c.wood_rank += 1
		else: c.paid_rank += 1
		return true
	return false

func worker_tools() -> Dictionary:
	var result := {}
	for c in colonists: result[str(c.id)] = c.tool_id
	return result

func restore_worker_tools(saved: Dictionary) -> void:
	for c in colonists:
		var value = saved.get(str(c.id),Tools.AUTO)
		if (value is int or value is float) and is_finite(float(value)) and float(value) == floor(float(value)) and float(value) >= Tools.AUTO and float(value) <= Tools.HEAVENSTEEL_MALLET and Tools.valid(int(value)):
			_change_tool(c.id,int(value),true)
		else:
			_change_tool(c.id,Tools.AUTO,true)

# Monotonic capacity upgrades never change an existing cargo or incoming claim.
# Both transactions use unreserved main-depot stock and preserve earned ranks.
func bag_upgrade_issue(c: Colonist, material_tier: bool = false) -> String:
	if c.job_role != "Hauler" or c.health <= 0.0: return "Requires a living Hauler"
	var item := c.next_bag_material() if material_tier else c.bag_material()
	if material_tier and item == 0: return "Maximum material tier"
	if not material_tier and c.bag_rank >= Colonist.BAG_MAX_RANK: return "Maximum enhancement"
	var cost := Colonist.BAG_TIER_COST if material_tier else Colonist.BAG_RANK_COST_WOOD
	if logistics.available_units(item) < cost: return "Insufficient available materials"
	return ""

func upgrade_hauling_bag(id: int) -> bool:
	return _purchase_bag_upgrade(id,false)

func upgrade_bag_material(id: int) -> bool:
	return _purchase_bag_upgrade(id,true)

func _purchase_bag_upgrade(id: int, material_tier: bool) -> bool:
	for c in colonists:
		if c.id != id: continue
		if not bag_upgrade_issue(c,material_tier).is_empty(): return false
		var item := c.next_bag_material() if material_tier else c.bag_material()
		var cost := Colonist.BAG_TIER_COST if material_tier else Colonist.BAG_RANK_COST_WOOD
		var remaining := int(logistics.inventory.get(item,0))-cost
		if remaining == 0: logistics.inventory.erase(item)
		else: logistics.inventory[item] = remaining
		if material_tier: c.bag_tier += 1
		else: c.bag_rank += 1
		return true
	return false

# Zone changes apply to future assignments, allowing existing work and
# carried cargo to finish. Returning to a depot/rest area is unrestricted.
func set_worker_zone(worker_id: int,radius: int) -> bool:
	if radius < 0 or radius > Colonist.MAX_WORK_RADIUS: return false
	for c in colonists:
		if c.id != worker_id or c.health <= 0.0: continue
		c.set_work_zone(Vector2i(c.position.x,c.position.z),radius)
		_next_job_search.erase(c.id)
		return true
	return false

func worker_settings() -> Dictionary:
	var result := {}
	for c in colonists:
		var row := c.work_settings()
		if terrain != null and c.health > 0.0 and Nav.standable(terrain,c.position):
			row["position"] = [c.position.x,c.position.y,c.position.z]
		result[str(c.id)] = row
	return result

# Old saves have no position fields and retain existing spawn behavior.
# Job claims and routes are transient: restore only safe feet coordinates.
func _position_from_save(row: Variant) -> Variant:
	if not row is Array or row.size() != 3: return null
	for value in row:
		if not (value is int or value is float) or not is_finite(float(value)) or floor(float(value)) != float(value) or absf(float(value)) > 1000000.0: return null
	if int(row[1]) <= 0 or int(row[1]) >= World.HEIGHT-1: return null
	return Vector3i(int(row[0]),int(row[1]),int(row[2]))

func _safe_saved_position(p: Vector3i,claimed: Dictionary,excavation: Dictionary,builds: Dictionary) -> bool:
	return not claimed.has(p) and Nav.standable(terrain,p) and not Nav.threatened(p,excavation) and not builds.has(p) and not builds.has(p+Vector3i.UP)

func restore_worker_positions(saved: Dictionary) -> int:
	if terrain == null: return 0
	var any_positions := false
	for c in colonists:
		var row = saved.get(str(c.id),{})
		if row is Dictionary and row.has("position"): any_positions = true
	if not any_positions: return 0
	# Restore after all world edits and orders. Reserve valid saved cells
	# first, then find bounded safe spawn alternatives for the others.
	var excavation := _mining_clearance_targets()
	var builds := {}
	for target in builder.orders:
		for cell in builder.job_footprint(target,int(builder.orders[target])): builds[cell] = true
	var claimed := {}
	var assigned := {}
	var restored := 0
	for c in colonists:
		if c.health <= 0.0: continue
		var row = saved.get(str(c.id),{})
		var p = _position_from_save(row.get("position")) if row is Dictionary else null
		if p == null or not _safe_saved_position(p,claimed,excavation,builds): continue
		c.position = p
		claimed[p] = true
		assigned[c.id] = true
		restored += 1
	for c in colonists:
		if c.health <= 0.0 or assigned.has(c.id): continue
		var spawn := c.position
		var fallback: Variant = null
		if _safe_saved_position(spawn,claimed,excavation,builds): fallback = spawn
		else:
			# Search nearby spawn cells only, never teleport into solid
			# terrain from an invalid or malicious saved coordinate.
			for radius in range(1,9):
				for z in range(-radius,radius+1):
					for x in range(-radius,radius+1):
						if maxi(absi(x),absi(z)) != radius: continue
						var gx := spawn.x+x
						var gz := spawn.z+z
						var h := terrain.surface_at(gx,gz)+1
						for y in [spawn.y,h,spawn.y+1,spawn.y-1]:
							var p := Vector3i(gx,y,gz)
							if _safe_saved_position(p,claimed,excavation,builds):
								fallback = p
								break
						if fallback != null: break
					if fallback != null: break
				if fallback != null: break
		if fallback != null:
			c.position = fallback
			claimed[fallback] = true
		else: c.activity = "No safe restored spawn"
	_ground_cache.clear()
	_fall_no_landing.clear()
	return restored

func restore_worker_settings(saved: Dictionary) -> void:
	for c in colonists:
		var row = saved.get(str(c.id),{})
		if row is Dictionary: c.restore_work_settings(row)

func defender_upgrade_issue(worker: Colonist, next_tier: bool) -> String:
	if worker.job_role not in Defenders.ROLES or worker.health <= 0.0:
		return "Requires a living defender"
	var item := Defenders.purchase_material(worker.defender_tier,next_tier)
	var cost := Defenders.purchase_cost(worker.defender_rank,next_tier)
	if item == 0 or cost == 0:
		return "Maximum tier" if next_tier else "Maximum enhancement"
	if logistics.available_units(item) < cost:
		return "Insufficient available materials"
	return ""

func upgrade_defender(worker_id: int, next_tier: bool) -> bool:
	for worker in colonists:
		if worker.id != worker_id: continue
		if not defender_upgrade_issue(worker,next_tier).is_empty(): return false
		var item := Defenders.purchase_material(worker.defender_tier,next_tier)
		var remaining := int(logistics.inventory.get(item,0)) - Defenders.purchase_cost(worker.defender_rank,next_tier)
		if remaining == 0:
			logistics.inventory.erase(item)
		else:
			logistics.inventory[item] = remaining
		if next_tier:
			worker.defender_tier += 1
		else:
			worker.defender_rank += 1
		return true
	return false

func worker_equipment() -> Dictionary:
	var result := {}
	for c in colonists:
		result[str(c.id)] = {"defender_tier":c.defender_tier,"defender_rank":c.defender_rank,"tiered":c.tiered_equipment,"wood":c.wood_remaining,"paid":c.paid_remaining,"bag_rank":c.bag_rank,"bag_tier":c.bag_tier,"wood_rank":c.wood_rank,"paid_rank":c.paid_rank}
	return result

func restore_worker_equipment(saved: Dictionary) -> void:
	for c in colonists:
		var row = saved.get(str(c.id),{})
		c.defender_tier = 0
		c.defender_rank = 0
		c.wood_rank = 0
		c.paid_rank = 0
		c.bag_tier = 0
		c.bag_rank = 0
		if not row is Dictionary: continue
		c.defender_tier = c._bounded_counter(row.get("defender_tier",0),Defenders.TIERS.size()-1)
		c.defender_rank = c._bounded_counter(row.get("defender_rank",0),Tools.MAX_ENHANCEMENT)
		var bag_tier_value = row.get("bag_tier",0)
		if (bag_tier_value is int or bag_tier_value is float) and is_finite(float(bag_tier_value)) and float(bag_tier_value) == floor(float(bag_tier_value)) and float(bag_tier_value) >= 0.0 and float(bag_tier_value) <= Colonist.BAG_MAX_TIER:
			c.bag_tier = int(bag_tier_value)
		c.wood_rank = c._bounded_counter(row.get("wood_rank",0),Tools.MAX_ENHANCEMENT)
		if Tools.material(c.tool_id) != 0:
			c.paid_rank = c._bounded_counter(row.get("paid_rank",0),Tools.MAX_ENHANCEMENT)
		c.bag_rank = 0
		var rank = row.get("bag_rank",0)
		if (rank is int or rank is float) and is_finite(float(rank)) and float(rank) == floor(float(rank)):
			c.bag_rank = int(clampf(float(rank),0.0,float(Colonist.BAG_MAX_RANK)))
		var tiered = row.get("tiered",false)
		c.tiered_equipment = tiered is bool and tiered
		var wood = row.get("wood",Tools.WOOD_DURABILITY)
		if (wood is int or wood is float) and is_finite(float(wood)) and float(wood) == floor(float(wood)):
			c.wood_remaining = int(clampf(float(wood),0.0,float(Tools.WOOD_DURABILITY)))
		var max_paid := Tools.max_durability(c.tool_id) if Tools.material(c.tool_id) != 0 else 0
		var paid = row.get("paid",max_paid)
		if (paid is int or paid is float) and is_finite(float(paid)) and float(paid) == floor(float(paid)):
			c.paid_remaining = int(clampf(float(paid),0.0,float(max_paid)))
		if max_paid > 0 and c.paid_remaining == 0:
			c.paid_rank = 0
			c.tool_id = Tools.wood_for(c.tool_id)

func rename_colonist(id: int, proposed: String) -> bool:
	var clean := Names.validated(proposed)
	if clean.is_empty():
		return false
	for c in colonists:
		if c.id == id:
			c.display_name = clean
			return true
	return false

func worker_names() -> Dictionary:
	var result := {}
	for c in colonists:
		result[str(c.id)] = c.display_name
	return result

func restore_worker_names(saved: Dictionary) -> void:
	for c in colonists:
		var value = saved.get(str(c.id))
		if value is String:
			rename_colonist(c.id,value)

func worker_roles() -> Array[String]:
	var result: Array[String] = []
	for c in colonists:
		result.append(c.job_role)
	return result

## Grid gravity for removed ground. Does not route through solid voxels.
## Worker drops to the first standable cell directly below; current job and
## path are reset so routefinding starts from the new position next tick.
func _settle_unsupported(c: Colonist) -> bool:
	if terrain == null or _has_ground_support(c):
		return false
	var unresolved: Dictionary = _fall_no_landing.get(c.id,{})
	if unresolved.get("position",Vector3i(0,-1,0)) == c.position and int(unresolved.get("revision",-1)) == terrain.edit_revision:
		return false
	if terrain.block_at(c.position) != World.Block.AIR or terrain.block_at(c.position+Vector3i.UP) != World.Block.AIR:
		return false
	var landing := c.position
	for y in range(c.position.y-1,0,-1):
		var below := Vector3i(c.position.x,y,c.position.z)
		if terrain.block_at(below) != World.Block.AIR:
			break
		landing = below
		if Nav.standable(terrain,below):
			break
	if landing == c.position or not Nav.standable(terrain,landing):
		_fall_no_landing[c.id] = {"position":c.position,"revision":terrain.edit_revision}
		return false
	mining.release(c.id)
	woodcut.release(c.id)
	builder.release(c.id)
	farm.release(c.id)
	wildlife.release(c.id)
	medic_patients.erase(c.id)
	water.release(c.id)
	craft.release(c.id)
	furnace.release(c.id)
	manual_moves.erase(c.id)
	_route_revisions.erase(c.id)
	# Drop any carried resources at the landing position, not in mid-air.
	logistics.release(c.id,landing)
	c.route.clear()
	c.actions.clear()
	c.work_progress = 0.0
	c.path_wait = 0.0
	c.position = landing
	_fall_no_landing.erase(c.id)
	_passages.erase(c.id)
	_idle_yields.erase(c.id)
	_next_job_search.erase(c.id)
	c.activity = "Falling"
	c.remember(landing)
	return true

## Immediately unlock the next excavation layer on a completed mine. Unlike
## constant per-tick scans, this work only runs when actual terrain changes.
func _on_mining_completed(_position: Vector3i, _block: int) -> void:
	quests.record("mine",_block,1)
	_record_production(Resources.WOOD if _block == World.Block.OAK_PLANK else _block,2 if _block == World.Block.OAK_PLANK else 1)
	builder.forget_scaffold_cell(_position)
	if not dig.columns.is_empty():
		planner_refresh_elapsed = 0.0
		dig.schedule()
		mining.clearance_targets = _mining_clearance_targets()

## Cached support probe: editing blocks or moving a worker invalidates it.
## Other ticks reuse the result and never re-run procedural terrain noise.
func _has_ground_support(c: Colonist) -> bool:
	if terrain == null:
		return false
	if _gravity_world != terrain:
		_gravity_world = terrain
		_ground_cache.clear()
		_fall_no_landing.clear()
	var prior: Dictionary = _ground_cache.get(c.id,{})
	if prior.get("position",Vector3i(0,-1,0)) == c.position and int(prior.get("revision",-1)) == terrain.edit_revision:
		return bool(prior.get("supported",false))
	gravity_probe_count += 1
	var supported := Nav.standable(terrain,c.position)
	_ground_cache[c.id] = {"position":c.position,"revision":terrain.edit_revision,"supported":supported}
	return supported
