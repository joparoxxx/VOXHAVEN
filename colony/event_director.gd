extends RefCounted
## One reversible settlement event at a time. All timing is simulated ticks.
## Deterministic selection uses seed and persisted sequence, never wall time.
const Clock = preload("res://colony/world_clock.gd")
const GRACE := 3*Clock.TICKS_PER_DAY
const COOLDOWN := 2*Clock.TICKS_PER_DAY
const WARNING := 240 # 60 seconds at 1x
const DURATION := 600 # 150 seconds at 1x
const HISTORY_CAP := 12
const EVALUATE_INTERVAL := 40
const DEFINITIONS := {
	"abundant_growth":{"name":"Abundant growing weather","category":"Opportunity","growth":1.15,"water":1.0,"challenge":false,"weight":3,"advice":"Accept to speed existing crops; no free items."},
	"good_collection":{"name":"Favorable water collection","category":"Opportunity","growth":1.0,"water":1.15,"challenge":false,"weight":2,"advice":"Accept and assign Haulers to existing shores."},
	"dry_spell":{"name":"Dry spell","category":"Challenge","growth":0.90,"water":0.90,"challenge":true,"weight":2,"advice":"Stock food/water and maintain irrigated plots."},
	"heavy_rain":{"name":"Heavy rain advisory","category":"Challenge","growth":0.90,"water":1.10,"challenge":true,"weight":1,"advice":"Maintain food reserve; collection stays renewable."}
}
var mode := "calm" # challenges explicitly opt-in, never combat
var state := "idle"
var event_id := ""
var sequence := 0
var deadline := 0
var next_eligible := 0
var acknowledged := false
var history: Array = []

func reset(ticks: int) -> void:
	mode = "calm"
	state = "idle"
	event_id = ""
	sequence = 0
	deadline = 0
	next_eligible = mini(Clock.MAX_TICK,ticks+GRACE)
	acknowledged = false
	history.clear()

func _log(ticks: int,outcome: String) -> void:
	history.append({"id":event_id,"sequence":sequence,"tick":ticks,"outcome":outcome})
	if history.size() > HISTORY_CAP: history.pop_front()

func _finish(ticks: int,outcome: String) -> void:
	_log(ticks,outcome)
	state = "idle"
	event_id = ""
	deadline = 0
	acknowledged = false
	next_eligible = mini(Clock.MAX_TICK,ticks+COOLDOWN)

func toggle_mode(ticks: int) -> void:
	mode = "normal" if mode == "calm" else "calm"
	if mode == "calm" and not event_id.is_empty() and bool(DEFINITIONS[event_id]["challenge"]):
		_finish(ticks,"cancelled by calm mode")

func _choose(seed_value: int,has_farm: bool,has_water: bool,safe: bool,season: int) -> String:
	var candidates: Array[String] = []
	for key in DEFINITIONS:
		var def: Dictionary = DEFINITIONS[key]
		if bool(def["challenge"]) and (mode != "normal" or not safe or not has_farm or not has_water): continue
		if key == "abundant_growth" and not has_farm: continue
		if key == "good_collection" and not has_water: continue
		var weight := int(def["weight"])
		if key == "dry_spell" and season == 1: weight += 1
		for i in weight: candidates.append(key)
	if candidates.is_empty(): return ""
	var index := posmod(posmod(seed_value,10007)*37+posmod(sequence,10007)*53+11,candidates.size())
	return candidates[index]

func evaluate(ticks: int,seed_value: int,living: int,has_farm: bool,has_water: bool,safe: bool,season: int) -> void:
	if ticks >= Clock.MAX_TICK: return
	if state != "idle":
		var def: Dictionary = DEFINITIONS[event_id]
		if bool(def["challenge"]) and (not safe or not has_farm or not has_water or living <= 0):
			_finish(ticks,"resolved early: colony safety")
			return
		if ticks < deadline: return
		match state:
			"forecast":
				state = "active" if bool(def["challenge"]) else "offered"
				deadline = mini(Clock.MAX_TICK,ticks+DURATION)
				acknowledged = false
				_log(ticks,state)
			"offered": _finish(ticks,"offer expired")
			"active": _finish(ticks,"resolved")
		return
	if ticks < next_eligible or living <= 0: return
	var chosen := _choose(seed_value,has_farm,has_water,safe,season)
	if chosen.is_empty(): return
	sequence = mini(sequence+1,Clock.MAX_TICK)
	event_id = chosen
	state = "forecast"
	deadline = mini(Clock.MAX_TICK,ticks+WARNING)
	acknowledged = false
	_log(ticks,"forecast")

