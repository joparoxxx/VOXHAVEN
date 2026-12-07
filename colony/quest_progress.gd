extends RefCounted
## Offline quest catalog and ledger. Only committed simulation events advance objectives.
const Resources = preload("res://colony/resource_types.gd")
const World = preload("res://world/voxel_world.gd")
const MAIN := "first_timber"
const DAILY := "daily_stone" # Stable save slot for either daily template.
const TIMBER_DAILY := "daily_timber"
const FIRST_SURVEY := "first_survey"
const FIRST_HAUL := "first_haul"
const FIRST_FOUNDATIONS := "first_foundations"
const HOUSE := "first_house"
const NIGHT := "first_watch"
const EMERGENCY := "first_aid"
const CAPSTONE := "settled_in"
const TEST := "sandbox_delivery"
const CATEGORIES := ["All","Main","Daily","Night","Exploration","Milestone","Emergency"]
const HISTORY_LIMIT := 8
const EVENTS := ["chop","mine","survey_return","transport","place_block","build_house","gather","craft","make_tool","claim_land","sunrise","treat","sandbox_delivery"]
const DEFINITIONS := {
	MAIN: {"category":"Main","title":"First Timber","objective":"Harvest Wood from trees","event":"chop","item":Resources.WOOD,"target":3,"reward_item":Resources.PLANKS,"reward_count":2,"xp":20},
	DAILY: {"category":"Daily","title":"Stone Supply","objective":"Mine Stone blocks","event":"mine","item":World.Block.STONE,"target":3,"reward_item":Resources.WOOD,"reward_count":2,"xp":5},
	TIMBER_DAILY: {"category":"Daily","title":"Timber Supply","objective":"Harvest Wood from trees","event":"chop","item":Resources.WOOD,"target":6,"reward_item":Resources.PLANKS,"reward_count":2,"xp":5},
	FIRST_SURVEY: {"category":"Exploration","title":"First Survey","objective":"Return home from a nearby survey","event":"survey_return","target":1,"reward_item":Resources.WOOD,"reward_count":2,"xp":10},
	FIRST_HAUL: {"category":"Milestone","title":"First Haul","objective":"Deliver freshly chopped Wood to a stockpile","event":"transport","item":Resources.WOOD,"target":3,"reward_item":Resources.PLANKS,"reward_count":1,"xp":5},
	FIRST_FOUNDATIONS: {"category":"Milestone","title":"First Foundations","objective":"Have a Builder place permanent blocks","event":"place_block","target":3,"reward_item":Resources.DRESSED_STONE,"reward_count":2,"xp":5},
	HOUSE: {"category":"Main","title":"A Place to Call Home","objective":"Finish the furnished House Shell blueprint","event":"build_house","target":1,"reward_item":Resources.PLANKS,"reward_count":4,"xp":15},
	"copper_vein": {"category":"Milestone","title":"Copper Vein","objective":"Mine Copper ore","event":"mine","item":World.Block.COPPER,"target":2,"reward_item":Resources.DRESSED_STONE,"reward_count":2,"xp":5},
	"first_harvest": {"category":"Milestone","title":"First Harvest","objective":"Harvest Food from farm plots","event":"gather","item":Resources.FOOD,"target":3,"reward_item":Resources.WOOD,"reward_count":2,"xp":5},
	"workshop_order": {"category":"Milestone","title":"Workshop Order","objective":"Saw Planks in the workshop","event":"craft","item":Resources.PLANKS,"target":4,"reward_item":Resources.WOOD,"reward_count":2,"xp":5},
	"toolmaker": {"category":"Milestone","title":"Toolmaker","objective":"Make and equip a tool using stockpile materials","event":"make_tool","target":1,"reward_item":Resources.PLANKS,"reward_count":2,"xp":5},
	"first_claim": {"category":"Exploration","title":"Stake a Claim","objective":"Claim a chunk of land","event":"claim_land","target":1,"reward_item":Resources.WOOD,"reward_count":2,"xp":5},
	NIGHT: {"category":"Night","title":"First Watch","objective":"Keep a colonist alive from nightfall to dawn","event":"sunrise","target":1,"reward_item":Resources.WOOD,"reward_count":2,"xp":5,"optional_event":"gather","optional_item":Resources.DRINKING_WATER,"optional_label":"Collect drinking water overnight","bonus_xp":3},
	EMERGENCY: {"category":"Emergency","title":"First Aid","objective":"Have a Medic finish treating an injured colonist","event":"treat","target":1,"reward_item":Resources.FOOD,"reward_count":2,"xp":5},
	"camp_stores": {"category":"Main","title":"Camp Stores","objective":"Deliver fresh Wood after establishing Camp","event":"transport","item":Resources.WOOD,"target":6,"prerequisites":[FIRST_HAUL],"min_level":2,"min_night":1,"reward_item":Resources.DRESSED_STONE,"reward_count":3,"xp":10},
	TEST: {"category":"Milestone","title":"Test Delivery","objective":"Complete the developer sandbox delivery","event":"sandbox_delivery","target":1,"reward_item":Resources.WOOD,"reward_count":1,"xp":1},
	CAPSTONE: {"category":"Main","title":"Settled In","objective":"Complete First Timber, First Haul and First Foundations","requires":[MAIN,FIRST_HAUL,FIRST_FOUNDATIONS],"target":3,"reward_item":Resources.PLANKS,"reward_count":3,"xp":10},
	"form_camp": {"category":"Main","title":"Found a Camp","objective":"Promote the colony to Camp","rank_goal":2,"target":1,"reward_item":Resources.PLANKS,"reward_count":2,"xp":5},
	"establish_settlement": {"category":"Main","title":"Establish a Settlement","objective":"Promote the colony to Settlement","rank_goal":3,"target":1,"reward_item":Resources.DRESSED_STONE,"reward_count":2,"xp":5},
	"establish_outpost": {"category":"Main","title":"Establish an Outpost","objective":"Promote the colony to Outpost","rank_goal":4,"target":1,"reward_item":Resources.DRESSED_STONE,"reward_count":2,"xp":5},
}
signal completed(title: String)
signal changed
const RANKS := [
	{"name":"Survivor","xp":0,"population":0,"beds":0,"depots":0,"planks":0},
	{"name":"Camp","xp":20,"population":2,"beds":1,"depots":0,"planks":0},
	{"name":"Settlement","xp":35,"population":3,"beds":1,"depots":1,"planks":4},
	{"name":"Outpost","xp":45,"population":3,"beds":1,"depots":1,"planks":4,"dressed_stone":6,"workshop":true},
]
const MAX_XP := 10000000
# Daily templates share the original save slot. The debug instance exists only in the sandbox.
var quest_ids: Array = []
var colony_xp := 0
var colony_level := 1

