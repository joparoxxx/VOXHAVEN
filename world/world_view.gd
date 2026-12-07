extends Node3D
const MobileScroll = preload("res://world/mobile_scroll.gd")
const World = preload("res://world/voxel_world.gd")
const Mesher = preload("res://world/chunk_mesh.gd")
const Save = preload("res://world/world_save.gd")
const Decor = preload("res://world/terrain_decor.gd")
const Atlas = preload("res://world/terrain_atlas.gd")
const VisualStyle = preload("res://world/visual_style.gd")
const VisualFX = preload("res://world/visual_fx.gd")
const AmbientWeather = preload("res://world/ambient_weather.gd")
const Climate = preload("res://colony/climate.gd")
var atmosphere_options: Dictionary = {}
const SkyAtmosphere = preload("res://world/sky_atmosphere.gd")
const TreeVisual = preload("res://world/tree_visual_library.gd")
const SmallPlants = preload("res://world/small_vegetation.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const ColonistView = preload("res://colony/colonist_view.gd")
const StockpileView = preload("res://world/stockpile_view.gd")
const Nav = preload("res://colony/navigation.gd")
const ResourceTypes = preload("res://colony/resource_types.gd")
const Recipes = preload("res://colony/recipe_registry.gd")
const Tools = preload("res://colony/tool_registry.gd")
const WorkOrders = preload("res://colony/work_orders.gd")
const TerrainPlan = preload("res://colony/terrain_plan.gd")
const Frontier = preload("res://assets/ui/frontier/frontier_theme.gd")
const Developer = preload("res://world/developer_tools.gd")
const MobileHud = preload("res://world/mobile_hud_panel.gd")
const HouseShell = preload("res://colony/house_shell.gd")
const BuilderJobs = preload("res://colony/builder_jobs.gd")
const FurnitureVisuals = preload("res://world/props_visual_library.gd")
const FurnaceView = preload("res://world/furnace_view.gd")
const ArchitectureVisuals = preload("res://world/architecture_visual_library.gd")
const HOUSE_SHELL := 1001
const COPIED_BLUEPRINT := 1004
const BlueprintCopy = preload("res://colony/blueprint_copy.gd")
const Housing = preload("res://colony/housing.gd")
var copied_blueprint: Dictionary = {}
var housing_cache: Dictionary = {}
var journal_rank_guide := ""
var housing_revision := -1
var housing_world_id := -1
var housing_depot := Vector3i.ZERO
var station_room_cache: Dictionary = {}
var station_room_key: Array = []
const FarmJobs = preload("res://colony/farm_jobs.gd")
const Balance = preload("res://colony/needs_balance.gd")
const Needs = preload("res://colony/needs_recovery.gd")
var farm_markers: Dictionary = {}
var workshop_marker: MeshInstance3D
var furnace_marker: FurnaceView
var beacon_marker: Node3D
const WaterJobs = preload("res://colony/water_jobs.gd")
var water_markers: Dictionary = {}
const ColonistProfile = preload("res://world/colonist_profile.gd")
const ColonyManagement = preload("res://world/colony_management.gd")
const Alerts = preload("res://world/colony_alerts.gd")
const Wildlife = preload("res://colony/wildlife.gd")
const WildlifeView = preload("res://world/wildlife_view.gd")
const TOOL_OPTIONS := ["Pan","Place","Place Water","Stockpile","Inspect","Cancel","Reset Camera","Center Colony","Camera Speed","New World (Backup)","Storage Settings","Farm","Collect Water"]
const CameraRig = preload("res://world/camera_rig.gd")
const ROLES := ["Miner","Woodcutter","Hauler"]
var colony := Colony.new()
var colonist_views: Dictionary = {}
var atlas: Dictionary = {}
const SAVE_PATH := "user://world.json"
# CHUNK_SIZE in voxel_world.gd is fixed at 16x16. Keep the original
# zoom-based loading/unloading radius; do not conflate it with chunk dimensions.
const MIN_RADIUS := 2
const MAX_RADIUS := 4
const HUD_UPDATE_INTERVAL := 0.25
const SIM_STEPS_PER_FRAME := 2
const WILDLIFE_SCAN_INTERVAL := 1.0
const PERF_NAMES := ["camera/stream queue","simulation","wildlife motion","wildlife scan","HUD/markers","weather/FX","autosave","colonist visuals","chunk upload/decor","chunk dispatch"]
var _wildlife_scan_elapsed := 1.0
var _perf_sections := PackedInt64Array([0,0,0,0,0,0,0,0,0,0])
var _perf_last_log_us: int = -1000000
var _perf_last_spike := "No spike recorded"
const UNLOAD_BUFFER := 1
var render_radius := MIN_RADIUS
var worker := Thread.new()
var active_key := Vector2i.ZERO
var revision := 0
var active_revision := 0
var action_mode := "Pan"
var action_buttons: Dictionary = {}
var place_material: int = World.Block.DIRT
var place_material_selector: OptionButton
var area_material_selector: OptionButton
var selection_actions: HFlowContainer
var main_bar: HFlowContainer
var mobile_panel: MobileHud
var hud_destinations: Dictionary = {}
var preferred_area_intent := ""
var pending_area: Dictionary = {}
const AREA_BATCH_COLUMNS := 8
var discard_preview_dialog: ConfirmationDialog
var pending_hud_page := ""
var placement_confirm: Button
var hud_root: Control
var hud_status_panel: PanelContainer
var layer_y := World.HEIGHT-1
var layer_full_focus_y := 0.0
var layer_dialog: AcceptDialog
var layer_slider: HSlider
var layer_label: Label
var layer_quick_bar: HFlowContainer
var layer_quick_label: Label
var layer_down_button: Button
var layer_up_button: Button
var area_intent := ""
var area_shape: int = TerrainPlan.Shape.AREA
var area_mine_mode: int = TerrainPlan.MineMode.EXCAVATE
var area_build_mode: int = TerrainPlan.BuildMode.FILL
var area_shape_selector: OptionButton
var area_mine_selector: OptionButton
var area_build_selector: OptionButton
var area_edit_button: Button
var area_editing := false
var area_cell_edits: Dictionary = {}
var selection_cells_preview: MultiMeshInstance3D
var area_confirm: Button
var area_more_button: Button
var area_more_options := false
var area_cancel_orders_button: Button
var area_work_menu: MenuButton
var area_cancel_dialog: ConfirmationDialog
var area_mode_buttons: Dictionary = {}
var exit_tool_button: Button
var quick_bar: HFlowContainer
var last_inspected_worker := -1
var last_inspected_at := 0
var place_height_controls: HBoxContainer
var place_height_label: Label
var place_height := 1
var dig_depth := 1
var depth_label: Label
var depth_controls: HBoxContainer
var selection_clear_button: Button
var hud_mode_label: Label
var clock_label: Label
var alerts_button: Button
var active_alerts := PackedStringArray()
var sun_light: DirectionalLight3D
var daylight_environment: Environment
var _last_light_tick := -1
var selection_first := Vector3i.ZERO
var selection_last := Vector3i.ZERO
var selection_stage := 0
var selection_preview: MeshInstance3D
var select_drag_active := false
var stockpile_view: StockpileView
var satellite_views: Dictionary = {}
var selected_storage_id := 0
var storage_site_selector: OptionButton
var storage_priority: OptionButton
var storage_export: CheckButton
var storage_export_target: OptionButton
var storage_auto_balance: CheckButton
var storage_remove: Button
var storage_feedback: Label
var storage_dialog: AcceptDialog
var storage_summary: Label
var storage_filter: OptionButton
var storage_expand: Button
const HavenChat = preload("res://world/haven_chat_panel.gd")
var haven_chat: HavenChat
var woodcut_markers: Dictionary = {}
var designation_markers: Dictionary = {}
var furniture_nodes: Dictionary = {}
var build_markers: Dictionary = {}
var build_marker_indices: Dictionary = {}
var active_build_markers: Dictionary = {}
var build_marker_batch: MultiMeshInstance3D
var build_preview: MeshInstance3D
var build_preview_material: StandardMaterial3D
var house_preview: MultiMeshInstance3D
var house_preview_material: StandardMaterial3D
var build_preview_active := false
var build_preview_position := Vector3i.ZERO
var build_preview_block := World.Block.DIRT
var status: Label
var world := World.new(123)
# A saved world may contain thousands of edits. Copy its edit dictionary only
# when it actually changes; never re-duplicate it for each queued 16x16 mesh.
var _mesh_snapshot_world: World
var _mesh_snapshot_source: World
var _mesh_snapshot_revision := -1
var _save_load_invalid := false
const WorldSetup = preload("res://world/world_setup_dialog.gd")
var _new_world_dialog: WorldSetup
var chunks: Dictionary = {}
var wildlife: Wildlife = colony.wildlife
var wildlife_views: Dictionary = {}
var pending: Array[Vector2i] = []
var focus := Vector3(8,28,8)
var camera: Camera3D
var observer_id := -1
var observer_angles := Vector2.ZERO
var observer_old_focus := Vector3.ZERO
var observer_old_near := 0.05
var claims_visible := true
var claim_border_material: StandardMaterial3D
var material := ShaderMaterial.new()
var water_material := ShaderMaterial.new()
var graphics_preset := VisualStyle.DEFAULT
var graphics_options := VisualStyle.preset(VisualStyle.DEFAULT)
var graphics_dialog: ConfirmationDialog
var graphics_choice: OptionButton
var graphics_checks: Dictionary = {}
var graphics_particles: SpinBox
var graphics_weather: OptionButton
var visual_fx: VisualFX
var ambient_weather: AmbientWeather
var sky_atmosphere := SkyAtmosphere.new()
var yaw := 0.7
var pitch := 0.785398
var camera_control_enabled := false
var camera_switch: Button
const CAMERA_SPEEDS := [0.5,1.0,1.5]
const CAMERA_SETTINGS_PATH := "user://camera_settings.cfg"
var camera_settings_path := CAMERA_SETTINGS_PATH
var camera_sensitivity := 1.0
var home_focus := Vector3.ZERO
var simulation_speed := 1.0
var session_mined := 0
var session_built := 0
var selected_index := 0
var controlled_worker_id := -1 # explicit selection, independent of profile index
var move_group_enabled := false
var move_group_ids: Array[int] = []
var move_group_button: Button
var group_selection_rings: Array[MeshInstance3D] = []
var group_destination_rings: Array[MeshInstance3D] = []
var move_controls: HFlowContainer
var move_label: Label
var stop_move_button: Button
var selected_worker_ring: MeshInstance3D
var move_destination_ring: MeshInstance3D
var worker_button: Button
var colonist_profile: ColonistProfile
var colony_management: ColonyManagement
var info: Label
var resource_labels: Array[Label] = []
var diagnostics: Label
var diagnostics_button: Button
var debug_active := false
var debug_dialog: AcceptDialog
var debug_actions: VBoxContainer
var debug_role: OptionButton
var debug_feedback: Label
var debug_start: Button
var debug_badge: Button
var debug_population: Label
var speed_button: Button
var quest_feedback := ""
var quest_tracker_enabled := true
var quest_tracker: Label
var autosave_elapsed := 0.0
var _autosave_worker := Thread.new()
var hud_elapsed := 0.0
# Minimal on-device diagnostics to distinguish idle AI/gravity work from
# ongoing chunk meshing. 1 Hz counters are not collected every draw frame.
var metric_elapsed := 0.0
var metric_gravity_count := 0
var metric_job_count := 0
var gravity_probes_per_sec := 0
var job_searches_per_sec := 0
# Match the pre-orbit range; extra-wide zoom revealed much more terrain
# and caused expensive render/input spikes on Android.
const MIN_ZOOM := 12.0
const MAX_ZOOM := 48.0
var zoom := 32.0
# Touch input can deliver multiple events during one rendered frame. Apply
# only the latest camera transform and a single streaming check per frame.
var camera_dirty := false
var chunk_check_dirty := false
var pinch_reference_distance := 0.0
var pinch_reference_zoom := 32.0
var center_chunk := Vector2i(999999,999999)

func _ready() -> void:
	# The visual CI world fixture loads no saved game and advances no simulation.
	if "--visual-static" in OS.get_cmdline_user_args() and "--world-smoke" in OS.get_cmdline_user_args():
		simulation_speed = 0.0
		zoom = 16.0
	_load_camera_settings()
	var restored_ok := false
	if not "--world-smoke" in OS.get_cmdline_user_args() and FileAccess.file_exists(SAVE_PATH):
		var restored := Save.restore(SAVE_PATH)
		if restored != null:
			world = restored
			restored_ok = true
		else:
			# Never overwrite an unreadable old save during automatic saving.
			_save_load_invalid = true
			push_warning("VOXHAVEN: world save could not be loaded; New World (Backup) preserves it.")
	if not restored_ok and not "--world-smoke" in OS.get_cmdline_user_args():
		world = World.new(123,World.GENERATOR_V3)
	var spawn := world.find_spawn()
	focus = Vector3(spawn)+Vector3(0.5,1.0,0.5)
	home_focus = focus
	atlas = Atlas.build_lookup()
	var terrain_texture := Atlas.texture_with_mipmaps()
	water_material.shader = preload("res://world/water_surface.gdshader")
	# Original textures use the existing owner-approved soft palette.
	material.shader = preload("res://world/terrain_soft_palette.gdshader")
	material.set_shader_parameter("terrain_texture", terrain_texture)
	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-55,-35,0)
	add_child(sun_light)
	var env := WorldEnvironment.new()
	daylight_environment = Environment.new()
	env.environment = daylight_environment
	daylight_environment.background_mode = Environment.BG_COLOR
	daylight_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(env)
	sky_atmosphere.attach(self)
	visual_fx = VisualFX.new()
	add_child(visual_fx)
	ambient_weather = AmbientWeather.new()
	add_child(ambient_weather)
	if not "--world-smoke" in OS.get_cmdline_user_args():
		var settings := VisualStyle.load_settings()
		graphics_preset = int(settings["index"])
		graphics_options = settings["options"]
	_apply_graphics()
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(camera)
	camera.make_current()
	update_camera()
	refresh_chunks()
	spawn_colony(spawn)
	world.land_claims.expanded.connect(colony._record_land_claim)
	wildlife.terrain = world
	colony.mining.terrain = world
	colony.logistics.terrain = world
	colony.woodcut.terrain = world
	colony.dig.terrain = world
	colony.builder.terrain = world
	colony.farm.terrain = world
	colony.farm.changed.connect(_refresh_farm_marker)
	colony.water.terrain = world
	colony.water.changed.connect(_refresh_water_marker)
	colony.dig.queued.connect(show_mining_marker)
	colony.dig.unqueued.connect(remove_mining_marker)
	colony.auto_mine_queued.connect(show_mining_marker)
	colony.auto_tree_queued.connect(show_woodcut_marker)
	colony.builder.built.connect(_on_block_built)
	colony.builder.scaffold_queued.connect(show_build_markers)
	colony.builder.scaffold_cleanup_queued.connect(show_mining_marker)
	colony.builder.cancelled.connect(remove_build_marker)
	colony.mining.mined.connect(_on_block_mined)
	colony.mining.furniture_removed.connect(_on_furniture_removed)
	colony.woodcut.chopped.connect(_on_tree_chopped)
	colony.logistics.delivered.connect(_on_resources_delivered)
	# Avoid attaching old mining/logistics tasks to a fresh seed if restore failed.
	if restored_ok and not "--world-smoke" in OS.get_cmdline_user_args():
		_restore_gathering_jobs(SAVE_PATH)
		colony.dig.restore(Save.restore_dig(SAVE_PATH))
		colony.builder.restore(Save.restore_build_orders(SAVE_PATH))
		var saved_roles := Save.restore_worker_roles(SAVE_PATH)
		for i in mini(saved_roles.size(),colony.colonists.size()):
			colony.set_role(colony.colonists[i].id,saved_roles[i])
		colony.restore_worker_names(Save.restore_worker_names(SAVE_PATH))
		colony.restore_worker_tools(Save.restore_worker_tools(SAVE_PATH))
		colony.restore_worker_equipment(Save.restore_worker_equipment(SAVE_PATH))
		colony.restore_worker_settings(Save.restore_worker_settings(SAVE_PATH))
		colony.restore_worker_needs(Save.restore_worker_needs(SAVE_PATH))
		colony.clock.restore(Save.restore_clock_ticks(SAVE_PATH))
		colony.farm.restore(Save.restore_farm(SAVE_PATH))
		colony.water.restore(Save.restore_water_sites(SAVE_PATH))
		colony.restore_production(Save.restore_craft(SAVE_PATH))
		colony.beacon.restore(Save.restore_beacon(SAVE_PATH))
		colony.restore_worker_positions(Save.restore_worker_settings(SAVE_PATH))
		for c in colony.colonists:
			if colonist_views.has(c.id):
				colonist_views[c.id].position = Vector3(c.position)+Vector3(0.5,0,0.5)
		for p in colony.mining.designations:
			show_mining_marker(p)
		for p in colony.woodcut.designations:
			show_woodcut_marker(p)
		show_build_markers(colony.builder.orders.keys())
	# Playable worlds use Wood as the emergency/automatic starter tier;
	# legacy tool IDs and paid equipment remain intact.
	colony.enable_equipment_progression()
	colony.enable_colonist_progression()
	colony.enable_recovery(restored_ok and Save.restore_recovery_started(SAVE_PATH))
	_update_daylight()
	for p in world.furniture: show_furniture(p)
	stockpile_view = StockpileView.new()
	add_child(stockpile_view)
	refresh_stockpile()
	selection_preview = MeshInstance3D.new()
	selection_preview.mesh = BoxMesh.new()
	var selection_material := StandardMaterial3D.new()
	selection_material.albedo_color = Color(0.2,0.72,1.0,0.35)
	selection_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	selection_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	selection_preview.material_override = selection_material
	selection_preview.visible = false
	add_child(selection_preview)
	var layer := CanvasLayer.new()
	add_child(layer)
	var frontier_theme := Frontier.make_theme()
	MobileHud.apply_theme(frontier_theme)
	colonist_profile = ColonistProfile.new()
	colonist_profile.theme = frontier_theme
	layer.add_child(colonist_profile)
	colonist_profile.colonist_selected.connect(_on_profile_selected)
	colonist_profile.job_changed.connect(_on_profile_job_changed)
	colonist_profile.name_changed.connect(_on_profile_name_changed)
	colonist_profile.tool_changed.connect(_on_profile_tool_changed)
	colonist_profile.move_requested.connect(_on_profile_move_requested)
	colonist_profile.locate_requested.connect(_on_profile_locate_requested)
	colonist_profile.settings_changed.connect(_on_profile_settings_changed)
	_make_storage_dialog(layer,frontier_theme)
	colony_management = ColonyManagement.new()
	colony_management.theme = frontier_theme
	layer.add_child(colony_management)
	colony_management.command_requested.connect(_management_command)
	colony_management.section_changed.connect(_refresh_management)
	_new_world_dialog = WorldSetup.new()
	layer.add_child(_new_world_dialog)
	_new_world_dialog.theme = frontier_theme
	Frontier.decorate(_new_world_dialog.get_ok_button(), "new_world", "FrontierDanger")
	Frontier.decorate(_new_world_dialog.get_cancel_button(), "close")
	_new_world_dialog.confirmed.connect(_new_world_with_backup)
	area_cancel_dialog = ConfirmationDialog.new()
	area_cancel_dialog.title = "Cancel queued orders?"
	area_cancel_dialog.dialog_text = "Remove mining, timber and construction orders in the selected columns? This is different from cancelling a preview."
	area_cancel_dialog.ok_button_text = "Cancel orders"
	area_cancel_dialog.theme = frontier_theme
	layer.add_child(area_cancel_dialog)
	Frontier.decorate(area_cancel_dialog.get_ok_button(),"cancel_order","FrontierDanger")
	Frontier.decorate(area_cancel_dialog.get_cancel_button(),"back")
	area_cancel_dialog.confirmed.connect(_confirm_cancel_area_orders)
	# Split information and interaction into separate edge-docked bands.
	# The transparent root ignores input so the world remains touchable.
	var hud := Control.new()
	hud.name = "HUD"
	hud.theme = frontier_theme
	hud_root = hud
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Transparent world HUD, individual interactive controls retain their own skins.
	var label_outline := Color(0.06,0.08,0.06,0.95)
	frontier_theme.set_color("font_outline_color","Label",label_outline)
	frontier_theme.set_constant("outline_size","Label",3)
	var summary_panel := _dock_hud_panel(hud, frontier_theme, false)
	summary_panel.name = "Summary"
	var summary := VBoxContainer.new()
	summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
	summary_panel.add_child(summary)
	var heading := HBoxContainer.new()
	summary.add_child(heading)
	heading.hide()
	diagnostics_button = Button.new()
	diagnostics_button.text = "Stats"
	diagnostics_button.toggle_mode = true
	Frontier.decorate(diagnostics_button, "info", "FrontierCamera")
	heading.add_child(diagnostics_button)
	if Developer.available():
		debug_badge = Button.new()
		debug_badge.text = "Debug"
		Frontier.decorate(debug_badge,"settings","FrontierUtility")
		heading.add_child(debug_badge)
		_make_debug_dialog(layer,frontier_theme)
		debug_badge.pressed.connect(_open_debug_dialog)
	clock_label = Label.new()
	clock_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_label.add_theme_font_size_override("font_size",15)
	var clock_plate := PanelContainer.new()
	clock_plate.add_theme_stylebox_override("panel", MobileHud.surface(Color("#202823"), 4.0))
	clock_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_plate.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	hud.add_child(clock_plate)
	clock_plate.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	var fit_clock := func():
		var safe := _hud_safe_margins(hud)
		clock_plate.offset_right = -safe.z
		clock_plate.offset_top = safe.y
	fit_clock.call()
	hud.resized.connect(fit_clock)
	var time_row := HBoxContainer.new()
	time_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	time_row.add_theme_constant_override("separation",4)
	var clock_contents := VBoxContainer.new()
	clock_contents.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_plate.add_child(clock_contents)
	clock_contents.add_child(time_row)
	clock_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	time_row.add_child(clock_label)
	alerts_button = Button.new()
	alerts_button.text = "Alerts 0"
	Frontier.decorate(alerts_button,"warning","FrontierUtility")
	MobileHud.compact_button(alerts_button, Vector2(56,44))
	time_row.add_child(alerts_button)
	alerts_button.pressed.connect(_open_alerts)
	var journal_button := _add_hud_button(time_row,"Quests","checklist",_management_command.bind("quest_journal"))
	MobileHud.compact_button(journal_button,Vector2(70,44))
	quest_tracker = Label.new()
	quest_tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quest_tracker.add_theme_font_size_override("font_size",14)
	quest_tracker.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_contents.add_child(quest_tracker)
	colony.quests.completed.connect(_on_quest_completed)
	colony.quests.changed.connect(_update_quest_tracker)
	_update_quest_tracker()
	var panel := _dock_hud_panel(hud, frontier_theme, true)
	panel.name = "Actions"
	var controls := VBoxContainer.new()
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(controls)
	hud_mode_label = Label.new()
	hud_mode_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_mode_label.add_theme_font_size_override("font_size", 16)
	hud_mode_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.add_child(hud_mode_label)
	main_bar = HFlowContainer.new()
	main_bar.name = "Navigation"
	main_bar.alignment = FlowContainer.ALIGNMENT_CENTER
	main_bar.add_theme_constant_override("h_separation",4)
	main_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.add_child(main_bar)
	for destination in ["Work", "Build", "Colony", "Stock", "Menu"]:
		var icon: String = {"Work":"mine", "Build":"house", "Colony":"colonist", "Stock":"stockpile", "Menu":"menu"}[destination]
		var button := _add_hud_button(main_bar, destination, icon, _open_hud_page.bind(destination))
		MobileHud.compact_button(button, Vector2(82,48))
		button.toggle_mode = true
		hud_destinations[destination] = button
	mobile_panel = MobileHud.new()
	mobile_panel.theme = frontier_theme
	hud.add_child(mobile_panel)
	mobile_panel.fit(hud.size, _hud_safe_margins(hud))
	hud.resized.connect(func(): mobile_panel.fit(hud.size, _hud_safe_margins(hud)))
	mobile_panel.command_requested.connect(_on_hud_command)
	mobile_panel.back_requested.connect(_close_hud_panel)
	discard_preview_dialog = ConfirmationDialog.new()
	discard_preview_dialog.title = "Discard this preview?"
	discard_preview_dialog.dialog_text = "Queued work stays in the world."
	discard_preview_dialog.ok_button_text = "Discard preview"
	discard_preview_dialog.theme = frontier_theme
	layer.add_child(discard_preview_dialog)
	discard_preview_dialog.confirmed.connect(_discard_hud_preview)

	place_material_selector = OptionButton.new()
	place_material_selector.add_item("Terrain · Dirt (1)",World.Block.DIRT)
	place_material_selector.add_item("Structure · Wood",World.Block.OAK_PLANK)
	place_material_selector.add_item("Access · Door",BuilderJobs.DOOR_JOB)
	place_material_selector.add_item("Furniture · Bed",BuilderJobs.BED_JOB)
	place_material_selector.add_item("Blueprint · House",HOUSE_SHELL)
	place_material_selector.add_item("Blueprint · Copied orders",COPIED_BLUEPRINT)
	place_material_selector.set_item_disabled(place_material_selector.get_item_index(COPIED_BLUEPRINT),true)
	place_material_selector.add_item("Structure · Stone",World.Block.STONE)
	place_material_selector.custom_minimum_size = Vector2(136,56)
	place_material_selector.add_theme_stylebox_override("normal", Frontier.skin("dropdown_normal"))
	place_material_selector.add_theme_stylebox_override("hover", Frontier.skin("button_neutral_hover"))
	place_material_selector.add_theme_stylebox_override("pressed", Frontier.skin("dropdown_open"))
	place_material_selector.add_theme_stylebox_override("focus", Frontier.skin("focus_overlay", Vector4.ZERO))
	place_material_selector.add_theme_color_override("font_color", Frontier.CREAM)
	place_material_selector.add_theme_color_override("font_hover_color", Frontier.INK)
	place_material_selector.add_theme_icon_override("arrow", Frontier.COMPACT_ARROW)
	place_material_selector.get_popup().theme = frontier_theme
	place_material_selector.visible = false
	controls.add_child(place_material_selector)
	place_material_selector.item_selected.connect(_on_place_material_selected)
	worker_button = Button.new()
	worker_button.custom_minimum_size = Vector2(78,44)
	main_bar.add_child(worker_button)
	Frontier.decorate(worker_button, "colonist")
	worker_button.pressed.connect(_open_colonist_profile)
	worker_button.hide()
	# One switch replaces fixed 45-degree rotate buttons; touch gestures
	# always provide full orbital rotation, pitch, pan and pinch zoom.
	camera_switch = Button.new()
	camera_switch.text = "Camera OFF"
	camera_switch.toggle_mode = true
	camera_switch.custom_minimum_size = Vector2(106,44)
	main_bar.add_child(camera_switch)
	Frontier.decorate(camera_switch, "camera", "FrontierCamera")
	camera_switch.toggled.connect(_on_camera_control_toggled)
	camera_switch.hide()
	var save_button := Button.new()
	save_button.text = "Save"
	save_button.custom_minimum_size = Vector2(65,44)
	main_bar.add_child(save_button)
	Frontier.decorate(save_button, "save")
	save_button.pressed.connect(select_action.bind("Save"))
	save_button.hide()
	diagnostics_button.hide()
	if debug_badge != null: debug_badge.hide()
	selection_actions = HFlowContainer.new()
	selection_actions.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selection_actions.add_theme_constant_override("h_separation", 6)
	selection_actions.add_theme_constant_override("v_separation", 6)
	mobile_panel.context.add_child(selection_actions)
	for action in ["Mine","Place"]:
		var area_button := Button.new()
		area_button.text = tr(action)
		area_button.custom_minimum_size = Vector2(110,56)
		Frontier.decorate(area_button,"mine" if action == "Mine" else "place","FrontierTool")
		area_button.toggle_mode = true
		area_mode_buttons[action] = area_button
		area_button.pressed.connect(_choose_area_intent.bind(action))
		selection_actions.add_child(area_button)
	area_more_button = _add_hud_button(selection_actions,tr("More options"),"options",_toggle_area_options)
	area_more_button.toggle_mode = true
	area_shape_selector = OptionButton.new()
	area_shape_selector.custom_minimum_size = Vector2(124,56)
	for label_text in ["Rectangle","Single","Line","Outline"]: area_shape_selector.add_item(label_text)
	area_shape_selector.get_popup().theme = frontier_theme
	area_shape_selector.item_selected.connect(_on_area_shape)
	selection_actions.add_child(area_shape_selector)
	area_mine_selector = OptionButton.new()
	area_mine_selector.custom_minimum_size = Vector2(140,56)
	for label_text in ["Excavate","Level terrain","Mine stairs (tunnel)","Mine ramp (tunnel)","Tunnel","Mine layer"]: area_mine_selector.add_item(label_text)
	area_mine_selector.get_popup().theme = frontier_theme
	area_mine_selector.item_selected.connect(_on_area_mine_mode)
	selection_actions.add_child(area_mine_selector)
	area_build_selector = OptionButton.new()
	area_build_selector.custom_minimum_size = Vector2(140,56)
	for label_text in ["Solid fill","Floor","Wall","Hollow","Pillar","Staircase"]: area_build_selector.add_item(label_text)
	area_build_selector.get_popup().theme = frontier_theme
	area_build_selector.item_selected.connect(_on_area_build_mode)
	selection_actions.add_child(area_build_selector)
	area_edit_button = Button.new()
	area_edit_button.text = "Edit cells"
	area_edit_button.custom_minimum_size = Vector2(112,56)
	area_edit_button.toggle_mode = true
	Frontier.decorate(area_edit_button,"select","FrontierUtility")
	area_edit_button.toggled.connect(_on_area_edit)
	selection_actions.add_child(area_edit_button)
	area_material_selector = OptionButton.new()
	area_material_selector.custom_minimum_size = Vector2(120,56)
	area_material_selector.add_item("Dirt",World.Block.DIRT)
	area_material_selector.add_item("Wood",World.Block.OAK_PLANK)
	area_material_selector.add_item("Stone",World.Block.STONE)
	area_material_selector.get_popup().theme = frontier_theme
	area_material_selector.item_selected.connect(func(_index: int):
		update_selection_preview()
		_selection_status())
	selection_actions.add_child(area_material_selector)
	move_label = Label.new()
	move_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	move_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_child(move_label)
	move_controls = HFlowContainer.new()
	move_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.add_child(move_controls)
	_add_hud_button(move_controls,"Profile","colonist",_open_colonist_profile)
	move_group_button = _add_hud_button(move_controls,"Group OFF","select",_toggle_move_group)
	_add_hud_button(move_controls,"Locate","colonist",_locate_selected_worker)
	_add_hud_button(move_controls,"Return","stockpile",_return_selected_workers)
	_add_hud_button(move_controls,"Rescue","mine",_rescue_selected_worker)
	stop_move_button = _add_hud_button(move_controls,"Stop move","cancel_order",_stop_selected_move)
	_add_hud_button(move_controls,"Deselect","close",select_action.bind("Pan"))
	move_label.hide()
	move_controls.hide()
	layer_quick_bar = HFlowContainer.new()
	layer_quick_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.add_child(layer_quick_bar)
	layer_quick_label = Label.new()
	layer_quick_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer_quick_label.custom_minimum_size.y = 44
	layer_quick_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layer_quick_bar.add_child(layer_quick_label)
	layer_down_button = _add_hud_button(layer_quick_bar,tr("Layer down"),"depth",_step_layer.bind(-1))
	layer_up_button = _add_hud_button(layer_quick_bar,tr("Layer up"),"height",_step_layer.bind(1))
	_add_hud_button(layer_quick_bar,"Full view","close",_restore_full_view)
	layer_quick_bar.hide()
	quick_bar = HFlowContainer.new()
	quick_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.add_child(quick_bar)
	selection_clear_button = Button.new()
	selection_clear_button.text = "Clear area"
	selection_clear_button.custom_minimum_size = Vector2(132,56)
	selection_clear_button.tooltip_text = "Clear preview only; keep existing work orders"
	mobile_panel.context.add_child(selection_clear_button)
	Frontier.decorate(selection_clear_button, "clear_selection", "FrontierUtility")
	selection_clear_button.pressed.connect(_clear_hud_review)
	area_cancel_orders_button = _add_hud_button(mobile_panel.context,"Cancel orders…","cancel_order",_request_cancel_area_orders)
	area_work_menu = MenuButton.new()
	area_work_menu.text = "Work orders"
	area_work_menu.custom_minimum_size.y = 56
	for label in ["Pause selected","Resume selected","Prefer selected","Normal priority","Copy queued blueprints","Copy with Stone foundation","Claim selected chunks","Unclaim selected chunks"]:
		area_work_menu.get_popup().add_item(label)
	area_work_menu.get_popup().id_pressed.connect(_on_area_work_command)
	mobile_panel.context.add_child(area_work_menu)
	depth_controls = HBoxContainer.new()
	depth_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	depth_controls.add_theme_constant_override("separation", 4)
	mobile_panel.context.add_child(depth_controls)
	for step in [-1,1]:
		var depth_button := Button.new()
		depth_button.text = "-" if step < 0 else "+"
		depth_button.custom_minimum_size = Vector2(48,56)
		depth_button.tooltip_text = "Decrease excavation depth" if step < 0 else "Increase excavation depth"
		depth_controls.add_child(depth_button)
		Frontier.decorate(depth_button, "minus" if step < 0 else "plus", "FrontierUtility")
		depth_button.pressed.connect(adjust_depth.bind(step))
		if step < 0:
			depth_label = Label.new()
			depth_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			depth_label.text = "Mine depth: %d" % dig_depth
			depth_label.custom_minimum_size = Vector2(115,56)
			depth_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			depth_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			depth_controls.add_child(depth_label)
	place_height_controls = HBoxContainer.new()
	place_height_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place_height_controls.add_theme_constant_override("separation",4)
	selection_actions.add_child(place_height_controls)
	for step in [-1,1]:
		var height_button := Button.new()
		height_button.text = "-" if step < 0 else "+"
		height_button.custom_minimum_size = Vector2(48,56)
		height_button.tooltip_text = "Decrease build height" if step < 0 else "Increase build height"
		Frontier.decorate(height_button,"minus" if step < 0 else "plus","FrontierUtility")
		place_height_controls.add_child(height_button)
		height_button.pressed.connect(adjust_place_height.bind(step))
		if step < 0:
			place_height_label = Label.new()
			place_height_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			place_height_label.custom_minimum_size = Vector2(105,56)
			place_height_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			place_height_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			place_height_label.text = "Height: %d" % place_height
			place_height_controls.add_child(place_height_label)
	area_confirm = _add_hud_button(mobile_panel.context,"Confirm order","confirm",_confirm_area_intent)
	area_confirm.theme_type_variation = "FrontierPrimary"
	placement_confirm = _add_hud_button(mobile_panel.context,"Confirm build","confirm",_confirm_hud_build)
	placement_confirm.theme_type_variation = "FrontierPrimary"
	mobile_panel.context.move_child(area_confirm,1)
	mobile_panel.context.move_child(placement_confirm,2)
	mobile_panel.context.move_child(selection_clear_button,3)
	MobileScroll.allow_swipe_from_rows(mobile_panel.context)
	exit_tool_button = _add_hud_button(quick_bar,"Back to map","back",_close_hud_panel)
	speed_button = Button.new()
	speed_button.text = "1x"
	speed_button.custom_minimum_size = Vector2(55,40)
	time_row.add_child(speed_button)
	Frontier.decorate(speed_button, "fast_forward", "FrontierUtility")
	MobileHud.compact_button(speed_button, Vector2(50,44))
	speed_button.pressed.connect(test_control.bind("1x"))
	status = Label.new()
	status.text = "Choose Work or Build to issue an order."
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var status_panel := PanelContainer.new()
	hud_status_panel = status_panel
	status_panel.custom_minimum_size.x = 420.0
	status_panel.add_theme_stylebox_override("panel", MobileHud.surface(Color("#202823"),6.0))
	status_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.add_child(status_panel)
	controls.move_child(status_panel,0)
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_panel.add_child(status)
	info = Label.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_theme_color_override("font_color", Frontier.MUTED)
	info.add_theme_font_size_override("font_size", 16)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.add_child(info)
	info.hide()
	var resources := HBoxContainer.new()
	resources.mouse_filter = Control.MOUSE_FILTER_IGNORE
	summary.add_child(resources)
	summary.move_child(resources,0)
	resources.add_theme_constant_override("separation",12)
	var brand := Label.new()
	brand.text = "Voxhaven"
	brand.add_theme_color_override("font_color", Color("#eac785"))
	resources.add_child(brand)
	resources.move_child(brand,0)
	var resource_plate := PanelContainer.new()
	resource_plate.add_theme_stylebox_override("panel",MobileHud.surface(Color("#202823"),7.0))
	resource_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resource_plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	summary.add_child(resource_plate)
	summary.move_child(resource_plate,0)
	resources.reparent(resource_plate)
	for icon_id in ["population","wood","stone","food","water"]:
		var chip := PanelContainer.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
		resources.add_child(chip)
		var pair := HBoxContainer.new()
		pair.alignment = BoxContainer.ALIGNMENT_CENTER
		pair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(pair)
		var symbol := TextureRect.new()
		symbol.texture = Frontier.icon(icon_id)
		symbol.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		symbol.custom_minimum_size = Vector2(28,28)
		symbol.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		symbol.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		symbol.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.add_child(symbol)
		var amount := Label.new()
		amount.text = "0"
		amount.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pair.add_child(amount)
		resource_labels.append(amount)
	diagnostics = Label.new()
	diagnostics.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diagnostics.add_theme_color_override("font_color", Frontier.MUTED)
	diagnostics.add_theme_font_size_override("font_size", 13)
	diagnostics.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	diagnostics.hide()
	summary.add_child(diagnostics)
	diagnostics_button.toggled.connect(_toggle_diagnostics)
	Frontier.Feedback.bind_tree(layer)
	_refresh_worker_buttons()
	_update_action_buttons()
	update_info()

