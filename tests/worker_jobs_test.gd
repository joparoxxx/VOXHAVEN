extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Decor = preload("res://world/terrain_decor.gd")
const Nav = preload("res://colony/navigation.gd")
const Save = preload("res://world/world_save.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void:
		super(42)
	func block_at(p: Vector3i) -> int:
		return int(edits.get(p, Block.AIR))

var failures := 0
func _initialize() -> void:
	var world := FlatWorld.new()
	for x in range(-4,5):
		for z in range(-4,5):
			world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var ore := Vector3i(2,49,0)
	world.set_block(ore,World.Block.COPPER)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.set_role(1,"Miner")
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	for tick in 100:
		colony.advance(Colony.STEP)
		if world.block_at(ore) == World.Block.AIR:
			break
	_check(world.block_at(ore) == World.Block.AIR and colony.mining.drops.has(ore),"miner discovers and mines reachable ore")
	var stone := Vector3i(3,49,0)
	_check(colony.mining.designate(stone),"ordinary terrain can be designated")
	for tick in 100:
		colony.advance(Colony.STEP)
		if world.block_at(stone) == World.Block.AIR: break
	_check(world.block_at(stone) == World.Block.AIR,"miner completes a visible marked ordinary block")
	var forest := World.new(123)
	var tree := Vector3i.ZERO
	var stand := Vector3i.ZERO
	var found := false
	for cz in range(-4,5):
		if found: break
		for cx in range(-4,5):
			if found: break
			for p in Decor.tree_positions(forest,Vector2i(cx,cz)):
				for d in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
					if Nav.standable(forest,p+d):
						tree = p
						stand = p+d
						found = true
						break
				if found: break
	_check(found,"forest fixture found")
	if found:
		var timber := Colony.new()
		timber.initialize(stand)
		timber.terrain = forest
		timber.set_role(1,"Woodcutter")
		timber.colonists[1].health = 0.0
		timber.colonists[2].health = 0.0
		for tick in 100:
			timber.advance(Colony.STEP)
			if timber.woodcut.harvested.has(tree): break
		_check(timber.woodcut.harvested.has(tree),"timber discovers and cuts a reachable tree")
	_check(colony.set_role(1,"Builder"),"builder can be assigned")
	world.set_block(stone,World.Block.STONE)
	_check(colony.mining.designate(stone),"ordinary terrain can still be designated for a Builder")
	_check(colony.mining.reserve(colony.colonists[0]),"builder can reserve marked ordinary terrain")
	colony.mining.release(colony.colonists[0].id)
	colony.set_role(2,"Woodcutter")
	colony.set_role(3,"Hauler")
	var save_path := "user://vox-worker-jobs-test.json"
	_check(Save.save(world,save_path,[],{},{},{},colony.worker_roles()),"roles save")
	_check(Save.restore_worker_roles(save_path).has("Builder"),"builder role restores")
	DirAccess.remove_absolute(save_path)
	_test_medic()
	print("Worker roles and autonomous discovery: ","PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _test_medic() -> void:
	var world := FlatWorld.new()
	for x in range(-2,7):
		for z in range(-2,3):
			world.set_block(Vector3i(x,49,z),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	var medic := colony.colonists[0]
	var patient := colony.colonists[1]
	patient.position = Vector3i(4,50,0)
	patient.health = 55.0
	colony.colonists[2].health = 0.0
	_check(colony.set_role(medic.id,"Medic") and colony.set_role(patient.id,"Shield Guard"),"medic can be assigned")
	colony.advance(Colony.STEP)
	_check(colony.quests.state(colony.quests.EMERGENCY) == "ACTIVE","First Aid activates when a real patient is reserved")
	_check(colony.active_job_count(medic.id) == 1 and not medic.route.is_empty(),"medic reserves a patient and approaches")
	for tick in 80:
		if patient.health > 55.0:
			break
		colony.advance(Colony.STEP)
	_check(colony.quests.state(colony.quests.EMERGENCY) == "COMPLETED","only a completed treatment earns First Aid")
	_check(patient.health == 75.0 and medic.stamina < 95.0,"medic treats a living patient and spends stamina")
	_check(colony.active_job_count(medic.id) == 0,"completed treatment releases its reservation")
	var path := "user://vox-medic-role-test.json"
	_check(Save.save(world,path,[],{},{},{},colony.worker_roles()),"medic role save")
	_check(Save.restore_worker_roles(path).has("Medic"),"medic role restores")
	DirAccess.remove_absolute(path)
	for tick in 8:
		colony.advance(Colony.STEP)
		if colony.active_job_count(medic.id) == 1:
			break
	_check(colony.active_job_count(medic.id) == 1,"medic reserves next treatment")
	patient.position = Vector3i(6,50,0)
	colony.advance(Colony.STEP)
	_check(colony.active_job_count(medic.id) == 0 and patient.health == 75.0,"treatment cancels if the patient leaves")
	for tick in 12:
		colony.advance(Colony.STEP)
		if colony.active_job_count(medic.id) == 1:
			break
	_check(colony.active_job_count(medic.id) == 1 and colony.set_role(medic.id,"Builder") and colony.active_job_count(medic.id) == 0,"role change releases treatment")
	_check(colony.colonists[2].health == 0.0,"medic does not revive dead colonists")