var _rows: Dictionary = {}
var _night_number := 0
var _night_started := 0
var _history: Array = []
var _events: Dictionary = {}
var _daily_day := 1
var _daily_template := DAILY
var _next_daily_template := DAILY

static func catalog_issue(catalog: Dictionary) -> String:
	# Authoring check: every dependency must resolve to an earlier reachable
	# definition in a topological ordering. No recursion or gameplay-time scan.
	var resolved := {}
	for id in catalog:
		var entry = catalog[id]
		if not id is String or id.is_empty() or not entry is Dictionary: return "Invalid quest ID"
		if entry.get("category") not in CATEGORIES.slice(1): return "Unknown category for "+id
		for field in ["title","objective"]:
			if not entry.get(field) is String or entry[field].is_empty(): return "Missing "+field+" for "+id
		for field in ["target","reward_count","xp"]:
			if not entry.get(field) is int or entry[field] < 1 or entry[field] > MAX_XP: return "Invalid "+field+" for "+id
		if not entry.get("reward_item") is int or not Resources.is_valid(entry.reward_item): return "Invalid reward for "+id
		if entry.has("rank_goal"):
			if not entry.rank_goal is int or entry.rank_goal < 2 or entry.rank_goal > RANKS.size() or entry.target != 1: return "Invalid rank goal for "+id
		elif entry.get("event","") not in EVENTS and not entry.has("requires"): return "Unknown objective for "+id
		if entry.has("optional_event") and entry.optional_event not in EVENTS: return "Unknown optional objective for "+id
		for field in ["prerequisites","requires"]:
			if not entry.get(field,[]) is Array: return "Invalid prerequisites for "+id
	for pass_index in catalog.size():
		var before := resolved.size()
		for id in catalog:
			if resolved.has(id): continue
			var entry: Dictionary = catalog[id]
			var ready := true
			for dep in entry.get("requires",[])+entry.get("prerequisites",[]):
				if not resolved.has(dep):
					ready = false
					break
			if ready: resolved[id] = true
		if resolved.size() == catalog.size(): return ""
		if before == resolved.size(): break
	return "Missing or cyclic quest prerequisite"

