extends RefCounted
const Tools = preload("res://colony/tool_registry.gd")
const Resources = preload("res://colony/resource_types.gd")
const Balance = preload("res://colony/needs_balance.gd")
## Deterministic simulation state, independent of rendering.
var id: int
var display_name: String
var hunger := 0.0
var thirst := 0.0
var stamina := 100.0
var health := 100.0
var happiness := 70.0
var position := Vector3i.ZERO
var curiosity := 1.0
var memory: Array[Vector3i] = []
var route: Array[Vector3i] = []
# Job interaction and temporarily occupied paths are tracked separately from rendering.
var work_progress := 0.0
var path_wait := 0.0
var actions: Array[String] = []
# Only one occupation and one active assigned job per colonist.
# Generalist is retained as the legacy/test default; the playable colony
# assigns a distinct role to each of its three workers.
var job_role: String = "Generalist"
var tool_id: int = Tools.AUTO
# Legacy simulation saves retain AUTO behavior until explicitly migrated.
var tiered_equipment := false
var wood_remaining := Tools.WOOD_DURABILITY
var paid_remaining := 0
# Wood shares its existing wear pool across starter variants; paid rank follows the owned material.
var wood_rank := 0
var paid_rank := 0
# Backpack rank is independent of the worker's primary tool and occupation.
const BAG_BASE_CAPACITY := 16
const BAG_MAX_RANK := 10
const BAG_RANK_COST_WOOD := 2 # Legacy Wood cost, retained for all materials.
const BAG_TIER_COST := 4
# Append only: persisted bag_tier is an index into these stable arrays.
const BAG_LABELS := ["Wood","Stone","Copper","Iron","Diamond","Heavensteel"]
const BAG_MATERIALS := [Resources.WOOD,Resources.DRESSED_STONE,Resources.COPPER_INGOT,Resources.IRON_INGOT,Resources.DIAMOND,Resources.HEAVENSTEEL_INGOT]
const BAG_CAPACITIES := [16,24,32,40,48,56]
const BAG_MAX_TIER := 5
var bag_tier := 0
var defender_tier := 0
var defender_rank := 0
var bag_rank := 0

# Progression is enabled in playable worlds. Standalone legacy fixtures
# retain their original timing until they explicitly opt in.
const SKILLS := ["Mining","Timber","Building","Hauling","Farming"]
const ATTRIBUTES := ["Strength","Agility","Endurance","Dexterity","Intelligence"]
const TRAITS := ["Strong","Nimble","Resilient","Precise","Quick learner"]
const XP_PER_LEVEL := 50
const MAX_LEVEL := 20
const MAX_XP := (MAX_LEVEL-1)*XP_PER_LEVEL
const MAX_COMPLETED := 1000000
var progression_enabled := false
var skill_xp: Dictionary = {}
var completed_jobs: Dictionary = {}
var auto_maintain := true
var preferred_tool: int = Tools.AUTO
var move_credit := 0.0

func trait_index() -> int:
	return posmod(id-1,TRAITS.size())

func skill_level(skill: String) -> int:
	return mini(MAX_LEVEL,1+floori(float(skill_xp.get(skill,0))/XP_PER_LEVEL))

func attribute(name: String) -> int:
	var index := ATTRIBUTES.find(name)
	if index < 0: return 50
	var trait_slot: int = trait_index()
	# Stable ID-derived personality; no random reroll on load or rename.
	var value := 50+(5 if index == trait_slot else (-5 if index == (trait_slot+2)%ATTRIBUTES.size() else 0))
	match name:
		"Strength": value += floori(float(skill_level("Mining")+skill_level("Hauling")-2)/4.0)
		"Agility": value += floori(float(skill_level("Hauling")-1)/2.0)
		"Endurance": value += floori(float(skill_level("Timber")+skill_level("Mining")-2)/4.0)
		"Dexterity": value += floori(float(skill_level("Building")-1)/2.0)
		"Intelligence": value += floori(float(skill_level("Farming")-1)/2.0)
	return clampi(value,40,70)

func award_work(skill: String, base_xp: int) -> void:
	if not progression_enabled or health <= 0.0 or not skill in SKILLS or base_xp <= 0: return
	var gain := maxi(1,roundi(float(mini(base_xp,30))*(1.0+float(attribute("Intelligence")-50)*0.02)))
	skill_xp[skill] = mini(MAX_XP,int(skill_xp.get(skill,0))+gain)
	completed_jobs[skill] = mini(MAX_COMPLETED,int(completed_jobs.get(skill,0))+1)

func work_multiplier(skill: String) -> float:
	if not progression_enabled: return 1.0
	var strength := float(attribute("Strength")-50)*0.003
	var dexterity := float(attribute("Dexterity")-50)*0.004
	var mastery := float(skill_level(skill)-1)*0.008
	return clampf(1.0-strength-dexterity-mastery,0.78,1.05)

