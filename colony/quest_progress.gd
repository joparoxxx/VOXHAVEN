extends RefCounted
## Starter quest definitions. Count only committed job events from the simulation.
const Resources = preload("res://colony/resource_types.gd")
const World = preload("res://world/voxel_world.gd")
const MAIN := "first_timber"
const DAILY := "daily_stone"
const DEFINITIONS := {
	MAIN: {"title":"First Timber","objective":"Harvest Wood from trees","event":"chop","item":Resources.WOOD,"target":3,"reward_item":Resources.PLANKS,"reward_count":2},
	DAILY: {"title":"Stone Supply","objective":"Mine Stone blocks","event":"mine","item":World.Block.STONE,"target":3,"reward_item":Resources.WOOD,"reward_count":2},
}
const IDS := [MAIN,DAILY]
signal changed

var _rows: Dictionary = {}
var _daily_day := 1

func reset(day: int) -> void:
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
		advance_day(day)
		changed.emit()
		return "%s reward claimed: %d %s" % [definition["title"],count,Resources.display_name(item)]
	return "No mission reward to claim."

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
	return {"daily_day":_daily_day,"rows":_rows.duplicate(true)}

func restore(saved: Variant, day: int) -> void:
	reset(day)
	if not saved is Dictionary: return
	var rows = saved.get("rows",{})
	if not rows is Dictionary: return
	_restore_row(MAIN,rows.get(MAIN))
	var saved_day := _counter(saved.get("daily_day"),day)
	if saved_day <= 0: return
	_daily_day = saved_day
	_restore_row(DAILY,rows.get(DAILY))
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