func _restore_gathering_jobs(path: String) -> void:
	# Storage floors and standing trees protect cells during mining order replay.
	colony.logistics.restore(Save.restore_logistics(path))
	colony.woodcut.restore(Save.restore_woodcut(path))
	colony.mining.restore_jobs(Save.restore_mining_jobs(path))

func _add_hud_button(parent: Control, caption: String, icon_id: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(78,56)
	parent.add_child(button)
	Frontier.decorate(button,icon_id)
	button.pressed.connect(callback)
	return button

func _open_management_section(section: String) -> void:
	if colony_management == null: return
	for index in ColonyManagement.SECTIONS.size():
		if ColonyManagement.SECTIONS[index][0] == section:
			colony_management.show_section(index)
			break
	_open_management()

func _has_placement_preview() -> bool:
	return (build_preview != null and build_preview.visible) or (house_preview != null and house_preview.visible)

func _has_hud_preview() -> bool:
	return selection_stage > 0 or _has_placement_preview()

func _clear_hud_review() -> void:
	if action_mode == "Place" and _has_placement_preview():
		clear_build_preview()
		_show_place_status()
		_update_action_buttons()
	else:
		_cancel_hud_preview()

func _confirm_hud_build() -> void:
	if action_mode != "Place" or not build_preview_active or not _has_placement_preview(): return
	_place_at(build_preview_position)
	_update_action_buttons()

func _open_hud_page(destination: String) -> void:
	if _has_hud_preview():
		pending_hud_page = destination
		discard_preview_dialog.popup_centered(Vector2i(390, 170))
		return
	if mobile_panel.page == destination:
		_close_hud_panel()
		return
	_show_hud_page(destination)

func _show_hud_page(destination: String) -> void:
	_reset_touch_gesture()
	mobile_panel.open_page(destination, Developer.available())
	_refresh_hud_destinations()

func _close_hud_panel() -> void:
	if _has_hud_preview():
		pending_hud_page = ""
		discard_preview_dialog.popup_centered(Vector2i(390, 170))
		return
	mobile_panel.close()
	select_action("Pan")
	_refresh_hud_destinations()

func _discard_hud_preview() -> void:
	mobile_panel.close()
	select_action("Pan")
	if not pending_hud_page.is_empty(): _show_hud_page(pending_hud_page)
	pending_hud_page = ""

func _begin_hud_area(intent: String) -> void:
	select_action("Pan")
	select_action("Select")
	preferred_area_intent = intent
	status.text = "Drag to select an area, or tap two corners."

func _refresh_hud_destinations() -> void:
	if mobile_panel == null: return
	var current := mobile_panel.page
	if current == "Review" or current.is_empty():
		if action_mode == "Select":
			current = "Build" if preferred_area_intent == "Place" or area_intent == "Place" else "Work"
		elif action_mode == "Place":
			current = "Build"
		elif action_mode in ["Mine", "Cancel", "Inspect", "Farm", "Collect Water"]:
			current = "Work"
	if current in ["Camera", "Land claims"]: current = "Menu"
	for destination in hud_destinations:
		hud_destinations[destination].set_pressed_no_signal(destination == current)

func _on_hud_command(command: String) -> void:
	if command in ["Camera", "Land claims"]:
		_show_hud_page(command)
		return
	mobile_panel.close()
	_refresh_hud_destinations()
	match command:
		"mine_area": _begin_hud_area("Mine")
		"place_block": _management_command("build_wood")
		"place_area": _begin_hud_area("Place")
		"select": _begin_hud_area("")
		"timber":
			select_action("Mine")
			status.text = "Chop trees: tap the ground at the base of a tree."
		"farm": select_action("Farm")
		"water": select_action("Collect Water")
		"inspect": select_action("Inspect")
		"cancel": select_action("Cancel")
		"stockpile": select_action("Stockpile")
		"place_water": select_action("Place Water")
		"shelter": _management_command("build_house")
		"catalog": _open_management_section("Construction")
		"orders": _open_management_section("Work orders")
		"overview": _open_management_section("Overview")
		"quest_journal": _management_command("quest_journal")
		"people": _open_colonist_profile()
		"needs": _open_management_section("Needs & health")
		"farm_animals": _open_management_section("Farming & animals")
		"schedule": _open_management_section("Schedule")
		"haven": _open_haven_chat()
		"alerts": _open_alerts()
		"inventory": _open_management_section("Inventory")
		"production": _open_management_section("Production")
		"equipment": _open_management_section("Equipment")
		"research": _open_management_section("Research")
		"trade": _open_management_section("Exploration & trade")
		"storage": _on_tool_selected(10)
		"new": _on_tool_selected(9)
		"save": select_action("Save")
		"help": _open_management_section("Help")
		"graphics": _open_graphics_dialog()
		"stats": _management_command("stats")
		"debug": _open_debug_dialog()
		"center": center_colony_camera()
		"camera_reset": reset_camera()
		"camera_speed": cycle_camera_sensitivity()
		"layer": _open_layer_dialog()
		"pivot":
			select_action("Pan")
			_on_camera_control_toggled(true)
			if camera_switch != null: camera_switch.set_pressed_no_signal(true)
		"observer_start": _start_observer()
		"observer_stop": _stop_observer()
		"claim": _change_claims(true)
		"unclaim": _change_claims(false)
		"claim_borders": _toggle_claim_borders()
	_refresh_hud_destinations()

func _open_layer_dialog() -> void:
	_reset_touch_gesture()
	if layer_dialog == null:
		layer_dialog = AcceptDialog.new()
		layer_dialog.title = "Underground layer view"
		layer_dialog.ok_button_text = "Apply"
		var rows := VBoxContainer.new()
		rows.custom_minimum_size = Vector2(300,112)
		layer_label = Label.new()
		rows.add_child(layer_label)
		layer_slider = HSlider.new()
		layer_slider.min_value = 0
		layer_slider.max_value = World.HEIGHT-1
		layer_slider.step = 1
		layer_slider.custom_minimum_size.y = 44
		rows.add_child(layer_slider)
		var hint := Label.new()
		hint.text = "Only the view is clipped; terrain and workers are unchanged."
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rows.add_child(hint)
		var all := Button.new()
		all.text = "Show all layers"
		all.pressed.connect(func(): layer_slider.value = World.HEIGHT-1)
		rows.add_child(all)
		layer_dialog.add_child(rows)
		layer_slider.value_changed.connect(_layer_slider_changed)
		layer_dialog.confirmed.connect(func(): set_layer_view(int(layer_slider.value),true))
		add_child(layer_dialog)
		Frontier.Feedback.bind_tree(layer_dialog)
	layer_slider.value = layer_y
	_layer_slider_changed(float(layer_y))
	layer_dialog.popup_centered(Vector2i(420,220))

func _layer_slider_changed(value: float) -> void:
	if layer_label != null:
		layer_label.text = "Full terrain" if int(value) == World.HEIGHT-1 else "Visible through Y %d" % int(value)

func _step_layer(delta: int) -> void:
	set_layer_view(layer_y+delta,true)

func _restore_full_view() -> void:
	set_layer_view(World.HEIGHT-1,true)

func _refresh_layer_controls() -> void:
	if layer_quick_bar == null: return
	layer_quick_bar.visible = layer_y < World.HEIGHT-1
	layer_quick_label.text = "Cutaway Y %d" % layer_y
	layer_down_button.disabled = layer_y <= 0
	layer_up_button.disabled = layer_y >= World.HEIGHT-1

# Preserve an explicitly selected worker/group while changing the view.
# Terrain previews remain transient and are still cleared on layer change.
func set_layer_view(value: int,preserve_move: bool = false) -> void:
	if observer_id >= 0: _stop_observer()
	var next := clampi(value,0,World.HEIGHT-1)
	if next == layer_y: return
	if layer_y == World.HEIGHT-1: layer_full_focus_y = focus.y
	layer_y = next
	_last_light_tick = -1
	_update_daylight()
	focus.y = layer_full_focus_y if layer_y == World.HEIGHT-1 else float(layer_y+1)
	_reset_touch_gesture()
	if not preserve_move or action_mode != "Move colonist" or _controlled_worker() == null:
		select_action("Pan")
	else:
		clear_selection()
		clear_build_preview()
	revision += 1
	pending.clear()
	for node in chunks.values():
		remove_child(node)
		node.queue_free()
	chunks.clear()
	center_chunk = Vector2i(999999,999999)
	camera_dirty = true
	chunk_check_dirty = true
	_sync_build_markers()
	_refresh_layer_objects()
	_update_action_buttons()
	if status != null: status.text = "Full terrain view restored" if layer_y == World.HEIGHT-1 else "Layer Y %d — tap workers or choose Mine Layer" % layer_y

func _refresh_layer_objects() -> void:
	var full := layer_y == World.HEIGHT-1
	if is_instance_valid(visual_fx): visual_fx.visible = full
	for p in designation_markers:
		designation_markers[p].visible = full or p.y <= layer_y
	for p in furniture_nodes:
		var body: StaticBody3D = furniture_nodes[p]
		body.visible = full or p.y <= layer_y
		body.collision_layer = 1 if body.visible else 0
	for markers in [woodcut_markers,farm_markers,water_markers]:
		for node in markers.values(): node.visible = full
	for id in satellite_views:
		var node: Node3D = satellite_views[id]
		node.visible = chunks.has(world.chunk_of(Vector3i(node.position))) and (full or node.position.y <= layer_y+1)
	if is_instance_valid(furnace_marker): furnace_marker.visible = _furnace_visible()
	for node in [stockpile_view,workshop_marker,beacon_marker]:
		if is_instance_valid(node): node.visible = full or node.position.y <= layer_y+1
	for c in colony.colonists:
		if colonist_views.has(c.id):
			var view: Node3D = colonist_views[c.id]
			# Hide stale views immediately; the frame sync owns reappearance
			# and snaps position before rendering a newly loaded worker.
			if not chunks.has(world.chunk_of(c.position)) or c.health <= 0.0 or (not full and c.position.y > layer_y+1): view.hide()
	_sync_move_markers()

func _on_area_work_command(id: int) -> void:
	if selection_stage != 2 or camera_control_enabled or selection_count() < 1 or selection_count() > colony.dig.MAX_COLUMNS: return
	if id in [6,7]:
		_change_claims(id == 6)
		return
	if id in [4,5]:
		_copy_area_blueprint(id == 5)
		return
	var modes := ["pause","resume","high","normal"]
	if id < 0 or id >= modes.size(): return
	var keys := _selection_columns()
	var mines: int = colony.dig.set_column_state(keys,modes[id])
	var builds: int = colony.builder.set_order_state(keys,modes[id])
	status.text = "%s: %d excavation columns and %d build orders" % [modes[id].capitalize(),mines,builds]

func _copy_area_blueprint(stone_foundation: bool) -> void:
	var plan := BlueprintCopy.capture(colony.builder,_selection_columns(),stone_foundation)
	if plan.is_empty():
		status.text = "Copy requires queued non-scaffold orders and their pending dependencies."
		return
	if place_material_selector == null: return
	var index := place_material_selector.get_item_index(COPIED_BLUEPRINT)
	if index < 0: return
	copied_blueprint = plan
	clear_selection()
	place_material_selector.set_item_disabled(index,false)
	place_material_selector.select(index)
	_on_place_material_selected(index)
	select_action("Place")

func _request_cancel_area_orders() -> void:
	if area_cancel_dialog != null and selection_stage == 2 and not camera_control_enabled:
		_reset_touch_gesture()
		area_cancel_dialog.popup_centered(Vector2i(480,220))

func _confirm_cancel_area_orders() -> void:
	if selection_stage != 2 or camera_control_enabled: return
	_cancel_area()
	action_mode = "Pan"
	_update_action_buttons()

func _cancel_hud_preview() -> void:
	_clear_selection_action()
	status.text = "Selection cleared; existing work orders kept"

func _reset_area_options() -> void:
	area_shape = TerrainPlan.Shape.AREA
	area_mine_mode = TerrainPlan.MineMode.EXCAVATE
	area_build_mode = TerrainPlan.BuildMode.FILL
	area_editing = false
	area_cell_edits.clear()
	if area_shape_selector != null: area_shape_selector.select(0)
	if area_mine_selector != null: area_mine_selector.select(0)
	if area_build_selector != null: area_build_selector.select(0)
	if area_edit_button != null:
		area_edit_button.set_pressed_no_signal(false)
		area_edit_button.text = "Edit cells"

func _required_area_shape() -> int:
	if area_intent == "Mine" and area_mine_mode in [TerrainPlan.MineMode.STAIR,TerrainPlan.MineMode.RAMP,TerrainPlan.MineMode.TUNNEL]: return TerrainPlan.Shape.LINE
	if area_intent == "Place":
		match area_build_mode:
			TerrainPlan.BuildMode.WALL,TerrainPlan.BuildMode.STAIR: return TerrainPlan.Shape.LINE
			TerrainPlan.BuildMode.HOLLOW: return TerrainPlan.Shape.OUTLINE
			TerrainPlan.BuildMode.PILLAR: return TerrainPlan.Shape.SINGLE
	return -1

func _allows_cell_edit() -> bool:
	return not (area_intent == "Mine" and area_mine_mode in [TerrainPlan.MineMode.STAIR,TerrainPlan.MineMode.RAMP,TerrainPlan.MineMode.TUNNEL]) and not (area_intent == "Place" and area_build_mode == TerrainPlan.BuildMode.STAIR)

func _on_area_shape(index: int) -> void:
	area_shape = index
	var required := _required_area_shape()
	if required >= 0 and required != index:
		if area_intent == "Mine":
			area_mine_mode = TerrainPlan.MineMode.EXCAVATE
			if area_mine_selector != null: area_mine_selector.select(0)
		else:
			area_build_mode = TerrainPlan.BuildMode.FILL
			if area_build_selector != null: area_build_selector.select(0)
	area_cell_edits.clear()
	_on_area_edit(false)
	update_selection_preview()
	_selection_status()

func _apply_required_shape() -> void:
	var required := _required_area_shape()
	if required >= 0 and required != area_shape:
		area_shape = required
		if area_shape_selector != null: area_shape_selector.select(required)
		area_cell_edits.clear()
	if not _allows_cell_edit(): area_cell_edits.clear()
	_on_area_edit(false)
	update_selection_preview()
	_selection_status()

func _on_area_mine_mode(index: int) -> void:
	area_mine_mode = index
	_apply_required_shape()

func _on_area_build_mode(index: int) -> void:
	area_build_mode = index
	_apply_required_shape()

func _on_area_edit(enabled: bool) -> void:
	area_editing = enabled and selection_stage == 2 and selection_count() <= colony.dig.MAX_COLUMNS and _allows_cell_edit()
	if area_edit_button != null:
		area_edit_button.set_pressed_no_signal(area_editing)
		area_edit_button.text = "Done editing" if area_editing else "Edit cells"
	_update_action_buttons()
	if status != null:
		if area_editing: status.text = "Tap cells to add/remove them; tap Done editing before Confirm"
		else: _selection_status()

func _selection_columns() -> Array[Vector2i]:
	return TerrainPlan.columns(selection_first,selection_last,area_shape,area_cell_edits)

func _planned_build_count() -> int:
	if selection_stage == 0: return 0
	return TerrainPlan.build_count(_selection_columns(),area_build_mode,place_height)

func _mine_plan() -> Dictionary:
	var plan := TerrainPlan.excavation(world,_selection_columns(),selection_first,area_mine_mode,dig_depth)
	if area_mine_mode in [TerrainPlan.MineMode.STAIR,TerrainPlan.MineMode.RAMP] and colony.dig.terrain != null:
		plan["issue"] = colony.dig.stair_issue(plan)
	return plan

func _choose_area_intent(intent: String) -> void:
	if selection_stage != 2 or camera_control_enabled or intent not in ["Mine","Place"]: return
	if intent == "Mine" and area_intent != "Mine" and layer_y < World.HEIGHT-1 and area_mine_mode == TerrainPlan.MineMode.EXCAVATE:
		area_mine_mode = TerrainPlan.MineMode.LAYER
		if area_mine_selector != null: area_mine_selector.select(area_mine_mode)
	area_intent = intent
	_apply_required_shape()

func _confirm_area_intent() -> void:
	if selection_stage != 2 or camera_control_enabled or area_intent not in ["Mine","Place"]: return
	if selection_count() <= 0 or area_editing: return
	if _needs_area_batches():
		_queue_area_batches()
		return
	if area_intent == "Place" and _planned_build_count() > BuilderJobs.MAX_ORDERS-colony.builder.orders.size():
		_selection_status()
		return
	select_action(area_intent)

func _needs_area_batches() -> bool:
	if selection_count() > colony.dig.MAX_COLUMNS: return true
	return area_intent == "Place" and _planned_build_count() > BuilderJobs.MAX_ORDERS

func _can_batch_area() -> bool:
	if area_shape != TerrainPlan.Shape.AREA or not area_cell_edits.is_empty(): return false
	if area_intent == "Place": return area_build_mode in [TerrainPlan.BuildMode.FILL,TerrainPlan.BuildMode.FLOOR]
	return area_intent == "Mine" and area_mine_mode in [TerrainPlan.MineMode.EXCAVATE,TerrainPlan.MineMode.LEVEL,TerrainPlan.MineMode.LAYER]

func _queue_area_batches() -> void:
	if not _can_batch_area():
		status.text = "For a large selection, use Area with Fill, Floor, Excavate, Level or Layer."
		return
	if not pending_area.is_empty():
		status.text = "An area is already waiting. See Work orders."
		return
	var first := Vector2i(mini(selection_first.x,selection_last.x),mini(selection_first.z,selection_last.z))
	var width := absi(selection_first.x-selection_last.x)+1
	pending_area = {"intent":area_intent,"first":first,"width":width,"count":selection_count(),"cursor":0,"anchor":selection_first}
	if area_intent == "Place":
		pending_area["block"] = area_material_selector.get_selected_id()
		pending_area["height"] = TerrainPlan.build_height(area_build_mode,0,place_height)
		pending_area["group"] = colony.builder.begin_area()
	else:
		pending_area["mode"] = area_mine_mode
		pending_area["depth"] = dig_depth
	clear_selection()
	action_mode = "Pan"
	_update_action_buttons()
	status.text = "Large area queued in batches. See Colony → Work orders."

func _feed_area_batch() -> void:
	if pending_area.is_empty(): return
	var plan := pending_area
	var placing: bool = plan["intent"] == "Place"
	var available := BuilderJobs.MAX_ORDERS-colony.builder.orders.size() if placing else colony.dig.MAX_COLUMNS-colony.dig.columns.size()
	var height: int = plan.get("height",1)
	var limit := mini(AREA_BATCH_COLUMNS,mini(available/height,int(plan["count"])-int(plan["cursor"])))
	if limit <= 0: return
	var keys: Array[Vector2i] = []
	var first: Vector2i = plan["first"]
	var width: int = plan["width"]
	for index in range(int(plan["cursor"]),int(plan["cursor"])+limit):
		keys.append(first+Vector2i(index%width,index/width))
	var anchor: Vector3i = plan["anchor"]
	if placing:
		var markers: Array[Vector3i] = []
		for key in keys:
			_queue_build_column(key,anchor.y+1,height,int(plan["block"]),int(plan["group"]),markers)
		if not markers.is_empty(): show_build_markers(markers)
	else:
		var mode: int = plan["mode"]
		var excavation := TerrainPlan.excavation(world,keys,anchor,mode,int(plan["depth"]))
		var result := WorkOrders.shaped_area(world,colony.mining,colony.woodcut,colony.dig,keys,excavation["bounds"],mode != TerrainPlan.MineMode.LAYER,true)
		for tree in result["trees"]: show_woodcut_marker(tree)
	plan["cursor"] += limit
	if plan["cursor"] >= plan["count"]:
		pending_area = {}

func _open_alerts() -> void:
	if colony_management == null: return
	for index in ColonyManagement.SECTIONS.size():
		if ColonyManagement.SECTIONS[index][0] == "Events & alerts":
			colony_management.show_section(index)
			break
	_open_management()

func _show_hud_window(window: Window, requested: Vector2i) -> void:
	var available := get_viewport().get_visible_rect().size
	var margins := _hud_safe_margins(hud_root)
	var top := margins.y + 70.0
	var width := mini(requested.x, int(available.x-margins.x-margins.z))
	var height := mini(requested.y, int(available.y-top-margins.w-72.0))
	window.popup(Rect2i(int(available.x-margins.z)-width, int(top), width, height))

func _open_management() -> void:
	_reset_touch_gesture()
	_show_hud_window(colony_management, Vector2i(670, 456))
	_refresh_management()

func _management_command(command: String) -> void:
	# Only explicitly supported actions are dispatched; no placeholder command mutates state.
	_reset_touch_gesture()
	match command:
		"haven_chat": _open_haven_chat()
		"quest_journal":
			quest_feedback = ""
			_open_management_section("Quest Journal")
		"quest_tracker":
			quest_tracker_enabled = not quest_tracker_enabled
			quest_feedback = "Quest tracker shown." if quest_tracker_enabled else "Quest tracker hidden."
			_update_quest_tracker()
			colony_management.tabs.current_tab = 1
			_refresh_management()
		"cancel_pending_area":
			pending_area.clear()
			status.text = "Remaining area batches cancelled. Existing orders are still queued."
		"colony_promote":
			quest_feedback = colony.promote_colony()
			colony_management.tabs.current_tab = 1
			_refresh_management()
		"quest_cancel_watch":
			quest_feedback = "Watch cancelled. Try again next nightfall." if colony.quests.cancel_watch() else "No active watch."
			colony_management.tabs.current_tab = 1
			_refresh_management()
		"quest_claim":
			quest_feedback = colony.quests.claim_next(colony.logistics,colony.clock.day(),_quest_category())
			colony_management.tabs.current_tab = 1
			_refresh_management()
		"survey_start":
			if selected_index < 0 or selected_index >= colony.colonists.size(): return
			var issue := colony.start_survey(colony.colonists[selected_index].id)
			status.text = "Survey expedition started; return required" if issue.is_empty() else issue
		"survey_resume":
			var issue := colony.resume_survey()
			status.text = "Expedition resumed" if issue.is_empty() else issue
		"survey_cancel":
			status.text = "Expedition cancelled; no reward granted" if colony.cancel_survey() else "No active expedition"
		"trade_accept":
			var issue := colony.settlement_progress.trade_issue(colony.logistics,colony.clock.day())
			status.text = "Barter completed: 4 Wood for 2 Dressed Stone" if issue.is_empty() and colony.accept_local_trade() else ("Trade unavailable" if issue.is_empty() else issue)
		"research_irrigation", "research_workshop":
			var id := command.trim_prefix("research_")
			var issue := colony.research_issue(id)
			status.text = "Research unlocked: "+id if issue.is_empty() and colony.buy_research(id) else ("Research unavailable" if issue.is_empty() else issue)
		"event_accept", "event_decline":
			status.text = "Event response recorded" if colony.respond_event(command == "event_accept") else "No open event offer"
		"event_ack":
			status.text = "Event notice acknowledged" if colony.events.acknowledge() else "No new event notice"
		"event_mode":
			colony.toggle_event_mode()
			status.text = "Events: "+colony.events.mode.capitalize()+" (no combat)"
		"profile": _open_colonist_profile()
		"center": center_colony_camera()
		"storage": _on_tool_selected(TOOL_OPTIONS.find("Storage Settings"))
		"craft_site": select_action("Workshop")
		"furnace_site": select_action("Furnace")
		"furnace_repeat":
			colony.furnace.toggle_repeat()
			status.text = "Furnace repeat: " + colony.furnace.repeat_label()
		"furnace_cancel":
			colony.furnace.cancel()
			status.text = "Furnace queue cancelled; unused ore and fuel returned"
		"beacon_site": select_action("Beacon")
		"craft_planks", "craft_stone", "craft_copper", "craft_iron", "craft_gold", "craft_diamond", "craft_heavensteel":
			var recipe := Recipes.SAW_PLANKS
			if command == "craft_stone": recipe = Recipes.DRESS_STONE
			elif command == "craft_copper": recipe = Recipes.SMELT_COPPER
			elif command == "craft_iron": recipe = Recipes.SMELT_IRON
			elif command == "craft_gold": recipe = Recipes.SMELT_GOLD
			elif command == "craft_diamond": recipe = Recipes.CUT_DIAMOND
			elif command == "craft_heavensteel": recipe = Recipes.REFINE_HEAVENSTEEL
			var processor = colony.furnace if Recipes.requires_furnace(recipe) else colony.craft
			status.text = "Production order queued" if processor.enqueue_recipe(recipe) else "Queue full (16 batches) or invalid recipe"
		"craft_repeat":
			colony.craft.toggle_repeat()
			status.text = "Workshop repeat: " + colony.craft.repeat_label()
		"craft_pause","furnace_pause","craft_defer","furnace_defer","craft_remove_next","furnace_remove_next","craft_target","furnace_target":
			var processor = colony.furnace if command.begins_with("furnace") else colony.craft
			if command.ends_with("_pause"):
				processor.paused = not processor.paused
				status.text = "Paused after committed batch" if processor.paused else "Production resumed"
			elif command.ends_with("_defer"):
				status.text = "Recipe moved to end of queue" if processor.defer_next_recipe() else "No unstarted recipe to defer"
			elif command.ends_with("_remove_next"):
				status.text = "Unstarted batch removed" if processor.remove_next() else "No unstarted batch to remove"
			else:
				processor.cycle_repeat_target()
				status.text = "Repeat stock target: %d" % processor.repeat_target
		"craft_cancel":
			colony.craft.cancel()
			status.text = "Craft queue cancelled; inputs released"
		"farm": select_action("Farm")
		"farm_animals": _open_management_section("Farming & animals")
		"toggle_husbandry":
			wildlife.husbandry_enabled = not wildlife.husbandry_enabled
			if not wildlife.husbandry_enabled:
				for farmer in colony.colonists:
					if not wildlife.jobs.has(farmer.id): continue
					wildlife.release(farmer.id)
					farmer.route.clear()
			status.text = "Find farm animals: ON" if wildlife.husbandry_enabled else "Find farm animals: OFF"
			_open_management_section("Farming & animals")
		"collect_water": select_action("Collect Water")
		"save": select_action("Save")
		"mine": select_action("Mine")
		"select":
			if action_mode != "Select" or camera_control_enabled:
				select_action("Select")
		"cancel": select_action("Cancel")
		"clear": _clear_selection_action()
		"stockpile": select_action("Stockpile")
		"build_dirt", "build_wood", "build_stone", "build_door", "build_bed", "build_house":
			var catalog := {"build_dirt":World.Block.DIRT,"build_wood":World.Block.OAK_PLANK,"build_stone":World.Block.STONE,"build_door":BuilderJobs.DOOR_JOB,"build_bed":BuilderJobs.BED_JOB,"build_house":HOUSE_SHELL}
			if place_material_selector == null: return
			var index := place_material_selector.get_item_index(int(catalog[command]))
			if index >= 0:
				clear_selection()
				place_material_selector.select(index)
				_on_place_material_selected(index)
				select_action("Place")
		"inspect": select_action("Inspect")
		"water": select_action("Place Water")
		"pause", "speed1", "speed2", "speed3":
			simulation_speed = float(command.right(1).to_int()) if command != "pause" else 0.0
			_debug_refresh_speed()
		"new_world": _on_tool_selected(TOOL_OPTIONS.find("New World (Backup)"))
		"reset_camera": reset_camera()
		"camera_speed": cycle_camera_sensitivity()
		"stats":
			if diagnostics_button != null:
				diagnostics_button.button_pressed = not diagnostics_button.button_pressed
		"pan": select_action("Pan")
		"camera":
			if camera_switch != null:
				camera_switch.button_pressed = not camera_switch.button_pressed
		"close": pass

# Geometry assessment only when the management section is visible and
# world identity/revision or depot changes. Supply and population are live.
func _housing_assessment() -> Dictionary:
	if world == null: return {}
	var depot: Vector3i = colony.logistics.depot
	if housing_world_id != world.get_instance_id() or housing_revision != world.edit_revision or housing_depot != depot:
		housing_cache = Housing.assess(world,depot)
		housing_world_id = world.get_instance_id()
		housing_revision = world.edit_revision
		housing_depot = depot
	return housing_cache

func _housing_summary() -> String:
	if world == null: return "Housing unavailable"
	_housing_assessment()
	var report := Housing.capacity(housing_cache,colony.living_workers(),colony.logistics.available_units(ResourceTypes.FOOD),colony.logistics.available_units(ResourceTypes.DRINKING_WATER))
	var readiness := Housing.growth_readiness(housing_cache,colony.living_workers(),colony.logistics.available_units(ResourceTypes.FOOD),colony.logistics.available_units(ResourceTypes.DRINKING_WATER),colony.daily_economy)
	return "Housing: %d furnished rooms | %d beds | %d accessible (bounded search) | %d unchecked\nPopulation: %d | Supply-supported: %d | Unhoused: %d | Spare: %d\nOne meal and drink per supported resident; stock snapshot only. Recruitment remains disabled." % [housing_cache.get("rooms",0),housing_cache.get("beds",0),report["housing"],housing_cache.get("unchecked",0),report["living"],report["supported"],report["unhoused"],report["spare"]]+"\n"+readiness

func _station_rooms() -> String:
	if world == null: return ""
	var key := [world.get_instance_id(),world.edit_revision,colony.logistics.depot,colony.craft.station,colony.furnace.station]
	if key != station_room_key:
		station_room_key = key
		station_room_cache = {"workshop":Housing.station_room(world,colony.craft.station,colony.logistics.depot),"furnace":Housing.station_room(world,colony.furnace.station,colony.logistics.depot)}
	return "Workshop: %s | Furnace: %s" % [station_room_cache["workshop"],station_room_cache["furnace"]]

func _quest_category() -> String:
	return colony.quests.CATEGORIES[colony_management.quest_filter.selected]

func _journal_rank_guidance() -> String:
	if _quest_category() not in ["All","Main"]: return ""
	if colony.quests.colony_level == colony.quests.RANKS.size(): return colony.quests.rank_limit_text()
	var stock = colony.logistics
	return colony.quests.rank_guidance(colony.living_workers(),int(_housing_assessment().get("accessible",0)),
		stock.satellites.size(),stock.available_units(ResourceTypes.PLANKS),stock.available_units(ResourceTypes.DRESSED_STONE),
		colony.settlement_progress.unlocked.has("workshop"))

func _on_quest_completed(title: String) -> void:
	quest_feedback = title+" complete · Claim in the Quest Journal"
	if status != null: status.text = quest_feedback
	if colony_management != null and colony_management.visible and colony_management.section_name() == "Quest Journal":
		_refresh_management()

func _update_quest_tracker() -> void:
	if colony_management != null and colony_management.visible and colony_management.section_name() == "Quest Journal":
		_refresh_management()
	if quest_tracker == null: return
	if not quest_tracker_enabled:
		quest_tracker.hide()
		return
	var text := colony.quests.tracker_text(true)
	if quest_tracker.text != text: quest_tracker.text = text
	quest_tracker.visible = not text.is_empty()

func _refresh_management() -> void:
	if colony_management == null or not colony_management.visible:
		return
	var logistics = colony.logistics
	var result := ""
	match colony_management.section_name():
		"Overview":
			result = "Population: %d | Storage: %d / %d\nDrops: %d | Mining: %d | Timber: %d | Building: %d" % [colony.colonists.size(), logistics.stored_units(), logistics.capacity, logistics.unhauled_units(), colony.mining.designations.size(), colony.woodcut.designations.size(), colony.builder.orders.size()]
			result += "\n\n"+colony.quests.rank_summary()+"\n"+colony.quests.summary()
		"Quest Journal":
			var new_guide := _journal_rank_guidance()
			if journal_rank_guide != new_guide and quest_feedback == journal_rank_guide: quest_feedback = ""
			journal_rank_guide = new_guide
			var lines := PackedStringArray([colony.quests.rank_summary()])
			if not quest_feedback.is_empty(): lines.append(quest_feedback)
			if not journal_rank_guide.is_empty() and journal_rank_guide != quest_feedback: lines.append(journal_rank_guide)
			lines.append(colony.quests.summary(_quest_category(),true))
			result = "\n".join(lines)
		"Colonists":
			var lines := PackedStringArray()
			for worker in colony.colonists:
				var role: String = "Timber" if worker.job_role == "Woodcutter" else worker.job_role
				lines.append("%s  |  %s  |  %s" % [worker.display_name, role, colony.worker_status(worker)])
			result = "\n".join(lines) if not lines.is_empty() else "No colonists."
		"Work orders":
			var waiting := PackedStringArray()
			var counts := {}
			for p in colony.builder.orders:
				var reason: String = colony.builder.order_status(p)
				counts[reason] = int(counts.get(reason,0))+1
			for reason in counts: waiting.append("Build: %d × %s" % [int(counts[reason]),reason])
			counts.clear()
			for key in colony.dig.columns:
				var reason: String = colony.dig.column_status(key)
				counts[reason] = int(counts.get(reason,0))+1
			for reason in counts: waiting.append("Dig: %d × %s" % [int(counts[reason]),reason])
			waiting.append("High priority: %d excavation columns / %d build orders" % [colony.dig.priority_columns.size(),colony.builder.priority_orders.size()])
			if not pending_area.is_empty(): waiting.append("Waiting for queue space: %d area columns" % (int(pending_area["count"])-int(pending_area["cursor"])))
			result = "Completed this session: %d mined, %d built\n" % [session_mined,session_built]
			result += "Excavation: %d blocks remaining | %d active targets | %d paused columns\nMine assigned: %d | Timber: %d | Build: %d remaining, %d assigned, %d paused\n%s" % [colony.dig.remaining_blocks(),colony.dig.active.size(),colony.dig.paused_columns.size(),colony.mining.assignments.size(),colony.woodcut.designations.size(),colony.builder.orders.size(),colony.builder.assignments.size(),colony.builder.paused_orders.size(),"\n".join(waiting)]
		"Inventory":
			var lines := PackedStringArray(["Material — Main / Satellite / Reserved (included) / Available main / Ground / Cargo / Build escrow / Production escrow / Total"])
			var ledger := colony.inventory_ledger()
			for item in ResourceTypes.ITEMS:
				var row: Dictionary = ledger[item]
				if row["total"] == 0 and row["reserved"] == 0: continue
				lines.append("%s — %d / %d / %d / %d / %d / %d / %d / %d / %d" % [ResourceTypes.display_name(item),row["main"],row["satellite"],row["reserved"],row["available_main"],row["ground"],row["cargo"],row["build"],row["production"],row["total"]])
			if lines.size() == 1: lines.append("No material stock or escrow.")
			lines.append("Claims are included in stored stock; built terrain and consumed resources excluded.")
			result = "\n".join(lines)+"\n\n"+colony.daily_economy.summary()
		"Storage":
			result = "Main: %d / %d | Incoming: %d | Free: %d\nFilter: %s" % [logistics.stored_units(), logistics.capacity, logistics.incoming_units(), logistics.free_units(), "All resources" if logistics.accepted_item == 0 else ResourceTypes.display_name(logistics.accepted_item)]
			for id in logistics.satellites:
				var row: Dictionary = logistics.satellites[id]
				result += "\nSatellite %d: %d / %d | %s" % [id,logistics.satellite_stored(id),int(row["capacity"]),"Exporting" if bool(row["export"]) else "Receiving"]
		"Production":
			var recipe := Recipes.recipe(colony.craft.recipe_id)
			var input := int(recipe["input"])
			var output := int(recipe["output"])
			result = "%s | Builder with mallet\n%s\nQueued batches: %d / 16 | Repeat: %s\nAvailable %s: %d | Stored %s: %d | Total output: %d\n%s" % ["Stockpile workshop" if colony.craft.station == null else "Workshop %s | Delivered %s: %d" % [str(colony.craft.station),colony.craft.input_name(),colony.craft.buffered],colony.craft.recipe_label(),colony.craft.queue_size(),colony.craft.repeat_label(),colony.craft.input_name(),logistics.available_units(input),colony.craft.output_name(),int(logistics.inventory.get(output,0)),logistics.supply_units(output),colony.craft.issue()]
			result += "\nQueue: " + colony.craft.queue_label() + (" | PAUSED" if colony.craft.paused else "")
			result += "\n\nFurnace: %s | Ore buffered: %d | Wood fuel: %d\n%s\nQueued: %d / 16 | Repeat: %s\n%s" % ["Not designated" if colony.furnace.station == null else str(colony.furnace.station),colony.furnace.buffered,logistics.available_units(ResourceTypes.WOOD),colony.furnace.recipe_label(),colony.furnace.queue_size(),colony.furnace.repeat_label(),colony.furnace.issue()]
			result += "\nQueue: " + colony.furnace.queue_label() + (" | PAUSED" if colony.furnace.paused else "")
		"Construction":
			result = colony.builder.construction_summary()+"\n\n"+_housing_summary()+"\n"+_station_rooms()
		"Zones":
			result = "Depot: %s | Selection: %d columns\nClaimed chunks: %d / %d (%d blocks)" % [str(logistics.depot),selection_count(),world.land_claims.owned.size(),World.LandClaims.LIMIT,world.land_claims.owned.size()*World.CHUNK_SIZE*World.CHUNK_SIZE]
		"Research":
			result = colony.research_summary()
		"Exploration & trade":
			result = colony.settlement_progress.exploration_summary(colony.logistics,colony.clock.day())
		"Events & alerts":
			result = colony.events.summary(colony.clock.ticks)+"\n\n"+("No active alerts." if active_alerts.is_empty() else "\n\n".join(active_alerts))
		"Needs & health":
			var lines := PackedStringArray([_housing_summary()])
			lines.append("Food: %d | Drinking water: %d | Shores: %d / %d" % [logistics.available_units(ResourceTypes.FOOD),logistics.available_units(ResourceTypes.DRINKING_WATER),colony.water.sites.size(),WaterJobs.MAX_SITES])
			var living := colony.living_workers()
			var food_seconds := Balance.reserve_seconds(logistics.available_units(ResourceTypes.FOOD),living,Needs.MEAL_RELIEF,Balance.HUNGER_PER_SECOND)
			var water_seconds := Balance.reserve_seconds(logistics.available_units(ResourceTypes.DRINKING_WATER),living,Needs.DRINK_RELIEF,Balance.THIRST_PER_SECOND)
			lines.append("Stock reserve (average): food %.1f min | water %.1f min at 1x" % [food_seconds/60.0,water_seconds/60.0])
			if living > 0 and (logistics.available_units(ResourceTypes.FOOD) < living*Balance.LOW_PER_WORKER or logistics.available_units(ResourceTypes.DRINKING_WATER) < living*Balance.LOW_PER_WORKER):
				lines.append("Food or water low/exhausted. Assign Farmer/Hauler, farm plots and dry shoreline collection sites. Starvation damage is paused.")
			for worker in colony.colonists:
				if worker.health <= 25.0 or worker.stamina <= 25.0 or worker.hunger >= Balance.WARNING or worker.thirst >= Balance.WARNING:
					lines.append("%s — HP %d | Energy %d | Hunger %d | Thirst %d" % [worker.display_name, int(worker.health), int(worker.stamina), int(worker.hunger), int(worker.thirst)])
			result = "\n".join(lines) if not lines.is_empty() else "No colonists currently at urgent wellbeing thresholds."
		"Farming & animals":
			var farm_lines := PackedStringArray(["Plots: %d / %d | Food: %d" % [colony.farm.plots.size(),FarmJobs.MAX_PLOTS,logistics.available_units(ResourceTypes.FOOD)]])
			farm_lines.append("Hares visible nearby: %d" % wildlife.animals.size())
			for key in wildlife.animals:
				var animal: Dictionary = wildlife.animals[key]
				farm_lines.append("Hare %s — %s | %s" % [str(key),animal["activity"],str(animal["position"])])
			farm_lines.append("Find farm animals: %s | Hares at farm: %d / %d" % ["ON" if wildlife.husbandry_enabled else "OFF",wildlife.tamed.size(),Wildlife.MAX_TAMED])
			farm_lines.append(colony.environment_summary())
			farm_lines.append("Water collection speed: %.0f%%. Moisture from still water within 2 blocks, at soil level or one below." % (colony.water.collection_rate*100.0))
			for plot in colony.farm.plots: farm_lines.append("%s — %s | %s | Growth %.0f%%" % [str(plot),colony.farm.stage_label(plot),"Irrigated" if colony.farm.irrigated(plot) else "Dry",colony.farm.plot_growth_rate(plot)*100.0])
			result = "\n".join(farm_lines)
		"Schedule":
			var schedule_lines := PackedStringArray([colony.environment_summary()])
			schedule_lines.append("%s | %s | %s" % [colony.clock.clock_label(),colony.clock.period(),"Paused" if simulation_speed == 0.0 else "%dx" % int(simulation_speed)])
			schedule_lines.append("Day shift 06:00–21:00; night shift reverses preference. Change shift in Profile.")
			schedule_lines.append("Finish current job first. Food/water shortages override night preference for producers.")
			for worker in colony.colonists:
				if worker.health > 0.0:
					schedule_lines.append("%s — %s shift | %s | %s" % [worker.display_name,worker.work_shift.capitalize(),"Rest preferred" if colony.night_rest_preferred(worker) else "Work allowed",worker.activity])
			result = "\n".join(schedule_lines)
		"Game & settings":
			result = "Local offline world | Camera sensitivity: %.1fx | FPS: %d" % [camera_sensitivity, Engine.get_frames_per_second()]
			if debug_active:
				result += "\nDebug sandbox: normal save disabled."
		"Help":
			result = "World gestures: one finger pan; two fingers rotate or pinch. Work taps depend on active mode."
		_:
			result = "Interface preview only — no gameplay data is available yet."
	colony_management.set_live_summary(result)

func _dock_hud_panel(parent: Control, skin: Theme, bottom: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.theme = skin
	panel.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN if bottom else Control.GROW_DIRECTION_END
	parent.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if bottom else Control.PRESET_TOP_WIDE)
	_apply_hud_safe_area(parent,panel,bottom)
	parent.resized.connect(func(): _apply_hud_safe_area(parent,panel,bottom))
	return panel

func _hud_safe_margins(parent: Control) -> Vector4:
	var margins := Vector4(12,12,12,12)
	if OS.has_feature("mobile"):
		var safe := DisplayServer.get_display_safe_area()
		if safe.has_area():
			var inverse := parent.get_viewport().get_screen_transform().affine_inverse()
			var start: Vector2 = inverse * Vector2(safe.position)
			var end: Vector2 = inverse * Vector2(safe.end)
			margins += Vector4(maxf(0,start.x),maxf(0,start.y),maxf(0,parent.size.x-end.x),maxf(0,parent.size.y-end.y))
	return margins

func _apply_hud_safe_area(parent: Control,panel: PanelContainer,bottom: bool) -> void:
	var margins := _hud_safe_margins(parent)
	panel.offset_left = margins.x
	panel.offset_right = -margins.z
	panel.offset_top = -margins.w if bottom else margins.y
	panel.offset_bottom = -margins.w if bottom else margins.y

func _make_storage_dialog(layer: CanvasLayer, skin: Theme) -> void:
	storage_dialog = AcceptDialog.new()
	storage_dialog.title = "Stockpile"
	storage_dialog.theme = skin
	storage_dialog.ok_button_text = "Close"
	layer.add_child(storage_dialog)
	var body := VBoxContainer.new()
	body.custom_minimum_size.x = 320
	var scroll := MobileScroll.new()
	scroll.custom_minimum_size = Vector2(340,300)
	storage_dialog.add_child(scroll)
	scroll.add_child(body)
	storage_site_selector = OptionButton.new()
	storage_site_selector.custom_minimum_size.y = 56
	body.add_child(storage_site_selector)
	storage_site_selector.item_selected.connect(_select_storage_site)
	storage_summary = Label.new()
	storage_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(storage_summary)
	var filter_label := Label.new()
	filter_label.text = "Accept new deliveries"
	body.add_child(filter_label)
	storage_filter = OptionButton.new()
	storage_filter.custom_minimum_size.y = 56
	storage_filter.add_item("All resources",0)
	for item in ResourceTypes.ITEMS:
		storage_filter.add_item(ResourceTypes.display_name(item),item)
	body.add_child(storage_filter)
	storage_filter.item_selected.connect(_set_storage_filter)
	storage_expand = Button.new()
	storage_expand.text = "Expand capacity +512 (prototype)"
	storage_expand.custom_minimum_size.y = 56
	Frontier.decorate(storage_expand,"plus")
	body.add_child(storage_expand)
	storage_expand.pressed.connect(_expand_storage)
	storage_priority = OptionButton.new()
	storage_priority.custom_minimum_size.y = 56
	for label in ["Priority: Low","Priority: Normal","Priority: High"]: storage_priority.add_item(label)
	body.add_child(storage_priority)
	storage_priority.item_selected.connect(_set_storage_priority)
	storage_export = CheckButton.new()
	storage_export.text = "Export stored goods"
	storage_export.custom_minimum_size.y = 56
	body.add_child(storage_export)
	storage_export.toggled.connect(_set_storage_export)
	storage_export_target = OptionButton.new()
	storage_export_target.custom_minimum_size.y = 56
	body.add_child(storage_export_target)
	storage_export_target.item_selected.connect(_set_storage_export_target)
	storage_auto_balance = CheckButton.new()
	storage_auto_balance.text = "Auto-balance overflow"
	storage_auto_balance.custom_minimum_size.y = 56
	body.add_child(storage_auto_balance)
	storage_auto_balance.toggled.connect(_set_storage_auto_balance)
	var add := Button.new()
	add.text = "Add satellite stockpile"
	add.custom_minimum_size.y = 56
	body.add_child(add)
	add.pressed.connect(func():
		storage_dialog.hide()
		select_action("Add Stockpile"))
	storage_remove = Button.new()
	storage_remove.text = "Remove empty satellite"
	storage_remove.custom_minimum_size.y = 56
	body.add_child(storage_remove)
	storage_remove.pressed.connect(_remove_storage_site)
	storage_feedback = Label.new()
	storage_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(storage_feedback)
	MobileScroll.allow_swipe_from_rows(body)
	Frontier.decorate(storage_dialog.get_ok_button(),"close")

func _refresh_storage_dialog() -> void:
	if storage_dialog == null: return
	var logistics = colony.logistics
	if selected_storage_id != 0 and not logistics.satellites.has(selected_storage_id): selected_storage_id = 0
	var ids: Array = [0]
	ids.append_array(logistics.satellites.keys())
	var rebuild := storage_site_selector.item_count != ids.size()
	if not rebuild:
		for i in ids.size():
			if storage_site_selector.get_item_id(i) != int(ids[i]): rebuild = true; break
	if rebuild:
		storage_site_selector.clear()
		storage_site_selector.add_item("Main depot",0)
		for id in logistics.satellites: storage_site_selector.add_item("Satellite %d" % id,int(id))
	storage_site_selector.select(storage_site_selector.get_item_index(selected_storage_id))
	var main := selected_storage_id == 0
	storage_priority.visible = not main
	storage_export.visible = not main
	storage_export_target.visible = not main
	storage_auto_balance.visible = not main
	storage_remove.visible = not main
	for item in [ResourceTypes.FOOD,ResourceTypes.DRINKING_WATER]:
		storage_filter.set_item_disabled(storage_filter.get_item_index(item),not main)
	if main:
		storage_summary.text = "Main: %d / %d | Incoming: %d | Free: %d\nTotal colony storage: %d units" % [logistics.stored_units(),logistics.capacity,logistics.incoming_units(),logistics.free_units(),logistics.total_stored_units()]
		storage_expand.disabled = logistics.capacity >= logistics.MAX_CAPACITY
		storage_filter.select(storage_filter.get_item_index(logistics.accepted_item))
	else:
		var row: Dictionary = logistics.satellites[selected_storage_id]
		var stored: int = logistics.satellite_stored(selected_storage_id)
		storage_summary.text = "Satellite %d at %s\nStored: %d / %d | Incoming: %d | Free: %d\nGoods can be exported to another receiving satellite or main depot. Wood and Planks can be supplied directly to building orders. Other consumers use main stock." % [selected_storage_id,str(row["position"]),stored,int(row["capacity"]),logistics.incoming_units(selected_storage_id),logistics.satellite_free(selected_storage_id)]
		storage_expand.disabled = int(row["capacity"]) >= logistics.MAX_CAPACITY
		storage_filter.select(storage_filter.get_item_index(int(row["filter"])))
		storage_priority.select(int(row["priority"])+1)
		storage_export.set_pressed_no_signal(bool(row["export"]))
		storage_auto_balance.set_pressed_no_signal(bool(row.get("auto_balance",false)))
		storage_auto_balance.disabled = bool(row["export"])
		storage_export_target.clear()
		storage_export_target.add_item("Export to main depot",0)
		for id in logistics.satellites:
			if int(id) == selected_storage_id: continue
			storage_export_target.add_item("Export to satellite %d" % id,int(id))
			storage_export_target.set_item_disabled(storage_export_target.item_count-1,bool(logistics.satellites[id]["export"]))
		storage_export_target.select(storage_export_target.get_item_index(int(row.get("export_target",0))))
		storage_remove.disabled = stored > 0 or logistics.incoming_units(selected_storage_id) > 0 or logistics.transfer_sources.values().has(selected_storage_id)

func _select_storage_site(index: int) -> void:
	selected_storage_id = storage_site_selector.get_item_id(index)
	storage_feedback.text = ""
	_refresh_storage_dialog()

func _set_storage_filter(index: int) -> void:
	var item := storage_filter.get_item_id(index)
	var logistics = colony.logistics
	if selected_storage_id == 0: logistics.set_filter(item)
	elif logistics.satellites.has(selected_storage_id):
		var row: Dictionary = logistics.satellites[selected_storage_id]
		logistics.configure_satellite(selected_storage_id,item,int(row["priority"]),bool(row["export"]))
	_refresh_storage_dialog()

func _set_storage_priority(index: int) -> void:
	var logistics = colony.logistics
	if not logistics.satellites.has(selected_storage_id): return
	var row: Dictionary = logistics.satellites[selected_storage_id]
	logistics.configure_satellite(selected_storage_id,int(row["filter"]),index-1,bool(row["export"]))
	_refresh_storage_dialog()

func _set_storage_export(enabled: bool) -> void:
	var logistics = colony.logistics
	if not logistics.satellites.has(selected_storage_id): return
	var row: Dictionary = logistics.satellites[selected_storage_id]
	logistics.configure_satellite(selected_storage_id,int(row["filter"]),int(row["priority"]),enabled)
	storage_feedback.text = "Haulers transfer stock when the chosen receiving site accepts it and has space." if enabled else "Satellite accepts new material deliveries."
	_refresh_storage_dialog()

func _set_storage_export_target(index: int) -> void:
	var target := storage_export_target.get_item_id(index)
	if colony.logistics.set_export_target(selected_storage_id,target):
		storage_feedback.text = "New transfers use this destination. Existing cargo keeps its destination."
	else:
		storage_feedback.text = "Choose a receiving stockpile."
	_refresh_storage_dialog()

func _set_storage_auto_balance(enabled: bool) -> void:
	if colony.logistics.set_auto_balance(selected_storage_id,enabled):
		storage_feedback.text = "Idle Haulers move overflow at 80% full to receiving sites below 50%." if enabled else "Automatic overflow balancing disabled; existing cargo continues."
	_refresh_storage_dialog()

func _remove_storage_site() -> void:
	if colony.logistics.remove_satellite(selected_storage_id):
		selected_storage_id = 0
		storage_feedback.text = "Empty satellite removed."
		refresh_stockpile()
	else: storage_feedback.text = "Drain stock and finish deliveries first."
	_refresh_storage_dialog()

func _expand_storage() -> void:
	var logistics = colony.logistics
	var expanded: bool = logistics.expand_capacity() if selected_storage_id == 0 else logistics.expand_satellite(selected_storage_id)
	if expanded:
		_refresh_storage_dialog()
		update_info()

func _make_debug_dialog(layer: CanvasLayer, skin: Theme) -> void:
	debug_dialog = AcceptDialog.new()
	debug_dialog.title = "Developer sandbox"
	debug_dialog.ok_button_text = "Close"
	debug_dialog.theme = skin
	layer.add_child(debug_dialog)
	Frontier.decorate(debug_dialog.get_ok_button(),"close")
	var scroll := MobileScroll.new()
	scroll.custom_minimum_size = Vector2(380,340)
	debug_dialog.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",8)
	scroll.add_child(body)
	var warning := Label.new()
	warning.text = "Start checkpoints your normal save. All later changes are temporary. Exit discards the sandbox and reloads the checkpoint."
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(warning)
	debug_start = _debug_button(body,"Start sandbox","play",_start_debug_sandbox)
	debug_actions = VBoxContainer.new()
	body.add_child(debug_actions)
	debug_population = Label.new()
	debug_actions.add_child(debug_population)
	debug_role = OptionButton.new()
	debug_role.custom_minimum_size.y = 56
	for role in Developer.ROLES:
		debug_role.add_item("Timber" if role == "Woodcutter" else role)
	debug_actions.add_child(debug_role)
	_debug_button(debug_actions,"Add colonist","colonist",_debug_add_colonist)
	_debug_button(debug_actions,"Grant 100 of each test resource","stockpile",_debug_grant_stock)
	_debug_button(debug_actions,"Restore living workers' needs","health",_debug_reset_needs)
	_debug_button(debug_actions,"Stress needs (90 hunger/thirst)","warning",_debug_stress_needs)
	_debug_button(debug_actions,"Pause / resume simulation","pause",_debug_toggle_pause)
	_debug_button(debug_actions,"Step simulation 0.25 s","fast_forward",_debug_step)
	for command in ["Generate test quest","Complete test quest","Fail test quest","Inspect quests"]:
		_debug_button(debug_actions,command,"checklist",_debug_quest.bind(command))
	_debug_button(debug_actions,"Show performance stats","info",_debug_show_stats)
	_debug_button(debug_actions,"Discard sandbox & reload","refresh",_debug_exit)
	debug_feedback = Label.new()
	debug_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(debug_feedback)
	MobileScroll.allow_swipe_from_rows(body)
	debug_actions.hide()

func _debug_button(parent: VBoxContainer, label: String, icon_id: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	Frontier.decorate(button,icon_id,"FrontierUtility")
	parent.add_child(button)
	button.pressed.connect(action)
	return button

func _open_debug_dialog() -> void:
	_reset_touch_gesture()
	debug_population.text = "Colonists: %d / %d" % [colony.colonists.size(),Developer.MAX_COLONISTS]
	_show_hud_window(debug_dialog, Vector2i(460, 456))

func _start_debug_sandbox() -> void:
	if not Developer.available() or debug_active: return
	if not save_colony():
		debug_feedback.text = "Checkpoint failed. Debug sandbox not started."
		return
	debug_active = true
	debug_badge.text = "DEBUG ON"
	debug_badge.theme_type_variation = "FrontierDanger"
	debug_start.hide()
	debug_actions.show()
	debug_feedback.text = "Sandbox active. Normal save is protected."
	update_info()

func _debug_quest(command: String) -> void:
	if not _debug_ready(): return
	var quests = colony.quests
	match command:
		"Generate test quest": quests.generate_test_quest()
		"Complete test quest": quests.record("sandbox_delivery")
		"Fail test quest": quests.fail_test_quest()
		"Inspect quests":
			var rows := PackedStringArray()
			for id in quests.quest_ids: rows.append("%s · %s" % [id,quests.state(id)])
			debug_feedback.text = "\n".join(rows)
			return
	debug_feedback.text = "Test Delivery · "+quests.state(quests.TEST)

func _debug_ready() -> bool:
	return Developer.available() and debug_active

func _debug_add_colonist() -> void:
	if not _debug_ready(): return
	if colony.colonists.size() >= Developer.MAX_COLONISTS:
		debug_feedback.text = "Debug population limit reached."
		return
	# Bounded search near the depot; never spawn inside another worker or a tree.
	var origin := colony.logistics.depot
	var tree_cache: Dictionary = {}
	for radius in range(0,7):
		for z in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(z)) != radius: continue
				var cell := Vector3i(origin.x+x,0,origin.z+z)
				var key := world.chunk_of(cell)
				if not chunks.has(key): continue
				if not tree_cache.has(key):
					tree_cache[key] = Decor.tree_positions(world,key)
				for y in range(World.HEIGHT-2,0,-1):
					cell.y = y
					if not Nav.standable(world,cell): continue
					if tree_cache[key].has(cell) and not colony.woodcut.harvested.has(cell): break
					if cell == colony.logistics.depot: break
					var worker := Developer.add_colonist(colony,cell,Developer.ROLES[debug_role.selected])
					if worker != null:
						worker.progression_enabled = true
						var view := ColonistView.new()
						add_child(view)
						view.setup(worker)
						colonist_views[worker.id] = view
						debug_population.text = "Colonists: %d / %d" % [colony.colonists.size(),Developer.MAX_COLONISTS]
						debug_feedback.text = "%s spawned. Select their Profile to edit job or name." % worker.display_name
						update_info()
						return
					break
	debug_feedback.text = "No free loaded spawn cell near the stockpile."

func _debug_grant_stock() -> void:
	if not _debug_ready(): return
	Developer.grant_stock(colony)
	refresh_stockpile()
	debug_feedback.text = "Granted dirt, stone, wood, copper, silver and gold (100 each, capped)."
	update_info()

func _debug_reset_needs() -> void:
	if not _debug_ready(): return
	Developer.reset_needs(colony)
	debug_feedback.text = "Living workers' needs restored."

func _debug_stress_needs() -> void:
	if not _debug_ready(): return
	Developer.stress_needs(colony)
	debug_feedback.text = "Living workers' hunger/thirst set to 90 and stamina to 20."

func _debug_toggle_pause() -> void:
	if not _debug_ready(): return
	simulation_speed = 1.0 if simulation_speed == 0.0 else 0.0
	_debug_refresh_speed()
	debug_feedback.text = "Paused." if simulation_speed == 0.0 else "Running at 1x."

func _debug_refresh_speed() -> void:
	speed_button.text = "Pause" if simulation_speed == 0.0 else "%dx" % int(simulation_speed)
	speed_button.icon = Frontier.icon("pause" if simulation_speed == 0.0 else "play")

func _debug_step() -> void:
	if not _debug_ready(): return
	simulation_speed = 0.0
	_debug_refresh_speed()
	colony.advance(Colony.STEP)
	refresh_stockpile()
	update_info()
	debug_feedback.text = "Advanced one 0.25-second simulation tick."

func _debug_show_stats() -> void:
	if not _debug_ready(): return
	diagnostics_button.set_pressed_no_signal(true)
	_toggle_diagnostics(true)
	debug_dialog.hide()

func _debug_exit() -> void:
	if not _debug_ready(): return
	# Reload while save lock remains active. No sandbox writes or archive.
	get_tree().reload_current_scene()

func _toggle_diagnostics(enabled: bool) -> void:
	diagnostics.visible = enabled
	update_info()

func _on_tool_selected(index: int) -> void:
	if index < 0 or index >= TOOL_OPTIONS.size():
		return
	if TOOL_OPTIONS[index] == "Reset Camera":
		reset_camera()
	elif TOOL_OPTIONS[index] == "Center Colony":
		center_colony_camera()
	elif TOOL_OPTIONS[index] == "Camera Speed":
		cycle_camera_sensitivity()
	elif TOOL_OPTIONS[index] == "Storage Settings":
		_reset_touch_gesture()
		_refresh_storage_dialog()
		_show_hud_window(storage_dialog, Vector2i(530, 456))
	elif TOOL_OPTIONS[index] == "New World (Backup)":
		if debug_active:
			status.text = "Exit the debug sandbox before starting a new world."
		else:
			_new_world_dialog.popup_centered(Vector2i(430,510))
	else:
		select_action(TOOL_OPTIONS[index])

func _load_camera_settings() -> void:
	var config := ConfigFile.new()
	if config.load(camera_settings_path) == OK:
		var value = config.get_value("camera","sensitivity",1.0)
		if value is float or value is int:
			set_camera_sensitivity(float(value))

func set_camera_sensitivity(value: float) -> void:
	camera_sensitivity = clampf(value,0.5,1.5) if is_finite(value) else 1.0

func cycle_camera_sensitivity() -> void:
	var next := 0
	for i in CAMERA_SPEEDS.size():
		if CAMERA_SPEEDS[i] > camera_sensitivity + 0.01:
			next = i
			break
	set_camera_sensitivity(CAMERA_SPEEDS[next])
	var config := ConfigFile.new()
	config.set_value("camera","sensitivity",camera_sensitivity)
	var saved := config.save(camera_settings_path) == OK
	if status != null:
		status.text = "Camera speed: %.1fx%s" % [camera_sensitivity,"" if saved else " (not saved)"]

func center_colony_camera() -> void:
	var total := Vector3.ZERO
	var alive := 0
	for colonist in colony.colonists:
		if colonist.health > 0.0:
			total += Vector3(colonist.position) + Vector3(0.5,0.5,0.5)
			alive += 1
	if alive == 0:
		if status != null:
			status.text = "No living colonists to center on"
		return
	focus = total / float(alive)
	camera_dirty = true
	chunk_check_dirty = true
	if status != null:
		status.text = "Camera centered on colony"

func _handle_hud_back() -> void:
	for dialog in [discard_preview_dialog, area_cancel_dialog, _new_world_dialog, layer_dialog, graphics_dialog, debug_dialog, storage_dialog, haven_chat, colonist_profile, colony_management]:
		if is_instance_valid(dialog) and dialog.visible:
			dialog.close_requested.emit()
			if dialog.visible: dialog.hide()
			return
	if mobile_panel.visible or action_mode != "Pan" or camera_control_enabled:
		_close_hud_panel()
	else:
		_show_hud_page("Menu")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and mobile_panel != null:
		_handle_hud_back()
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		clear_build_preview()
		if select_drag_active:
			clear_selection()
		select_drag_active = false
		touch_points.clear()
		pinch_reference_distance = 0.0
		touch_dragged = false
		multi_touch = false
		mouse_dragged = true

func _on_camera_control_toggled(enabled: bool) -> void:
	if enabled:
		clear_build_preview()
		clear_selection()
		if action_mode == "Move colonist":
			_clear_move_group()
			controlled_worker_id = -1
			action_mode = "Pan"
	# Camera ON reserves taps for setting the pivot; gestures work in both modes.
	_reset_touch_gesture()
	camera_control_enabled = enabled
	_update_action_buttons()
	if camera_switch != null:
		camera_switch.text = "Camera ON" if enabled else "Camera OFF"
	if status != null:
		status.text = "Camera ON: tap pivot | 1 finger pan | 2 fingers rotate/pinch" if enabled else "Camera OFF: work taps | 1 finger pan | 2 fingers rotate/pinch"

func reset_camera() -> void:
	_stop_observer()
	_reset_touch_gesture()
	camera_control_enabled = false
	focus = home_focus
	yaw = 0.7
	pitch = 0.785398
	set_zoom(32.0)
	if camera_switch != null:
		camera_switch.set_pressed_no_signal(false)
		camera_switch.text = "Camera OFF"
	_update_action_buttons()
	camera_dirty = true
	chunk_check_dirty = true

func _open_haven_chat() -> void:
	_reset_touch_gesture()
	if haven_chat == null:
		haven_chat = HavenChat.new()
		haven_chat.theme = Frontier.make_theme()
		add_child(haven_chat)
		haven_chat.setup(colony)
	haven_chat.refresh()
	MobileHud.apply_theme(haven_chat.theme)
	_show_hud_window(haven_chat, Vector2i(460, 380))

func _open_colonist_profile() -> void:
	if colonist_profile == null or colony.colonists.is_empty():
		return
	colonist_profile.bind_colony(colony,selected_index)
	_show_hud_window(colonist_profile, Vector2i(490, 456))

func _on_profile_selected(index: int) -> void:
	# Browsing a different profile is not permission to redirect that worker.
	if controlled_worker_id >= 0 and (index < 0 or index >= colony.colonists.size() or colony.colonists[index].id != controlled_worker_id):
		select_action("Pan")
	selected_index = index
	_refresh_worker_buttons()

func _on_profile_settings_changed(index: int) -> void:
	_on_profile_selected(index)
	if debug_active: status.text = "Debug worker settings updated"
	else: status.text = "Worker settings saved" if save_colony() else "Worker settings updated; save failed"

func _on_profile_move_requested(index: int) -> void:
	if index < 0 or index >= colony.colonists.size(): return
	if not _select_worker_for_move(index): return
	# A worker below the terrain surface needs a cutaway before the player
	# can select a destination in the same tunnel.
	_locate_selected_worker()
	colonist_profile.hide()

func _on_profile_locate_requested(index: int) -> void:
	if not _select_worker_for_move(index): return
	_locate_selected_worker()
	if colonist_profile != null: colonist_profile.hide()

func _locate_selected_worker() -> void:
	var c = _controlled_worker()
	if c == null or world == null: return
	var p: Vector3i = c.position
	var cut := World.HEIGHT-1
	# Inspect the actual edited column, not just the generated surface:
	# construction roofs also hide workers and excavated shafts can be open.
	var roof := false
	for y in range(p.y+2,World.HEIGHT):
		var cell := Vector3i(p.x,y,p.z)
		if world.block_at(cell) != World.Block.AIR or world.furniture_blocks(cell):
			roof = true
			break
	if roof or layer_y < World.HEIGHT-1:
		cut = clampi(p.y+1,0,World.HEIGHT-1)
	set_layer_view(cut,true)
	focus = Vector3(p)+Vector3(0.5,0.9,0.5)
	camera_dirty = true
	chunk_check_dirty = true
	status.text = "%s at %s • %s" % [c.display_name,str(p),"Full view" if cut == World.HEIGHT-1 else "Cutaway Y %d" % cut]

func _rescue_selected_worker() -> void:
	var c = _controlled_worker()
	if c == null: return
	# Explicit single-worker command; group Return remains non-destructive.
	if _move_ids().size() != 1:
		status.text = "Select one colonist for rescue"
		return
	status.text = colony.request_rescue_access(c.id)
	_refresh_move_controls()

func _return_selected_workers() -> void:
	var ids := _move_ids()
	if ids.is_empty(): return
	var accepted := 0
	var issue := ""
	for id in ids:
		var result := colony.request_return_to_depot(id)
		if result.is_empty(): accepted += 1
		else: issue = result
	status.text = "Return: %d moving, %d unchanged%s" % [accepted,ids.size()-accepted,(" • "+issue) if not issue.is_empty() else ""]
	_refresh_move_controls()

func _on_profile_job_changed(index: int) -> void:
	_on_profile_selected(index)
	var selected = colony.colonists[index]
	status.text = "%s assigned: %s" % [selected.display_name,selected.job_role]

func _on_profile_tool_changed(index: int) -> void:
	_on_profile_selected(index)
	if debug_active:
		status.text = "Debug tool changed"
	elif save_colony():
		status.text = "Colonist tool saved"
	else:
		status.text = "Tool changed; save failed"

func _on_profile_name_changed(index: int) -> void:
	_on_profile_selected(index)
	if debug_active:
		colonist_profile.set_name_feedback("Name changed for this debug session.")
		status.text = "Debug colonist renamed"
	elif save_colony():
		colonist_profile.set_name_feedback("Name saved.")
		status.text = "Colonist name saved"
	else:
		colonist_profile.set_name_feedback("Name changed, but save failed. Try Save again.")
		status.text = "Name changed; save failed"

# Only a tap on a live worker or the explicit Profile move action arms a
# movement command. The profile's default index never arms a command.
func _controlled_worker():
	for c in colony.colonists:
		if c.id == controlled_worker_id and c.health > 0.0: return c
	return null

func _select_worker_for_move(index: int) -> bool:
	_clear_move_group()
	if index < 0 or index >= colony.colonists.size(): return false
	var c = colony.colonists[index]
	if c.health <= 0.0: return false
	_on_profile_selected(index)
	controlled_worker_id = c.id
	select_action("Move colonist")
	return true

func _clear_move_group() -> void:
	move_group_enabled = false
	move_group_ids.clear()

func _move_ids() -> Array[int]:
	var live: Array[int] = []
	if not move_group_enabled:
		if _controlled_worker() != null: live.append(controlled_worker_id)
		return live
	for c in colony.colonists:
		if c.health > 0.0 and c.id in move_group_ids: live.append(c.id)
	return live

func _toggle_move_group() -> void:
	if _controlled_worker() == null or action_mode != "Move colonist" or camera_control_enabled: return
	if move_group_enabled:
		_clear_move_group()
		status.text = "Single colonist control"
	else:
		move_group_enabled = true
		move_group_ids.clear()
		move_group_ids.append(controlled_worker_id)
		last_inspected_worker = -1
		status.text = "Group ON: tap colonists to add/remove, then tap ground"
	_refresh_move_controls()

func _toggle_group_member(index: int) -> bool:
	if index < 0 or index >= colony.colonists.size(): return false
	var c = colony.colonists[index]
	if c.health <= 0.0: return false
	move_group_ids = _move_ids()
	if c.id in move_group_ids:
		if move_group_ids.size() == 1:
			select_action("Pan")
			return true
		move_group_ids.erase(c.id)
		if controlled_worker_id == c.id:
			controlled_worker_id = move_group_ids[0]
			for i in colony.colonists.size():
				if colony.colonists[i].id == controlled_worker_id: selected_index = i; break
	elif move_group_ids.size() < colony.MAX_MOVE_GROUP: move_group_ids.append(c.id)
	else:
		status.text = "Group limit: %d colonists" % colony.MAX_MOVE_GROUP
		return true
	status.text = "%d selected • Tap ground to move group" % move_group_ids.size()
	_refresh_worker_buttons()
	_refresh_move_controls()
	return true

func _stop_selected_move() -> void:
	var c = _controlled_worker()
	if c == null: return
	var stopped := 0
	for worker_id in _move_ids():
		if colony.cancel_move(worker_id): stopped += 1
	if stopped > 0: status.text = "%d manual moves stopped; autonomous jobs resume." % stopped
	_refresh_move_controls()
	_sync_move_markers()

func _refresh_move_controls() -> void:
	var c = _controlled_worker()
	var active := c != null and action_mode == "Move colonist" and not camera_control_enabled
	if move_controls != null: move_controls.visible = active
	if move_label != null:
		move_label.visible = active
		if active:
			move_label.text = ("%d selected • tap worker to toggle, ground to move" % _move_ids().size()) if move_group_enabled else "%s • %s" % [c.display_name,colony.worker_status(c)]
	if move_group_button != null: move_group_button.text = "Group ON" if move_group_enabled else "Group OFF"
	if stop_move_button != null: stop_move_button.disabled = not active or not _move_ids().any(func(id: int) -> bool: return colony.manual_moves.has(id))

func _make_move_ring(color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.38
	ring.outer_radius = 0.49
	ring.rings = 24
	ring.ring_segments = 6
	node.mesh = ring
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.hide()
	return node

func _sync_move_markers() -> void:
	if not is_inside_tree(): return
	for ring in group_selection_rings: ring.hide()
	for ring in group_destination_rings: ring.hide()
	var c = _controlled_worker()
	var active := c != null and action_mode == "Move colonist" and not camera_control_enabled
	if not active:
		if is_instance_valid(selected_worker_ring): selected_worker_ring.hide()
		if is_instance_valid(move_destination_ring): move_destination_ring.hide()
		return
	if not is_instance_valid(selected_worker_ring):
		selected_worker_ring = _make_move_ring(Color("92d987"))
	if not is_instance_valid(move_destination_ring):
		move_destination_ring = _make_move_ring(Color("f4c56d"))
	var view: Node3D = colonist_views.get(c.id)
	selected_worker_ring.visible = is_instance_valid(view) and view.visible
	if selected_worker_ring.visible:
		selected_worker_ring.global_position = view.global_position+Vector3(0,0.08,0)
	move_destination_ring.hide()
	if colony.manual_moves.has(c.id):
		var destination: Vector3i = colony.manual_moves[c.id]
		if chunks.has(world.chunk_of(destination)) and (layer_y == World.HEIGHT-1 or destination.y <= layer_y+1):
			move_destination_ring.position = Vector3(destination)+Vector3(0.5,0.08,0.5)
			move_destination_ring.show()
	if move_group_enabled:
		var slot := 0
		for id in _move_ids():
			if id == controlled_worker_id: continue
			if slot >= group_selection_rings.size():
				group_selection_rings.append(_make_move_ring(Color("92d987")))
				group_destination_rings.append(_make_move_ring(Color("f4c56d")))
			var member_view: Node3D = colonist_views.get(id)
			var ring := group_selection_rings[slot]
			if is_instance_valid(member_view) and member_view.visible:
				ring.global_position = member_view.global_position+Vector3(0,0.08,0)
				ring.show()
			if colony.manual_moves.has(id):
				var goal: Vector3i = colony.manual_moves[id]
				if chunks.has(world.chunk_of(goal)) and (layer_y == World.HEIGHT-1 or goal.y <= layer_y+1):
					group_destination_rings[slot].position = Vector3(goal)+Vector3(0.5,0.08,0.5)
					group_destination_rings[slot].show()
			slot += 1

func _refresh_worker_buttons() -> void:
	if colony.colonists.is_empty() or selected_index < 0:
		return
	if worker_button != null:
		worker_button.text = "Profile %d" % (selected_index+1)

func test_control(action: String) -> void:
	match action:
		"Reset": reset_camera()
		"1x":
			simulation_speed = fmod(simulation_speed+1.0,4.0)
			speed_button.text = "Pause" if simulation_speed == 0.0 else "%dx" % int(simulation_speed)
			speed_button.icon = Frontier.icon("pause" if simulation_speed == 0.0 else ("play" if simulation_speed == 1.0 else "fast_forward"))

# Godot engine counters, not process RSS or GPU timing. Some release/mobile
# backends do not expose memory counters; show n/a instead of a false zero.
func _memory_label(monitor: int) -> String:
	var bytes: float = Performance.get_monitor(monitor)
	return "%.1f MiB" % (bytes/1048576.0) if bytes > 0.0 else "n/a"

# One existing directional light and ambient environment, updated at HUD cadence.
# No chunk rebuilds, additional shadow casters, or shader/atlas changes.
func _update_daylight() -> void:
	if sun_light == null or daylight_environment == null or _last_light_tick == colony.clock.ticks: return
	_last_light_tick = colony.clock.ticks
	colony._update_environment()
	atmosphere_options = graphics_options.duplicate()
	if int(atmosphere_options.get("weather",0)) == 4:
		atmosphere_options["weather"] = Climate.render_mode(colony.climate_state) if not colony.climate_state.is_empty() else 0
	if is_instance_valid(ambient_weather):
		var mode := int(atmosphere_options.get("weather",0))
		if ambient_weather.mode != (0 if mode == 4 else mode): ambient_weather.set_mode(0 if mode == 4 else mode)
	VisualStyle.lighting(daylight_environment,sun_light,colony.clock.hour(),colony.clock.daylight(),atmosphere_options,layer_y == World.HEIGHT-1)
	sky_atmosphere.set_viewport_size(get_viewport().get_texture().get_size())
	sky_atmosphere.apply(daylight_environment,colony.clock.hour(),colony.clock.daylight(),atmosphere_options,layer_y == World.HEIGHT-1)

func update_info() -> void:
	_update_daylight()
	if is_instance_valid(haven_chat) and haven_chat.visible: haven_chat.refresh()
	# Sync ordinary designations created by the objective planner.
	for p in colony.woodcut.designations: show_woodcut_marker(p)
	for p in woodcut_markers.keys():
		if not colony.woodcut.designations.has(p): remove_woodcut_marker(p)
	_refresh_workshop_marker()
	_refresh_furnace_marker()
	_refresh_beacon_marker()
	active_alerts = Alerts.current(colony)
	var event_notice := colony.events.notice()
	if not event_notice.is_empty(): active_alerts.append(event_notice)
	if alerts_button != null:
		var alert_text := tr("Alerts %d") % active_alerts.size()
		if alerts_button.text != alert_text: alerts_button.text = alert_text
		alerts_button.visible = not active_alerts.is_empty()
	if clock_label != null:
		var time_text := colony.clock.clock_label()
		if clock_label.text != time_text: clock_label.text = time_text
		var detail := colony.clock.period()
		if not colony.climate_state.is_empty():
			detail += " · "+Climate.SEASONS[int(colony.climate_state["season"])]+" / "+Climate.WEATHER[int(colony.climate_state["weather"])]
		if speed_button != null and speed_button.tooltip_text != detail: speed_button.tooltip_text = detail
	if colonist_profile != null and colonist_profile.visible:
		colonist_profile.refresh()
	if storage_dialog != null and storage_dialog.visible:
		_refresh_storage_dialog()
	if colony_management != null and colony_management.visible:
		if colony_management.section_name() != "Quest Journal" or journal_rank_guide != _journal_rank_guidance():
			_refresh_management()
	if action_mode == "Move colonist" and _controlled_worker() == null:
		var live := _move_ids()
		if move_group_enabled and not live.is_empty():
			controlled_worker_id = live[0]
			move_group_ids = live
			for i in colony.colonists.size():
				if colony.colonists[i].id == controlled_worker_id: selected_index = i; break
			_refresh_worker_buttons()
		else: select_action("Pan")
	_refresh_move_controls()
	if area_confirm != null and (selection_stage == 2 or action_mode == "Place"): _update_action_buttons()
	if info == null: return
	var amounts := [colony.colonists.size(),colony.logistics.available_units(ResourceTypes.WOOD),colony.logistics.available_units(World.Block.STONE),colony.logistics.available_units(ResourceTypes.FOOD),colony.logistics.available_units(ResourceTypes.DRINKING_WATER)]
	for i in resource_labels.size():
		var value := str(amounts[i])
		if resource_labels[i].text != value: resource_labels[i].text = value
	info.visible = debug_active
	if debug_active and info.text != tr("DEBUG"): info.text = tr("DEBUG")
	if diagnostics == null or not diagnostics.visible:
		return
	diagnostics.text = "FPS %d | Chunks %d | Queue %d | Mesh %s | Gravity/s %d | AI/s %d\nTime %ds | Dig %d" % [Engine.get_frames_per_second(),chunks.size(),pending.size(),"BUSY" if worker.is_started() else "idle",gravity_probes_per_sec,job_searches_per_sec,int(colony.elapsed),colony.dig.columns.size()]
	diagnostics.text += "\nDraw %d | Prim %d | Frame %.1f ms | Tex %s | Engine %s" % [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),Performance.get_monitor(Performance.TIME_PROCESS)*1000.0,_memory_label(Performance.RENDER_TEXTURE_MEM_USED),_memory_label(Performance.MEMORY_STATIC)]
	diagnostics.text += "\nLast spike: "+_perf_last_spike
	if selected_index >= 0 and selected_index < colony.colonists.size():
		var c = colony.colonists[selected_index]
		diagnostics.text += "\n%s / %s / %s | HP %d | Stamina %d" % [c.display_name,c.job_role,c.activity,int(c.health),int(c.stamina)]


func save_colony() -> bool:
	if debug_active or _save_load_invalid:
		return false
	# A manual save or backup must follow any older autosave.
	if _autosave_worker.is_started(): _autosave_worker.wait_to_finish()
	return Save.write_snapshot(SAVE_PATH,_capture_colony_save())

func _capture_colony_save() -> Dictionary:
	return Save.capture(world,colony.mining.jobs_snapshot(),colony.logistics.snapshot(),colony.woodcut.snapshot(),colony.dig.snapshot(),colony.worker_roles(),colony.builder.snapshot(),colony.worker_names(),colony.worker_tools(),colony.recovery_enabled,colony.farm.snapshot(),colony.water.snapshot(),colony.worker_needs(),colony.clock.ticks,colony.production_snapshot(),colony.worker_equipment(),colony.beacon.snapshot(),colony.worker_settings())

func _new_world_with_backup() -> void:
	if debug_active or _new_world_dialog == null: return
	var config := _new_world_dialog.configuration()
	if config.is_empty():
		status.text = "Invalid seed; original world unchanged"
		return
	var fresh := World.new(int(config["seed"]),World.GENERATOR_V3,config["settings"])
	# Stage the replacement before archiving. Never drop the previous world
	# if staging fails, and keep the archive if activation fails.
	var staged := SAVE_PATH+".new"
	if not Save.save(fresh,staged):
		status.text = "Could not stage new world; original world unchanged"
		return
	if not _save_load_invalid and not save_colony():
		DirAccess.remove_absolute(staged)
		status.text = "Could not save current world; reset cancelled"
		return
	var backup := ""
	if FileAccess.file_exists(SAVE_PATH):
		backup = Save.archive(SAVE_PATH)
		if backup.is_empty():
			DirAccess.remove_absolute(staged)
			status.text = "World backup failed: original save unchanged"
			return
	if DirAccess.rename_absolute(staged,SAVE_PATH) != OK:
		if not backup.is_empty() and DirAccess.rename_absolute(backup,SAVE_PATH) != OK:
			_save_load_invalid = true
			status.text = "Activation failed; recover original from "+backup
		else: status.text = "Activation failed; original world unchanged"
		return
	# Do not autosave the old in-memory world over the staged replacement.
	_save_load_invalid = true
	get_tree().reload_current_scene()

## Read-only, revision-pinned snapshots for background mesh generation.
## The old code copied all persisted edits for EVERY queued chunk. This
## caches one immutable copy across all chunks until terrain changes.
func _mesh_world_snapshot() -> World:
	if _mesh_snapshot_world == null or _mesh_snapshot_source != world or _mesh_snapshot_revision != world.edit_revision:
		var snapshot := World.new(world.world_seed,world.generator_version,world.generation_settings)
		snapshot.cache_columns = false
		snapshot.edits = world.edits.duplicate()
		_mesh_snapshot_world = snapshot
		_mesh_snapshot_source = world
		_mesh_snapshot_revision = world.edit_revision
	return _mesh_snapshot_world

func adjust_depth(direction: int) -> void:
	dig_depth = clampi(dig_depth+direction,1,colony.dig.MAX_DEPTH)
	if depth_label != null:
		depth_label.text = "Mine depth: %d" % dig_depth
	if selection_stage != 0:
		update_selection_preview()
		_selection_status()

func adjust_place_height(direction: int) -> void:
	place_height = clampi(place_height+direction,1,colony.dig.MAX_DEPTH)
	if place_height_label != null: place_height_label.text = "Height: %d" % place_height
	if selection_stage != 0:
		update_selection_preview()
		_selection_status()

func clear_selection() -> void:
	selection_stage = 0
	area_intent = ""
	_reset_area_options()
	if selection_cells_preview != null: selection_cells_preview.hide()
	if selection_preview != null:
		selection_preview.visible = false
	_update_action_buttons()

func _clear_selection_action() -> void:
	clear_selection()
	select_drag_active = false
	status.text = "Selection cleared; existing work orders kept"

func _selection_status() -> void:
	if selection_stage == 2 and not camera_control_enabled and area_intent.is_empty() and not preferred_area_intent.is_empty():
		_choose_area_intent(preferred_area_intent)
		return
	_update_action_buttons()
	if selection_count() > colony.dig.MAX_COLUMNS:
		status.text = "%d columns selected • Confirm to queue in batches" % selection_count() if _can_batch_area() else "%d columns selected • Large batches use rectangular Area mode" % selection_count()
	elif selection_stage == 1 and not select_drag_active:
		status.text = tr("Drag to select an area, or tap the second corner")
	elif area_editing:
		status.text = "%d cells selected • Tap to add/remove • Done editing to confirm" % selection_count()
	else:
		status.text = "Selected: %d/%d columns | Mine depth %d | Height %d | Place starts at Y %d" % [selection_count(),colony.dig.MAX_COLUMNS,dig_depth,place_height,selection_first.y+1]
		if area_confirm != null:
			match area_intent:
				"Mine":
					var plan := _mine_plan()
					var mode_hint := "Depth %d" % dig_depth
					if area_mine_mode in [TerrainPlan.MineMode.STAIR,TerrainPlan.MineMode.RAMP]:
						if not str(plan.get("issue","")).is_empty():
							status.text = str(plan["issue"])
							_update_action_buttons()
							return
						mode_hint = "%s • Entrance Y %d → floor Y %d" % ["Descending tunnel" if area_mine_mode == TerrainPlan.MineMode.STAIR else "Descending ramp",selection_first.y,selection_first.y-dig_depth]
					if area_mine_mode == TerrainPlan.MineMode.LEVEL: mode_hint = "Level to Y %d" % selection_first.y
					elif area_mine_mode == TerrainPlan.MineMode.TUNNEL: mode_hint = "Tunnel 2 high at Y %d" % selection_first.y
					elif area_mine_mode == TerrainPlan.MineMode.LAYER: mode_hint = "Layer Y %d" % selection_first.y
					status.text = "%d columns • %s • %d solid blocks / %d skipped • Confirm" % [selection_count(),mode_hint,int(plan["blocks"]),int(plan["skipped"])]
				"Place":
					var height_hint := 1 if area_build_mode == TerrainPlan.BuildMode.FLOOR else place_height
					status.text = "%d blocks • Height %d • %s" % [_planned_build_count(),height_hint,"Confirm to queue in batches" if _needs_area_batches() and _can_batch_area() else "%d free build slots" % (BuilderJobs.MAX_ORDERS-colony.builder.orders.size())]
				_: status.text = "%d columns selected • Choose Mine or Place" % selection_count()
	_update_action_buttons()

func selection_count() -> int:
	if selection_stage == 0:
		return 0
	return TerrainPlan.column_count(selection_first,selection_last,area_shape,area_cell_edits)

func update_selection_preview() -> void:
	if selection_preview == null:
		return
	selection_preview.visible = selection_stage != 0
	if selection_cells_preview != null: selection_cells_preview.hide()
	if selection_stage == 0:
		return
	if selection_stage == 2 and selection_count() <= colony.dig.MAX_COLUMNS:
		selection_preview.hide()
		_update_cell_preview()
		return
	var x0 := mini(selection_first.x,selection_last.x)
	var x1 := maxi(selection_first.x,selection_last.x)
	var z0 := mini(selection_first.z,selection_last.z)
	var z1 := maxi(selection_first.z,selection_last.z)
	var mesh := selection_preview.mesh as BoxMesh
	var preview_height := float(place_height) if selection_stage == 2 and area_intent == "Place" else 0.055
	mesh.size = Vector3(float(x1-x0+1),preview_height,float(z1-z0+1))
	var center_y := float(selection_first.y)+1.0+preview_height*0.5
	selection_preview.position = Vector3(float(x0+x1+1)*0.5,center_y,float(z0+z1+1)*0.5)
	var paint := selection_preview.material_override as StandardMaterial3D
	paint.albedo_color = Color(0.9,0.22,0.2,0.35) if area_intent == "Mine" else (Color(0.2,0.72,1.0,0.25) if area_intent == "Place" else Color(0.95,0.76,0.22,0.4))

func _update_cell_preview() -> void:
	if selection_cells_preview == null:
		selection_cells_preview = MultiMeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = mesh
		selection_cells_preview.multimesh = multi
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		paint.no_depth_test = true
		selection_cells_preview.material_override = paint
		selection_cells_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(selection_cells_preview)
	var keys := _selection_columns()
	var bounds: Dictionary = _mine_plan().get("bounds",{}) if area_intent == "Mine" else {}
	var batch := selection_cells_preview.multimesh
	batch.instance_count = keys.size()
	for i in keys.size():
		var key := keys[i]
		var base_y := float(selection_first.y+1)
		var height := 0.07
		var color := Color(0.95,0.76,0.22,0.5)
		if area_intent == "Mine":
			color = Color(0.95,0.22,0.18,0.30)
			if bounds.has(key):
				var limits: Dictionary = bounds[key]
				base_y = float(limits["bottom"])
				height = float(int(limits["top"])-int(limits["bottom"])+1)
				if colony.mining.is_tree_above(Vector3i(key.x,int(limits["top"]),key.y)) or world.furniture_support(Vector3i(key.x,int(limits["top"]),key.y)): color = Color(1.0,0.55,0.15,0.45)
			else:
				color = Color(0.6,0.6,0.6,0.35)
		elif area_intent == "Place":
			height = float(TerrainPlan.build_height(area_build_mode,i,place_height))
			color = Color(0.2,0.72,1.0,0.32)
			if area_material_selector != null and not colony.builder.placement_issue(Vector3i(key.x,int(base_y),key.y),area_material_selector.get_selected_id(),true).is_empty(): color = Color(1.0,0.55,0.15,0.45)
		batch.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3(0.96,height,0.96)),Vector3(float(key.x)+0.5,base_y+height*0.5,float(key.y)+0.5)))
		batch.set_instance_color(i,color)
	selection_cells_preview.show()

