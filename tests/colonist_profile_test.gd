extends SceneTree
const Colony = preload("res://colony/colony_simulation.gd")
const Names = preload("res://colony/colonist_names.gd")
const Tools = preload("res://colony/tool_registry.gd")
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
	var ok: bool = profile.selected_index == 0 and profile.name_label.text == colony.colonists[0].display_name
	var defaults := Names.initial_names(0,3)
	ok = ok and Names.POOL.size() == 120 and defaults == Names.initial_names(0,3)
	ok = ok and defaults[0] != defaults[1] and defaults[1] != defaults[2] and defaults[0] != defaults[2]
	ok = ok and profile.name_label.text == defaults[0]
	profile.name_edit.text = "Draft"
	profile.refresh()
	ok = ok and profile.name_edit.text == "Draft"
	profile.suggest_name()
	ok = ok and profile.name_edit.text in Names.POOL and not defaults.has(profile.name_edit.text)
	ok = ok and profile.rename_selected("  Hiraya  ")
	ok = ok and profile.name_label.text == "Hiraya" and colony.colonists[0].display_name == "Hiraya"
	ok = ok and not profile.rename_selected("   ") and not profile.rename_selected("x".repeat(25))
	ok = ok and not profile.rename_selected("bad\nname")
	ok = ok and colony.colonists[0].display_name == "Hiraya"
	ok = ok and profile.needs_bars.size() == 5
	for key in profile.NEEDS:
		var bar: ProgressBar = profile.needs_bars[key]
		ok = ok and bar.max_value == 100.0 and bar.get_theme_stylebox("fill") is StyleBoxTexture
	colony.colonists[0].hunger = 80.0
	colony.colonists[0].health = 42.0
	profile.refresh()
	ok = ok and profile.needs_bars["hunger"].value == 80.0 and profile.needs_values["hunger"].text == "80%"
	ok = ok and profile.needs_bars["health"].value == 42.0
	for i in range(4):
		ok = ok and profile.role_selector.get_item_icon(i) is AtlasTexture
	profile.change_colonist(1)
	ok = ok and profile.selected_index == 1 and profile.name_label.text == defaults[1] and profile.name_edit.text == defaults[1]
	profile.select_role(2)
	ok = ok and colony.colonists[1].job_role == "Hauler" and colony.colonists[0].job_role == "Miner"
	profile.select_role(3)
	ok = ok and colony.colonists[1].job_role == "Builder" and not profile.role_selector.is_item_disabled(3)
	profile.select_tool(Tools.IDS.find(Tools.PICKAXE))
	ok = ok and colony.colonists[1].tool_id == Tools.PICKAXE and profile.tool_selector.selected == Tools.IDS.find(Tools.PICKAXE)
	var world := World.new(123)
	var save_path := "user://voxhaven-profile-test.json"
	ok = ok and Save.save(world,save_path,[],{},{},{},colony.worker_roles())
	ok = ok and Save.restore_worker_roles(save_path) == ["Miner","Builder","Hauler"]
	ok = ok and Save.restore_worker_names(save_path).is_empty()
	ok = ok and Save.save(world,save_path,[],{},{},{},colony.worker_roles(),{},colony.worker_names(),colony.worker_tools())
	var restored := Colony.new()
	restored.initialize(Vector3i(0,50,0),0)
	restored.restore_worker_names(Save.restore_worker_names(save_path))
	restored.restore_worker_tools(Save.restore_worker_tools(save_path))
	ok = ok and restored.worker_tools() == colony.worker_tools()
	restored.restore_worker_tools({"1":999,"2":"invalid","3":0})
	ok = ok and restored.colonists[0].tool_id == Tools.AUTO and restored.colonists[1].tool_id == Tools.AUTO and restored.colonists[2].tool_id == Tools.HANDS
	ok = ok and restored.worker_names() == colony.worker_names() and restored.colonists[0].id == 1
	restored.restore_worker_names({"1":"", "2":123, "3":"x".repeat(25)})
	ok = ok and restored.worker_names() == colony.worker_names()
	DirAccess.remove_absolute(save_path)
	profile.queue_free()
	print("Colonist profile, editable names and job persistence: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
