extends SceneTree
const Colony = preload("res://colony/colony_simulation.gd")
const World = preload("res://world/voxel_world.gd")
const Save = preload("res://world/world_save.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var path := "res://world/colonist_profile.gd"
	if not FileAccess.file_exists(path):
		printerr("FAIL: colonist profile is missing")
		quit(1)
		return
	var profile = load(path).new()
	get_root().add_child(profile)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.set_role(1,"Miner")
	colony.set_role(2,"Woodcutter")
	colony.set_role(3,"Hauler")
	profile.bind_colony(colony,0)
	var ok: bool = profile.selected_index == 0 and profile.name_label.text.contains("Colonist 1")
	profile.change_colonist(1)
	ok = ok and profile.selected_index == 1 and profile.name_label.text.contains("Colonist 2")
	profile.select_role(2)
	ok = ok and colony.colonists[1].job_role == "Hauler" and colony.colonists[0].job_role == "Miner"
	profile.select_role(3)
	ok = ok and colony.colonists[1].job_role == "Builder" and not profile.role_selector.is_item_disabled(3)
	var world := World.new(123)
	var save_path := "user://voxhaven-profile-test.json"
	ok = ok and Save.save(world,save_path,[],{},{},{},colony.worker_roles())
	ok = ok and Save.restore_worker_roles(save_path) == ["Miner","Builder","Hauler"]
	DirAccess.remove_absolute(save_path)
	profile.queue_free()
	print("Colonist profile and job persistence: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