func _record_selection(p: Vector3i) -> void:
	if selection_stage == 2 and area_editing:
		var key := Vector2i(p.x,p.z)
		var selected := _selection_columns()
		if selected.size() >= colony.dig.MAX_COLUMNS and not selected.has(key):
			if status != null: status.text = "Selection limited to 64 cells; remove one first"
			return
		var wanted := not selected.has(key)
		var baseline := TerrainPlan.columns(selection_first,selection_last,area_shape)
		if baseline.has(key) == wanted: area_cell_edits.erase(key)
		else: area_cell_edits[key] = wanted
		update_selection_preview()
		_selection_status()
		return
	if selection_stage != 1:
		area_intent = ""
		_reset_area_options()
		selection_first = p
		selection_last = p
		selection_stage = 1
	else:
		selection_last = p
		selection_stage = 2
	update_selection_preview()
	_selection_status()

func _ray_hit(screen: Vector2) -> Dictionary:
	# A tap immediately after a camera gesture must use the latest transform.
	if camera_dirty:
		update_camera()
		camera_dirty = false
	var origin := camera.project_ray_origin(screen)
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin,origin+camera.project_ray_normal(screen)*200.0))

func _select_screen(screen: Vector2) -> void:
	var hit := _ray_hit(screen)
	if hit.is_empty():
		status.text = "No terrain under tap; choose a visible block"
		return
	# Area orders select columns; a visible side face is also a valid corner.
	var normal: Vector3 = hit["normal"]
	var point: Vector3 = hit["position"]
	_record_selection(Vector3i((point-normal*0.01).floor()))