func _init() -> void:
	assert(catalog_issue(DEFINITIONS).is_empty(),"Invalid built-in quest catalog")

func reset(day: int) -> void:
	colony_xp = 0
	colony_level = 1
	_daily_day = day
	_daily_template = DAILY
	_next_daily_template = DAILY
	quest_ids = DEFINITIONS.keys().filter(func(id): return id not in [TEST,TIMBER_DAILY])
	_history.clear()
	_night_number = 0
	_night_started = 0
	_rows = {}
	for id in quest_ids:
		_rows[id] = _new_row()
	_index_events()

func _new_row() -> Dictionary:
	return {"progress":0,"claimed":false}

func advance_day(day: int, timber_eligible: bool = false) -> void:
	if day <= _daily_day: return
	_next_daily_template = TIMBER_DAILY if timber_eligible and day % 2 == 0 else DAILY
	if _roll_daily(day): changed.emit()

func _roll_daily(day: int) -> bool:
	if day <= _daily_day or (is_complete(DAILY) and not _rows[DAILY]["claimed"]):
		return false
	if not is_complete(DAILY):
		_history.append({"template":_daily_template,"day":_daily_day})
		if _history.size() > HISTORY_LIMIT: _history.pop_front()
	_daily_day = day
	_daily_template = _next_daily_template
	_rows[DAILY] = _new_row()
	_index_events()
	return true

func _definition(id: String) -> Dictionary:
	return DEFINITIONS[_daily_template if id == DAILY else id]

func _index_events() -> void:
	_events.clear()
	for id in quest_ids:
		var event: String = _definition(id).get("event","")
		if event.is_empty(): continue
		if not _events.has(event): _events[event] = []
		_events[event].append(id)

func state(id: String) -> String:
	if not _rows.has(id): return "LOCKED"
	var row: Dictionary = _rows[id]
	if row["claimed"]: return "REWARDED"
	if is_complete(id): return "COMPLETED"
	if row.has("outcome"): return row["outcome"]
	if id in [NIGHT,EMERGENCY] and not row.get("started",false): return "LOCKED"
	if id == CAPSTONE and row["progress"] == 0: return "LOCKED"
	var definition := _definition(id)
	if colony_level < int(definition.get("rank_goal",1))-1: return "LOCKED"
	if colony_level < int(definition.get("min_level",1)) or _night_number < int(definition.get("min_night",0)): return "LOCKED"
	for required in definition.get("prerequisites",[]):
		if not is_complete(required): return "LOCKED"
	if row["progress"] > 0 or row.get("started",false): return "ACTIVE"
	return "AVAILABLE"

func _update_capstone() -> void:
	var total := 0
	for id in DEFINITIONS[CAPSTONE]["requires"]:
		if is_complete(id): total += 1
	_rows[CAPSTONE]["progress"] = total

func record(event: String, item: int = 0, amount: int = 1) -> void:
	if amount <= 0: return
	var dirty := false
	var notices: Array[String] = []
	var watch: Dictionary = DEFINITIONS[NIGHT]
	if state(NIGHT) == "ACTIVE" and event == watch["optional_event"] and item == watch["optional_item"] and not _rows[NIGHT].get("bonus",false):
		_rows[NIGHT]["bonus"] = true
		dirty = true
	for id in _events.get(event,[]):
		var definition: Dictionary = _definition(id)
		if definition.get("item",item) != item or state(id) not in ["AVAILABLE","ACTIVE"]: continue
		_rows[id]["progress"] = mini(int(definition["target"]),int(_rows[id]["progress"])+amount)
		dirty = true
		if is_complete(id):
			notices.append(definition["title"])
			if id in DEFINITIONS[CAPSTONE]["requires"]:
				_update_capstone()
				if is_complete(CAPSTONE): notices.append(DEFINITIONS[CAPSTONE]["title"])
	if dirty: changed.emit()
	for title in notices: completed.emit(title)

