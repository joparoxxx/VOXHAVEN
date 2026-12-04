extends RefCounted
## Developer sandbox only; the world controller locks normal saves before use.
const Colony = preload("res://colony/colony_simulation.gd")
const Colonist = preload("res://colony/colonist_state.gd")
const Names = preload("res://colony/colonist_names.gd")
const Nav = preload("res://colony/navigation.gd")
const World = preload("res://world/voxel_world.gd")
const Resources = preload("res://colony/resource_types.gd")
const MAX_COLONISTS := 16
const ROLES := ["Miner","Woodcutter","Hauler","Builder","Farmer"]
const STOCK_ITEMS := [World.Block.DIRT,World.Block.STONE,Resources.WOOD,World.Block.COPPER,World.Block.SILVER,World.Block.GOLD]

static func available() -> bool:
	return OS.is_debug_build() and not "--world-smoke" in OS.get_cmdline_user_args()

static func add_colonist(colony: Colony, cell: Vector3i, role: String) -> Colonist:
	if not available() or colony.terrain == null or colony.colonists.size() >= MAX_COLONISTS or not role in ROLES:
		return null
	if not Nav.standable(colony.terrain,cell):
		return null
	var next_id := 1
	var used: Array[String] = []
	for worker in colony.colonists:
		if worker.position == cell:
			return null
		next_id = maxi(next_id,worker.id+1)
		used.append(worker.display_name)
	var label := Names.suggestion(used)
	if label.is_empty():
		label = "Debug %d" % next_id
	var worker := Colonist.new(next_id,label,cell)
	worker.job_role = role
	worker.next_decision = colony.elapsed + float(next_id % 3)
	colony.colonists.append(worker)
	colony.mining.workers = colony.colonists
	colony.builder.workers = colony.colonists
	return worker

static func grant_stock(colony: Colony) -> void:
	if not available(): return
	for item in STOCK_ITEMS:
		var old := int(colony.logistics.inventory.get(item,0))
		colony.logistics.inventory[item] = old + mini(100,maxi(0,100000-old))

static func reset_needs(colony: Colony) -> void:
	if not available(): return
	for worker in colony.colonists:
		# Do not revive dead workers; that is a different gameplay rule.
		if worker.health <= 0.0: continue
		worker.health = 100.0
		worker.stamina = 100.0
		worker.hunger = 0.0
		worker.thirst = 0.0
		worker.happiness = 100.0

static func stress_needs(colony: Colony) -> void:
	if not available(): return
	for worker in colony.colonists:
		if worker.health <= 0.0: continue
		worker.hunger = 90.0
		worker.thirst = 90.0
		worker.stamina = 20.0