func _mine_selected() -> void:
	var plan := _mine_plan()
	if area_mine_mode in [TerrainPlan.MineMode.STAIR,TerrainPlan.MineMode.RAMP]:
		var issue := str(plan.get("issue",""))
		if not issue.is_empty():
			status.text = issue
			return
		var queued := colony.dig.request_stairs(plan)
		if queued > 0:
			clear_selection()
			action_mode = "Pan"
			status.text = "Descending tunnel queued: %d columns, %d blocks • entrance first" % [queued,int(plan["blocks"])]
		else: status.text = "Descending tunnel unavailable; check the route"
		return
	var harvest := area_mine_mode not in [TerrainPlan.MineMode.TUNNEL,TerrainPlan.MineMode.LAYER]
	var result := WorkOrders.shaped_area(world,colony.mining,colony.woodcut,colony.dig,_selection_columns(),plan["bounds"],harvest,true)
	for tree in result["trees"]:
		show_woodcut_marker(tree)
	status.text = str(result["message"])
	if int(result["columns"]) > 0 or not result["trees"].is_empty():
		clear_selection()
		action_mode = "Pan"

func _place_selected() -> void:
	if world == null or area_material_selector == null or selection_stage != 2: return
	var columns := selection_count()
	var desired := _planned_build_count()
	var available := BuilderJobs.MAX_ORDERS - colony.builder.orders.size()
	if columns > colony.dig.MAX_COLUMNS or desired > available:
		status.text = "Cannot queue %d blocks: %d build slots available. Reduce area or height." % [desired,available]
		return
	var block := area_material_selector.get_selected_id()
	var base_y := selection_first.y + 1
	var area_group: int = colony.builder.begin_area()
	var markers: Array[Vector3i] = []
	var skipped := 0
	var keys := _selection_columns()
	for i in keys.size():
		var height := TerrainPlan.build_height(area_build_mode,i,place_height)
		skipped += _queue_build_column(keys[i],base_y,height,block,area_group,markers)
	var queued := markers.size()

	if queued > 0:
		show_build_markers(markers)
		clear_selection()
		action_mode = "Pan"
	status.text = "Queued %d blocks; %d already built/queued; %d invalid or unsupported. Occupied sites wait for clearance." % [queued,maxi(0,desired-queued-skipped),skipped]

