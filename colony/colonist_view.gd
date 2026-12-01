extends Node3D
# Preserve the existing legacy assets and use them only as an import fallback.
const MODELS = [
	preload("res://assets/library/Quaternius_Cube_World/Characters/Character_Male_1.gltf"),
	preload("res://assets/library/Quaternius_Cube_World/Characters/Character_Female_1.gltf"),
	preload("res://assets/library/Quaternius_Cube_World/Characters/Character_Male_2.gltf"),
	preload("res://assets/library/Quaternius_Cube_World/Characters/Character_Female_2.gltf")
]
const State = preload("res://colony/colonist_state.gd")
const CL1 = preload("res://colony/cl1_visual_library.gd")
const Tools = preload("res://colony/tool_registry.gd")
const MALLET_SCENE = preload("res://assets/library/KayKit_RPGToolsBits_1.0_FREE/Assets/gltf/mallet.gltf")
# Existing mallet is about 0.98 units tall; fit it to a CL1 hand.
const MALLET_SCALE := 0.45
const WALK_SPEED := 4.0
var name_label: Label3D
var animation_players: Array[AnimationPlayer] = []
var model: Node3D
var equipment: Node3D
var attached_mallet: Node3D
var active_model_id := ""
var using_cl1 := false

func setup(state: State) -> void:
	position = Vector3(state.position)+Vector3(0.5,0,0.5)
	_ensure_model(state)
	_update_equipment(state)
	_play_motion("Idle")
	var label := Label3D.new()
	label.text = state.display_name
	label.position.y = 2.1
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 32
	label.outline_size = 6
	add_child(label)
	name_label = label

func _ensure_model(state: State) -> void:
	var wanted := CL1.equipped_model_id(state.job_role,state.id,state.activity,state.tool_id)
	if wanted == active_model_id and is_instance_valid(model): return
	var scene := CL1.scene_for(wanted)
	var next_model: Node3D = null
	if scene != null:
		var candidate := scene.instantiate()
		if candidate is Node3D and CL1.has_all_clips(candidate as Node3D):
			next_model = candidate as Node3D
		else:
			candidate.free()
	using_cl1 = next_model != null
	if not using_cl1:
		push_warning("CL1 visual unavailable; legacy fallback: " + wanted)
		next_model = MODELS[posmod(state.id - 1, MODELS.size())].instantiate() as Node3D
	# Replace only the presentation child; position, camera, label and simulation persist.
	animation_players.clear()
	equipment = null
	attached_mallet = null
	if is_instance_valid(model):
		remove_child(model)
		model.queue_free()
	model = next_model
	model.scale = Vector3.ONE * (1.0 if using_cl1 else 0.65)
	add_child(model)
	active_model_id = wanted
	for player in model.find_children("*", "AnimationPlayer", true, false):
		animation_players.append(player as AnimationPlayer)
	if using_cl1:
		equipment = model.find_child("equipment", true, false) as Node3D

func _update_equipment(state: State) -> void:
	var cargo := state.activity == "Carrying resources" and active_model_id.ends_with("_crate")
	var show_mallet := not cargo and (Tools.base_tool(state.tool_id) == Tools.MALLET or (state.tool_id == Tools.AUTO and state.job_role == "Builder"))
	if is_instance_valid(equipment):
		if active_model_id.ends_with("_crate"):
			equipment.visible = cargo
		else:
			equipment.visible = not show_mallet and state.tool_id != Tools.HANDS
	# Attach the existing small mallet to the animated right-hand socket once.
	# It is presentation only and never changes the simulation or physics.
	if show_mallet and using_cl1 and not is_instance_valid(attached_mallet):
		var socket := model.find_child("socket_hand_r",true,false) as Node3D
		if socket != null:
			attached_mallet = MALLET_SCENE.instantiate() as Node3D
			if attached_mallet != null:
				attached_mallet.scale = Vector3.ONE*MALLET_SCALE
				socket.add_child(attached_mallet)
	if is_instance_valid(attached_mallet):
		attached_mallet.visible = show_mallet

func _play_motion(clip: String, speed: float = 1.0) -> void:
	for player in animation_players:
		var key := CL1.clip_key(player, clip)
		if key == &"": continue
		player.speed_scale = speed
		if player.current_animation == key and player.is_playing(): continue
		var animation := player.get_animation(key)
		animation.loop_mode = Animation.LOOP_LINEAR
		player.play(key, 0.15)

# The optional third argument is unscaled frame time; older callers/tests keep
# the same two-argument API. The simulation delta remains untouched.
func sync_state(state: State, delta: float, real_delta: float = -1.0) -> void:
	_ensure_model(state)
	_update_equipment(state)
	var target := Vector3(state.position)+Vector3(0.5,0,0.5)
	var offset: Vector3 = target-position
	var moving: bool = offset.length_squared()>0.0025
	if moving:
		rotation.y = lerp_angle(rotation.y, atan2(offset.x,offset.z), clampf(delta*12.0,0.0,1.0))
	var falling := target.y < position.y - 0.05
	var move_speed: float = maxf(9.0,(position.y-target.y)*5.0) if falling else WALK_SPEED
	var next_position := position.move_toward(target,maxf(0.0,delta)*move_speed)
	var seconds := real_delta if real_delta >= 0.0 else delta
	var sim_rate := maxf(0.0,delta) / maxf(0.000001,seconds)
	var clip := "Idle"
	if CL1.is_mining(state.activity) or state.activity in ["Chopping","Building"]:
		clip = "Punch"
	elif state.activity == "Falling" or falling:
		clip = "Idle"
	elif state.activity == "Carrying resources":
		clip = "Walk_Hold" if moving else "Idle_Hold"
	elif moving or (not state.route.is_empty() and state.activity != "Yielding path"):
		clip = "Walk"
	var playback := 1.0
	if using_cl1:
		playback = sim_rate
		if clip == "Walk" or clip == "Walk_Hold":
			var travel := Vector2(next_position.x-position.x, next_position.z-position.z).length()
			var actual_speed := travel / maxf(0.000001,seconds)
			# Continue the gait across adjacent simulation waypoints, but don't
			# advance an in-place gait when no horizontal movement occurred.
			playback = actual_speed / CL1.nominal_speed(active_model_id)
	_play_motion(clip, playback)
	position = next_position
	name_label.text=state.display_name+" | "+state.activity
