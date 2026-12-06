extends SceneTree
const Colony = preload("res://colony/colony_simulation.gd")
const Names = preload("res://colony/colonist_names.gd")
const Tools = preload("res://colony/tool_registry.gd")
const World = preload("res://world/voxel_world.gd")
const Save = preload("res://world/world_save.gd")
const Resources = preload("res://colony/resource_types.gd")
const Defenders = preload("res://colony/defender_loadout.gd")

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
	# Keep the 4.5-compatible literal aligned with the canonical role list and dropdown order.
	var expected_roles: Array = ["Miner","Woodcutter","Hauler","Builder","Farmer"] + Defenders.ROLES + ["Medic"]
	ok = ok and profile.ROLE_IDS == expected_roles and profile.role_selector.item_count == expected_roles.size()
	for i in range(expected_roles.size()):
		var label: String = "Timber (Woodcutter)" if i == 1 else expected_roles[i]
		ok = ok and profile.role_selector.get_item_text(i) == label
	colony.enable_colonist_progression()
	colony.colonists[0].award_work("Mining",10)
	profile.refresh()
	ok = ok and profile.mastery_label.text.contains("Mining  Lv 1") and profile.mastery_label.text.contains("10/50 XP") and profile.attributes_label.text.contains("Strength")
	profile.maintenance_toggle.button_pressed = false
	ok = ok and not colony.colonists[0].auto_maintain
	var located := []
	profile.locate_requested.connect(func(index: int): located.append(index))
	profile.locate_button.pressed.emit()
	ok = ok and located == [0] and profile.status_label.text.contains("Position:")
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
	# Paid upgrade: unreserved stock only, no repeat charge, restore without
	# charging, and exact reclaim on tool or role switch.
	profile.bind_colony(colony,0)
	var copper := Tools.IDS.find(Tools.COPPER_PICKAXE)
	ok = ok and profile.tool_selector.is_item_disabled(copper)
	ok = ok and not colony.set_tool(1,Tools.COPPER_PICKAXE)
	colony.logistics.inventory[Resources.COPPER_INGOT] = 2
	ok = ok and colony.logistics.reserve_stock(99,Resources.COPPER_INGOT,1)
	ok = ok and not colony.set_tool(1,Tools.COPPER_PICKAXE)
	colony.logistics.release_stock(99)
	profile.refresh()
	ok = ok and not profile.tool_selector.is_item_disabled(copper)
	profile.select_tool(copper)
	ok = ok and colony.colonists[0].tool_id == Tools.COPPER_PICKAXE and colony.logistics.available_units(Resources.COPPER_INGOT) == 0
	ok = ok and colony.set_tool(1,Tools.COPPER_PICKAXE) and colony.logistics.available_units(Resources.COPPER_INGOT) == 0
	ok = ok and Tools.allows(Tools.COPPER_PICKAXE,"ore") and not Tools.allows(Tools.COPPER_PICKAXE,"build")
	ok = ok and is_equal_approx(Tools.mining_duration(Tools.COPPER_PICKAXE,World.Block.GOLD,1.0),Tools.mining_duration(Tools.PICKAXE,World.Block.GOLD,1.0)*0.75)
	ok = ok and Save.save(world,save_path,[],colony.logistics.snapshot(),{},{},colony.worker_roles(),{},colony.worker_names(),colony.worker_tools())
	var copper_copy := Colony.new()
	copper_copy.initialize(Vector3i(0,50,0))
	copper_copy.logistics.restore(Save.restore_logistics(save_path))
	copper_copy.restore_worker_tools(Save.restore_worker_tools(save_path))
	ok = ok and copper_copy.colonists[0].tool_id == Tools.COPPER_PICKAXE and copper_copy.logistics.available_units(Resources.COPPER_INGOT) == 0
	ok = ok and copper_copy.set_tool(1,Tools.AUTO) and copper_copy.logistics.available_units(Resources.COPPER_INGOT) == 2
	ok = ok and colony.set_role(1,"Builder") and colony.colonists[0].tool_id == Tools.AUTO and colony.logistics.available_units(Resources.COPPER_INGOT) == 2
	# All copper variants use the same paid material; exchange cannot
	# duplicate or consume an unrelated stock reservation.
	ok = ok and colony.set_tool(1,Tools.COPPER_AXE)
	ok = ok and colony.logistics.available_units(Resources.COPPER_INGOT) == 0
	profile.refresh()
	var mallet := Tools.IDS.find(Tools.COPPER_MALLET)
	ok = ok and not profile.tool_selector.is_item_disabled(mallet)
	profile.select_tool(mallet)
	ok = ok and colony.colonists[0].tool_id == Tools.COPPER_MALLET and colony.logistics.available_units(Resources.COPPER_INGOT) == 0
	ok = ok and not colony.set_tool(2,Tools.COPPER_AXE)
	ok = ok and Tools.allows(Tools.COPPER_AXE,"chop") and not Tools.allows(Tools.COPPER_AXE,"ore")
	ok = ok and Tools.allows(Tools.COPPER_MALLET,"build") and Tools.allows(Tools.COPPER_MALLET,"dig") and not Tools.allows(Tools.COPPER_MALLET,"ore")
	ok = ok and is_equal_approx(Tools.duration_multiplier(Tools.COPPER_AXE,"chop"),0.75)
	ok = ok and is_equal_approx(Tools.duration_multiplier(Tools.COPPER_MALLET,"build"),0.75)
	ok = ok and is_equal_approx(Tools.duration_multiplier(Tools.COPPER_MALLET,"dig"),0.75)
	ok = ok and Save.save(world,save_path,[],colony.logistics.snapshot(),{},{},colony.worker_roles(),{},colony.worker_names(),colony.worker_tools())
	var mallet_copy := Colony.new()
	mallet_copy.initialize(Vector3i(0,50,0))
	mallet_copy.logistics.restore(Save.restore_logistics(save_path))
	mallet_copy.restore_worker_tools(Save.restore_worker_tools(save_path))
	ok = ok and mallet_copy.colonists[0].tool_id == Tools.COPPER_MALLET and mallet_copy.logistics.available_units(Resources.COPPER_INGOT) == 0
	ok = ok and mallet_copy.set_tool(1,Tools.COPPER_AXE) and mallet_copy.logistics.available_units(Resources.COPPER_INGOT) == 0
	ok = ok and mallet_copy.set_tool(1,Tools.AUTO) and mallet_copy.logistics.available_units(Resources.COPPER_INGOT) == 2
	ok = ok and colony.set_role(1,"Woodcutter") and colony.logistics.available_units(Resources.COPPER_INGOT) == 2
	# Tiered runtime: AUTO is role-appropriate Wood, not a bypass.
	colony.enable_equipment_progression()
	ok = ok and colony.colonists[0].effective_tool() == Tools.WOOD_AXE
	var worker = colony.colonists[0]
	# The profile enhancement button debits material and uses the existing save signal.
	profile.bind_colony(colony,0)
	colony.logistics.inventory[Resources.WOOD] = 1
	profile.refresh()
	ok = ok and not profile.enhance_tool_button.disabled
	profile.enhance_tool_button.pressed.emit()
	ok = ok and worker.wood_rank == 1 and profile.enhancement_status.text.contains("+1 / +10") and colony.logistics.available_units(Resources.WOOD) == 0
	worker.wood_remaining = 1
	worker.wear_tool()
	ok = ok and worker.wood_remaining == 0 and worker.can_work("chop") and worker.tool_duration("chop",1.0) > 1.25
	ok = ok and colony.set_tool(1,Tools.WOOD_PICKAXE) and worker.wood_remaining == 0
	colony.logistics.inventory[Resources.WOOD] = 2
	ok = ok and colony.repair_wood_tool(1) and worker.wood_remaining == Tools.WOOD_DURABILITY and colony.logistics.available_units(Resources.WOOD) == 0
	colony.logistics.inventory[Resources.DRESSED_STONE] = 2
	ok = ok and colony.set_tool(1,Tools.STONE_AXE) and worker.paid_remaining == Tools.STONE_DURABILITY
	worker.wear_tool()
	ok = ok and colony.set_tool(1,Tools.STONE_MALLET) and worker.paid_remaining == Tools.STONE_DURABILITY-1
	var equipment_copy := Colony.new()
	equipment_copy.initialize(Vector3i(0,50,0))
	ok = ok and Save.save(world,save_path,[],colony.logistics.snapshot(),{},{},colony.worker_roles(),{},colony.worker_names(),colony.worker_tools(),false,[],[],{},800,{},colony.worker_equipment())
	equipment_copy.logistics.restore(Save.restore_logistics(save_path))
	equipment_copy.restore_worker_tools(Save.restore_worker_tools(save_path))
	equipment_copy.restore_worker_equipment(Save.restore_worker_equipment(save_path))
	ok = ok and equipment_copy.colonists[0].paid_remaining == Tools.STONE_DURABILITY-1 and equipment_copy.colonists[0].tiered_equipment
	ok = ok and equipment_copy.set_tool(1,Tools.WOOD_MALLET) and equipment_copy.logistics.available_units(Resources.DRESSED_STONE) == 1
	worker.paid_remaining = 1
	worker.wear_tool()
	ok = ok and worker.tool_id == Tools.WOOD_MALLET and worker.paid_remaining == 0 and colony.logistics.available_units(Resources.DRESSED_STONE) == 0
	profile.bind_colony(colony,2)
	colony.logistics.inventory[Resources.DRESSED_STONE] = 4
	profile.refresh()
	ok = ok and profile.bag_material_button.visible and not profile.bag_material_button.disabled
	profile.bag_material_button.pressed.emit()
	ok = ok and colony.colonists[2].bag_tier == 1 and profile.bag_status.text.contains("Stone bag")
	colony.logistics.inventory[Resources.DRESSED_STONE] = 2
	profile.refresh()
	profile.bag_upgrade_button.pressed.emit()
	ok = ok and colony.colonists[2].bag_rank == 1 and colony.logistics.available_units(Resources.DRESSED_STONE) == 0
	profile.select_role(profile.ROLE_IDS.find("Shield Guard"))
	colony.logistics.inventory[Resources.DRESSED_STONE] = 4
	profile.refresh()
	ok = ok and profile.defender_tier_button.visible and not profile.defender_tier_button.disabled
	profile.defender_tier_button.pressed.emit()
	ok = ok and colony.colonists[2].defender_tier == 1 and profile.enhancement_status.text.contains("Stone loadout")
	colony.logistics.inventory[Resources.DRESSED_STONE] = 1
	profile.refresh()
	profile.enhance_tool_button.pressed.emit()
	ok = ok and colony.colonists[2].defender_rank == 1 and colony.logistics.available_units(Resources.DRESSED_STONE) == 0
	profile.select_role(profile.ROLE_IDS.find("Medic"))
	ok = ok and colony.colonists[2].job_role == "Medic" and profile.role_description.text.contains("injured")
	ok = ok and not profile.enhance_tool_button.visible and not profile.defender_tier_button.visible
	DirAccess.remove_absolute(save_path)
	profile.queue_free()
	print("Colonist profile, editable names and job persistence: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