func _queue_build_column(key: Vector2i, base_y: int, height: int, block: int, group: int, markers: Array[Vector3i]) -> int:
	for level in range(height):
		var target := Vector3i(key.x,base_y+level,key.y)
		var support := target+Vector3i.DOWN
		if world.block_at(target) == block or int(colony.builder.orders.get(target,-1)) == block:
			continue
		var accepted := colony.builder.designate_above(target,block,support,true,group) if colony.builder.orders.has(support) else colony.builder.designate(target,block,true,group)
		if not accepted: return height-level
		markers.append(target)
	return 0

func _cancel_area() -> void:
	if selection_stage == 0:
		action_mode = "Cancel"
		status.text = "Cancel: tap a mining designation or tree base"
		return
	if selection_count() <= 0 or selection_count() > colony.dig.MAX_COLUMNS:
		status.text = "Choose up to 64 cells to cancel"
		return
	var keys := _selection_columns()
	var chosen := {}
	for cell in keys: chosen[cell] = true
	for key in colony.dig.owned.keys():
		var p: Vector3i = key
		if chosen.has(Vector2i(p.x,p.z)): remove_mining_marker(p)
	var count := colony.dig.cancel_columns(keys)
	for key in colony.mining.designations.keys():
		var p: Vector3i = key
		if chosen.has(Vector2i(p.x,p.z)):
			colony.mining.cancel(p)
			remove_mining_marker(p)
	for key in colony.woodcut.designations.keys():
		var p: Vector3i = key
		if chosen.has(Vector2i(p.x,p.z)):
			colony.woodcut.cancel(p)
			remove_woodcut_marker(p)
	for key in colony.builder.orders.keys():
		var p: Vector3i = key
		if chosen.has(Vector2i(p.x,p.z)):
			colony.builder.cancel(p)
			remove_build_marker(p)

	status.text = "Cancelled %d excavation columns and work in area" % count
	clear_selection()
	action_mode = "Select"

