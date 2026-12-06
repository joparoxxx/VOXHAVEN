extends RefCounted
## Outfit gear attaches to the existing animated colonist sockets.
const Defenders = preload("res://colony/defender_loadout.gd")
const CL1 = preload("res://colony/cl1_visual_library.gd")
const Rustic = preload("res://colony/rustic_colonist_visual.gd")
const GlintShader = preload("res://assets/block_library/equipment/upgrade_glint.gdshader")
const SHIELD_COLORS := [
	["674a35","ad8054","90623f"],
	["555959","848a82","726657"],
	["647b84","859a9a","926644"],
	["92652d","d0a654","71523d"],
	["407981","80c5c4","506b67"],
	["5f5a82","ac9ec5","4a4560"],
]
static var glints: Dictionary = {}

static func attach(model: Node3D, role: String, tier: int, rank: int, player: AnimationPlayer) -> Array[Node3D]:
	var pieces: Array[Node3D] = []
	var material: String = Defenders.TIERS[tier].to_lower()
	var arms: Array[Vector3] = []
	match role:
		"Shield Guard":
			pieces.append(voxel_shield(model,SHIELD_COLORS[tier],rank))
			pieces.append(equipment(model,material+"_sword","socket_hand_r",Vector3(0,-0.01,0.06),Vector3(16,20,-23),0.79,rank))
			arms.assign([Vector3(-49,0,-12),Vector3(-14,0,6)])
		"Sword Guard":
			pieces.append(equipment(model,material+"_sword","socket_hand_r",Vector3(0,-0.01,0.09),Vector3(22,-10,-11),0.96,rank))
			arms.assign([Vector3(-11,0,-10),Vector3(-30,0,12)])
		"Lookout Archer":
			pieces.append(equipment(model,material+"_bow","socket_hand_l",Vector3(-0.035,0.065,0.12),Vector3(-6,9,-12),1.04,rank))
			arms.assign([Vector3(-36,0,-15),Vector3(-15,0,7)])
	if not arms.is_empty():
		_install_poses(model,player,arms)
	return pieces

static func glint(rank: int) -> ShaderMaterial:
	if rank == 0:
		return null
	if not glints.has(rank):
		var material := ShaderMaterial.new()
		material.shader = GlintShader
		material.set_shader_parameter("rank",float(rank))
		glints[rank] = material
	return glints[rank]

