extends RefCounted
## Starter quest definitions. Count only committed job events from the simulation.
const Resources = preload("res://colony/resource_types.gd")
const World = preload("res://world/voxel_world.gd")
const MAIN := "first_timber"
const DAILY := "daily_stone" # Stable save slot for either daily template.
const TIMBER_DAILY := "daily_timber"
const FIRST_SURVEY := "first_survey"
const FIRST_HAUL := "first_haul"
const FIRST_FOUNDATIONS := "first_foundations"
const DEFINITIONS := {
	MAIN: {"category":"Main","title":"First Timber","objective":"Harvest Wood from trees","event":"chop","item":Resources.WOOD,"target":3,"reward_item":Resources.PLANKS,"reward_count":2,"xp":20},
	DAILY: {"category":"Daily","title":"Stone Supply","objective":"Mine Stone blocks","event":"mine","item":World.Block.STONE,"target":3,"reward_item":Resources.WOOD,"reward_count":2,"xp":5},
	TIMBER_DAILY: {"category":"Daily","title":"Timber Supply","objective":"Harvest Wood from trees","event":"chop","item":Resources.WOOD,"target":6,"reward_item":Resources.PLANKS,"reward_count":2,"xp":5},
	FIRST_SURVEY: {"category":"Exploration","title":"First Survey","objective":"Return home from a nearby survey","event":"survey_return","target":1,"reward_item":Resources.WOOD,"reward_count":2,"xp":10},
	FIRST_HAUL: {"category":"Milestone","title":"First Haul","objective":"Deliver freshly chopped Wood to a stockpile","event":"transport","item":Resources.WOOD,"target":3,"reward_item":Resources.PLANKS,"reward_count":1,"xp":5},
	FIRST_FOUNDATIONS: {"category":"Milestone","title":"First Foundations","objective":"Have a Builder place permanent blocks","event":"place_block","target":3,"reward_item":Resources.DRESSED_STONE,"reward_count":2,"xp":5},
}
const IDS := [MAIN,DAILY,FIRST_SURVEY,FIRST_HAUL,FIRST_FOUNDATIONS]
signal changed
const RANKS := [
	{"name":"Survivor","xp":0,"population":0,"beds":0,"depots":0,"planks":0},
	{"name":"Camp","xp":20,"population":2,"beds":1,"depots":0,"planks":0},
	{"name":"Settlement","xp":35,"population":3,"beds":1,"depots":1,"planks":4},
	{"name":"Outpost","xp":45,"population":3,"beds":1,"depots":1,"planks":4,"dressed_stone":6,"workshop":true},
]
const MAX_XP := 10000000
var colony_xp := 0
var colony_level := 1

var _rows: Dictionary = {}
var _daily_day := 1
var _daily_template := DAILY
var _next_daily_template := DAILY

func reset(day: int) -> void:
	colony_xp = 0
	colony_level = 1
	_daily_day = day
	_daily_template = DAILY
	_next_daily_template = DAILY
	_rows = {}
	for id in IDS:
		_rows[id] = _new_row()

func _new_row() -> Dictionary:
	return {"progress":0,"claimed":false}

func advance_day(day: int, timber_eligible: bool = false) -> void:
	if day <= _daily_day: return
	_next_daily_template = TIMBER_DAILY if timber_eligible and day % 2 == 0 else DAILY
	if _roll_daily(day): changed.emit()

func _roll_daily(day: int) -> bool:
	if day <= _daily_day or (_complete(DAILY) and not _rows[DAILY]["claimed"]):
		return false
	_daily_day = day
	_daily_template = _next_daily_template
	_rows[DAILY] = _new_row()
	return true

func _definition(id: String) -> Dictionary:
	return DEFINITIONS[_daily_template if id == DAILY else id]

func record(event: String, item: int = 0, amount: int = 1) -> void:
	if amount <= 0: return
	for id in IDS:
		var definition: Dictionary = _definition(id)
		if definition["event"] == event and definition.get("item",item) == item and not _complete(id):
			_rows[id]["progress"] = mini(int(definition["target"]),int(_rows[id]["progress"])+amount)
			changed.emit()

func _complete(id: String) -> bool:
	return int(_rows[id]["progress"]) == int(_definition(id)["target"])