func generate_test_quest() -> void:
	if TEST not in quest_ids: quest_ids.append(TEST)
	_rows[TEST] = _new_row()
	_rows[TEST]["started"] = true
	_index_events()
	changed.emit()

func fail_test_quest() -> void:
	if state(TEST) != "ACTIVE": return
	_rows[TEST]["outcome"] = "FAILED"
	changed.emit()

func begin_night(day: int) -> void:
	if day <= _night_number: return
	_night_number = day
	if is_complete(NIGHT):
		changed.emit()
		return
	_night_started = day
	_rows[NIGHT] = _new_row()
	_rows[NIGHT]["started"] = true
	changed.emit()

func finish_night(day: int, survived: bool) -> void:
	if state(NIGHT) != "ACTIVE": return
	if _night_started == day-1 and survived:
		record("sunrise")
	else:
		_rows[NIGHT]["outcome"] = "FAILED"
		changed.emit()

func offer_emergency() -> void:
	if state(EMERGENCY) in ["ACTIVE","COMPLETED","REWARDED"]: return
	_rows[EMERGENCY] = _new_row()
	_rows[EMERGENCY]["started"] = true
	changed.emit()

func cancel_watch() -> bool:
	if state(NIGHT) != "ACTIVE": return false
	_rows[NIGHT]["outcome"] = "CANCELLED"
	changed.emit()
	return true

func is_complete(id: String) -> bool:
	return _rows.has(id) and int(_rows[id]["progress"]) == int(_definition(id)["target"])

func claim_next(logistics, day: int, category: String = "All") -> String:
	var blocked_reason := "No mission reward to claim."
	for id in quest_ids:
		if not is_complete(id) or _rows[id]["claimed"]: continue
		var definition: Dictionary = _definition(id)
		var count: int = definition["reward_count"]
		var item: int = definition["reward_item"]
		if category != "All" and definition["category"] != category: continue
		if logistics.free_units() < count:
			blocked_reason = "Make room in the main stockpile for the mission reward."
			continue
		if not logistics.accepts(item):
			blocked_reason = "Allow %s in the main stockpile to claim the mission reward." % Resources.display_name(item)
			continue
		logistics.inventory[item] = int(logistics.inventory.get(item,0))+count
		_rows[id]["claimed"] = true
		var xp := _reward_xp(id)
		colony_xp = mini(MAX_XP,colony_xp+xp)
		_roll_daily(day)
		changed.emit()
		return "%s reward claimed: %d %s + %d Colony XP" % [definition["title"],count,Resources.display_name(item),xp]
	return blocked_reason

func _reward_xp(id: String) -> int:
	var definition: Dictionary = _definition(id)
	return int(definition["xp"])+(int(definition.get("bonus_xp",0)) if _rows[id].get("bonus",false) else 0)

func rank_summary() -> String:
	return "Colony Lv %d · %s · %d XP" % [colony_level,RANKS[colony_level-1]["name"],colony_xp]

func rank_limit_text() -> String:
	return "%s is the highest available rank." % RANKS.back()["name"]

func _rank_needs(population: int, beds: int, depots: int, planks: int, dressed_stone: int, workshop_researched: bool) -> PackedStringArray:
	var next_rank: Dictionary = RANKS[colony_level]
	var missing := PackedStringArray()
	if colony_xp < int(next_rank["xp"]): missing.append("%d Colony XP" % next_rank["xp"])
	if not _rows[MAIN]["claimed"]: missing.append("claim First Timber")
	if population < int(next_rank["population"]): missing.append("%d living colonists" % next_rank["population"])
	if beds < int(next_rank["beds"]): missing.append("an accessible bed in an enclosed room")
	if depots < int(next_rank["depots"]): missing.append("a satellite stockpile")
	if planks < int(next_rank["planks"]): missing.append("%d unreserved Planks" % next_rank["planks"])
	var stone_required := int(next_rank.get("dressed_stone",0))
	if dressed_stone < stone_required: missing.append("%d unreserved Dressed Stone" % stone_required)
	if next_rank.get("workshop",false) and not workshop_researched: missing.append("Workshop methods research")
	return missing

func rank_guidance(population: int, beds: int, depots: int, planks: int, dressed_stone: int, workshop_researched: bool) -> String:
	if colony_level >= RANKS.size(): return rank_limit_text()
	var rank_name: String = RANKS[colony_level]["name"]
	var missing := _rank_needs(population,beds,depots,planks,dressed_stone,workshop_researched)
	if missing.is_empty(): return "Ready for %s. Open Actions and choose Promote colony." % rank_name
	return "%s needs %s." % [rank_name,", ".join(missing)]

