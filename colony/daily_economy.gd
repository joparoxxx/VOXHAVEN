extends RefCounted
## Bounded current and previous day committed material flow.
## No transactions for reservations, hauling, cancellation, or restored escrow.
const Resources = preload("res://colony/resource_types.gd")
const MAX_COUNT := 1000000
var day := 1
var partial := true
var today := {}
var previous := {}
var previous_day := 0
var previous_complete := false

func reset(current_day: int) -> void:
	day = current_day
	partial = true
	today.clear()
	previous.clear()
	previous_day = 0
	previous_complete = false

func roll(current_day: int) -> void:
	if current_day == day: return
	if current_day == day+1:
		previous = today.duplicate(true)
		previous_day = day
		previous_complete = not partial
	else:
		previous.clear()
		previous_day = 0
		previous_complete = false
	today.clear()
	day = current_day
	partial = false

func record(current_day: int,item: int,amount: int,produced: bool) -> void:
	if not Resources.is_valid(item) or amount <= 0: return
	roll(current_day)
	var row: Dictionary = today.get(str(item),{"produced":0,"consumed":0})
	var key := "produced" if produced else "consumed"
	row[key] = mini(MAX_COUNT,int(row[key])+mini(amount,MAX_COUNT))
	today[str(item)] = row

func count(item: int,produced: bool,last_day: bool = false) -> int:
	var rows := previous if last_day else today
	return int(rows.get(str(item),{}).get("produced" if produced else "consumed",0))

func snapshot() -> Dictionary:
	return {"day":day,"partial":partial,"today":today.duplicate(true),"previous":previous.duplicate(true),"previous_day":previous_day,"previous_complete":previous_complete}

func _integer(value: Variant,low: int,high: int) -> int:
	if not (value is int or value is float) or not is_finite(float(value)) or floor(float(value)) != float(value): return low
	return int(clampf(float(value),float(low),float(high)))

func _rows(value: Variant) -> Dictionary:
	var rows := {}
	if not value is Dictionary: return rows
	for item in Resources.ITEMS:
		var row = value.get(str(item),{})
		if not row is Dictionary: continue
		var produced := _integer(row.get("produced",0),0,MAX_COUNT)
		var consumed := _integer(row.get("consumed",0),0,MAX_COUNT)
		if produced > 0 or consumed > 0: rows[str(item)] = {"produced":produced,"consumed":consumed}
	return rows

func restore(value: Variant,current_day: int) -> void:
	reset(current_day)
	if not value is Dictionary or _integer(value.get("day",0),0,1000001) != current_day: return
	today = _rows(value.get("today",{}))
	partial = value.get("partial",true) != false
	if _integer(value.get("previous_day",0),0,1000001) == current_day-1 and current_day > 1:
		previous_day = current_day-1
		previous = _rows(value.get("previous",{}))
		previous_complete = value.get("previous_complete",false) == true

func summary() -> String:
	var lines := PackedStringArray(["Day %d committed flows%s (produced / consumed)" % [day," · partial" if partial else ""]])
	for item in Resources.ITEMS:
		var a := count(item,true)
		var b := count(item,false)
		var c := count(item,true,true)
		var d := count(item,false,true)
		if a+b+c+d == 0: continue
		lines.append("%s: %d / %d | previous %d / %d" % [Resources.display_name(item),a,b,c,d])
	lines.append("Previous day: %s. Gather/harvest/reclaim, recipes, building and meals/drinks tracked; hauling and reservations excluded. Equipment/utility spending not yet tracked." % ("complete" if previous_complete else "no complete record"))
	return "\n".join(lines)
