extends RefCounted
## One explicit stock objective, deterministic planning on existing tree jobs.
## No role reassignment, direct resource grants, external provider or arbitrary execution.
const Parser = preload("res://ai/offline_command_parser.gd")
const Resources = preload("res://colony/resource_types.gd")
const Decor = preload("res://world/terrain_decor.gd")
const Nav = preload("res://colony/navigation.gd")
const Woodcut = preload("res://colony/woodcut_jobs.gd")
const Clock = preload("res://colony/world_clock.gd")
const OFFSETS := [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(1,1)]
const PLAN_INTERVAL := 40
const QUEUE_LIMIT := 4
const HELP := "Try: Mag-ipon ng 100 wood | gather 20 kahoy | status | dagdagan mo pa ng dalawa | pause | resume | cancel. Other actions are not supported yet."
var id := 0
var target := 0
var state := "idle"
var reason := ""
var scan_cursor := 0
var last_tick := -1

func reset() -> void:
	id = 0
	target = 0
	state = "idle"
	reason = ""
	scan_cursor = 0
	last_tick = -1

func status(colony) -> String:
	var stock: int = colony.logistics.available_units(Resources.WOOD)
	var title := "Main depot: %d available Wood" % stock
	if state == "idle": return title+" | No objective"
	return title+" | #%d %s: %d/%d Wood | %s" % [id,state.capitalize(),mini(stock,target),target,reason]

func preview(intent: Dictionary,colony) -> String:
	if not Parser.valid(intent): return "Unsupported command. "+HELP
	var action: String = intent["action"]
	if action == "help": return HELP
	if action == "status": return status(colony)
	if action == "gather_wood":
		if state in ["active","paused"]: return "Cancel the current objective or increase its target first."
		return "Confirm stock target: %d available Wood. Create ordinary nearby tree orders; existing workers haul drops. No role changes. Accepted jobs remain on cancel." % int(intent["count"])
	if action == "increase_wood":
		if state not in ["active","paused","complete"]: return "No previous Wood objective to increase."
		if target+int(intent["count"]) > Parser.MAX_TARGET: return "Target limit: 1000 Wood"
		return "Confirm new Wood stock target: %d (was %d)." % [target+int(intent["count"]),target]
	return "Confirm "+action+" objective. Accepted jobs and cargo remain intact."

func execute(intent: Dictionary,colony) -> String:
	if not Parser.valid(intent): return "Rejected: unsupported or malformed command."
	match intent["action"]:
		"status": return status(colony)
		"help": return HELP
		"gather_wood":
			if state in ["active","paused"]: return "An objective is already active. Cancel or increase it."
			id = mini(1000000,id+1)
			target = int(intent["count"])
			state = "active"
		"increase_wood":
			if state not in ["active","paused","complete"] or target+int(intent["count"]) > Parser.MAX_TARGET: return "Cannot increase this objective."
			target += int(intent["count"])
			if state == "complete": state = "active"
		"pause":
			if state != "active": return "No active objective."
			state = "paused"
			reason = "Planning paused; accepted orders continue."
			return status(colony)
		"resume":
			if state != "paused": return "No paused objective."
			state = "active"
		"cancel":
			if state not in ["active","paused"]: return "No active objective to cancel."
			state = "cancelled"
			reason = "No new orders; accepted orders and cargo retained."
			return status(colony)
	reason = "Waiting for next planning interval"
	if colony.logistics.available_units(Resources.WOOD) >= target:
		state = "complete"
		reason = "Available stock target reached"
	return status(colony)

func tick(colony) -> void:
	var ticks: int = colony.clock.ticks
	if state != "active" or colony.terrain == null or ticks == last_tick or ticks % PLAN_INTERVAL != 0: return
	last_tick = ticks
	var logistics = colony.logistics
	var available: int = logistics.available_units(Resources.WOOD)
	if available >= target:
		state = "complete"
		reason = "Available stock target reached"
		return
	if not logistics.accepts(Resources.WOOD):
		reason = "Main depot filter rejects Wood"
		return
	if logistics.free_units() < Woodcut.WOOD_YIELD:
		reason = "Main depot needs free storage capacity"
		return
	var cutters := []
	var hauler := false
	for c in colony.colonists:
		if c.health <= 0.0: continue
		if c.job_role in ["Hauler","Generalist"]: hauler = true
		if c.job_role in ["Woodcutter","Generalist"] and c.can_work("chop") and c.stamina >= 25.0: cutters.append(c)
	if cutters.is_empty():
		reason = "Assign a healthy Timber worker with an axe"
		return
	if not hauler:
		reason = "Assign a Hauler to deliver Wood"
		return
	var pending: int = colony.woodcut.designations.size()
	# Include physical ground/cargo/satellite wood; do not promise these are
	# already available at main. Prevent over-issuing tree orders.
	var supply: int = logistics.supply_units(Resources.WOOD)
	if supply+pending*Woodcut.WOOD_YIELD >= target or pending >= QUEUE_LIMIT:
		reason = "Waiting for existing Wood, tree orders or transfers"
		return
	var world = colony.terrain
	var key: Vector2i = world.chunk_of(logistics.depot)+OFFSETS[scan_cursor%OFFSETS.size()]
	scan_cursor = (scan_cursor+1)%(OFFSETS.size()*16)
	var trees := Decor.tree_positions(world,key,colony.woodcut.harvested)
	if trees.is_empty():
		reason = "Scanning nearby forest; no tree in this chunk"
		return
	var start := int(scan_cursor/OFFSETS.size())%trees.size()
	# At most four route searches per 10 simulation seconds.
	var probes := 0
	for i in mini(4,trees.size()):
		var p: Vector3i = trees[(start+i)%trees.size()]
		if colony.woodcut.designations.has(p): continue
		if colony.mining.designations.has(p+Vector3i.DOWN) or colony.dig.columns.has(Vector2i(p.x,p.z)): continue
		for cutter in cutters:
			if not cutter.allows_work_at(p) or not cutter.can_retry_work("chop",p,world.edit_revision): continue
			for direction in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
				if probes >= 4: break
				var stand: Vector3i = p+direction
				if not Nav.standable(world,stand): continue
				probes += 1
				if cutter.position != stand and Nav.route(world,cutter.position,stand).is_empty(): continue
				if colony.woodcut.designate(p):
					reason = "Queued tree at "+str(p)+"; waiting for real harvesting and delivery"
					return
			if probes >= 4: break
		if probes >= 4: break
	reason = "Searching nearby trees within worker zones and safe routes"

func snapshot() -> Dictionary:
	return {"v":1,"id":id,"target":target,"state":state,"cursor":scan_cursor}

func restore(saved: Variant) -> void:
	reset()
	if not saved is Dictionary or saved.get("v") != 1: return
	var wanted = saved.get("target",0)
	var number = saved.get("id",0)
	var restored_state = saved.get("state","idle")
	if not (wanted is int or wanted is float) or not is_finite(float(wanted)) or floor(float(wanted)) != float(wanted) or wanted < 1 or wanted > Parser.MAX_TARGET: return
	if not (number is int or number is float) or not is_finite(float(number)) or floor(float(number)) != float(number) or number < 1 or number > 1000000: return
	if restored_state not in ["active","paused","complete","cancelled"]: return
	id = int(number)
	target = int(wanted)
	state = str(restored_state)
	var cursor = saved.get("cursor",0)
	if (cursor is int or cursor is float) and is_finite(float(cursor)) and cursor >= 0 and cursor < OFFSETS.size()*16: scan_cursor = int(cursor)
	reason = "Restored; checking actual stock and existing jobs"