func promote(population: int, beds: int, depots: int, planks: int, dressed_stone: int = 0, workshop_researched: bool = false) -> String:
	if colony_level >= RANKS.size(): return rank_limit_text()
	var next_rank: Dictionary = RANKS[colony_level]
	var missing := _rank_needs(population,beds,depots,planks,dressed_stone,workshop_researched)
	if not missing.is_empty(): return "%s needs %s." % [next_rank["name"],", ".join(missing)]
	colony_level += 1
	for id in quest_ids:
		if _definition(id).get("rank_goal",0) == colony_level:
			_rows[id]["progress"] = 1
			completed.emit(_definition(id)["title"])
	changed.emit()
	return "Promoted to %s." % next_rank["name"]

func tracker_text(compact: bool = false) -> String:
	var lines := PackedStringArray()
	var featured := ""
	var highest_priority := -1
	for id in quest_ids:
		if state(id) not in ["AVAILABLE","ACTIVE","COMPLETED"]: continue
		var definition: Dictionary = _definition(id)
		var progress := "Reward ready" if is_complete(id) else "%d/%d" % [_rows[id]["progress"],definition["target"]]
		var line := "%s · %s" % [definition["title"],progress]
		if compact:
			var priority := 2 if is_complete(id) else int(_rows[id]["progress"] > 0)
			if priority > highest_priority:
				highest_priority = priority
				featured = line
		else:
			lines.append(line)
	return featured if compact else "\n".join(lines)

func summary(category_filter: String = "All", show_rewards: bool = false) -> String:
	var lines := PackedStringArray()
	for id in quest_ids:
		var definition: Dictionary = _definition(id)
		var category: String = definition["category"]
		if category_filter != "All" and category_filter != category: continue
		if id == DAILY: category += " (Day %d)" % _daily_day
		var description := "%s (%d/%d)" % [definition["objective"],_rows[id]["progress"],definition["target"]]
		if is_complete(id):
			description = "Reward claimed" if _rows[id]["claimed"] else "Reward ready: %d %s" % [definition["reward_count"],Resources.display_name(definition["reward_item"])]
		var lifecycle := state(id)
		if lifecycle == "LOCKED":
			if id == NIGHT: description = "Available at nightfall"
			elif id == EMERGENCY: description = "Available when a Medic takes a patient"
			elif definition.has("rank_goal"):
				description = "Reach %s first" % RANKS[int(definition["rank_goal"])-2]["name"]
			elif definition.has("prerequisites"):
				var gates := PackedStringArray()
				for required in definition["prerequisites"]: gates.append(DEFINITIONS[required]["title"])
				gates.append("colony level %d" % definition.get("min_level",1))
				gates.append("night %d" % definition.get("min_night",0))
				description = "Unlock with "+", ".join(gates)
			else: description = definition["objective"]
		elif lifecycle in ["FAILED","CANCELLED"]:
			description = lifecycle.capitalize()+(" · available next night" if id == NIGHT else "")
		if id == NIGHT and lifecycle == "ACTIVE":
			description += " · Optional: %s (+%d XP)%s" % [definition["optional_label"],definition["bonus_xp"]," ✓" if _rows[id].get("bonus",false) else ""]
		if show_rewards:
			if lifecycle == "COMPLETED":
				description += " + %d XP" % _reward_xp(id)
			elif lifecycle in ["AVAILABLE","ACTIVE"]:
				description += " · %d %s + %d XP" % [definition["reward_count"],Resources.display_name(definition["reward_item"]),_reward_xp(id)]
		lines.append("%s · %s — %s" % [category,definition["title"],description])
	if category_filter == "Daily":
		for i in range(_history.size()-1,-1,-1):
			var past: Dictionary = _history[i]
			lines.append("Day %d · %s — Expired" % [past["day"],DEFINITIONS[past["template"]]["title"]])
	return "\n".join(lines)

func snapshot() -> Dictionary:
	var rows := _rows.duplicate(true)
	rows.erase(TEST)
	return {"night_number":_night_number,"night_started":_night_started,"expired_dailies":_history.duplicate(true),"colony_xp":colony_xp,"colony_level":colony_level,"daily_day":_daily_day,"daily_template":_daily_template,"next_daily_template":_next_daily_template,"rows":rows}

