extends Node3D
## Original in-engine prototype; no generated GLB or external texture.
## Shared meshes/materials across every instance, no physics bodies/shadows.
static var pieces: Array[BoxMesh] = []
static var offsets: Array[Vector3] = []
static var shades: Array[StandardMaterial3D] = []
static var palette: Array[int] = []
var initialized := false

static func _prepare() -> void:
	if not pieces.is_empty(): return
	for color in [Color("b99973"),Color("70533f"),Color("e4d4b8"),Color("352e2a")]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 1.0
		shades.append(mat)
	# Compact hare, wedge-like two-tone block silhouette; faces +Z.
	var data := [
		[Vector3(0.34,0.29,0.50),Vector3(0,0.24,-0.07),0],
		[Vector3(0.26,0.25,0.25),Vector3(0,0.37,0.23),0],
		[Vector3(0.08,0.29,0.09),Vector3(-0.08,0.59,0.18),1],
		[Vector3(0.08,0.34,0.09),Vector3(0.08,0.61,0.15),1],
		[Vector3(0.12,0.11,0.25),Vector3(-0.12,0.055,-0.10),1],
		[Vector3(0.12,0.11,0.25),Vector3(0.12,0.055,-0.10),1],
		[Vector3(0.14,0.12,0.13),Vector3(0,0.22,-0.36),2],
		[Vector3(0.035,0.035,0.04),Vector3(-0.125,0.41,0.30),3],
		[Vector3(0.035,0.035,0.04),Vector3(0.125,0.41,0.30),3]
	]
	for row in data:
		var mesh := BoxMesh.new()
		mesh.size = row[0]
		pieces.append(mesh)
		offsets.append(row[1])
		palette.append(row[2])

func _ready() -> void:
	_prepare()
	for i in pieces.size():
		var part := MeshInstance3D.new()
		part.mesh = pieces[i]
		part.position = offsets[i]
		part.material_override = shades[palette[i]]
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(part)

func sync(row: Dictionary, seconds: float) -> void:
	var target := Vector3(row["position"])+Vector3(0.5,0,0.5)
	if not initialized:
		position = target
		initialized = true
	else:
		position = position.move_toward(target,seconds*4.0)
	var direction: Vector3i = row["direction"]
	if direction != Vector3i.ZERO:
		rotation.y = atan2(float(direction.x),float(direction.z))

# Read-only inspection sphere around the rendered body; no physics collider.
static func inspect_distance(origin: Vector3, direction: Vector3, center: Vector3) -> float:
	var offset := origin-center
	var ray := direction.normalized()
	var b := offset.dot(ray)
	var discriminant := b*b-offset.length_squared()+0.42*0.42
	if discriminant < 0.0 or direction.is_zero_approx(): return -1.0
	var near := -b-sqrt(discriminant)
	var far := -b+sqrt(discriminant)
	if far < 0.0: return -1.0
	return maxf(0.0,near)
