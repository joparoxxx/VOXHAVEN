extends Node3D
## Bounded visual-only precipitation; shared meshes, no per-drop nodes.
## No weather simulation, resource effects, collider or world writes.
const COUNT := 240
const RAIN_COUNT := 160
const SNOW_COUNT := 64
const RAIN_SPAN := 26.0
const RAIN_HEIGHT := 16.0
const NAMES := ["Clear","Rain","Snow","Storm"]
const GROUND_COUNT := 16
const GROUND_SAMPLES_PER_FRAME := 2
var mode := 0
var batch: MultiMeshInstance3D
var phase := 0.0
var seeds := PackedVector3Array()
var rain_mesh: BoxMesh
var snow_mesh: BoxMesh
var ground_batch: MultiMeshInstance3D
var ground_points := PackedVector3Array()
var ground_rain: ArrayMesh
var ground_snow: BoxMesh
var ground_elapsed := 1.0
var ground_cycle := 0
var ground_cursor := GROUND_COUNT
var ground_sample_center := Vector3.ZERO
var ground_pending := PackedVector3Array()
var ground_center := Vector3(INF,INF,INF)
var snow_cover := 0.0

func _ensure_batch() -> void:
	if is_instance_valid(batch): return
	var random := RandomNumberGenerator.new()
	random.seed = 28473
	for i in COUNT:
		seeds.append(Vector3(random.randf_range(0.0,RAIN_SPAN),random.randf_range(0.0,RAIN_HEIGHT),random.randf_range(0.0,RAIN_SPAN)))
	var rain_mat := StandardMaterial3D.new()
	rain_mat.albedo_color = Color(0.72,0.82,0.88,0.64)
	rain_mat.vertex_color_use_as_albedo = true
	rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_mesh = BoxMesh.new()
	rain_mesh.size = Vector3(0.018,0.64,0.018)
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
	multi.use_colors = true
	multi.mesh = rain_mesh
	multi.instance_count = COUNT
	multi.custom_aabb = AABB(Vector3(-15,-5,-15),Vector3(30,23,30))
	batch = MultiMeshInstance3D.new()
	batch.multimesh = multi
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)

func set_mode(value: int) -> void:
	var next := clampi(value,0,3)
	if next != mode:
		ground_points.clear()
		ground_pending.clear()
		ground_cursor = GROUND_COUNT
		ground_elapsed = 1.0
		snow_cover = 0.0
		if is_instance_valid(ground_batch): ground_batch.visible = false
	mode = next
	if mode != 0: _ensure_batch()
	if is_instance_valid(batch):
		batch.visible = mode != 0
		if mode != 0:
			batch.multimesh.mesh = snow_mesh if mode == 2 else rain_mesh
			batch.multimesh.visible_instance_count = SNOW_COUNT if mode == 2 else (COUNT if mode == 3 else RAIN_COUNT)

func tick(delta: float, center: Vector3, full_view: bool = true, surface_query: Callable = Callable()) -> void:
	visible = full_view and mode != 0
	if not visible or not is_instance_valid(batch): return
	position = center
	phase += maxf(0.0,delta)
	var snow := mode == 2
	var speed := 1.3 if snow else (15.0 if mode == 3 else 11.0)
	var slope := 0.17 if mode == 3 else 0.085
	var count := batch.multimesh.visible_instance_count
	for i in range(count):
		var seed := seeds[i]
		var variance := 0.80+float((i*37)%17)*0.025
		var fall := fposmod(seed.y-phase*speed*variance,RAIN_HEIGHT)
		var y := fall-3.0
		# Repeat a world-anchored particle field around the camera; panning
		# does not drag the falling streaks across the landscape.
		var drift := sin(phase*0.8+float(i))*0.38 if snow else fall*slope
		var x := fposmod(seed.x+drift-center.x+RAIN_SPAN*0.5,RAIN_SPAN)-RAIN_SPAN*0.5
		var z := fposmod(seed.z-center.z+RAIN_SPAN*0.5,RAIN_SPAN)-RAIN_SPAN*0.5
		var basis := Basis.IDENTITY
		var opacity := 1.0
		if not snow:
			# Match the direction of travel, and vary streak length/width.
			var length_scale := (0.70+float((i*19)%13)*0.055)*(1.25 if mode == 3 else 1.0)
			basis = Basis(Vector3.BACK,-atan(slope)).scaled(Vector3(0.75+float(i%5)*0.09,length_scale,0.75+float(i%5)*0.09))
			opacity = (0.45+float((i*23)%11)*0.045)*smoothstep(0.0,0.7,fall)*(1.0-smoothstep(RAIN_HEIGHT-0.7,RAIN_HEIGHT,fall))
		batch.multimesh.set_instance_color(i,Color(1.0,1.0,1.0,opacity))
		batch.multimesh.set_instance_transform(i,Transform3D(basis,Vector3(x,y,z)))

	_update_ground(delta,center,surface_query)

