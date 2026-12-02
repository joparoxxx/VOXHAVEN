extends Node3D
## Optional atmosphere preview: fixed 64 visual-only rain/snow instances.
## No weather simulation, resource effects, collider or world writes.
const COUNT := 64
const NAMES := ["Clear","Rain","Snow","Storm"]
const GROUND_COUNT := 16
var mode := 0
var batch: MultiMeshInstance3D
var phase := 0.0
var seeds := PackedVector3Array()
var rain_mesh: BoxMesh
var snow_mesh: BoxMesh
var ground_batch: MultiMeshInstance3D
var ground_points := PackedVector3Array()
var ground_rain: BoxMesh
var ground_snow: BoxMesh
var ground_elapsed := 1.0
var ground_center := Vector3(INF,INF,INF)
var snow_cover := 0.0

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
	var next := clampi(value,0,3)
	if next != mode:
		ground_points.clear()
		ground_elapsed = 1.0
		snow_cover = 0.0
		if is_instance_valid(ground_batch): ground_batch.visible = false
	mode = next
	if mode != 0: _ensure_batch()
	if is_instance_valid(batch):
		batch.visible = mode != 0
		if mode != 0: batch.multimesh.mesh = snow_mesh if mode == 2 else rain_mesh

func tick(delta: float, center: Vector3, full_view: bool = true, surface_query: Callable = Callable()) -> void:
	visible = full_view and mode != 0
	if not visible or not is_instance_valid(batch): return
	position = center
	phase = fposmod(phase+maxf(0.0,delta),600.0)
	var speed := 1.3 if mode == 2 else (13.0 if mode == 3 else 9.0)
	for i in COUNT:
		var seed := seeds[i]
		var y := fposmod(seed.y-phase*speed,11.0)
		var drift := sin(phase*0.8+float(i))*0.38 if mode == 2 else y*0.08
		var pos := Vector3(seed.x+drift,y,seed.z)
		var basis := Basis(Vector3.FORWARD,-0.14) if mode != 2 else Basis.IDENTITY
		batch.multimesh.set_instance_transform(i,Transform3D(basis,pos))

	_update_ground(delta,center,surface_query)

func _ensure_ground() -> void:
	if is_instance_valid(ground_batch): return
	var splash_mat := StandardMaterial3D.new()
	splash_mat.albedo_color = Color(0.75,0.86,0.91,0.66)
	splash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	splash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground_rain = BoxMesh.new()
	ground_rain.size = Vector3(0.22,0.035,0.22)
	ground_rain.material = splash_mat
	var cover_mat := StandardMaterial3D.new()
	cover_mat.albedo_color = Color("dce7ed")
	cover_mat.roughness = 1.0
	ground_snow = BoxMesh.new()
	ground_snow.size = Vector3(0.62,0.025,0.62)
	ground_snow.material = cover_mat
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = ground_rain
	multi.instance_count = GROUND_COUNT
	multi.visible_instance_count = 0
	ground_batch = MultiMeshInstance3D.new()
	ground_batch.multimesh = multi
	ground_batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground_batch)

func _update_ground(delta: float, center: Vector3, query: Callable) -> void:
	if not query.is_valid():
		if is_instance_valid(ground_batch): ground_batch.visible = false
		return
	_ensure_ground()
	ground_elapsed += delta
	# Fixed 16 samples per second, or when the camera moves over four blocks.
	if ground_elapsed >= 1.0 or ground_center.distance_to(center) > 4.0:
		ground_elapsed = 0.0
		ground_center = center
		ground_points.clear()
		for i in GROUND_COUNT:
			var x := floori(center.x)+int(i%4)*3-5
			var z := floori(center.z)+floori(float(i)/4.0)*3-5
			var point: Variant = query.call(x,z,mode == 2)
			if point is Vector3: ground_points.append(point)
	ground_batch.visible = true
	var wanted_mesh := ground_snow if mode == 2 else ground_rain
	if ground_batch.multimesh.mesh != wanted_mesh: ground_batch.multimesh.mesh = wanted_mesh
	if mode == 2: snow_cover = minf(1.0,snow_cover+delta*0.08)
	var count := ground_points.size()
	ground_batch.multimesh.visible_instance_count = count
	for i in count:
		var pulse := fposmod(phase*2.8+float(i)*0.37,1.0)
		var size := maxf(0.05,snow_cover) if mode == 2 else maxf(0.03,sin(pulse*PI))
		var basis := Basis.IDENTITY.scaled(Vector3(size,1.0,size))
		ground_batch.multimesh.set_instance_transform(i,Transform3D(basis,ground_points[i]-center))
