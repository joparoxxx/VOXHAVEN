extends Node3D
## One shared debris batch, capped overlays. No physics or simulation writes.
const MAX_PARTICLES := 64
const MAX_CRACKS := 16
const CRACK_SHADER = preload("res://world/mining_crack.gdshader")
var particle_limit := 32
var particles: Array[Dictionary] = []
var cracks: Array[MeshInstance3D] = []
var batch: MultiMeshInstance3D
var crack_mesh: BoxMesh
var serial := 0

func set_limit(value: int) -> void:
	particle_limit = clampi(value,0,MAX_PARTICLES)
	while particles.size() > particle_limit: particles.pop_back()
	if is_instance_valid(batch): batch.multimesh.visible_instance_count = particles.size()

func _ensure_batch() -> void:
	if is_instance_valid(batch): return
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.10
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	mesh.material = mat
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = MAX_PARTICLES
	multi.visible_instance_count = 0
	batch = MultiMeshInstance3D.new()
	batch.multimesh = multi
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)

func burst(cell: Vector3i, tint: Color, placement: bool = false) -> void:
	if particle_limit <= 0: return
	_ensure_batch()
	var random := RandomNumberGenerator.new()
	serial += 1
	random.seed = hash(Vector4i(cell.x,cell.y,cell.z,serial))
	var count := mini(6 if placement else 12,particle_limit-particles.size())
	for i in count:
		var offset := Vector3(random.randf_range(-0.38,0.38),random.randf_range(-0.15,0.3),random.randf_range(-0.38,0.38))
		var velocity := Vector3(random.randf_range(-1.4,1.4),random.randf_range(0.7,1.9),random.randf_range(-1.4,1.4))
		if placement: offset.y = -0.3
		var life := random.randf_range(0.32,0.65)
		particles.append({"position":Vector3(cell)+Vector3.ONE*0.5+offset,"velocity":velocity,"life":life,"duration":life,"tint":tint.lightened(random.randf_range(0.0,0.22)),"scale":random.randf_range(0.45,1.15),"angle":random.randf_range(0.0,TAU)})
	tick(0.0)

func tick(delta: float) -> void:
	if not is_instance_valid(batch): return
	for i in range(particles.size()-1,-1,-1):
		var item: Dictionary = particles[i]
		item["life"] = float(item["life"])-maxf(0.0,delta)
		if float(item["life"]) <= 0.0:
			particles.remove_at(i)
			continue
		var velocity: Vector3 = item["velocity"]
		velocity.y -= 3.2*delta
		item["velocity"] = velocity
		item["position"] = Vector3(item["position"])+velocity*delta
		item["angle"] = float(item["angle"])+delta*3.0
	for i in particles.size():
		var item: Dictionary = particles[i]
		var size := float(item["scale"])*clampf(float(item["life"])/float(item["duration"])*2.0,0.05,1.0)
		var basis := Basis(Vector3.UP,float(item["angle"])).scaled(Vector3.ONE*size)
		batch.multimesh.set_instance_transform(i,Transform3D(basis,Vector3(item["position"])))
		batch.multimesh.set_instance_color(i,item["tint"])
	batch.multimesh.visible_instance_count = particles.size()

func set_cracks(targets: Dictionary) -> void:
	var count := mini(targets.size(),MAX_CRACKS)
	while cracks.size() < count:
		if crack_mesh == null:
			crack_mesh = BoxMesh.new()
			crack_mesh.size = Vector3.ONE*1.012
		var node := MeshInstance3D.new()
		node.mesh = crack_mesh
		var mat := ShaderMaterial.new()
		mat.shader = CRACK_SHADER
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		cracks.append(node)
	var index := 0
	for cell in targets:
		if index >= count: break
		var node := cracks[index]
		node.position = Vector3(cell)+Vector3.ONE*0.5
		(node.material_override as ShaderMaterial).set_shader_parameter("progress",clampf(float(targets[cell]),0.0,1.0))
		node.visible = true
		index += 1
	for i in range(index,cracks.size()): cracks[i].visible = false

func clear_crack(cell: Vector3i) -> void:
	var center := Vector3(cell)+Vector3.ONE*0.5
	for node in cracks:
		if node.visible and node.position.is_equal_approx(center): node.visible = false