func _on_place_material_selected(index: int) -> void:
	clear_build_preview()
	place_material = place_material_selector.get_item_id(index)
	_show_place_status()

func _show_place_status() -> void:
	if status == null: return
	if place_material == COPIED_BLUEPRINT:
		status.text = "Copied blueprint: "+BlueprintCopy.cost(copied_blueprint)+". Tap destination to preview; confirm to queue."
	elif place_material == HOUSE_SHELL:
		status.text = "House: 62 components, 124 Wood or 248 Planks (mix by component). Tap to preview; confirm to queue. Includes an openable door, bed and block stairs."
	elif place_material in [BuilderJobs.DOOR_JOB,BuilderJobs.BED_JOB]:
		status.text = "Place %s: preview, then queue. 2 Wood or 4 Planks. Stock: %d Wood / %d Planks." % ["Door" if place_material == BuilderJobs.DOOR_JOB else "Bed",colony.logistics.available_units(ResourceTypes.WOOD),colony.logistics.available_units(ResourceTypes.PLANKS)]
	elif place_material == World.Block.OAK_PLANK:
		status.text = "Place Wood: tap the top or side of a block, then confirm. 2 Wood or 4 Planks. Stock: %d Wood / %d Planks. Hauler + Builder." % [colony.logistics.available_units(ResourceTypes.WOOD),colony.logistics.available_units(ResourceTypes.PLANKS)]
	elif place_material == World.Block.STONE:
		status.text = "Place Stone: tap the top or a supported side, then confirm. 1 Dressed Stone needed; %d available." % colony.logistics.available_units(ResourceTypes.DRESSED_STONE)
	else:
		status.text = "Place Dirt: tap the top or a supported side, then confirm. 1 Dirt needed; %d available. Builder required." % colony.logistics.available_units(World.Block.DIRT)

func _toggle_area_options() -> void:
	area_more_options = not area_more_options
	_update_action_buttons()

func _update_action_buttons() -> void:
	if hud_mode_label != null:
		hud_mode_label.visible = camera_control_enabled or layer_y < World.HEIGHT-1
		hud_mode_label.text = "Camera pivot" if camera_control_enabled else "Underground · Y %d" % layer_y
	var area_ready := not camera_control_enabled and selection_stage == 2
	if selection_actions != null: selection_actions.visible = area_ready
	if mobile_panel != null:
		if area_ready:
			var caption := "Mine" if area_intent == "Mine" else ("Place blocks" if area_intent == "Place" else "Review area")
			mobile_panel.review(caption,status.text)
		elif action_mode == "Place" and _has_placement_preview():
			mobile_panel.review("Review building",status.text)
		elif mobile_panel.page == "Review":
			mobile_panel.close()
		_refresh_hud_destinations()
	if depth_controls != null: depth_controls.visible = area_ready and (area_confirm == null or area_intent == "Mine") or (action_mode == "Mine" and not camera_control_enabled)
	if place_height_controls != null: place_height_controls.visible = area_ready and (area_confirm == null or area_intent == "Place")
	if area_material_selector != null: area_material_selector.visible = area_ready and (area_confirm == null or area_intent == "Place")
	var advanced := area_more_options or area_editing
	if area_more_button != null:
		area_more_button.visible = area_ready
		area_more_button.set_pressed_no_signal(advanced)
		var options_text := tr("Fewer options") if advanced else tr("More options")
		if area_more_button.text != options_text: area_more_button.text = options_text
	if area_shape_selector != null: area_shape_selector.visible = area_ready and advanced
	if area_mine_selector != null: area_mine_selector.visible = area_ready and advanced and area_intent == "Mine"
	if area_build_selector != null: area_build_selector.visible = area_ready and advanced and area_intent == "Place"
	if area_edit_button != null: area_edit_button.visible = area_ready and advanced and _allows_cell_edit()
	if area_ready and depth_controls != null and (not advanced or area_intent == "Mine" and area_mine_mode in [TerrainPlan.MineMode.LEVEL,TerrainPlan.MineMode.TUNNEL,TerrainPlan.MineMode.LAYER]): depth_controls.hide()
	if area_ready and area_intent == "Place" and place_height_controls != null and area_build_mode == TerrainPlan.BuildMode.FLOOR: place_height_controls.hide()
	if area_confirm != null:
		area_confirm.visible = area_ready and not area_intent.is_empty()
		var batched := _needs_area_batches()
		area_confirm.disabled = area_editing or selection_count() <= 0 or (batched and (not _can_batch_area() or not pending_area.is_empty())) or (not batched and area_intent == "Place" and _planned_build_count() > BuilderJobs.MAX_ORDERS-colony.builder.orders.size())
	for intent in area_mode_buttons:
		area_mode_buttons[intent].set_pressed_no_signal(area_intent == intent)
	if exit_tool_button != null:
		exit_tool_button.visible = (camera_control_enabled or action_mode != "Pan") and not area_ready and not _has_placement_preview()
	if quick_bar != null: quick_bar.visible = selection_stage > 0 or camera_control_enabled or (action_mode != "Pan" and action_mode != "Move colonist")
	_refresh_move_controls()
	_refresh_layer_controls()
	if area_cancel_orders_button != null: area_cancel_orders_button.visible = area_ready and advanced
	if area_work_menu != null: area_work_menu.visible = area_ready and advanced
	var build_review := action_mode == "Place" and _has_placement_preview()
	if hud_status_panel != null: hud_status_panel.visible = not area_ready and not build_review
	if placement_confirm != null:
		placement_confirm.visible = build_review
		placement_confirm.disabled = not build_preview_active
	if selection_clear_button != null:
		selection_clear_button.visible = selection_stage > 0 or build_review
		selection_clear_button.text = "Clear preview" if build_review else "Clear area"
	if place_material_selector != null:
		place_material_selector.visible = action_mode == "Place" and not camera_control_enabled
	for name in action_buttons:
		var button: Button = action_buttons[name]
		button.set_pressed_no_signal(not camera_control_enabled and name == action_mode)

func select_action(action: String) -> void:
	if observer_id >= 0 and action != "Save": _stop_observer()
	if action not in ["Select", "Save"]: preferred_area_intent = ""
	last_inspected_worker = -1
	if action == "Move colonist" and _controlled_worker() == null: return
	if action not in ["Move colonist","Save"]:
		_clear_move_group()
		controlled_worker_id = -1
	# Mine/Select can return early while an area selection is pending.
	if action not in ["Place","Cancel","Save"]: clear_build_preview()
	if action == "Select" and action_mode == "Select" and not camera_control_enabled:
		_reset_touch_gesture()
		clear_selection()
		action_mode = "Pan"
		_update_action_buttons()
		status.text = "Select OFF: drag one finger to pan; existing work orders kept"
		return
	if action != "Save":
		_reset_touch_gesture()
	match action:
		"Save":
			status.text = "Debug sandbox: saving disabled" if debug_active else ("Saved" if save_colony() else "Save failed")
			return
		"Mine":
			if selection_stage == 1:
				action_mode = "Select"
				camera_control_enabled = false
				if camera_switch != null:
					camera_switch.set_pressed_no_signal(false)
					camera_switch.text = "Camera OFF"
				_update_action_buttons()
				status.text = tr("Finish selecting before pressing Mine")
				return
			if selection_stage == 2:
				if camera_control_enabled:
					_on_camera_control_toggled(false)
					if camera_switch != null:
						camera_switch.set_pressed_no_signal(false)
				_mine_selected()
				_update_action_buttons()
				return
		"Place":
			if selection_stage == 1:
				status.text = tr("Finish selecting before pressing Place")
				return
			if selection_stage == 2:
				_place_selected()
				_update_action_buttons()
				return
		"Cancel":
			if (build_preview != null and build_preview.visible) or (house_preview != null and house_preview.visible):
				clear_build_preview()
				status.text = "Build preview cleared; existing orders kept"
				return
			if selection_stage > 0:
				_cancel_area()
				return
	if action != "Place": clear_build_preview()
	if action != "Select": clear_selection()
	if action in ["Pan","Mine","Select","Place","Place Water","Stockpile","Add Stockpile","Inspect","Cancel","Farm","Collect Water","Workshop","Furnace","Beacon","Move colonist"]:
		if camera_control_enabled:
			_on_camera_control_toggled(false)
			if camera_switch != null:
				camera_switch.set_pressed_no_signal(false)
	action_mode = action
	_update_action_buttons()
	match action:
		"Move colonist":
			status.text = "Move %s: tap clear ground; tap another worker to switch." % _controlled_worker().display_name
		"Mine": status.text = "Mine: tap terrain to dig or a tree to cut; Depth %d" % dig_depth
		"Select": status.text = tr("Drag to select an area; choose Mine or Place")
		"Pan": status.text = "Choose Work or Build to issue an order."
		"Stockpile": status.text = "Move main stockpile: tap walkable ground"
		"Add Stockpile": status.text = "Add satellite: tap clear reachable ground"
		"Place": _show_place_status()
		"Place Water": status.text = "Place Water: tap terrain to add a still water block"
		"Inspect": status.text = "Inspect: tap an order, block or door. Tap a door to open or close it."
		"Cancel": status.text = "Cancel: tap a designation to remove"
		"Beacon":
			clear_selection()
			status.text = "Beacon: tap clear ground to place (4 Dressed Stone, 2 Copper Ingots); tap again to remove."
		"Workshop","Furnace":
			clear_selection()
			status.text = "%s: tap clear reachable ground away from depot; tap current site to remove." % action
		"Farm":
			clear_selection()
			status.text = "Farm: tap grass or dirt to add/remove a plot. Assign Farmer in Profile."
		"Collect Water":
			clear_selection()
			status.text = "Collect Water: tap dry ground beside water. Assign a Hauler."

# Inspect only visible ambient animals ahead of the terrain ray hit.
# Other modes retain their existing terrain selection.
func _inspect_wildlife(screen: Vector2, hit: Dictionary) -> bool:
	if camera == null or wildlife.animals.is_empty(): return false
	var origin := camera.project_ray_origin(screen)
	var direction := camera.project_ray_normal(screen)
	var best := origin.distance_to(Vector3(hit["position"])) if not hit.is_empty() else 200.0
	var selected: Variant = null
	for key in wildlife.animals:
		if not wildlife_views.has(key) or not chunks.has(world.chunk_of(wildlife.animals[key]["position"])): continue
		var view: Node3D = wildlife_views[key]
		if not view.visible: continue
		var distance := WildlifeView.inspect_distance(origin,direction,view.global_position+Vector3(0,0.37,0))
		if distance >= 0.0 and distance < best:
			best = distance
			selected = key
	if selected == null: return false
	var row: Dictionary = wildlife.animals[selected]
	status.text = "Meadow hare | Passive | %s | %s" % [row["activity"],str(row["position"])]
	return true

func pick_block(screen: Vector2) -> void:
	if action_mode == "Pan":
		return
	if action_mode == "Select":
		_select_screen(screen)
		return
	var hit := _ray_hit(screen)
	if action_mode == "Move colonist":
		if _try_select_worker(screen,hit): return
		last_inspected_worker = -1
		if hit.is_empty():
			status.text = "Tap walkable ground"
			return
	if action_mode == "Inspect" and _inspect_wildlife(screen,hit): return
	if hit.is_empty():
		return
	var collider = hit.get("collider",null)
	if collider is StaticBody3D and collider.has_meta("furniture_anchor") and action_mode in ["Inspect","Mine"]:
		var anchor: Vector3i = collider.get_meta("furniture_anchor")
		if action_mode == "Mine": _remove_furniture(anchor)
		else: _inspect_furniture(anchor)
		return
	var placing := action_mode in ["Place","Place Water","Stockpile","Add Stockpile"]
	var point: Vector3 = hit.position + hit.normal * (0.01 if placing else -0.01)
	var p := Vector3i(point.floor())
	match action_mode:
		"Move colonist":
			var selected = _controlled_worker()
			if selected == null:
				select_action("Pan")
				return
			if hit.normal.y < 0.9 or (collider is StaticBody3D and collider.has_meta("furniture_anchor")):
				status.text = "Choose a walkable terrain top face"
				return
			if move_group_enabled:
				var report: Dictionary = colony.request_group_move(_move_ids(),p+Vector3i.UP)
				var refused: Dictionary = report["refused"]
				var issue_text: String = report["issue"]
				status.text = issue_text if not issue_text.is_empty() else "Group: %d moving, %d unchanged%s" % [report["accepted"].size(),refused.size(),(" • "+str(refused.values()[0])) if not refused.is_empty() else ""]
				_refresh_move_controls()
				return
			var issue: String = colony.request_move(selected.id,p+Vector3i.UP)
			if issue.is_empty():
				status.text = "%s moving to %s • Tap again to redirect" % [selected.display_name,str(p+Vector3i.UP)]
				_refresh_move_controls()
			else: status.text = issue
		"Beacon":
			var stand := p+Vector3i.UP
			if colony.beacon.position != null and stand == colony.beacon.position:
				colony.beacon.remove()
				status.text = "Beacon removed; materials returned"
			elif hit.normal.y < 0.9 or colony.logistics._near_depot(stand) or colony.farm.plots.has(p) or colony.water.sites.has(stand) or colony.builder.orders.has(stand) or colony.craft.station == stand or colony.furnace.station == stand or colony.mining.is_tree_above(p) or not _workers_can_reach(stand):
				status.text = "Choose clear reachable ground away from other sites"
			elif colony.beacon.place(stand):
				status.text = "Beacon active: nearby mining, chopping and construction work is faster"
			else:
				status.text = "Place one beacon on clear ground; requires 4 Dressed Stone and 2 Copper Ingots"
			_refresh_beacon_marker()
		"Workshop","Furnace":
			var stand := p+Vector3i.UP
			var processor = colony.furnace if action_mode == "Furnace" else colony.craft
			var other = colony.craft if action_mode == "Furnace" else colony.furnace
			if processor.station != null and stand == processor.station:
				processor.set_station(null)
				status.text = "%s removed; unused materials returned" % action_mode
			elif hit.normal.y < 0.9 or not Nav.standable(world,stand) or colony.logistics._near_depot(stand) or colony.logistics.storage_occupies(stand) or other.station == stand or colony.beacon.position == stand or colony.farm.plots.has(p) or colony.water.sites.has(stand) or colony.builder.orders.has(stand) or colony.mining.is_tree_above(p) or not _workers_can_reach(stand):
				status.text = "Choose clear reachable ground outside other sites and orders"
			elif processor.set_station(stand):
				status.text = "%s designated: Hauler delivers inputs; Builder processes" % action_mode
			_refresh_workshop_marker()
			_refresh_furnace_marker()
		"Collect Water":
			var stand := p+Vector3i.UP
			if colony.water.cancel(stand):
				status.text = "Water collection site removed"
			elif hit.normal.y < 0.9 or not colony.water.valid_site(stand):
				status.text = "Choose dry, walkable ground directly beside water"
			elif not _workers_can_reach(stand):
				status.text = "Shore is unreachable"
			elif colony.water.designate(stand):
				status.text = "Water site queued. Hauler refills up to 18 water."
			else:
				status.text = "Maximum four collection sites"
		"Farm":
			if colony.farm.cancel(p):
				status.text = "Farm removed; seed allotment returned"
			elif hit.normal.y < 0.9 or colony.mining.is_tree_above(p) or not colony.farm.valid_site(p):
				status.text = "Farm needs clear grass or dirt, without a tree"
			elif not _workers_can_reach(p+Vector3i.UP):
				status.text = "Farm plot is unreachable"
			elif colony.farm.designate(p):
				status.text = "Farm queued. Assign Farmer and Hauler."
			else:
				status.text = "No free seed allotment (8 plots maximum)"
		"Inspect":
			if colony.furnace.station != null and p+Vector3i.UP == colony.furnace.station:
				status.text = "Furnace: " + colony.furnace.issue()
				return
			if colony.craft.station != null and p+Vector3i.UP == colony.craft.station:
				status.text = "Workshop: " + colony.craft.issue()
				return
			if colony.water.sites.has(p+Vector3i.UP):
				status.text = "Water collection shore — Hauler refills stock up to 18"
				return
			if colony.farm.plots.has(p):
				status.text = "Farm: " + colony.farm.stage_label(p) + (" | Irrigated" if colony.farm.irrigated(p) else " | Dry") + " | Growth %.0f%%" % (100.0*colony.farm.plot_growth_rate(p))
				return
			var site = colony.builder.order_anchor_at(p)
			if site == null: site = colony.builder.order_anchor_at(p+Vector3i.UP)
			if site != null:
				status.text = colony.builder.order_details(site)
			else:
				var block := world.block_at(p)
				status.text = "%s at %s | %s" % [str(World.Block.keys()[block]),str(p),Climate.region_info(world,p)]
				if block not in [World.Block.AIR,World.Block.WATER]:
					var ore := Tools.is_ore(block)
					var seconds := Tools.mining_duration(Tools.AUTO,block,Colony.MINING_DURATION if ore else Colony.BUILDER_BREAK_DURATION)
					status.text += " | %s | %s: %.2fs" % [Tools.hardness_label(block),"Miner" if ore else "Builder",seconds]
		"Cancel":
			if colony.water.cancel(p+Vector3i.UP):
				status.text = "Water collection site cancelled"
				return
			if colony.farm.cancel(p):
				status.text = "Farm plot cancelled"
				return
			for key in colony.dig.owned.keys():
				var target: Vector3i = key
				if target.x == p.x and target.z == p.z:
					remove_mining_marker(target)
			var count := colony.dig.cancel_area(p,p)
			var mined := colony.mining.cancel(p)
			var tree := p + Vector3i.UP
			var chopped := colony.woodcut.cancel(tree)
			remove_mining_marker(p)
			if chopped:
				remove_woodcut_marker(tree)
			for candidate in [p,p+Vector3i.UP]:
				if colony.builder.cancel(candidate): remove_build_marker(candidate)
			status.text = "Cancelled %d dig columns; mining %s, tree %s" % [count,str(mined),str(chopped)]
		"Place":
			_place_at(p)
			_update_action_buttons()
		"Place Water":
			if edit_block(p,World.Block.WATER):
				status.text = "Still water placed"
		"Add Stockpile":
			if hit.normal.y < 0.9 or not Nav.standable(world,p) or not _workers_can_reach(p) or colony.craft.station == p or colony.furnace.station == p or colony.beacon.position == p or colony.farm.plots.has(p-Vector3i.UP) or colony.water.sites.has(p) or colony.mining.is_tree_above(p-Vector3i.UP):
				status.text = "Choose clear reachable ground away from other sites"
				return
			var conflict := false
			for cell in [p-Vector3i.UP,p,p+Vector3i.UP]:
				if colony.builder.orders.has(cell) or colony.mining.designations.has(cell) or colony.logistics.storage_occupies(cell): conflict = true
			if colony.dig.columns.has(Vector2i(p.x,p.z)): conflict = true
			if conflict:
				status.text = "Storage conflicts with an existing site or order"
				return
			var id: int = colony.logistics.add_satellite(p)
			if id == 0:
				status.text = "Cannot add satellite (maximum four)"
				return
			selected_storage_id = id
			refresh_stockpile()
			select_action("Pan")
			status.text = "Satellite %d created — configure in Storage Settings" % id
		"Stockpile":
			if hit.normal.y < 0.9:
				status.text = "Choose a flat top surface for storage"
			elif not Nav.standable(world,p):
				status.text = "Stockpile requires walkable ground"
			elif not _workers_can_reach(p):
				status.text = "No colonist can reach this stockpile"
			elif colony.logistics.set_depot(p):
				# A carrier headed to the previous depot must select a new route.
				for c in colony.colonists:
					if colony.logistics.carried.has(c.id):
						c.route.clear()
				refresh_stockpile()
				status.text = "Stockpile moved to %s" % str(p)
		"Mine":
			var result := WorkOrders.single(world,colony.mining,colony.woodcut,colony.dig,p,dig_depth)
			match str(result["job"]):
				"tree": show_woodcut_marker(p+Vector3i.UP)
				"cancel_tree": remove_woodcut_marker(p+Vector3i.UP)
				"mine": show_mining_marker(p)
				"cancel_mine": remove_mining_marker(p)
				"cancel_dig":
					for marker in result["markers"]:
						remove_mining_marker(marker)
			status.text = str(result["message"])

func _place_at(p: Vector3i) -> void:
	if place_material == COPIED_BLUEPRINT:
		_place_copied_blueprint(p)
	elif place_material == HOUSE_SHELL:
		_place_house_shell(p)
	else:
		if colony.builder.cancel(p):
			clear_build_preview()
			remove_build_marker(p)
			status.text = "Build order cancelled"
		else:
			var issue: String = colony.builder.placement_issue(p,place_material)
			if not issue.is_empty():
				show_build_preview(p,place_material,false)
				status.text = "Cannot build: " + issue
			elif not build_preview_active or build_preview_position != p or build_preview_block != place_material:
				var access: Dictionary = colony.builder.preview_access(p,place_material)
				show_build_preview(p,place_material,true,bool(access["warning"]))
				if colony.builder.is_wood_job(place_material):
					var supply := "a complete recipe available" if colony.logistics.has_blueprint_recipe() else "waiting for materials"
					status.text = "Preview: confirm to queue. Need 2 Wood or 4 Planks; main stock %d Wood / %d Planks (%s). %s" % [colony.logistics.available_units(ResourceTypes.WOOD),colony.logistics.available_units(ResourceTypes.PLANKS),supply,str(access["message"])]
				else:
					var item: int = colony.builder.stock_item(place_material)
					var available: int = colony.logistics.available_units(item)
					var supply := "waiting for materials" if available < 1 else "materials available"
					status.text = "Preview: confirm to queue. Need 1 %s; %d available (%s). %s" % [ResourceTypes.display_name(item),available,supply,str(access["message"])]
			elif colony.builder.designate(p,place_material):
				clear_build_preview()
				show_build_marker(p)
				if colony.builder.is_wood_job(place_material):
					status.text = "Wood component queued: 2 Wood or 4 Planks; Hauler + Builder."
				elif place_material == World.Block.STONE:
					status.text = "Stone queued: needs Builder and 1 Dressed Stone (%d available)" % colony.logistics.available_units(ResourceTypes.DRESSED_STONE)
				else:
					status.text = "Dirt queued: needs a Builder and 1 stored Dirt (%d available)" % colony.logistics.available_units(World.Block.DIRT)
			else:
				clear_build_preview()
				status.text = "Cannot build here; conditions changed"

func _workers_can_reach(p: Vector3i) -> bool:
	for c in colony.colonists:
		if c.health <= 0.0:
			continue
		if c.position == p or not Nav.route(world,c.position,p).is_empty():
			return true
	return false

func _place_copied_blueprint(origin: Vector3i) -> void:
	var problem := BlueprintCopy.issue(copied_blueprint,origin,colony.builder)
	var positions := BlueprintCopy.preview(copied_blueprint,origin,colony.builder)
	if not problem.is_empty():
		show_house_preview(origin,positions,false,true,COPIED_BLUEPRINT)
		status.text = "Cannot copy: "+problem
	elif not build_preview_active or build_preview_position != origin or build_preview_block != COPIED_BLUEPRINT:
		show_house_preview(origin,positions,true,true,COPIED_BLUEPRINT)
		status.text = BlueprintCopy.cost(copied_blueprint)+". Confirm to queue; delivery routes checked when assigned."
	elif BlueprintCopy.queue(copied_blueprint,origin,colony.builder):
		clear_build_preview()
		show_build_markers(BlueprintCopy.anchors(copied_blueprint,origin))
		status.text = "Copied blueprint queued; source unchanged."
	else:
		clear_build_preview()
		status.text = "Copy rejected; conditions changed."