static func shield_box(surface: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void:
	Rustic._box(surface,AABB(Vector3.ZERO,Vector3.ONE),center,size,color)

static func equipment(model: Node3D, name: String, socket_name: String, location: Vector3, angle: Vector3, scale_value: float, rank: int) -> Node3D:
	var socket := model.find_child(socket_name,true,false) as Node3D
	var path := "res://assets/block_library/equipment/models/"+name+".glb"
	var imported := (load(path) as PackedScene).instantiate()
	var source := imported as MeshInstance3D
	if source == null: source = imported.find_children("*","MeshInstance3D",true,false)[0] as MeshInstance3D
	var prop := MeshInstance3D.new()
	prop.name = name
	prop.mesh = source.mesh
	prop.material_overlay = glint(rank)
	socket.add_child(prop)
	prop.position = location
	prop.rotation_degrees = angle
	prop.scale = Vector3.ONE*scale_value
	var grip := Vector3(0.24,0.50,0) if name.ends_with("_bow") else Vector3(0,0.15,0)
	var mount := prop.transform
	mount.origin -= mount.basis*grip
	var source_transform := source.transform if source == imported else (imported as Node3D).transform * source.transform
	prop.transform = mount * source_transform
	var finish := Node3D.new()
	finish.name = "Finish"
	prop.add_child(finish)
	finish.transform = source_transform.affine_inverse()
	if name in ["iron_sword","wood_bow"]:
		weapon_finish(finish,name)
	if name.ends_with("_bow"):
		mount_rank(finish,rank,Vector3(0.24,0.384,0.039),Vector3(0.82,0.45,1.0))
	else:
		mount_rank(finish,rank,Vector3(0,-0.015,0.020),Vector3(0.68,0.23,1.0))
	imported.free()
	return prop

static func finish_box(parent: Node3D, name: String, center: Vector3, size: Vector3, color: Color, roll: float = 0.0) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.76
	mesh.material = paint
	var block := MeshInstance3D.new()
	block.name = name
	block.mesh = mesh
	parent.add_child(block)
	block.position = center
	block.rotation_degrees.z = roll

static func mount_rank(parent: Node3D, rank: int, offset: Vector3, mark_scale: Vector3) -> void:
	if rank == 0:
		return
	var scene := load("res://assets/block_library/equipment/ranks/rank_%02d.glb" % rank) as PackedScene
	assert(scene != null)
	var marks := scene.instantiate() as Node3D
	parent.add_child(marks)
	marks.position = offset
	marks.scale = mark_scale

static func voxel_shield(model: Node3D, colors: Array, rank: int) -> Node3D:
	var socket := model.find_child("socket_hand_l",true,false) as Node3D
	var shield := Node3D.new()
	shield.name = "VoxhavenShield"
	socket.add_child(shield)
	shield.rotation_degrees = Vector3(10,0,-7)
	var arm := model.find_child("batch_arm_l",true,false) as MeshInstance3D
	var bounds := arm.mesh.get_aabb()
	var fist := bounds.position + bounds.size * Vector3(0.5,0.115,0.5)
	var palm := socket.to_local(arm.to_global(fist))
	var grip_center := Vector3(0,-0.11,-0.13)
	shield.position = palm - shield.basis * grip_center
	assert(shield.to_global(grip_center).is_equal_approx(arm.to_global(fist)))

	var surface := Rustic._surface()
	var steel := Color(colors[0])
	var trim := Color(colors[1])
	var brass := Color("bd975d")
	var planks := Color(colors[2])
	var timber := [planks,planks.lightened(0.08),planks.darkened(0.08)]
	for row in [[0.22,0.12,0.52],[0.015,0.29,0.60],[-0.19,0.12,0.48],[-0.285,0.07,0.32],[-0.345,0.05,0.16]]:
		var y: float = row[0]
		var height: float = row[1]
		var width: float = row[2]
		shield_box(surface,Vector3(0,y,0),Vector3(width,height,0.083),steel)
		var plank_width := (width-0.09)/3.0
		for i in 3:
			shield_box(surface,Vector3((i-1)*plank_width,y,0.042),Vector3(plank_width-0.006,height-0.002,0.027),timber[i])
	for y in [-0.112,0.157]:
		shield_box(surface,Vector3(0,y,0.056),Vector3(0.53,0.046,0.025),trim)
		for x in [-0.227,0.227]:
			shield_box(surface,Vector3(x,y,0.074),Vector3(0.029,0.029,0.018),brass)
	shield_box(surface,Vector3(0,0.037,0.070),Vector3(0.158,0.158,0.045),steel)
	shield_box(surface,Vector3(0,0.037,0.102),Vector3(0.093,0.093,0.033),trim)
	shield_box(surface,grip_center,Vector3(0.218,0.047,0.045),Color("453329"))
	for x in [-0.099,0.099]:
		shield_box(surface,Vector3(x,grip_center.y,-0.079),Vector3(0.043,0.061,0.111),Color("453329"))
		shield_box(surface,Vector3(x,grip_center.y,-0.044),Vector3(0.069,0.085,0.021),steel)

	surface.index()
	var plate := MeshInstance3D.new()
	plate.mesh = surface.commit()
	plate.material_overlay = glint(rank)
	shield.add_child(plate)
	mount_rank(shield,rank,Vector3(0.155,-0.122,0.028),Vector3(0.60,0.56,1.0))
	return shield

static func weapon_finish(parent: Node3D, name: String) -> void:
	var brass := Color("bd975d")
	var dark_leather := Color("453329")
	if name == "iron_sword":
		for x in [-0.078,0.078]:
			finish_box(parent,"SilverEdge",Vector3(x,0.654,0),Vector3(0.023,0.60,0.066),Color("dee6dd"))
			finish_box(parent,"BrassGuardCap",Vector3(x*2.25,0.311,0),Vector3(0.043,0.085,0.151),brass)
		for side in [-1.0,1.0]:
			finish_box(parent,"BladeSpine",Vector3(0,0.64,side*0.046),Vector3(0.036,0.53,0.008),Color("708489"))
			finish_box(parent,"GuardRivet",Vector3(0,0.313,side*0.074),Vector3(0.052,0.045,0.023),brass)
		for y in [0.1,0.16,0.22]:
			finish_box(parent,"GripWrap",Vector3(0,y,0),Vector3(0.096,0.027,0.108),dark_leather)
		finish_box(parent,"PommelCap",Vector3(0,0.045,0),Vector3(0.151,0.035,0.139),brass)
	else:
		for side in [-1.0,1.0]:
			finish_box(parent,"LimbReinforcement",Vector3(0.142,0.351,side*0.051),Vector3(0.032,0.271,0.021),Color("d8a568"),-34)
			finish_box(parent,"LimbReinforcement",Vector3(0.142,0.649,side*0.051),Vector3(0.032,0.271,0.021),Color("d8a568"),34)
		for y in [0.432,0.476,0.520,0.564]:
			finish_box(parent,"GripWrap",Vector3(0.24,y,0),Vector3(0.13,0.032,0.142),dark_leather)
		for y in [0.415,0.585]:
			finish_box(parent,"GripCollar",Vector3(0.239,y,0),Vector3(0.131,0.026,0.144),brass)

static func _install_poses(model: Node3D, player: AnimationPlayer, arms: Array[Vector3]) -> void:
	if player.has_animation_library("Defender"):
		player.stop(true)
		player.remove_animation_library("Defender")
	var root_node := player.get_node(player.root_node)
	var lib := AnimationLibrary.new()
	for base in ["Idle","Walk"]:
		var source := player.get_animation(CL1.clip_key(player,base))
		var clip := source.duplicate() as Animation
		# Keep the imported track layout intact. Position tracks added only
		# to one clip blend against zero in the other clips on this rig.
		for i in arms.size():
			var joint := model.find_child(["arm_l","arm_r"][i],true,false)
			var path := root_node.get_path_to(joint)
			var track := clip.find_track(path,Animation.TYPE_ROTATION_3D)
			if track < 0: continue
			var pose := Quaternion.from_euler(arms[i]*PI/180.0)
			var swing := 0.22 if base == "Walk" else 0.0
			for key in clip.track_get_key_count(track):
				var rotation: Quaternion = clip.track_get_key_value(track,key)
				clip.track_set_key_value(track,key,pose * Quaternion.IDENTITY.slerp(rotation,swing))
		lib.add_animation("Ready" if base == "Idle" else "Walk",clip)
	player.add_animation_library("Defender",lib)