func restore(saved: Variant, day: int, has_completed_survey: bool = false) -> void:
	reset(day)
	# The survey ledger is authoritative, including for worlds saved before this quest.
	_rows[FIRST_SURVEY]["progress"] = int(has_completed_survey)
	if not saved is Dictionary: return
	var rows = saved.get("rows",{})
	if not rows is Dictionary: return
	for id in quest_ids:
		if id not in [DAILY,FIRST_SURVEY,CAPSTONE,NIGHT,EMERGENCY] and not _definition(id).has("rank_goal"): _restore_row(id,rows.get(id))
	_night_started = _counter(saved.get("night_started"),day)
	_night_number = maxi(_night_started,_counter(saved.get("night_number"),day))
	for id in [NIGHT,EMERGENCY]:
		var entry = rows.get(id)
		if not entry is Dictionary: continue
		if entry.get("started") == true and (id != NIGHT or _night_started > 0):
			_restore_row(id,entry)
			_rows[id]["started"] = true
			if not is_complete(id) and entry.get("outcome") in ["FAILED","CANCELLED"]:
				_rows[id]["outcome"] = entry["outcome"]
			if id == NIGHT and entry.get("bonus") == true: _rows[id]["bonus"] = true
	if state(NIGHT) == "ACTIVE" and _night_started < day-1:
		_rows[NIGHT]["outcome"] = "FAILED"
	_update_capstone()
	if is_complete(CAPSTONE) and rows.get(CAPSTONE) is Dictionary:
		_rows[CAPSTONE]["claimed"] = rows[CAPSTONE].get("claimed") == true
	var history = saved.get("expired_dailies")
	if history is Array:
		for entry in history.slice(-HISTORY_LIMIT):
			if entry is Dictionary and entry.get("template") in [DAILY,TIMBER_DAILY] and _counter(entry.get("day"),day) > 0:
				_history.append({"day":int(entry["day"]),"template":entry["template"]})
	var survey_row = rows.get(FIRST_SURVEY)
	if has_completed_survey and survey_row is Dictionary:
		_rows[FIRST_SURVEY]["claimed"] = survey_row.get("claimed",false) == true
	var saved_day := _counter(saved.get("daily_day"),day)
	if saved_day > 0:
		_daily_day = saved_day
		_daily_template = TIMBER_DAILY if saved.get("daily_template") == TIMBER_DAILY else DAILY
		_next_daily_template = TIMBER_DAILY if saved.get("next_daily_template") == TIMBER_DAILY else DAILY
		_restore_row(DAILY,rows.get(DAILY))
	# Old saves can prove only the reward receipts still present.
	var receipt_xp := 0
	for id in quest_ids:
		if _rows[id]["claimed"]: receipt_xp += _reward_xp(id)
	colony_xp = maxi(receipt_xp,_counter(saved.get("colony_xp"),MAX_XP))
	var saved_level := maxi(1,_counter(saved.get("colony_level"),RANKS.size()))
	if _rows[MAIN]["claimed"] and colony_xp >= int(RANKS[saved_level-1]["xp"]):
		colony_level = saved_level
	# Promotion is permanent. Older saves can claim each earned rank once.
	for id in quest_ids:
		var definition := _definition(id)
		if not definition.has("rank_goal") or colony_level < int(definition.rank_goal): continue
		_rows[id]["progress"] = 1
		if rows.get(id) is Dictionary and rows[id].get("claimed") == true:
			_rows[id]["claimed"] = true
			receipt_xp += _reward_xp(id)
	colony_xp = maxi(colony_xp,receipt_xp)
	_roll_daily(day)
	_index_events()

func _restore_row(id: String, data: Variant) -> void:
	if not data is Dictionary: return
	_rows[id]["progress"] = _counter(data.get("progress"),int(_definition(id)["target"]))
	_rows[id]["claimed"] = data.get("claimed",false) == true and is_complete(id)

func _counter(value: Variant, maximum: int) -> int:
	if not (value is int or value is float) or not is_finite(float(value)):
		return 0
	if float(value) != floor(float(value)) or float(value) < 0.0 or float(value) > maximum:
		return 0
	return int(value)
