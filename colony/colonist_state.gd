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
var activity := "Idle"
var resting := false
var next_decision := 0.0

func can_work(work: String) -> bool:
	return Tools.allows(tool_id,work)

func tool_duration(work: String, base: float) -> float:
	return base*Tools.duration_multiplier(tool_id,work)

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
	hunger = minf(100.0,hunger+seconds*Balance.HUNGER_PER_SECOND)
	thirst = minf(100.0,thirst+seconds*Balance.THIRST_PER_SECOND)
	if not recovery_grace and (hunger >= 100.0 or thirst >= 100.0):
		health = maxf(0.0,health-seconds*0.25)
	happiness = clampf(happiness-seconds*0.02 if hunger > Balance.WARNING or thirst > Balance.WARNING else happiness,0.0,100.0)
