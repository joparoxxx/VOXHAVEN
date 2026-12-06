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
const CL1_COSTUME = preload("res://colony/colonist_costume.gd")
const RUSTIC = preload("res://colony/rustic_colonist_visual.gd")
const Defenders = preload("res://colony/defender_loadout.gd")
const DefenderVisual = preload("res://colony/defender_visual.gd")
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
var defender_gear: Array[Node3D] = []
var defender_key := Vector3i(-1,-1,-1)
var active_model_id := ""
var using_cl1 := false
var active_visual_role := ""
var jump_active := false
var jump_from := Vector3.ZERO
var jump_to := Vector3.ZERO
var jump_time := 0.0
const JUMP_SECONDS := 0.25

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
	if wanted == active_model_id and is_instance_valid(model):
		if using_cl1 and active_visual_role != state.job_role:
			RUSTIC.apply(model,wanted,state.id,state.job_role)
			active_visual_role = state.job_role
		return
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
	defender_gear.clear()
	defender_key = Vector3i(-1,-1,-1)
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
		RUSTIC.apply(model,wanted,state.id,state.job_role)
		active_visual_role = state.job_role
		equipment = model.find_child("equipment", true, false) as Node3D

func _update_equipment(state: State) -> void:
	var defender := Defenders.ROLES.find(state.job_role)
	var next_key := Vector3i(defender,state.defender_tier,state.defender_rank)
	if using_cl1 and next_key != defender_key:
		for piece in defender_gear:
			piece.get_parent().remove_child(piece)
			piece.queue_free()
		defender_gear.clear()
		if defender >= 0 and not animation_players.is_empty():
			defender_gear = DefenderVisual.attach(model,state.job_role,state.defender_tier,state.defender_rank,animation_players[0])
		elif defender_key.x >= 0:
			for player in animation_players:
				if player.has_animation_library("Defender"):
					player.stop(true)
					player.remove_animation_library("Defender")
		defender_key = next_key
	var cargo := state.activity == "Carrying resources" and active_model_id.ends_with("_crate")
	var show_mallet := defender < 0 and not cargo and (Tools.base_tool(state.tool_id) == Tools.MALLET or (state.tool_id == Tools.AUTO and state.job_role == "Builder"))
	if is_instance_valid(equipment):
		if active_model_id.ends_with("_crate"):
			equipment.visible = cargo
		else:
			equipment.visible = defender < 0 and not show_mallet and state.tool_id != Tools.HANDS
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
		var key := CL1.clip_key(player,clip)
		if defender_key.x >= 0 and clip in ["Idle","Walk"]:
			var defender_clip := &"Defender/Ready" if clip == "Idle" else &"Defender/Walk"
			if player.has_animation(defender_clip):
				key = defender_clip
		if key == &"": continue
		player.speed_scale = speed
		if player.current_animation == key and player.is_playing(): continue
		var animation := player.get_animation(key)
		animation.loop_mode = Animation.LOOP_LINEAR
		player.play(key, 0.15)

# The optional third argument is unscaled frame time; older callers/tests keep
# the same two-argument API. The simulation delta remains untouched.
func sync_state(state: State, delta: float, real_delta: float = -1.0, work_target: Variant = null) -> void:
	_ensure_model(state)
	_update_equipment(state)
	var target := Vector3(state.position)+Vector3(0.5,0,0.5)
	var offset: Vector3 = target-position
	var moving: bool = offset.length_squared()>0.0025
	if moving:
		rotation.y = lerp_angle(rotation.y, atan2(offset.x,offset.z), clampf(delta*12.0,0.0,1.0))
	elif work_target is Vector3i and (CL1.is_mining(state.activity) or state.activity in ["Chopping","Building"]):
		var facing := Vector3(work_target)+Vector3(0.5,0.0,0.5)-position
		if Vector2(facing.x,facing.z).length_squared() > 0.01:
			rotation.y = lerp_angle(rotation.y,atan2(facing.x,facing.z),clampf(delta*12.0,0.0,1.0))
	var falling := target.y < position.y - 0.05
	var move_speed: float = maxf(9.0,(position.y-target.y)*5.0) if falling else WALK_SPEED
	var next_position := position.move_toward(target,maxf(0.0,delta)*move_speed)
	# The simulation has already validated the landing and launch headroom.
	# Lift first, then cross onto the block; no new rig or animation clip.
	if jump_active and not jump_to.is_equal_approx(target): jump_active = false
	var horizontal := Vector2(offset.x,offset.z).length()
	if not jump_active and offset.y > 0.85 and offset.y < 1.15 and horizontal > 0.1 and horizontal < 1.5:
		jump_active = true
		jump_from = position
		jump_to = target
		jump_time = 0.0
	var jumping := jump_active
	if jumping:
		jump_time = minf(JUMP_SECONDS,jump_time+maxf(0.0,delta))
		var t := jump_time/JUMP_SECONDS
		var lateral := smoothstep(0.25,1.0,t)
		next_position = jump_from.lerp(jump_to,lateral)
		next_position.y = lerpf(jump_from.y,jump_to.y,smoothstep(0.0,0.45,t)) + 0.08*sin(PI*t)
		if t >= 1.0:
			next_position = jump_to
			jump_active = false
	var seconds := real_delta if real_delta >= 0.0 else delta
	var sim_rate := maxf(0.0,delta) / maxf(0.000001,seconds)
	var clip := "Idle"
	if jumping:
		clip = "Idle_Hold" if state.activity == "Carrying resources" else "Idle"
	elif CL1.is_mining(state.activity) or state.activity in ["Chopping","Building"]:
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
	var next_label := state.display_name+" | "+state.activity
	if name_label.text != next_label:
		name_label.text = next_label
		name_label.modulate = Color("efb47b") if state.activity in ["Blocked","Path blocked","Traffic blocked","Yielding path","Waiting for passage"] else Color.WHITE