func _place_house_shell(origin: Vector3i) -> void:
	var problem := HouseShell.issue(colony.builder,origin)
	var positions := HouseShell.cells(origin)
	var preview_positions := HouseShell.preview_cells(origin)
	if not problem.is_empty():
		show_house_preview(origin,preview_positions,false,true)
		status.text = "Cannot place house shell: " + problem
	elif not build_preview_active or build_preview_position != origin or build_preview_block != HOUSE_SHELL:
		var access: Dictionary = colony.builder.preview_access(origin,World.Block.OAK_PLANK)
		show_house_preview(origin,preview_positions,true,bool(access["warning"]))
		var available: int = colony.logistics.available_units(ResourceTypes.WOOD)
		status.text = "House: 62 components including door and bed. 124 Wood or 248 Planks (mix allowed by component). Stock: %d Wood / %d Planks. %s" % [available,colony.logistics.available_units(ResourceTypes.PLANKS),str(access["message"])]
	elif HouseShell.queue(colony.builder,origin):
		clear_build_preview()
		show_build_markers(positions)
		status.text = "House queued: 2 Wood or 4 Planks per component. Hauler + Builder. Use area Cancel for pending orders."
	else:
		clear_build_preview()
		status.text = "Cannot place house shell; conditions changed"

func show_house_preview(origin: Vector3i, positions: Array[Vector3i], valid: bool, warning: bool, block: int = HOUSE_SHELL) -> void:
	if build_preview != null: build_preview.visible = false
	if house_preview == null:
		house_preview = MultiMeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3.ONE * 0.95
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = cube
		house_preview.multimesh = multi
		house_preview_material = StandardMaterial3D.new()
		house_preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		house_preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		house_preview_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		house_preview.material_override = house_preview_material
		add_child(house_preview)
	house_preview.multimesh.instance_count = positions.size()
	for i in positions.size():
		house_preview.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(positions[i])+Vector3.ONE*0.5))
	house_preview_material.albedo_color = (Color(1.0,0.75,0.15,0.42) if warning else Color(0.2,0.9,0.5,0.38)) if valid else Color(1.0,0.25,0.2,0.38)
	house_preview.visible = true
	build_preview_position = origin
	build_preview_block = block
	build_preview_active = valid

func clear_build_preview() -> void:
	build_preview_active = false
	if build_preview != null: build_preview.visible = false
	if house_preview != null: house_preview.visible = false

func show_build_preview(p: Vector3i, block: int, valid: bool, warning: bool = false) -> void:
	if block in [BuilderJobs.DOOR_JOB,BuilderJobs.BED_JOB]:
		show_house_preview(p,colony.builder.job_footprint(p,block),valid,warning,block)
		return
	if house_preview != null: house_preview.visible = false
	if build_preview == null:
		build_preview = MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3.ONE * 0.95
		build_preview.mesh = cube
		build_preview_material = StandardMaterial3D.new()
		build_preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		build_preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		build_preview_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		build_preview.material_override = build_preview_material
		add_child(build_preview)
	build_preview_position = p
	build_preview_block = block
	build_preview_active = valid
	build_preview.position = Vector3(p)+Vector3.ONE*0.5
	build_preview_material.albedo_color = (Color(1.0,0.75,0.15,0.42) if warning else Color(0.2,0.9,0.5,0.38)) if valid else Color(1.0,0.25,0.2,0.38)
	build_preview.visible = true

func show_build_marker(p: Vector3i) -> void:
	if build_markers.has(p): return
	build_markers[p] = true
	_sync_build_markers()

func show_build_markers(positions: Array) -> void:
	for p in positions: build_markers[p] = true
	_sync_build_markers()

func remove_build_marker(p: Vector3i) -> void:
	if build_markers.erase(p): _sync_build_markers()

func _sync_build_markers() -> void:
	if build_marker_batch == null:
		if build_markers.is_empty(): return
		build_marker_batch = MultiMeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3.ONE * 0.95
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = cube
		build_marker_batch.multimesh = multi
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color(0.2,0.8,1.0,0.35)
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		build_marker_batch.material_override = paint
		add_child(build_marker_batch)
	var visible_positions: Array[Vector3i] = []
	for p in build_markers:
		if p.y <= layer_y: visible_positions.append(p)
	build_marker_batch.multimesh.instance_count = visible_positions.size()
	build_marker_indices.clear()
	active_build_markers.clear()
	var index := 0
	for p in visible_positions:
		build_marker_indices[p] = index
		build_marker_batch.multimesh.set_instance_transform(index,Transform3D(Basis.IDENTITY,Vector3(p)+Vector3.ONE*0.5))
		index += 1

func _update_build_progress() -> void:
	if build_marker_batch == null: return
	var current := {}
	for colonist in colony.colonists:
		if colonist.activity != "Building" or not colony.builder.assignments.has(colonist.id): continue
		var p: Vector3i = colony.builder.assignments[colonist.id]
		if not build_marker_indices.has(p) or not chunks.has(world.chunk_of(p)): continue
		var progress := colony.worker_progress(colonist)
		if progress < 0.0: continue
		var scale_value := lerpf(1.04,1.18,smoothstep(0.0,1.0,progress))
		current[p] = scale_value
		if is_equal_approx(float(active_build_markers.get(p,0.0)),scale_value): continue
		var basis := Basis.IDENTITY.scaled(Vector3.ONE*scale_value)
		build_marker_batch.multimesh.set_instance_transform(build_marker_indices[p],Transform3D(basis,Vector3(p)+Vector3.ONE*0.5))
	for p in active_build_markers:
		if not current.has(p) and build_marker_indices.has(p):
			build_marker_batch.multimesh.set_instance_transform(build_marker_indices[p],Transform3D(Basis.IDENTITY,Vector3(p)+Vector3.ONE*0.5))
	active_build_markers = current

func show_furniture(p: Vector3i) -> void:
	if furniture_nodes.has(p) or not world.furniture.has(p): return
	var entry: Dictionary = world.furniture[p]
	var kind: String = entry["kind"]
	var body := StaticBody3D.new()
	body.name = "Door" if kind == "door" else "Bed"
	body.set_meta("furniture_anchor",p)
	var collider := CollisionShape3D.new()
	var box := BoxShape3D.new()
	if kind == "door":
		var lower := ArchitectureVisuals.instantiate("oak_plank_wall")
		var upper := ArchitectureVisuals.instantiate("oak_plank_wall")
		if lower == null or upper == null:
			if lower != null: lower.free()
			if upper != null: upper.free()
			body.free()
			push_error("Door visual unavailable")
			return
		upper.position.y = 1.0
		body.add_child(lower)
		body.add_child(upper)
		box.size = Vector3(1,2,0.5)
		collider.position = Vector3(0.5,1,0.5)
		body.position = Vector3(p)
		body.rotation.y = PI*0.5 if bool(entry["open"]) else 0.0
	else:
		var bed := FurnitureVisuals.instantiate("functional_oak_plank_bed")
		if bed == null:
			body.free()
			push_error("Bed visual unavailable")
			return
		body.add_child(bed)
		box.size = Vector3(1,0.875,2)
		collider.position = Vector3(0,0.4375,0)
		body.position = Vector3(p)+Vector3(0.5,0,1)
	collider.shape = box
	body.add_child(collider)
	add_child(body)
	body.visible = layer_y == World.HEIGHT-1 or p.y <= layer_y
	body.collision_layer = 1 if body.visible else 0
	furniture_nodes[p] = body

func _inspect_furniture(p: Vector3i) -> void:
	if not world.furniture.has(p): return
	var entry: Dictionary = world.furniture[p]
	if entry["kind"] == "bed":
		status.text = "Bed placed. Resting will be enabled in the needs milestone."
		return
	var occupied: Array = []
	for c in colony.colonists:
		if c.health > 0.0:
			occupied.append(c.position)
			occupied.append(c.position+Vector3i.UP)
	var opened := not bool(entry["open"])
	if not world.set_door_open(p,opened,occupied):
		status.text = "Cannot close door while a colonist is in the doorway."
		return
	if furniture_nodes.has(p):
		furniture_nodes[p].rotation.y = PI*0.5 if opened else 0.0
	status.text = "Door opened" if opened else "Door closed"

func _remove_furniture(p: Vector3i) -> void:
	if colony.mining.designations.has(p):
		colony.mining.cancel(p)
		remove_mining_marker(p)
		status.text = "Furniture removal cancelled."
	elif colony.mining.designate(p):
		show_mining_marker(p)
		status.text = "Builder will remove furniture and reclaim 2 Wood."
	else:
		status.text = "Cannot designate furniture for removal."

func _on_furniture_removed(p: Vector3i) -> void:
	remove_mining_marker(p)
	if furniture_nodes.has(p):
		furniture_nodes[p].queue_free()
		furniture_nodes.erase(p)
	if status != null:
		status.text = "Builder removed furniture; 2 Wood dropped."

func _on_block_built(p: Vector3i, block: int) -> void:
	_play_block_effect(p,block,true)
	session_built += 1
	remove_build_marker(p)
	if block in [BuilderJobs.DOOR_JOB,BuilderJobs.BED_JOB]:
		show_furniture(p)
		refresh_stockpile()
		if status != null and selection_stage == 0: status.text = "Builder placed a %s" % ("door" if block == BuilderJobs.DOOR_JOB else "bed")
		return
	queue_chunk_rebuild(p)
	refresh_stockpile()
	if status != null and selection_stage == 0: status.text = "Builder placed a %s block" % ("wood" if block == World.Block.OAK_PLANK else ResourceTypes.display_name(block).to_lower())

func show_mining_marker(p: Vector3i) -> void:
	if designation_markers.has(p):
		return
	var marker := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * 1.025
	marker.mesh = cube
	var overlay := StandardMaterial3D.new()
	overlay.albedo_color = Color(1.0, 0.65, 0.1, 0.27)
	overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	overlay.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	marker.material_override = overlay
	marker.position = Vector3(p) + Vector3.ONE * 0.5
	add_child(marker)
	designation_markers[p] = marker

func remove_mining_marker(p: Vector3i) -> void:
	if designation_markers.has(p):
		designation_markers[p].queue_free()
		designation_markers.erase(p)

func show_woodcut_marker(p: Vector3i) -> void:
	if woodcut_markers.has(p):
		return
	var marker := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(0.85,0.08,0.85)
	marker.mesh = slab
	marker.position = Vector3(p) + Vector3(0.5,0.08,0.5)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.93,0.47,0.12,0.6)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override = paint
	add_child(marker)
	woodcut_markers[p] = marker

func remove_woodcut_marker(p: Vector3i) -> void:
	if woodcut_markers.has(p):
		woodcut_markers[p].queue_free()
		woodcut_markers.erase(p)

# Eight lightweight stage markers, no new asset or collision objects.
func _refresh_beacon_marker() -> void:
	if colony.beacon.position == null:
		if is_instance_valid(beacon_marker): beacon_marker.queue_free()
		beacon_marker = null
		return
	if not is_instance_valid(beacon_marker):
		beacon_marker = Node3D.new()
		var base := MeshInstance3D.new()
		var base_mesh := BoxMesh.new()
		base_mesh.size = Vector3(0.55,0.75,0.55)
		base.mesh = base_mesh
		var base_mat := StandardMaterial3D.new()
		base_mat.albedo_color = Color("476f7b")
		base.material_override = base_mat
		base.position.y = 0.375
		beacon_marker.add_child(base)
		var beam := MeshInstance3D.new()
		var beam_mesh := CylinderMesh.new()
		beam_mesh.top_radius = 0.07
		beam_mesh.bottom_radius = 0.07
		beam_mesh.height = 8.0
		beam.mesh = beam_mesh
		var beam_mat := StandardMaterial3D.new()
		beam_mat.albedo_color = Color("8cdeed")
		beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		beam.material_override = beam_mat
		beam.position.y = 4.75
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beacon_marker.add_child(beam)
		add_child(beacon_marker)
	beacon_marker.position = Vector3(colony.beacon.position)+Vector3(0.5,0,0.5)
	beacon_marker.visible = chunks.has(world.chunk_of(colony.beacon.position)) and colony.beacon.valid_site(colony.beacon.position)

func _refresh_workshop_marker() -> void:
	if colony.craft.station == null:
		if is_instance_valid(workshop_marker): workshop_marker.queue_free()
		workshop_marker = null
		return
	if not is_instance_valid(workshop_marker):
		workshop_marker = MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.8,0.04,0.8)
		workshop_marker.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("c1975b")
		workshop_marker.material_override = mat
		workshop_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(workshop_marker)
	workshop_marker.position = Vector3(colony.craft.station)+Vector3(0.5,0.025,0.5)
	workshop_marker.visible = chunks.has(world.chunk_of(colony.craft.station)) and colony.craft.valid_station(colony.craft.station)

func _refresh_furnace_marker() -> void:
	if colony.furnace.station == null:
		if is_instance_valid(furnace_marker): furnace_marker.queue_free()
		furnace_marker = null
		return
	if not is_instance_valid(furnace_marker):
		furnace_marker = FurnaceView.new()
		furnace_marker.name = "FurnaceView"
		add_child(furnace_marker)
	# The current station is also the Builder's work stand. Place a compact
	# display at its rear edge to leave the center accessible visually.
	furnace_marker.scale = Vector3(0.72,0.85,0.42)
	furnace_marker.position = Vector3(colony.furnace.station)+Vector3(0.5,0.0,0.21)
	furnace_marker.visible = _furnace_visible()
	furnace_marker.set_burning(FurnaceView.active_processing(colony.furnace),bool(graphics_options.get("shadows",false)))

func _furnace_visible() -> bool:
	if colony.furnace.station == null: return false
	return chunks.has(world.chunk_of(colony.furnace.station)) and colony.furnace.valid_station(colony.furnace.station) and (layer_y == World.HEIGHT-1 or colony.furnace.station.y <= layer_y+1)

func _refresh_farm_marker(p: Vector3i) -> void:
	if farm_markers.has(p):
		var old: MeshInstance3D = farm_markers[p]
		old.queue_free()
		farm_markers.erase(p)
	if not colony.farm.plots.has(p): return
	var stage := int(colony.farm.plots[p]["stage"])
	var marker := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.76,0.04 if stage < FarmJobs.GROWING else (0.16 if stage == FarmJobs.GROWING else 0.32),0.76)
	marker.mesh = mesh
	marker.position = Vector3(p)+Vector3(0.5,1.0+mesh.size.y*0.5,0.5)
	var material := StandardMaterial3D.new()
	material.albedo_color = [Color("9d855f"),Color("72563c"),Color("6a964e"),Color("cbb04e")][stage]
	marker.material_override = material
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	farm_markers[p] = marker

func _refresh_water_marker(p: Vector3i) -> void:
	if water_markers.has(p):
		var old: MeshInstance3D = water_markers[p]
		old.queue_free()
		water_markers.erase(p)
	if not colony.water.sites.has(p): return
	var marker := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.65,0.035,0.65)
	marker.mesh = mesh
	marker.position = Vector3(p)+Vector3(0.5,0.025,0.5)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("4e9fba")
	marker.material_override = material
	marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marker)
	water_markers[p] = marker

func refresh_stockpile() -> void:
	if stockpile_view != null:
		stockpile_view.update_stock(colony.logistics.depot,colony.logistics.stored_units(),int(colony.logistics.inventory.get(ResourceTypes.WOOD,0)))
	for id in satellite_views.keys():
		if not colony.logistics.satellites.has(id):
			satellite_views[id].queue_free()
			satellite_views.erase(id)
	for id in colony.logistics.satellites:
		var row: Dictionary = colony.logistics.satellites[id]
		if not satellite_views.has(id):
			var marker := StockpileView.new()
			add_child(marker)
			satellite_views[id] = marker
		var marker: StockpileView = satellite_views[id]
		marker.update_stock(row["position"],colony.logistics.satellite_stored(id),int(row["inventory"].get(ResourceTypes.WOOD,0)))
		if marker.counter != null:
			marker.counter.text = "SATELLITE %d  %d/%d" % [id,colony.logistics.satellite_stored(id),int(row["capacity"])]
		marker.visible = chunks.has(world.chunk_of(row["position"])) and (layer_y == World.HEIGHT-1 or marker.position.y <= layer_y+1)

func _on_tree_chopped(p: Vector3i, amount: int) -> void:
	_play_block_effect(p,World.Block.OAK_PLANK,false)
	remove_woodcut_marker(p)
	queue_chunk_rebuild(p)
	if status != null and selection_stage == 0:
		status.text = "Tree chopped: %d wood ready to haul" % amount

func _on_block_mined(p: Vector3i, _block: int) -> void:
	_play_block_effect(p,_block,false)
	session_mined += 1
	remove_mining_marker(p)
	queue_chunk_rebuild(p)
	if status != null and selection_stage == 0:
		status.text = "Colonist mined %s" % str(p)

func _on_resources_delivered(block: int, amount: int) -> void:
	refresh_stockpile()
	if status != null and selection_stage == 0:
		status.text = "Stockpiled %d %s" % [amount,ResourceTypes.display_name(block)]

func step_zoom(direction: int) -> void:
	set_zoom(zoom * pow(1.2,direction))

func set_zoom(value: float) -> void:
	var clamped := clampf(value,MIN_ZOOM,MAX_ZOOM)
	if absf(clamped-zoom) < 0.01:
		return
	var change_relief := (zoom <= 20.0) != (clamped <= 20.0)
	zoom = clamped
	if change_relief:
		for chunk_node in chunks.values():
			var relief_node := (chunk_node as Node3D).get_node_or_null("TerrainRelief") as MeshInstance3D
			if relief_node != null:
				relief_node.visible = VisualStyle.relief_visible(graphics_options,zoom)
	camera_dirty = true
	chunk_check_dirty = true

func _observer_worker():
	for c in colony.colonists:
		if c.id == observer_id and c.health > 0.0: return c
	return null

func _start_observer() -> void:
	if camera == null or selected_index < 0 or selected_index >= colony.colonists.size(): return
	var c = colony.colonists[selected_index]
	if c.health <= 0.0 or not colonist_views.has(c.id):
		if status != null: status.text = "Select a living colonist first."
		return
	if observer_id >= 0: _stop_observer()
	if layer_y != World.HEIGHT-1: set_layer_view(World.HEIGHT-1)
	select_action("Pan")
	observer_old_focus = focus
	observer_old_near = camera.near
	observer_id = c.id
	observer_angles = Vector2.ZERO
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 75.0
	camera.near = 0.05
	focus = Vector3(c.position)+Vector3(0.5,1.45,0.5)
	chunk_check_dirty = true
	camera_dirty = true
	if status != null: status.text = "First person: %s • drag to look • Menu > Camera > Exit first person" % c.display_name

func _stop_observer() -> void:
	if observer_id < 0: return
	var view: Node3D = colonist_views.get(observer_id)
	if is_instance_valid(view):
		if is_instance_valid(view.get("model")): view.get("model").show()
		if is_instance_valid(view.get("name_label")): view.get("name_label").show()
	observer_id = -1
	_reset_touch_gesture()
	focus = observer_old_focus
	if camera != null:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.near = observer_old_near
	camera_dirty = true
	chunk_check_dirty = true
	if status != null: status.text = "Colony camera restored."

func _update_observer_camera() -> void:
	var c = _observer_worker()
	if c == null or not colonist_views.has(observer_id):
		_stop_observer()
		return
	var view: Node3D = colonist_views[observer_id]
	if not is_instance_valid(view):
		_stop_observer()
		return
	# Keep the rig animating and the simulation running; hide only own visuals.
	if is_instance_valid(view.get("model")): view.get("model").hide()
	if is_instance_valid(view.get("name_label")): view.get("name_label").hide()
	var eye := view.position+Vector3(0.0,1.45,0.0)
	if world.chunk_of(Vector3i(eye.floor())) != world.chunk_of(Vector3i(focus.floor())): chunk_check_dirty = true
	focus = eye
	camera.position = eye
	camera.look_at(eye+CameraRig.observer_direction(view.rotation.y,observer_angles))

func update_camera() -> void:
	if observer_id >= 0:
		_update_observer_camera()
		return
	camera.size = zoom
	camera.position = CameraRig.position_for(focus,yaw,pitch,40.0)
	camera.look_at(focus)

func refresh_chunks() -> void:
	var next := world.chunk_of(Vector3i(focus.floor()))
	var viewport_size := get_viewport().get_visible_rect().size
	var desired := clampi(ceili(zoom * maxf(1.0,viewport_size.x/maxf(1.0,viewport_size.y)) / 32.0)+1,MIN_RADIUS,MAX_RADIUS)
	if "--world-smoke" in OS.get_cmdline_user_args(): desired = MIN_RADIUS
	_reconcile_chunk_queue(next,desired)

func _reconcile_chunk_queue(next: Vector2i,desired: int) -> void:
	if next == center_chunk and desired == render_radius: return
	var old_pending := pending.duplicate()
	center_chunk = next
	render_radius = desired
	pending.clear()
	for key in chunks.keys():
		if absi(key.x-next.x)>render_radius+UNLOAD_BUFFER or absi(key.y-next.y)>render_radius+UNLOAD_BUFFER:
			chunks[key].queue_free()
			chunks.erase(key)
	# Preserve dirty already-loaded chunks across pan/zoom. Buffered chunks
	# also need updated collision before re-entering the visible window.
	for key in old_pending:
		if chunks.has(key) and not pending.has(key): pending.append(key)
	for z in range(-render_radius,render_radius+1):
		for x in range(-render_radius,render_radius+1):
			var key := next+Vector2i(x,z)
			if not chunks.has(key) and not (worker.is_started() and key == active_key and active_revision == revision): pending.append(key)
	pending.sort_custom(func(a: Vector2i,b: Vector2i) -> bool: return a.distance_squared_to(center_chunk) < b.distance_squared_to(center_chunk))

func _wildlife_exclusions() -> Dictionary:
	var result := {}
	for p in colony.farm.plots: result[p+Vector3i.UP] = true
	for p in colony.water.sites: result[p] = true
	for p in colony.builder.orders: result[p] = true
	for row in colony.logistics.satellites.values(): result[row["position"]] = true
	if colony.craft.station != null: result[colony.craft.station] = true
	if colony.furnace.station != null: result[colony.furnace.station] = true
	return result

func _sync_wildlife_views(seconds: float) -> void:
	for key in wildlife_views.keys():
		if not wildlife.animals.has(key):
			wildlife_views[key].queue_free()
			wildlife_views.erase(key)
	for key in wildlife.animals:
		if not wildlife_views.has(key):
			var view := WildlifeView.new()
			add_child(view)
			wildlife_views[key] = view
		wildlife_views[key].sync(wildlife.animals[key],seconds)
		wildlife_views[key].visible = layer_y == World.HEIGHT-1 and chunks.has(world.chunk_of(wildlife.animals[key]["position"]))

func _perf_mark(slot: int, started: int) -> int:
	var now := Time.get_ticks_usec()
	_perf_sections[slot] = now-started
	return now

func _perf_report(started: int, delta: float) -> void:
	var now := Time.get_ticks_usec()
	var cpu_us := now-started
	if cpu_us < 33000 and delta < 0.05: return
	if now-_perf_last_log_us < 1000000: return
	_perf_last_log_us = now
	var top := 0
	for i in range(1,_perf_sections.size()):
		if _perf_sections[i] > _perf_sections[top]: top = i
	_perf_last_spike = "CPU %.1f ms | frame gap %.1f ms | %s %.1f ms" % [cpu_us/1000.0,delta*1000.0,PERF_NAMES[top],_perf_sections[top]/1000.0]
	print("[VOXHAVEN PERF] ",_perf_last_spike," | stages us=",_perf_sections," | chunks=",chunks.size()," | pending=",pending.size())

func _process(_delta: float) -> void:
	var frame_started := Time.get_ticks_usec()
	var checkpoint := frame_started
	# Gesture events are batched here, not applied separately at touch rate.
	if camera_dirty:
		camera_dirty = false
		update_camera()
	if chunk_check_dirty:
		chunk_check_dirty = false
		refresh_chunks()
	checkpoint = _perf_mark(0,checkpoint)
	var before := colony.elapsed
	if simulation_speed > 0.0: colony.advance(_delta*simulation_speed,SIM_STEPS_PER_FRAME)
	checkpoint = _perf_mark(1,checkpoint)
	if not wildlife.animals.is_empty():
		wildlife.advance(colony.elapsed-before,colony.colonists,_wildlife_exclusions())
	_sync_wildlife_views(_delta*simulation_speed)
	checkpoint = _perf_mark(2,checkpoint)
	_wildlife_scan_elapsed += _delta
	if _wildlife_scan_elapsed >= WILDLIFE_SCAN_INTERVAL:
		_wildlife_scan_elapsed = 0.0
		wildlife.sync_chunks(chunks.keys(),center_chunk,colony.colonists,_wildlife_exclusions())
	checkpoint = _perf_mark(3,checkpoint)
	metric_elapsed += _delta
	if metric_elapsed >= 1.0:
		metric_elapsed = fmod(metric_elapsed,1.0)
		gravity_probes_per_sec = maxi(0,colony.gravity_probe_count-metric_gravity_count)
		metric_gravity_count = colony.gravity_probe_count
		job_searches_per_sec = maxi(0,colony.job_search_count-metric_job_count)
		metric_job_count = colony.job_search_count
	hud_elapsed += _delta
	if hud_elapsed >= HUD_UPDATE_INTERVAL:
		hud_elapsed = 0.0
		if simulation_speed > 0.0: _feed_area_batch()
		update_info()
		_refresh_layer_objects()
		_update_mining_cracks()
	checkpoint = _perf_mark(4,checkpoint)
	if is_instance_valid(visual_fx): visual_fx.tick(_delta)
	if is_instance_valid(furnace_marker):
		furnace_marker.set_burning(FurnaceView.active_processing(colony.furnace),bool(graphics_options.get("shadows",false)))
		furnace_marker.tick(_delta if simulation_speed > 0.0 else 0.0)
	var full_atmosphere := layer_y == World.HEIGHT-1
	if sky_atmosphere.active: sky_atmosphere.set_viewport_size(get_viewport().get_texture().get_size())
	sky_atmosphere.tick(_delta,atmosphere_options if not atmosphere_options.is_empty() else graphics_options,full_atmosphere)
	if is_instance_valid(ambient_weather): ambient_weather.tick(_delta,focus,full_atmosphere,_weather_surface)
	checkpoint = _perf_mark(5,checkpoint)
	_update_autosave(_delta)
	checkpoint = _perf_mark(6,checkpoint)
	for colonist in colony.colonists:
		if colonist_views.has(colonist.id):
			var view = colonist_views[colonist.id]
			var was_visible: bool = view.visible
			view.visible = chunks.has(world.chunk_of(colonist.position)) and colonist.health > 0.0 and (layer_y == World.HEIGHT-1 or colonist.position.y <= layer_y+1)
			if view.visible:
				if not was_visible:
					view.position = Vector3(colonist.position)+Vector3(0.5,0,0.5)
					view.jump_active = false
				view.sync_state(colonist,_delta*simulation_speed,_delta,colony.work_target(colonist.id))
	_update_build_progress()
	if observer_id >= 0: _update_observer_camera()
	_sync_move_markers()
	checkpoint = _perf_mark(7,checkpoint)
	_update_chunk_worker(checkpoint)
	_perf_report(frame_started,_delta)
	if "--world-smoke" in OS.get_cmdline_user_args() and pending.is_empty() and not worker.is_started():
		var smoke_ok := chunks.size() == (MIN_RADIUS*2+1)*(MIN_RADIUS*2+1)
		if smoke_ok and "--terrain-preview" in OS.get_cmdline_user_args():
			set_process(false)
			await RenderingServer.frame_post_draw
			var preview := get_viewport().get_texture().get_image()
			smoke_ok = preview != null and not preview.is_empty()
			if smoke_ok:
				smoke_ok = preview.save_png("res://terrain_preview.png") == OK
		get_tree().quit(0 if smoke_ok else 1)

