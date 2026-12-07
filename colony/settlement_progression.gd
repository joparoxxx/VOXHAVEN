extends RefCounted
## Local progression ledger. One survey at a time, finite records, no NPC
## simulation or automatic rewards. All paid mutations are synchronous.
const World = preload("res://world/voxel_world.gd")
const Clock = preload("res://colony/world_clock.gd")
const Resources = preload("res://colony/resource_types.gd")
const Climate = preload("res://colony/climate.gd")
const MAX_SURVEYS := 16
const MAX_DISTANCE := 12
const TRADE_CLAIM := -8001
const RESEARCH_CLAIM := -8002
const TECH := {
	"irrigation":{"item":Resources.PLANKS,"cost":4,"requires":"","label":"Irrigation methods"},
	"workshop":{"item":Resources.DRESSED_STONE,"cost":4,"requires":"irrigation","label":"Workshop methods"}
}
var surveys: Array = []
var mission: Dictionary = {}
var last_survey := "No expedition yet"
var trade_day := 0
var trade_count := 0
var unlocked: Dictionary = {}

func reset() -> void:
	surveys.clear()
	mission.clear()
	last_survey = "No expedition yet"
	trade_day = 0
	trade_count = 0
	unlocked.clear()

func _coord(p: Vector3i) -> Array:
	return [p.x,p.y,p.z]

func _cell(value: Variant) -> Variant:
	if not value is Array or value.size() != 3: return null
	for v in value:
		if not _int(v,-1000000,1000000): return null
	if int(value[1]) <= 0 or int(value[1]) >= World.HEIGHT-1: return null
	return Vector3i(int(value[0]),int(value[1]),int(value[2]))

func _int(value: Variant,low: int,high: int) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and floor(float(value)) == float(value) and float(value) >= low and float(value) <= high

func known(target: Vector3i) -> bool:
	for row in surveys:
		if row["position"] == _coord(target): return true
	return false

func start(worker_id: int,home: Vector3i,target: Vector3i) -> void:
	mission = {"worker":worker_id,"home":_coord(home),"target":_coord(target),"leg":"outbound","paused":false}
	last_survey = "Expedition underway"

func goal() -> Vector3i:
	return _cell(mission["target"] if mission["leg"] == "outbound" else mission["home"])

func finish(world: World,ticks: int) -> bool:
	var target: Vector3i = _cell(mission["target"])
	var biome := world.biome_at(target.x,target.z)
	var discovered := not known(target)
	if discovered:
		if surveys.size() >= MAX_SURVEYS: surveys.pop_front()
		surveys.append({"position":_coord(target),"biome":biome,"surface":world.surface_at(target.x,target.z),"day":int(ticks/Clock.TICKS_PER_DAY)+1})
	mission.clear()
	last_survey = "Returned from survey"
	return discovered

func abort() -> void:
	mission.clear()
	last_survey = "Expedition interrupted; no new survey recorded"

# Merchant offer is a local abstract depot exchange (no physical NPC).
# One completed offer per day; reservations and incoming cargo remain intact.
func trade_issue(logistics,day: int) -> String:
	if surveys.is_empty(): return "Complete a survey to unlock local barter"
	if day <= trade_day: return "Today's merchant offer already used"
	if logistics.available_units(Resources.WOOD) < 4: return "Need 4 unreserved Wood"
	if not logistics.accepts(Resources.DRESSED_STONE): return "Depot filter rejects Dressed Stone"
	if logistics.stored_units()+logistics.incoming_units()-4+2 > logistics.capacity: return "Not enough depot room"
	return ""

func trade(logistics,day: int) -> bool:
	if not trade_issue(logistics,day).is_empty(): return false
	if not logistics.reserve_stock(TRADE_CLAIM,Resources.WOOD,4): return false
	if not logistics.consume_stock(TRADE_CLAIM,Resources.WOOD,4):
		logistics.release_stock(TRADE_CLAIM)
		return false
	logistics.inventory[Resources.DRESSED_STONE] = int(logistics.inventory.get(Resources.DRESSED_STONE,0))+2
	trade_day = day
	trade_count = mini(1000000,trade_count+1)
	return true