func respond(ticks: int,accept: bool) -> bool:
	if state != "offered" or ticks >= deadline: return false
	if accept:
		state = "active"
		deadline = mini(Clock.MAX_TICK,ticks+DURATION)
		acknowledged = false
		_log(ticks,"accepted")
	else:
		_finish(ticks,"declined")
	return true

func acknowledge() -> bool:
	if state == "idle" or acknowledged: return false
	acknowledged = true
	return true

func multiplier(key: String) -> float:
	if state != "active": return 1.0
	return float(DEFINITIONS[event_id].get(key,1.0))

func notice() -> String:
	if state == "idle" or acknowledged: return ""
	return str(DEFINITIONS[event_id]["name"])+" — "+state.capitalize()

func summary(ticks: int) -> String:
	var lines := PackedStringArray(["Events: %s (nonlethal) | Combat: disabled" % mode.capitalize()])
	if state == "idle":
		lines.append("No active event. Eligibility in %.0fs (simulation time)." % (maxi(0,next_eligible-ticks)*0.25))
	else:
		var def: Dictionary = DEFINITIONS[event_id]
		lines.append("%s · %s | %.0fs remaining" % [def["name"],state.capitalize(),maxi(0,deadline-ticks)*0.25])
		lines.append("Growth %.0f%% | Collection %.0f%% while active. %s" % [float(def["growth"])*100.0,float(def["water"])*100.0,def["advice"]])
		if state == "offered": lines.append("Accept or decline in Events & alerts.")
	lines.append("Recent event history:")
	for i in range(history.size()-1,-1,-1):
		var row: Dictionary = history[i]
		lines.append("Day %d · %s — %s" % [int(int(row["tick"])/Clock.TICKS_PER_DAY)+1,DEFINITIONS[row["id"]]["name"],row["outcome"]])
	return "\n".join(lines)

func snapshot() -> Dictionary:
	return {"mode":mode,"state":state,"id":event_id,"sequence":sequence,"deadline":deadline,"next":next_eligible,"ack":acknowledged,"history":history.duplicate(true)}

func _valid_int(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and floor(float(value)) == float(value) and float(value) >= 0 and float(value) <= Clock.MAX_TICK

func restore(saved: Variant,ticks: int) -> void:
	reset(ticks)
	if not saved is Dictionary: return
	if saved.get("mode","calm") in ["calm","normal"]: mode = str(saved.get("mode","calm"))
	var saved_state = saved.get("state","idle")
	var saved_id = saved.get("id","")
	if not saved_state in ["idle","forecast","offered","active"]: return
	if not _valid_int(saved.get("sequence",-1)) or not _valid_int(saved.get("next",-1)) or not _valid_int(saved.get("deadline",-1)): return
	if saved_state != "idle":
		if not saved_id is String or not DEFINITIONS.has(saved_id): return
		if int(saved["deadline"]) < ticks or int(saved["deadline"]) > ticks+DURATION: return
		if bool(DEFINITIONS[saved_id]["challenge"]) and (mode != "normal" or saved_state == "offered"): return
		state = str(saved_state)
		event_id = str(saved_id)
		deadline = int(saved["deadline"])
		acknowledged = saved.get("ack",false) == true
	sequence = int(saved["sequence"])
	next_eligible = int(saved["next"])
	var rows = saved.get("history",[])
	if not rows is Array: return
	for i in range(maxi(0,rows.size()-HISTORY_CAP),rows.size()):
		var row = rows[i]
		if not row is Dictionary or not row.get("id") is String or not DEFINITIONS.has(row["id"]): continue
		if not _valid_int(row.get("tick",-1)) or not _valid_int(row.get("sequence",-1)) or int(row["tick"]) > ticks: continue
		var outcome = row.get("outcome","")
		if not outcome in ["forecast","offered","active","accepted","declined","offer expired","resolved","resolved early: colony safety","cancelled by calm mode"]: continue
		history.append({"id":row["id"],"sequence":int(row["sequence"]),"tick":int(row["tick"]),"outcome":outcome})