func _update_autosave(delta: float) -> void:
	if _autosave_worker.is_started() and not _autosave_worker.is_alive():
		if not _autosave_worker.wait_to_finish(): status.text = "Autosave failed"
	if debug_active or _save_load_invalid or "--world-smoke" in OS.get_cmdline_user_args():
		return
	autosave_elapsed += delta
	if autosave_elapsed < 60.0 or _autosave_worker.is_started():
		return
	autosave_elapsed = 0.0
	if _autosave_worker.start(Save.write_snapshot.bind(SAVE_PATH,_capture_colony_save())) != OK:
		status.text = "Autosave could not start"

func _update_chunk_worker(checkpoint: int = -1) -> void:
	if worker.is_started() and not worker.is_alive():
		var result: Dictionary = worker.wait_to_finish()
		if active_revision == revision and (in_window(active_key) or chunks.has(active_key)):
			_publish_chunk(active_key,result)
		elif (in_window(active_key) or chunks.has(active_key)) and not pending.has(active_key):
			pending.append(active_key)
	if checkpoint >= 0: checkpoint = _perf_mark(8,checkpoint)
	if not worker.is_started() and not pending.is_empty():
		active_key = pending.pop_front()
		active_revision = revision
		var snapshot := _mesh_world_snapshot()
		if worker.start(Mesher.prepare_chunk.bind(snapshot,active_key,atlas,layer_y)) != OK:
			_publish_chunk(active_key,Mesher.prepare_chunk(snapshot,active_key,atlas,layer_y))
	if checkpoint >= 0: _perf_mark(9,checkpoint)

func in_window(key: Vector2i) -> bool:
	return absi(key.x-center_chunk.x)<=render_radius and absi(key.y-center_chunk.y)<=render_radius

func _exit_tree() -> void:
	if worker.is_started(): worker.wait_to_finish()
	if _autosave_worker.is_started(): _autosave_worker.wait_to_finish()

func _claim_selection() -> Array[Vector2i]:
	var keys: Array[Vector2i] = []
	if selection_stage == 2:
		for cell in _selection_columns():
			var key := world.chunk_of(Vector3i(cell.x,0,cell.y))
			if key not in keys: keys.append(key)
	elif selection_stage == 0:
		keys.append(world.chunk_of(Vector3i(focus.floor())))
	return keys

func _change_claims(claimed: bool) -> void:
	if observer_id >= 0: _stop_observer()
	var keys := _claim_selection()
	if keys.is_empty():
		if status != null: status.text = "Finish selecting an area first."
		return
	if not world.land_claims.set_claims(keys,claimed):
		if status != null: status.text = "Land claim limit reached (64 chunks)."
		return
	# Refresh only affected loaded chunks and adjacent external edges.
	var affected := {}
	for key in keys:
		affected[key] = true
		for direction in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]: affected[key+direction] = true
	for key in affected:
		if chunks.has(key): _refresh_claim_border(key)
	if status != null: status.text = "%s %d chunk(s) • Territory: %d / 64" % ["Claimed" if claimed else "Unclaimed",keys.size(),world.land_claims.owned.size()]
	clear_selection()

func _toggle_claim_borders() -> void:
	claims_visible = not claims_visible
	for node in chunks.values():
		var border: Node3D = node.get_node_or_null("ClaimBorder")
		if border != null: border.visible = claims_visible
	if status != null: status.text = "Claim borders ON" if claims_visible else "Claim borders OFF"

func _refresh_claim_border(key: Vector2i) -> void:
	var node: Node3D = chunks.get(key)
	if not is_instance_valid(node): return
	var old := node.get_node_or_null("ClaimBorder")
	if old != null:
		node.remove_child(old)
		old.queue_free()
	if not world.land_claims.contains(key) or layer_y != World.HEIGHT-1: return
	if claim_border_material == null:
		claim_border_material = StandardMaterial3D.new()
		claim_border_material.albedo_color = Color("9cd887")
		claim_border_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		claim_border_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	# Four-block segments, following natural terrain; no collision or per-frame scans.
	for raw_direction in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
		var direction: Vector2i = raw_direction
		if world.land_claims.contains(key+direction): continue
		for offset in range(0,World.CHUNK_SIZE,4):
			var start := Vector2(float(offset),0.0) if direction.y != 0 else Vector2(0.0,float(offset))
			if direction.x > 0: start.x = float(World.CHUNK_SIZE)-0.12
			if direction.y > 0: start.y = float(World.CHUNK_SIZE)-0.12
			var along := Vector2(4.0,0.0) if direction.y != 0 else Vector2(0.0,4.0)
			var inward := Vector2(-direction)*0.12
			var mid := start+along*0.5+inward
			var gx := key.x*World.CHUNK_SIZE+floori(mid.x)
			var gz := key.y*World.CHUNK_SIZE+floori(mid.y)
			var y := float(maxi(world.surface_at(gx,gz),world.water_level_at(gx,gz)))+1.06
			for raw_point in [start,start+along,start+along+inward,start,start+along+inward,start+inward]:
				var point: Vector2 = raw_point
				surface.set_normal(Vector3.UP)
				surface.add_vertex(Vector3(point.x,y,point.y))
			count += 1
	if count == 0: return
	var border := MeshInstance3D.new()
	border.name = "ClaimBorder"
	border.mesh = surface.commit()
	border.material_override = claim_border_material
	border.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	border.visible = claims_visible
	node.add_child(border)

func _publish_chunk(key: Vector2i,result: Dictionary) -> void:
	var arrays: Array = result["arrays"]
	build_chunk(key,Mesher.upload(arrays),Mesher.upload_water(arrays),Mesher.upload_relief(arrays),result["shape"])

func build_chunk(key: Vector2i, mesh: ArrayMesh, water_mesh: ArrayMesh = null, relief_mesh: ArrayMesh = null, shape: ConcavePolygonShape3D = null) -> void:
	if chunks.has(key):
		chunks[key].queue_free()
		chunks.erase(key)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = Vector3(key.x*16,0,key.y*16)
	add_child(node)
	if mesh.get_surface_count() > 0:
		var collider := CollisionShape3D.new()
		collider.shape = shape if shape != null else mesh.create_trimesh_shape()
		var body := StaticBody3D.new()
		body.add_child(collider)
		node.add_child(body)
	if water_mesh != null and water_mesh.get_surface_count()>0:
		var water_node := MeshInstance3D.new()
		water_node.mesh = water_mesh
		water_node.material_override = water_material
		water_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(water_node)
		# Visual only; no collision shape or physics cost.
	if relief_mesh != null and relief_mesh.get_surface_count() > 0:
		var relief_node := MeshInstance3D.new()
		relief_node.name = "TerrainRelief"
		relief_node.mesh = relief_mesh
		relief_node.material_override = material
		relief_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		relief_node.visible = VisualStyle.relief_visible(graphics_options,zoom)
		node.add_child(relief_node) # Never create physics or navigation from relief.
	if layer_y == World.HEIGHT-1: Decor.populate(world,key,node,colony.woodcut.harvested)
	chunks[key] = node
	if world.land_claims.contains(key): _refresh_claim_border(key)

func edit_block(p: Vector3i, block: int) -> bool:
	if colony.logistics.satellite_protection.has(p): return false
	# The direct terrain-edit route must respect the same safety rule as mining.
	if block == World.Block.AIR and colony.mining.is_protected(p):
		return false
	if not world.set_block(p,block): return false
	if colony.builder.cancel(p):
		remove_build_marker(p)
	if colony.mining.cancel(p):
		remove_mining_marker(p)
	var tree := p + Vector3i.UP
	if colony.woodcut.cancel(tree):
		remove_woodcut_marker(tree)
	queue_chunk_rebuild(p)
	return true

func queue_chunk_rebuild(p: Vector3i) -> void:
	# Faces, corner shading and shoreline samples read a one-cell halo.
	# An interior edit cannot change a neighbor or unrelated in-flight mesh.
	var first := world.chunk_of(p-Vector3i(1,0,1))
	var last := world.chunk_of(p+Vector3i(1,0,1))
	for z in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var affected := Vector2i(x,z)
			if worker.is_started() and affected == active_key: revision += 1
			if chunks.has(affected) and not pending.has(affected): pending.append(affected)

var touch_points: Dictionary = {}
var touch_start := Vector2.ZERO
var touch_dragged := false
var multi_touch := false
var mouse_start := Vector2.ZERO
var mouse_dragged := false

func pan_camera(movement: Vector2) -> void:
	if movement.length_squared() < 0.01:
		return
	var height := get_viewport().get_visible_rect().size.y
	focus += CameraRig.pan_delta(movement * camera_sensitivity,yaw,zoom,height)
	camera_dirty = true
	chunk_check_dirty = true

func orbit_camera(movement: Vector2) -> void:
	if movement.length_squared() < 0.01:
		return
	var angles := CameraRig.orbit_angles(yaw,pitch,movement * camera_sensitivity)
	yaw = angles.x
	pitch = angles.y
	camera_dirty = true

func _tap_world(screen: Vector2) -> void:
	if camera_control_enabled:
		var hit := _ray_hit(screen)
		if not hit.is_empty():
			# Object-viewer pivot: tap the surface to orbit around it.
			focus = Vector3(hit["position"])+Vector3(0,0.5,0)
			camera_dirty = true
			chunk_check_dirty = true
		return
	if action_mode != "Pan":
		pick_block(screen)
	else:
		_inspect_idle(screen)

# Worker picking uses the visible rendered body, with terrain occlusion.
func _worker_index_at(screen: Vector2, hit: Dictionary) -> int:
	if camera == null: return -1
	var origin := camera.project_ray_origin(screen)
	var direction := camera.project_ray_normal(screen)
	var best := origin.distance_to(Vector3(hit["position"])) if not hit.is_empty() else 200.0
	var index := -1
	for i in colony.colonists.size():
		var c = colony.colonists[i]
		if c.health <= 0.0 or not colonist_views.has(c.id): continue
		var view: Node3D = colonist_views[c.id]
		if not view.visible or not chunks.has(world.chunk_of(c.position)) or (layer_y < World.HEIGHT-1 and c.position.y > layer_y+1): continue
		var center := view.global_position + Vector3(0,0.9,0)
		var distance := (center-origin).dot(direction)
		if distance > 0.0 and distance < best and (origin+direction*distance).distance_to(center) <= 0.65:
			best = distance
			index = i
	return index

func _try_select_worker(screen: Vector2,hit: Dictionary) -> bool:
	var index := _worker_index_at(screen,hit)
	if index < 0 or index >= colony.colonists.size(): return false
	var c = colony.colonists[index]
	var now := Time.get_ticks_msec()
	if move_group_enabled and action_mode == "Move colonist": return _toggle_group_member(index)
	var open_profile: bool = last_inspected_worker == c.id and now-last_inspected_at <= 450
	if not _select_worker_for_move(index): return false
	if open_profile:
		last_inspected_worker = -1
		_open_colonist_profile()
	else:
		last_inspected_worker = c.id
		last_inspected_at = now
	return true

func _inspect_idle(screen: Vector2) -> void:
	if camera == null: return
	var hit := _ray_hit(screen)
	if _try_select_worker(screen,hit): return
	last_inspected_worker = -1
	if _inspect_wildlife(screen,hit) or hit.is_empty(): return
	var point: Vector3 = hit["position"]
	var normal: Vector3 = hit["normal"]
	var p := Vector3i((point-normal*0.01).floor())
	status.text = "%s at %s • Select to work" % [ResourceTypes.display_name(world.block_at(p)),str(p)]

func _drag_select(start: Vector2, current: Vector2) -> void:
	if area_editing: return
	if not select_drag_active:
		area_intent = ""
		_reset_area_options()
		var first_hit := _ray_hit(start)
		if first_hit.is_empty() or (first_hit["normal"] as Vector3).y <= 0.8:
			return
		dig_depth = 1
		place_height = 1
		if depth_label != null: depth_label.text = tr("Mine depth: %d") % dig_depth
		if place_height_label != null: place_height_label.text = tr("Height: %d") % place_height
		var normal: Vector3 = first_hit["normal"]
		var location: Vector3 = first_hit["position"]
		selection_first = Vector3i((location-normal*0.01).floor())
		selection_last = selection_first
		selection_stage = 1
		select_drag_active = true
	var hit := _ray_hit(current)
	if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.8:
		var normal: Vector3 = hit["normal"]
		var location: Vector3 = hit["position"]
		selection_last = Vector3i((location-normal*0.01).floor())
		update_selection_preview()
		_selection_status()

func _finish_drag_selection() -> void:
	if select_drag_active:
		selection_stage = 2
		update_selection_preview()
		_selection_status()
	select_drag_active = false

func _reset_touch_gesture() -> void:
	if select_drag_active:
		clear_selection()
	select_drag_active = false
	touch_points.clear()
	pinch_reference_distance = 0.0
	touch_dragged = false
	multi_touch = false
	mouse_dragged = true

func _input(event: InputEvent) -> void:
	# Finish world-owned gestures even when a finger crosses the toolbar.
	if (event is InputEventScreenDrag or (event is InputEventScreenTouch and not event.pressed)) and touch_points.has(event.index):
		_unhandled_input(event)
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_handle_hud_back()
		get_viewport().set_input_as_handled()
		return
	if (is_instance_valid(haven_chat) and haven_chat.visible) or (is_instance_valid(colony_management) and colony_management.visible) or (is_instance_valid(colonist_profile) and colonist_profile.visible): return
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if observer_id >= 0:
		if event is InputEventScreenTouch:
			if event.pressed: touch_points[event.index] = event.position
			else: touch_points.erase(event.index)
		elif event is InputEventScreenDrag and touch_points.has(event.index):
			observer_angles = CameraRig.observer_angles(observer_angles,event.relative*camera_sensitivity)
			touch_points[event.index] = event.position
		elif event is InputEventMouseMotion and event.button_mask != 0:
			observer_angles = CameraRig.observer_angles(observer_angles,event.relative*camera_sensitivity)
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if touch_points.is_empty():
				touch_start = event.position
				touch_dragged = false
				multi_touch = false
				select_drag_active = false
			touch_points[event.index] = event.position
			if touch_points.size() == 2:
				last_inspected_worker = -1
				multi_touch = true
				if select_drag_active:
					clear_selection()
				select_drag_active = false
				var fingers := touch_points.values()
				pinch_reference_distance = (fingers[0] as Vector2).distance_to(fingers[1] as Vector2)
				pinch_reference_zoom = zoom
			elif touch_points.size() > 2:
				multi_touch = true
		elif touch_points.has(event.index):
			touch_points.erase(event.index)
			if event.canceled and select_drag_active:
				clear_selection()
			if touch_points.size() < 2:
				pinch_reference_distance = 0.0
			elif touch_points.size() == 2:
				var fingers := touch_points.values()
				pinch_reference_distance = (fingers[0] as Vector2).distance_to(fingers[1] as Vector2)
				pinch_reference_zoom = zoom
			if touch_points.is_empty() and not multi_touch and not event.canceled:
				if select_drag_active:
					_drag_select(touch_start,event.position)
					_finish_drag_selection()
				elif not touch_dragged and event.position.distance_to(touch_start) <= 12.0:
					_tap_world(event.position)
			select_drag_active = false
		return
	if event is InputEventScreenDrag:
		if not touch_points.has(event.index):
			return
		if touch_points.size() == 2:
			var other := Vector2.ZERO
			for index in touch_points:
				if index != event.index:
					other = touch_points[index]
			var previous: Vector2 = touch_points[event.index]
			var new_distance: float = event.position.distance_to(other)
			# Absolute pinch reference prevents drift when two fingers translate.
			# Small temporary distance jitter does not start a chunk reload.
			if pinch_reference_distance > 12.0 and new_distance > 12.0:
				var target_zoom := CameraRig.pinch_zoom(pinch_reference_zoom,pinch_reference_distance,new_distance,MIN_ZOOM,MAX_ZOOM)
				if absf(target_zoom-zoom) >= 0.08:
					set_zoom(target_zoom)
			# Two-finger centroid movement rotates; distance change zooms.
			orbit_camera((event.position-previous)*0.5)
		elif touch_points.size() == 1 and multi_touch:
			# A remaining finger pans, but its release cannot create work.
			pan_camera(event.relative)
		elif touch_points.size() == 1:
			if event.position.distance_to(touch_start) > 12.0:
				last_inspected_worker = -1
				touch_dragged = true
			if touch_dragged:
				if action_mode == "Select" and not camera_control_enabled:
					_drag_select(touch_start,event.position)
				else:
					pan_camera(event.relative)
		touch_points[event.index] = event.position
		return
	if event is InputEventMagnifyGesture:
		if touch_points.is_empty():
			set_zoom(zoom/maxf(event.factor,0.01))
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			step_zoom(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			step_zoom(1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				mouse_start = event.position
				mouse_dragged = false
				select_drag_active = false
			elif select_drag_active:
				_finish_drag_selection()
			elif not mouse_dragged:
				_tap_world(event.position)
	elif event is InputEventMouseMotion and touch_points.is_empty():
		if (event.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
			orbit_camera(event.relative)
		elif (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			if event.position.distance_to(mouse_start) > 8.0:
				mouse_dragged = true
			if mouse_dragged and action_mode == "Select" and not camera_control_enabled:
				_drag_select(mouse_start,event.position)
			elif mouse_dragged and camera_control_enabled:
				orbit_camera(event.relative)
			elif mouse_dragged:
				pan_camera(event.relative)

func spawn_colony(spawn: Vector3i) -> void:
	colony.initialize(spawn+Vector3i.UP,world.world_seed)
	colony.terrain = world
	colony.enable_environment()
	for i in colony.colonists.size():
		colony.set_role(colony.colonists[i].id,ROLES[i])
	var candidates: Array[Vector3i] = []
	for radius in range(0,9):
		for z in range(-radius,radius+1):
			for x in range(-radius,radius+1):
				if maxi(absi(x),absi(z)) != radius: continue
				for y in range(World.HEIGHT-2,0,-1):
					var p := Vector3i(spawn.x+x,y,spawn.z+z)
					if Nav.standable(world,p):
						candidates.append(p)
						break
				if candidates.size() >= 3: break
			if candidates.size() >= 3: break
		if candidates.size() >= 3: break
	for i in mini(candidates.size(),colony.colonists.size()):
		var colonist = colony.colonists[i]
		colonist.position = candidates[i]
		var view := ColonistView.new()
		add_child(view)
		view.setup(colonist)
		view.visible = false
		colonist_views[colonist.id] = view

# All visual options are independent of world save and simulation state.
func _apply_graphics() -> void:
	TreeVisual.set_wind(bool(graphics_options["wind"]))
	SmallPlants.set_wind(bool(graphics_options["wind"]))
	water_material.set_shader_parameter("detail_strength",1.0 if graphics_options["water"] else 0.0)
	if is_instance_valid(visual_fx): visual_fx.set_limit(int(graphics_options["particles"]))
	if is_instance_valid(ambient_weather): ambient_weather.set_mode(0 if int(graphics_options["weather"]) == 4 else int(graphics_options["weather"]))
	_last_light_tick = -1
	_update_daylight()
	for chunk_node in chunks.values():
		var relief_node := (chunk_node as Node3D).get_node_or_null("TerrainRelief") as MeshInstance3D
		if relief_node != null: relief_node.visible = VisualStyle.relief_visible(graphics_options,zoom)

func _open_graphics_dialog() -> void:
	_reset_touch_gesture()
	if graphics_dialog == null:
		graphics_dialog = ConfirmationDialog.new()
		graphics_dialog.title = "Graphics settings"
		graphics_dialog.ok_button_text = "Apply"
		var rows := VBoxContainer.new()
		rows.custom_minimum_size = Vector2(310,0)
		var label := Label.new()
		label.text = "Quality preset"
		rows.add_child(label)
		graphics_choice = OptionButton.new()
		for name_text in VisualStyle.NAMES: graphics_choice.add_item(name_text)
		rows.add_child(graphics_choice)
		graphics_choice.item_selected.connect(_graphics_select)
		for entry in [["relief","Close-up block relief"],["shadows","Dynamic sun shadows"],["wind","Vegetation wind"],["water","Shoreline foam"],["fog","Atmospheric fog"],["sky","Sky backdrop"],["clouds","Voxel clouds"],["lightning","Gentle storm flash"]]:
			var check := CheckBox.new()
			check.text = entry[1]
			rows.add_child(check)
			graphics_checks[entry[0]] = check
		var particle_label := Label.new()
		particle_label.text = "Maximum active debris"
		rows.add_child(particle_label)
		graphics_particles = SpinBox.new()
		graphics_particles.min_value = 0
		graphics_particles.max_value = 64
		graphics_particles.step = 4
		rows.add_child(graphics_particles)
		var weather_label := Label.new()
		weather_label.text = "Weather visuals (independent of simulation)"
		rows.add_child(weather_label)
		graphics_weather = OptionButton.new()
		for weather_name in AmbientWeather.NAMES: graphics_weather.add_item(weather_name)
		graphics_weather.add_item("Follow world climate")
		rows.add_child(graphics_weather)
		var scroll := MobileScroll.new()
		scroll.custom_minimum_size = Vector2(328,minf(320.0,get_viewport().get_visible_rect().size.y*0.58))
		scroll.add_child(rows)
		graphics_dialog.add_child(scroll)
		MobileScroll.allow_swipe_from_rows(rows)
		graphics_dialog.confirmed.connect(_confirm_graphics)
		add_child(graphics_dialog)
		Frontier.Feedback.bind_tree(graphics_dialog)
	graphics_choice.select(graphics_preset)
	_fill_graphics_fields(graphics_options,graphics_preset == 3)
	graphics_dialog.popup_centered()

func _fill_graphics_fields(options: Dictionary, editable: bool) -> void:
	for key in graphics_checks:
		var check: CheckBox = graphics_checks[key]
		check.set_pressed_no_signal(bool(options[key]))
		check.disabled = not editable
	graphics_particles.value = int(options["particles"])
	graphics_particles.editable = editable
	graphics_weather.select(int(options["weather"]))
	graphics_weather.disabled = not editable

func _graphics_select(index: int) -> void:
	if index == 3:
		for key in graphics_checks: graphics_checks[key].disabled = false
		graphics_particles.editable = true
		graphics_weather.disabled = false
	else:
		_fill_graphics_fields(VisualStyle.preset(index),false)

func _confirm_graphics() -> void:
	graphics_preset = graphics_choice.selected
	if graphics_preset == 3:
		var raw := {"particles":int(graphics_particles.value),"weather":graphics_weather.selected}
		for key in graphics_checks: raw[key] = graphics_checks[key].button_pressed
		graphics_options = VisualStyle.normalized(raw)
	else:
		graphics_options = VisualStyle.preset(graphics_preset)
	_apply_graphics()
	var saved := VisualStyle.save_settings(graphics_preset,graphics_options)
	if status != null: status.text = "Graphics: %s%s" % [VisualStyle.NAMES[graphics_preset],"" if saved else " (not saved)"]

func _play_block_effect(p: Vector3i, block: int, placement: bool) -> void:
	if not is_instance_valid(visual_fx) or layer_y != World.HEIGHT-1 or not chunks.has(world.chunk_of(p)): return
	var tint: Color = Mesher.COLORS[block] if block > 0 and block < Mesher.COLORS.size() else Color("ac8055")
	visual_fx.clear_crack(p)
	visual_fx.burst(p,tint,placement)

func _update_mining_cracks() -> void:
	if not is_instance_valid(visual_fx): return
	var targets := {}
	if layer_y == World.HEIGHT-1:
		for c in colony.colonists:
			if c.health <= 0.0 or c.activity != "Mining" or c.work_progress <= 0.0 or not colony.mining.assignments.has(c.id): continue
			var p: Vector3i = colony.mining.assignments[c.id]
			if not chunks.has(world.chunk_of(p)): continue
			var block := world.block_at(p)
			if block in [World.Block.AIR,World.Block.WATER]: continue
			var duration := Tools.mining_duration(c.effective_tool(),block,Colony.BUILDER_BREAK_DURATION if c.job_role == "Builder" else Colony.MINING_DURATION)*c.wear_multiplier()*colony.beacon.work_multiplier(c.position)
			targets[p] = clampf(c.work_progress/maxf(duration,0.001),0.0,1.0)
	visual_fx.set_cracks(targets)

# Weather samples the actual highest exposed voxel, including player edits.
# Only loaded chunks; never writes terrain or performs physics queries.
func _weather_surface(x: int,z: int,snow: bool) -> Variant:
	if not chunks.has(world.chunk_of(Vector3i(x,0,z))): return null
	for y in range(World.HEIGHT-1,-1,-1):
		var block := world.block_at(Vector3i(x,y,z))
		if block == World.Block.AIR: continue
		if snow and block == World.Block.WATER: return null
		return Vector3(x+0.5,float(y)+1.026-(0.12 if block == World.Block.WATER else 0.0),z+0.5)
	return null