func energy_multiplier() -> float:
	return clampf(1.0-float(attribute("Endurance")-50)*0.008,0.84,1.05) if progression_enabled else 1.0

# One cell per fixed tick remains the hard maximum; never bypass the
# existing collision/route checks by taking multiple steps per tick.
func movement_rate() -> float:
	return clampf(0.95+float(attribute("Agility")-50)*0.008,0.88,1.0) if progression_enabled else 1.0

func progression_snapshot() -> Dictionary:
	return {"xp":skill_xp.duplicate(),"jobs":completed_jobs.duplicate(),"auto_maintain":auto_maintain,"preferred_tool":preferred_tool}

func _bounded_counter(value: Variant, maximum: int) -> int:
	if not (value is int or value is float) or not is_finite(float(value)) or floor(float(value)) != float(value): return 0
	return int(clampf(float(value),0.0,float(maximum)))

func restore_progression(data: Variant) -> void:
	skill_xp.clear()
	completed_jobs.clear()
	move_credit = 0.0
	auto_maintain = true
	preferred_tool = tool_id if Tools.material(tool_id) != 0 else Tools.AUTO
	if not data is Dictionary: return
	var xp = data.get("xp",{})
	var jobs = data.get("jobs",{})
	for skill in SKILLS:
		if xp is Dictionary: skill_xp[skill] = _bounded_counter(xp.get(skill,0),MAX_XP)
		if jobs is Dictionary: completed_jobs[skill] = _bounded_counter(jobs.get(skill,0),MAX_COMPLETED)
	var maintain = data.get("auto_maintain",true)
	if maintain is bool: auto_maintain = maintain
	var preferred = data.get("preferred_tool",preferred_tool)
	if (preferred is int or preferred is float) and is_finite(float(preferred)) and floor(float(preferred)) == float(preferred) and float(preferred) >= Tools.AUTO and float(preferred) <= Tools.HEAVENSTEEL_MALLET and Tools.valid(int(preferred)):
		preferred_tool = int(preferred)
	if Tools.material(preferred_tool) != 0 and Tools.base_tool(preferred_tool) != Tools.base_tool(effective_tool()): preferred_tool = Tools.AUTO

var activity := "Idle"
var resting := false
var next_decision := 0.0
const MAX_WORK_RADIUS := 32
var work_zone_center := Vector2i.ZERO
var work_zone_radius := 0 # zero = unrestricted; X/Z square, not movement barrier
var work_shift := "day" # old saves preserve the original timetable
const MAX_FAMILIARITY := 100
const MAX_SOCIAL_CONTACTS := 8
var familiarity: Dictionary = {} # stable worker ID string -> observed contact score

func familiarity_with(other_id: int) -> int:
	return int(familiarity.get(str(other_id),0))

func set_familiarity(other_id: int,score: int) -> void:
	if other_id == id or other_id <= 0 or other_id > 1000000: return
	var key := str(other_id)
	if not familiarity.has(key) and familiarity.size() >= MAX_SOCIAL_CONTACTS: return
	familiarity[key] = clampi(score,0,MAX_FAMILIARITY)

# Transient job-memory: remember failed destinations without locking an
# order against other workers. A terrain edit invalidates old failures.
const JOB_RETRY_SECONDS := 4.0
const MAX_DEFERRED_JOBS := 8
var work_clock := 0.0
var deferred_work: Dictionary = {}
var last_interrupted: Dictionary = {}

func defer_work(kind: String, target: Vector3i, revision: int, reason: String) -> void:
	var key := kind+":"+str(target)
	deferred_work.erase(key)
	if deferred_work.size() >= MAX_DEFERRED_JOBS: deferred_work.erase(deferred_work.keys()[0])
	deferred_work[key] = {"until":work_clock+JOB_RETRY_SECONDS,"revision":revision}
	last_interrupted = {"kind":kind,"target":target,"reason":reason}

func can_retry_work(kind: String,target: Vector3i,revision: int) -> bool:
	if deferred_work.is_empty(): return true
	var key := kind+":"+str(target)
	if not deferred_work.has(key): return true
	var row: Dictionary = deferred_work[key]
	if int(row["revision"]) != revision or work_clock >= float(row["until"]):
		deferred_work.erase(key)
		return true
	return false

func clear_interrupted_work() -> void:
	deferred_work.clear()
	last_interrupted.clear()

func completed_work(kind: String,target: Vector3i) -> void:
	deferred_work.erase(kind+":"+str(target))
	if last_interrupted.get("kind") == kind and last_interrupted.get("target") == target: last_interrupted.clear()


func allows_work_at(p: Vector3i) -> bool:
	return work_zone_radius == 0 or (absi(p.x-work_zone_center.x) <= work_zone_radius and absi(p.z-work_zone_center.y) <= work_zone_radius)

func set_work_zone(center: Vector2i, radius: int) -> void:
	work_zone_center = center
	work_zone_radius = clampi(radius,0,MAX_WORK_RADIUS)