func _ensure_ground() -> void:
	if is_instance_valid(ground_batch): return
	var splash_mat := StandardMaterial3D.new()
	splash_mat.albedo_color = Color(0.74,0.83,0.87,0.55)
	splash_mat.vertex_color_use_as_albedo = true
	splash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	splash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	splash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Open octagonal ripple, not a solid square. One shared mesh.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline := [Vector2(-0.5,-1),Vector2(0.5,-1),Vector2(1,-0.5),Vector2(1,0.5),Vector2(0.5,1),Vector2(-0.5,1),Vector2(-1,0.5),Vector2(-1,-0.5)]
	for i in range(outline.size()):
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i+1)%outline.size()]
		for raw_point in [a,b,b*0.72,a,b*0.72,a*0.72]:
			var point: Vector2 = raw_point
			surface.set_normal(Vector3.UP)
			surface.add_vertex(Vector3(point.x*0.19,0.016,point.y*0.19))
	ground_rain = surface.commit()
	ground_rain.surface_set_material(0,splash_mat)
	var cover_mat := StandardMaterial3D.new()
	cover_mat.albedo_color = Color("dce7ed")
	cover_mat.roughness = 1.0
	ground_snow = BoxMesh.new()
	ground_snow.size = Vector3(0.62,0.025,0.62)
	ground_snow.material = cover_mat
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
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
	# Spread each 16-column refresh across frames. Keep the last complete
	# result until a new batch finishes; never scan all columns in one frame.
	if ground_cursor == GROUND_COUNT and (ground_elapsed >= 1.0 or ground_center.distance_to(center) > 4.0):
		ground_elapsed = 0.0
		ground_sample_center = center
		ground_cycle += 1
		ground_pending.clear()
		ground_cursor = 0
	if ground_cursor < GROUND_COUNT:
		var stop := mini(ground_cursor+GROUND_SAMPLES_PER_FRAME,GROUND_COUNT)
		while ground_cursor < stop:
			var i := ground_cursor
			ground_cursor += 1
			var x := floori(ground_sample_center.x)+int(i%4)*3-5
			var z := floori(ground_sample_center.z)+floori(float(i)/4.0)*3-5
			if mode != 2:
				x += (i*7+ground_cycle)%3-1
				z += (i*11+ground_cycle*5)%3-1
			var point: Variant = query.call(x,z,mode == 2)
			if point is Vector3:
				var hit: Vector3 = point
				if mode != 2:
					hit += Vector3(float((i*17)%7-3)*0.055,0.0,float((i*13)%7-3)*0.055)
				ground_pending.append(hit)
		if ground_cursor == GROUND_COUNT:
			ground_points = ground_pending.duplicate()
			ground_center = ground_sample_center
	ground_batch.visible = true
	var wanted_mesh: Mesh = ground_snow if mode == 2 else ground_rain
	if ground_batch.multimesh.mesh != wanted_mesh: ground_batch.multimesh.mesh = wanted_mesh
	if mode == 2: snow_cover = minf(1.0,snow_cover+delta*0.08)
	var count := ground_points.size()
	ground_batch.multimesh.visible_instance_count = count
	for i in count:
		var pulse := fposmod(phase*(1.5+float(i%5)*0.18)+float(i)*0.37,1.0)
		var active := clampf(pulse/0.64,0.0,1.0)
		var size := maxf(0.05,snow_cover) if mode == 2 else (0.22+active*0.90)
		var alpha := 1.0 if mode == 2 else (1.0-active)*smoothstep(0.0,0.10,pulse)
		ground_batch.multimesh.set_instance_color(i,Color(1.0,1.0,1.0,alpha))
		var basis := Basis.IDENTITY.scaled(Vector3(size,1.0,size))
		ground_batch.multimesh.set_instance_transform(i,Transform3D(basis,ground_points[i]-center))
