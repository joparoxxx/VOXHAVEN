extends RefCounted
## Starter quest definitions. Count only committed job events from the simulation.
const Resources = preload("res://colony/resource_types.gd")
const World = preload("res://world/voxel_world.gd")
const MAIN := "first_timber"
const DAILY := "daily_stone"
const DEFINITIONS := {
	MAIN: {"title":"First Timber","objective":"Harvest Wood from trees","event":"chop","item":Resources.WOOD,"target":3,"reward_item":Resources.PLANKS,"reward_count":2,"xp":20},
	DAILY: {"title":"Stone Supply","objective":"Mine Stone blocks","event":"mine","item":World.Block.STONE,"target":3,"reward_item":Resources.WOOD,"reward_count":2,"xp":5},
}
const IDS := [MAIN,DAILY]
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

func reset(day: int) -> void:
	colony_xp = 0
	colony_level = 1
	_daily_day = day
	_rows = {MAIN: _new_row(),DAILY: _new_row()}

func _new_row() -> Dictionary:
	return {"progress":0,"claimed":false}

func advance_day(day: int) -> void:
	if day <= _daily_day: return
	if _complete(DAILY) and not _rows[DAILY]["claimed"]:
		return
	_daily_day = day
	_rows[DAILY] = _new_row()
	changed.emit()

func record(event: String, item: int, amount: int) -> void:
	if amount <= 0: return
	for id in IDS:
		var definition: Dictionary = DEFINITIONS[id]
		if definition["event"] == event and definition["item"] == item and not _complete(id):
			_rows[id]["progress"] = mini(int(definition["target"]),int(_rows[id]["progress"])+amount)
			changed.emit()

func _complete(id: String) -> bool:
	return int(_rows[id]["progress"]) == int(DEFINITIONS[id]["target"])

func claim_next(logistics, day: int) -> String:
	for id in IDS:
		if not _complete(id) or _rows[id]["claimed"]: continue
		var definition: Dictionary = DEFINITIONS[id]
		var count: int = definition["reward_count"]
		if logistics.free_units() < count: return "Make room in the main stockpile for the mission reward."
		var item: int = definition["reward_item"]
		logistics.inventory[item] = int(logistics.inventory.get(item,0))+count
		_rows[id]["claimed"] = true
		colony_xp = mini(MAX_XP,colony_xp+int(definition["xp"]))
		advance_day(day)
		changed.emit()
		return "%s reward claimed: %d %s + %d Colony XP" % [definition["title"],count,Resources.display_name(item),definition["xp"]]
	return "No mission reward to claim."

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

func tracker_text() -> String:
	var lines := PackedStringArray()
	for id in IDS:
		if _rows[id]["claimed"]: continue
		var definition: Dictionary = DEFINITIONS[id]
		var progress := "Reward ready" if _complete(id) else "%d/%d" % [_rows[id]["progress"],definition["target"]]
		lines.append("%s · %s" % [definition["title"],progress])
	return "\n".join(lines)

func summary() -> String:
	var lines := PackedStringArray()
	for id in IDS:
		var definition: Dictionary = DEFINITIONS[id]
		var category := "Main" if id == MAIN else "Daily (Day %d)" % _daily_day
		var state := "%s (%d/%d)" % [definition["objective"],_rows[id]["progress"],definition["target"]]
		if _complete(id):
			state = "Reward claimed" if _rows[id]["claimed"] else "Reward ready: %d %s" % [definition["reward_count"],Resources.display_name(definition["reward_item"])]
		lines.append("%s · %s — %s" % [category,definition["title"],state])
	return "\n".join(lines)

func snapshot() -> Dictionary:
	return {"colony_xp":colony_xp,"colony_level":colony_level,"daily_day":_daily_day,"rows":_rows.duplicate(true)}

func restore(saved: Variant, day: int) -> void:
	reset(day)
	if not saved is Dictionary: return
	var rows = saved.get("rows",{})
	if not rows is Dictionary: return
	_restore_row(MAIN,rows.get(MAIN))
	var saved_day := _counter(saved.get("daily_day"),day)
	if saved_day > 0:
		_daily_day = saved_day
		_restore_row(DAILY,rows.get(DAILY))
	# Old saves can prove only the reward receipts still present.
	var receipt_xp := 0
	for id in IDS:
		if _rows[id]["claimed"]: receipt_xp += int(DEFINITIONS[id]["xp"])
	colony_xp = maxi(receipt_xp,_counter(saved.get("colony_xp"),MAX_XP))
	var saved_level := maxi(1,_counter(saved.get("colony_level"),RANKS.size()))
	if _rows[MAIN]["claimed"] and colony_xp >= int(RANKS[saved_level-1]["xp"]):
		colony_level = saved_level
	advance_day(day)

func _restore_row(id: String, data: Variant) -> void:
	if not data is Dictionary: return
	_rows[id]["progress"] = _counter(data.get("progress"),int(DEFINITIONS[id]["target"]))
	_rows[id]["claimed"] = data.get("claimed",false) == true and _complete(id)

func _counter(value: Variant, maximum: int) -> int:
	if not (value is int or value is float) or not is_finite(float(value)):
		return 0
	if float(value) != floor(float(value)) or float(value) < 0.0 or float(value) > maximum:
		return 0
	return int(value)