func work_settings() -> Dictionary:
	return {"zone":[work_zone_center.x,work_zone_center.y,work_zone_radius],"progression":progression_snapshot(),"shift":work_shift,"familiarity":familiarity.duplicate()}

func restore_work_settings(data: Dictionary) -> void:
	restore_progression(data.get("progression",{}))
	work_shift = "night" if data.get("shift","day") == "night" else "day"
	familiarity.clear()
	var contacts = data.get("familiarity",{})
	if contacts is Dictionary:
		for key in contacts:
			if familiarity.size() >= MAX_SOCIAL_CONTACTS: break
			if key is String and key.is_valid_int():
				set_familiarity(int(key),_bounded_counter(contacts[key],MAX_FAMILIARITY))
	set_work_zone(Vector2i.ZERO,0)
	var row = data.get("zone",[])
	if not row is Array or row.size() != 3: return
	for value in row:
		if not (value is int or value is float) or not is_finite(float(value)) or float(value) != floor(float(value)) or absf(float(value)) > 1000000.0: return
	if int(row[2]) < 0 or int(row[2]) > MAX_WORK_RADIUS: return
	set_work_zone(Vector2i(int(row[0]),int(row[1])),int(row[2]))


func bag_material() -> int:
	return int(BAG_MATERIALS[clampi(bag_tier,0,BAG_MAX_TIER)])

func next_bag_material() -> int:
	return int(BAG_MATERIALS[bag_tier+1]) if bag_tier >= 0 and bag_tier < BAG_MAX_TIER else 0

func hauling_capacity() -> int:
	return int(BAG_CAPACITIES[clampi(bag_tier,0,BAG_MAX_TIER)]) + 2 * bag_rank + (clampi(floori(float(attribute("Strength")-45)/5.0),0,4) if progression_enabled else 0)

func effective_tool() -> int:
	if tiered_equipment:
		if tool_id == Tools.AUTO: return Tools.wood_for(Tools.default_for_role(job_role))
		if tool_id in [Tools.PICKAXE,Tools.AXE,Tools.MALLET]: return Tools.wood_for(tool_id)
	return tool_id

func can_work(work: String) -> bool:
	return Tools.allows(effective_tool(),work)

func durability() -> int:
	var tool := effective_tool()
	if Tools.is_wood(tool): return wood_remaining
	if Tools.material(tool) != 0: return paid_remaining
	return 0

func enhancement_rank() -> int:
	var tool := effective_tool()
	if Tools.is_wood(tool): return wood_rank
	if Tools.material(tool) != 0: return paid_rank
	return 0

# Stable presentation hook; no material allocation or visual dependency.
func equipment_glint_rank() -> int:
	return enhancement_rank() if durability() > 0 else 0

# Combined equipment timing modifier used by mining, crafting and building.
func wear_multiplier() -> float:
	if Tools.is_wood(effective_tool()) and wood_remaining == 0: return Tools.WORN_WOOD_MULTIPLIER
	return Tools.enhancement_multiplier(enhancement_rank())

func tool_duration(work: String, base: float) -> float:
	var skill := "Timber" if work == "chop" else ("Mining" if work == "ore" else "Building")
	return base*Tools.duration_multiplier(effective_tool(),work)*wear_multiplier()*work_multiplier(skill)

# Only successful completed work calls this. Worn wood remains a slower
# emergency tool; paid equipment breaks into the worker's wood fallback.
func wear_tool() -> void:
	var tool := effective_tool()
	if Tools.is_wood(tool):
		wood_remaining = maxi(0,wood_remaining-1)
	elif Tools.material(tool) != 0:
		paid_remaining = maxi(0,paid_remaining-1)
		if paid_remaining == 0:
			paid_rank = 0
			if progression_enabled: preferred_tool = tool
			tool_id = Tools.wood_for(tool)
			activity = "Tool worn out — using Wood"

func remember(p: Vector3i) -> void:
	memory.erase(p)
	memory.append(p)
	if memory.size()>16: memory.pop_front()


func _init(identifier: int, label: String, spawn: Vector3i) -> void:
	id = identifier
	display_name = label
	position = spawn
	curiosity = 0.8+float(identifier%3)*0.2
	next_decision = float(identifier%3)

func tick(seconds: float, recovery_grace: bool = false) -> void:
	if health <= 0.0 or seconds <= 0.0: return
	work_clock += seconds
	hunger = minf(100.0,hunger+seconds*Balance.HUNGER_PER_SECOND)
	thirst = minf(100.0,thirst+seconds*Balance.THIRST_PER_SECOND)
	if not recovery_grace and (hunger >= 100.0 or thirst >= 100.0):
		health = maxf(0.0,health-seconds*0.25)
	happiness = clampf(happiness-seconds*0.02 if hunger > Balance.WARNING or thirst > Balance.WARNING else happiness,0.0,100.0)
