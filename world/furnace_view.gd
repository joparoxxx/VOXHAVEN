extends Node3D
## Approved stone hearth silhouette: reuse the 68-triangle library mesh,
## darken the chamber, append a hollow chimney, animate a bounded flame batch.
## Pure presentation. The designated station remains a traversable work cell.
const Props = preload("res://world/props_visual_library.gd")
const ASSET_ID := "functional_stone_brick_furnace"
const FLAME_COUNT := 3
static var cached_body: ArrayMesh
var body: MeshInstance3D
var fire: MultiMeshInstance3D
var glow: OmniLight3D
var burning := false
var phase := 0.0
var light_allowed := false

static func active_processing(processor) -> bool:
	if processor.station == null or processor.worker_id == 0 or processor.delivering or processor.in_transit or processor.buffered != 1 or not processor.fuel_paid:
		return false
	for worker in processor.workers:
		if worker.id == processor.worker_id:
			return worker.health > 0.0 and worker.position == processor.station and worker.route.is_empty() and worker.work_progress > 0.0 and worker.activity.begins_with("Processing ")
	return false

func _ready() -> void:
	body = MeshInstance3D.new()
	body.name = "StoneHearth"
	body.mesh = body_mesh()
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(body)
	var flame_mesh := BoxMesh.new()
	flame_mesh.size = Vector3.ONE
	var flame_mat := StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.vertex_color_use_as_albedo = true
	flame_mesh.material = flame_mat
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = flame_mesh
	multi.instance_count = FLAME_COUNT
	multi.custom_aabb = AABB(Vector3(-0.25,0.25,-0.25),Vector3(0.5,0.5,0.75))
	fire = MultiMeshInstance3D.new()
	fire.name = "AnimatedHearthFire"
	fire.multimesh = multi
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(fire)
	glow = OmniLight3D.new()
	glow.name = "HearthGlow"
	glow.position = Vector3(0.0,0.46,0.57)
	glow.light_color = Color("ffad54")
	glow.omni_range = 1.6
	glow.shadow_enabled = false
	add_child(glow)
	set_burning(false,false)

func set_burning(value: bool, allow_light: bool) -> void:
	burning = value
	light_allowed = allow_light
	fire.visible = burning
	glow.visible = burning and light_allowed
	if not burning: phase = 0.0
	_update_flames()

func tick(delta: float) -> void:
	if not burning or not is_visible_in_tree(): return
	phase = fposmod(phase+maxf(0.0,delta),TAU*10.0)
	_update_flames()

func _update_flames() -> void:
	if not is_instance_valid(fire) or not burning: return
	for i in FLAME_COUNT:
		var offset := float(i)*2.1
		var wave := sin(phase*8.0+offset)
		var height := 0.19+0.10*(wave*0.5+0.5)
		var width := 0.115+0.025*sin(phase*6.0+offset)
		var x := (float(i)-1.0)*0.125
		var z := 0.27+0.025*cos(phase*5.0+offset)
		var basis := Basis.IDENTITY.scaled(Vector3(width,height,0.15))
		fire.multimesh.set_instance_transform(i,Transform3D(basis,Vector3(x,0.263+height*0.5,z)))
		var tint := Color("db632b").lerp(Color("ffcf65"),0.55+wave*0.36)
		fire.multimesh.set_instance_color(i,tint)
	glow.light_energy = 0.26+0.07*sin(phase*8.0)

static func body_mesh() -> ArrayMesh:
	if cached_body != null: return cached_body
	var original := Props.mesh_for(ASSET_ID)
	if original == null or original.get_surface_count() != 1: return null
	var arrays := original.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	# Hearth accent tile 23 -> existing dark-brick tile 19. The idle
	# chamber stays dark; real geometry supplies the animated flame.
	for i in uv.size():
		var p := uv[i]*256.0
		if p.x >= 204.0 and p.x <= 236.0 and p.y >= 124.0 and p.y <= 156.0:
			uv[i].x -= 160.0/256.0
	# Hollow rear chimney, 4 sides plus 4 cap sides, same stone atlas.
	for box in [
		[Vector3(-0.1875,1.0,-0.375),Vector3(-0.0625,1.25,0.0)],
		[Vector3(0.0625,1.0,-0.375),Vector3(0.1875,1.25,0.0)],
		[Vector3(-0.0625,1.0,-0.375),Vector3(0.0625,1.25,-0.25)],
		[Vector3(-0.0625,1.0,-0.125),Vector3(0.0625,1.25,0.0)],
		[Vector3(-0.25,1.25,-0.4375),Vector3(-0.0625,1.3125,0.0625)],
		[Vector3(0.0625,1.25,-0.4375),Vector3(0.25,1.3125,0.0625)],
		[Vector3(-0.0625,1.25,-0.4375),Vector3(0.0625,1.3125,-0.25)],
		[Vector3(-0.0625,1.25,-0.125),Vector3(0.0625,1.3125,0.0625)]
	]:
		_append_box(vertices,normals,uv,indices,box[0],box[1])
	# Godot may return generated tangent data from surface_get_arrays().
	# It describes the original vertex count only. Build a fresh array
	# containing exactly the channels maintained by the chimney builder.
	# The shared matte atlas material does not use a normal map.
	var combined := []
	combined.resize(Mesh.ARRAY_MAX)
	combined[Mesh.ARRAY_VERTEX] = vertices
	combined[Mesh.ARRAY_NORMAL] = normals
	combined[Mesh.ARRAY_TEX_UV] = uv
	combined[Mesh.ARRAY_INDEX] = indices
	if vertices.is_empty() or normals.size() != vertices.size() or uv.size() != vertices.size() or indices.is_empty() or indices.size()%3 != 0:
		push_error("Furnace geometry has inconsistent attribute counts")
		return original
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,combined)
	if result.get_surface_count() != 1:
		push_error("Furnace chimney mesh assembly failed")
		return original
	result.surface_set_material(0,original.surface_get_material(0))
	cached_body = result
	return cached_body

static func _append_box(v: PackedVector3Array,n: PackedVector3Array,uv: PackedVector2Array,idx: PackedInt32Array,lo: Vector3,hi: Vector3) -> void:
	# Clockwise quads (Godot front face). Fixed stone-brick tile 4.
	var points := [
		Vector3(lo.x,lo.y,lo.z),Vector3(hi.x,lo.y,lo.z),Vector3(hi.x,hi.y,lo.z),Vector3(lo.x,hi.y,lo.z),
		Vector3(lo.x,lo.y,hi.z),Vector3(hi.x,lo.y,hi.z),Vector3(hi.x,hi.y,hi.z),Vector3(lo.x,hi.y,hi.z)]
	var faces := [[0,3,2,1],[4,5,6,7],[0,4,7,3],[1,2,6,5],[0,1,5,4],[3,7,6,2]]
	# Derive the outward normal from the box center rather than relying on
	# engine naming of the Z directions.
	var center := (lo+hi)*0.5
	for face in faces:
		var a: Vector3 = points[face[0]]
		var b: Vector3 = points[face[1]]
		var c: Vector3 = points[face[2]]
		var d: Vector3 = points[face[3]]
		var outward := (((a+b+c+d)*0.25)-center).normalized()
		var order := [a,b,c,d]
		if (b-a).cross(c-a).dot(outward) > 0.0: order = [a,d,c,b]
		var base := v.size()
		for j in 4:
			v.append(order[j])
			n.append(outward)
			var local := [Vector2(0,0),Vector2(0,16),Vector2(16,16),Vector2(16,0)]
			uv.append((Vector2(164,4)+local[j])/256.0)
		for j in [0,1,2,0,2,3]: idx.append(base+j)
