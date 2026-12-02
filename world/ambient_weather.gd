extends Node3D
## Optional atmosphere preview: fixed 64 visual-only rain/snow instances.
## No weather simulation, resource effects, collider or world writes.
const COUNT := 64
const NAMES := ["Clear","Rain","Snow"]
var mode := 0
var batch: MultiMeshInstance3D
var phase := 0.0
var seeds := PackedVector3Array()
var rain_mesh: BoxMesh
var snow_mesh: BoxMesh

func _ensure_batch() -> void:
	if is_instance_valid(batch): return
	var random := RandomNumberGenerator.new()
	random.seed = 28473
	for i in COUNT:
		seeds.append(Vector3(random.randf_range(-13.0,13.0),random.randf_range(0.0,11.0),random.randf_range(-13.0,13.0)))
	var rain_mat := StandardMaterial3D.new()
	rain_mat.albedo_color = Color(0.64,0.78,0.88,0.5)
	rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_mesh = BoxMesh.new()
	rain_mesh.size = Vector3(0.025,0.37,0.025)
	rain_mesh.material = rain_mat
	var snow_mat := StandardMaterial3D.new()
	snow_mat.albedo_color = Color(0.88,0.92,0.94,0.8)
	snow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	snow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	snow_mesh = BoxMesh.new()
	snow_mesh.size = Vector3.ONE*0.065
	snow_mesh.material = snow_mat
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = rain_mesh
	multi.instance_count = COUNT
	multi.custom_aabb = AABB(Vector3(-15,-1,-15),Vector3(30,13,30))
	batch = MultiMeshInstance3D.new()
	batch.multimesh = multi
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)

func set_mode(value: int) -> void:
	mode = clampi(value,0,2)
	if mode != 0: _ensure_batch()
	if is_instance_valid(batch):
		batch.visible = mode != 0
		if mode != 0: batch.multimesh.mesh = rain_mesh if mode == 1 else snow_mesh

func tick(delta: float, center: Vector3, full_view: bool = true) -> void:
	visible = full_view and mode != 0
	if not visible or not is_instance_valid(batch): return
	position = center
	phase = fposmod(phase+maxf(0.0,delta),600.0)
	var speed := 9.0 if mode == 1 else 1.3
	for i in COUNT:
		var seed := seeds[i]
		var y := fposmod(seed.y-phase*speed,11.0)
		var drift := sin(phase*0.8+float(i))*0.38 if mode == 2 else y*0.08
		var pos := Vector3(seed.x+drift,y,seed.z)
		var basis := Basis(Vector3.FORWARD,-0.14) if mode == 1 else Basis.IDENTITY
		batch.multimesh.set_instance_transform(i,Transform3D(basis,pos))