func claim_next(logistics, day: int) -> String:
	var blocked_reason := "No mission reward to claim."
	for id in IDS:
		if not _complete(id) or _rows[id]["claimed"]: continue
		var definition: Dictionary = _definition(id)
		var count: int = definition["reward_count"]
		var item: int = definition["reward_item"]
		if logistics.free_units() < count:
			blocked_reason = "Make room in the main stockpile for the mission reward."
			continue
		if not logistics.accepts(item):
			blocked_reason = "Allow %s in the main stockpile to claim the mission reward." % Resources.display_name(item)
			continue
		logistics.inventory[item] = int(logistics.inventory.get(item,0))+count
		_rows[id]["claimed"] = true
		colony_xp = mini(MAX_XP,colony_xp+int(definition["xp"]))
		_roll_daily(day)
		changed.emit()
		return "%s reward claimed: %d %s + %d Colony XP" % [definition["title"],count,Resources.display_name(item),definition["xp"]]
	return blocked_reason

func rank_summary() -> String:
	return "Colony Lv %d · %s · %d XP" % [colony_level,RANKS[colony_level-1]["name"],colony_xp]

func promote(population: int, beds: int, depots: int, planks: int, dressed_stone: int = 0, workshop_researched: bool = false) -> String:
	if colony_level >= RANKS.size(): return "%s is the highest available rank." % RANKS.back()["name"]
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
	if not missing.is_empty(): return "%s needs %s." % [next_rank["name"],", ".join(missing)]
	colony_level += 1
	changed.emit()
	return "Promoted to %s." % next_rank["name"]

func tracker_text(compact: bool = false) -> String:
	var lines := PackedStringArray()
	var featured := ""
	var highest_priority := -1
	for id in IDS:
		if _rows[id]["claimed"]: continue
		var definition: Dictionary = _definition(id)
		var progress := "Reward ready" if _complete(id) else "%d/%d" % [_rows[id]["progress"],definition["target"]]
		var line := "%s · %s" % [definition["title"],progress]
		if compact:
			var priority := 2 if _complete(id) else int(_rows[id]["progress"] > 0)
			if priority > highest_priority:
				highest_priority = priority
				featured = line
		else:
			lines.append(line)
	return featured if compact else "\n".join(lines)

func summary() -> String:
	var lines := PackedStringArray()
	for id in IDS:
		var definition: Dictionary = _definition(id)
		var category: String = definition["category"]
		if id == DAILY: category += " (Day %d)" % _daily_day
		var state := "%s (%d/%d)" % [definition["objective"],_rows[id]["progress"],definition["target"]]
		if _complete(id):
			state = "Reward claimed" if _rows[id]["claimed"] else "Reward ready: %d %s" % [definition["reward_count"],Resources.display_name(definition["reward_item"])]
		lines.append("%s · %s — %s" % [category,definition["title"],state])
	return "\n".join(lines)

func snapshot() -> Dictionary:
	return {"colony_xp":colony_xp,"colony_level":colony_level,"daily_day":_daily_day,"daily_template":_daily_template,"next_daily_template":_next_daily_template,"rows":_rows.duplicate(true)}

func restore(saved: Variant, day: int, has_completed_survey: bool = false) -> void:
	reset(day)
	# The survey ledger is authoritative, including for worlds saved before this quest.
	_rows[FIRST_SURVEY]["progress"] = int(has_completed_survey)
	if not saved is Dictionary: return
	var rows = saved.get("rows",{})
	if not rows is Dictionary: return
	_restore_row(MAIN,rows.get(MAIN))
	_restore_row(FIRST_HAUL,rows.get(FIRST_HAUL))
	_restore_row(FIRST_FOUNDATIONS,rows.get(FIRST_FOUNDATIONS))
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
	for id in IDS:
		if _rows[id]["claimed"]: receipt_xp += int(_definition(id)["xp"])
	colony_xp = maxi(receipt_xp,_counter(saved.get("colony_xp"),MAX_XP))
	var saved_level := maxi(1,_counter(saved.get("colony_level"),RANKS.size()))
	if _rows[MAIN]["claimed"] and colony_xp >= int(RANKS[saved_level-1]["xp"]):
		colony_level = saved_level
	_roll_daily(day)

func _restore_row(id: String, data: Variant) -> void:
	if not data is Dictionary: return
	_rows[id]["progress"] = _counter(data.get("progress"),int(_definition(id)["target"]))
	_rows[id]["claimed"] = data.get("claimed",false) == true and _complete(id)

func _counter(value: Variant, maximum: int) -> int:
	if not (value is int or value is float) or not is_finite(float(value)):
		return 0
	if float(value) != floor(float(value)) or float(value) < 0.0 or float(value) > maximum:
		return 0
	return int(value)
