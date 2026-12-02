extends RefCounted
const Tools = preload("res://colony/tool_registry.gd")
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
# Backpack rank is independent of the worker's primary tool and occupation.
const BAG_BASE_CAPACITY := 16
const BAG_MAX_RANK := 10
const BAG_RANK_COST_WOOD := 2
var bag_rank := 0

var activity := "Idle"
var resting := false
var next_decision := 0.0
const MAX_WORK_RADIUS := 32
var work_zone_center := Vector2i.ZERO
var work_zone_radius := 0 # zero = unrestricted; X/Z square, not movement barrier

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
	return {"zone":[work_zone_center.x,work_zone_center.y,work_zone_radius]}

func restore_work_settings(data: Dictionary) -> void:
	set_work_zone(Vector2i.ZERO,0)
	var row = data.get("zone",[])
	if not row is Array or row.size() != 3: return
	for value in row:
		if not (value is int or value is float) or not is_finite(float(value)) or float(value) != floor(float(value)) or absf(float(value)) > 1000000.0: return
	if int(row[2]) < 0 or int(row[2]) > MAX_WORK_RADIUS: return
	set_work_zone(Vector2i(int(row[0]),int(row[1])),int(row[2]))


func hauling_capacity() -> int:
	return BAG_BASE_CAPACITY + 2 * bag_rank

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

func wear_multiplier() -> float:
	return Tools.WORN_WOOD_MULTIPLIER if Tools.is_wood(effective_tool()) and wood_remaining == 0 else 1.0

func tool_duration(work: String, base: float) -> float:
	return base*Tools.duration_multiplier(effective_tool(),work)*wear_multiplier()

# Only successful completed work calls this. Worn wood remains a slower
# emergency tool; paid equipment breaks into the worker's wood fallback.
func wear_tool() -> void:
	var tool := effective_tool()
	if Tools.is_wood(tool):
		wood_remaining = maxi(0,wood_remaining-1)
	elif Tools.material(tool) != 0:
		paid_remaining = maxi(0,paid_remaining-1)
		if paid_remaining == 0:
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
