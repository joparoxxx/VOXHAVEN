extends Node3D
const SAMPLES = [
	"assets/library/KayKit_BlockBits_1.0_FREE/Assets/gltf/grass.gltf",
	"assets/library/KayKit_Adventurers_2.0_FREE/KayKit_Adventurers_2.0_FREE/Characters/gltf/Knight.glb",
	"assets/library/KayKit_RPGToolsBits_1.0_FREE/Assets/gltf/pickaxe.gltf",
	"assets/library/kenney_fantasy-town-kit_2.0/Models/GLB format/cart.glb"
]
const ARCHITECTURE_SAMPLES = ["oak_plank_block","stone_brick_slab","birch_plank_stairs","spruce_plank_wall","sandstone_pillar","structures_clay_brick_arch","structures_dark_wood_gate","structures_oak_plank_fence","structures_slate_roof","structures_stone_brick_tower","structures_oak_plank_bridge"]
const PROPS_SAMPLES = ["functional_oak_plank_table","functional_oak_plank_bench","functional_oak_plank_chair","functional_oak_plank_shelf","functional_oak_plank_chest","functional_oak_plank_crate","functional_oak_plank_barrel","functional_oak_plank_furnace","functional_oak_plank_bed","functional_oak_plank_workbench","decoration_oak_plank_planter","decoration_oak_plank_lantern","decoration_oak_plank_statue","decoration_oak_plank_arch"]
var camera: Camera3D
var yaw := 0.7
var distance := 12.0
var failures := 0

func _ready() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55, -35, 0)
	add_child(light)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = 0.7
	add_child(environment)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(16, 12)
	floor_mesh.mesh = plane
	add_child(floor_mesh)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(camera)
	camera.make_current()
	update_camera()
	var architecture: bool = "--architecture" in OS.get_cmdline_user_args()
	var props: bool = "--props" in OS.get_cmdline_user_args()
	var samples: Array = PROPS_SAMPLES if props else (ARCHITECTURE_SAMPLES if architecture else SAMPLES)
	if architecture or props:
		distance = 18.0
		update_camera()
	for i in samples.size():
		var model := Assets.instantiate_asset(samples[i])
		if model == null:
			failures += 1
			push_error("Missing sample: " + str(samples[i]))
			continue
		add_child(model)
		if props:
			model.position = Vector3((i%4-1.5)*3.0,0.05,(floori(float(i)/4.0)-1.5)*2.5)
		elif architecture:
			model.position = Vector3((i%4-1.5)*3.5,0.05,(floori(float(i)/4.0)-1)*3.5)
		else:
			model.position = Vector3((i - 1.5) * 3.0, 0.05, 0)
		var players := model.find_children("*", "AnimationPlayer", true, false)
		for player in players:
			for clip in player.get_animation_list():
				print("Animation: ", clip)
				if "idle" in clip.to_lower():
					player.play(clip)
					break
	print("Asset lab: ", samples.size() - failures, "/", samples.size())
	if "--smoke" in OS.get_cmdline_user_args():
		get_tree().quit(1 if failures > 0 else 0)

func update_camera() -> void:
	camera.size = distance
	camera.position = Vector3(sin(yaw) * 12, 10, cos(yaw) * 12)
	camera.look_at(Vector3.ZERO)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		yaw -= event.relative.x * 0.006
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		yaw -= event.relative.x * 0.006
	elif event is InputEventMagnifyGesture:
		distance = clampf(distance / event.factor, 4, 24)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(4, distance - 1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(24, distance + 1)
	update_camera()