func research_issue(logistics,id: String,has_consumer: bool) -> String:
	if not TECH.has(id): return "Unknown technology"
	if unlocked.has(id): return "Already researched"
	if surveys.is_empty(): return "Complete a survey first"
	if not has_consumer: return "Designate the relevant farm or workshop first"
	var def: Dictionary = TECH[id]
	if not str(def["requires"]).is_empty() and not unlocked.has(def["requires"]): return "Prerequisite: "+str(TECH[def["requires"]]["label"])
	if logistics.available_units(int(def["item"])) < int(def["cost"]): return "Insufficient unreserved "+Resources.display_name(int(def["item"]))
	return ""

func research(logistics,id: String,has_consumer: bool) -> bool:
	if not research_issue(logistics,id,has_consumer).is_empty(): return false
	var def: Dictionary = TECH[id]
	if not logistics.reserve_stock(RESEARCH_CLAIM,int(def["item"]),int(def["cost"])): return false
	if not logistics.consume_stock(RESEARCH_CLAIM,int(def["item"]),int(def["cost"])):
		logistics.release_stock(RESEARCH_CLAIM)
		return false
	unlocked[id] = true
	return true

func snapshot() -> Dictionary:
	return {"surveys":surveys.duplicate(true),"mission":mission.duplicate(true),"trade_day":trade_day,"trade_count":trade_count,"unlocked":unlocked.keys(),"last_survey":last_survey}

func restore(saved: Variant,day: int) -> void:
	reset()
	if not saved is Dictionary: return
	var rows = saved.get("surveys",[])
	if rows is Array:
		for row in rows:
			if surveys.size() >= MAX_SURVEYS: break
			if not row is Dictionary: continue
			var cell = _cell(row.get("position",[]))
			if cell == null or known(cell) or not _int(row.get("biome",-1),0,Climate.BIOME_NAMES.size()-1) or not _int(row.get("surface",-1),0,World.HEIGHT-1) or not _int(row.get("day",0),1,day): continue
			surveys.append({"position":_coord(cell),"biome":int(row["biome"]),"surface":int(row["surface"]),"day":int(row["day"])})
	var tech = saved.get("unlocked",[])
	if tech is Array:
		for id in TECH:
			if id in tech and (str(TECH[id]["requires"]).is_empty() or unlocked.has(TECH[id]["requires"])): unlocked[id] = true
	if _int(saved.get("trade_day",0),0,day): trade_day = int(saved.get("trade_day",0))
	if _int(saved.get("trade_count",0),0,1000000): trade_count = int(saved.get("trade_count",0))
	var m = saved.get("mission",{})
	if m is Dictionary and _int(m.get("worker",0),1,1000000) and m.get("leg","") in ["outbound","return"]:
		var home = _cell(m.get("home",[]))
		var target = _cell(m.get("target",[]))
		if home != null and target != null and home != target and absi(home.x-target.x)+absi(home.z-target.z) <= MAX_DISTANCE:
			mission = {"worker":int(m["worker"]),"home":_coord(home),"target":_coord(target),"leg":str(m["leg"]),"paused":true}
			last_survey = "Saved expedition paused; resume to revalidate route"
	elif not surveys.is_empty(): last_survey = "Survey records restored"

func exploration_summary(logistics,day: int) -> String:
	var lines := PackedStringArray(["Known survey sites: %d / %d; other sites unexplored" % [surveys.size(),MAX_SURVEYS],last_survey])
	if not mission.is_empty(): lines.append("Worker %d | %s | %s" % [mission["worker"],mission["leg"],"Resume required" if mission["paused"] else str(goal())])
	for row in surveys:
		lines.append("%s | %s | Surface Y%d | Day %d" % [str(row["position"]),Climate.BIOME_NAMES[int(row["biome"])],row["surface"],row["day"]])
	var issue := trade_issue(logistics,day)
	lines.append("Local barter: 4 Wood → 2 Dressed Stone (one/day). "+("Available" if issue.is_empty() else issue))
	lines.append("Completed exchanges: %d. No physical merchant yet." % trade_count)
	return "\n".join(lines)
