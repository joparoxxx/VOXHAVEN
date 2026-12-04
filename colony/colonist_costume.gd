extends RefCounted
## CL1 outfit details in the animated joints' local coordinates (front is +Z).
## Models sharing a body also share the two vertex-colored meshes.
static var _styles: Dictionary = {}
static var _cloth: StandardMaterial3D

static func fit(model: Node3D, id: String) -> void:
	var style := id.get_slice("__", 0).trim_suffix("_pickaxe").trim_suffix("_axe").trim_suffix("_crate")
	var torso := model.find_child("body", true, false) as Node3D
	var head := model.find_child("head", true, false) as Node3D
	if torso == null or head == null: return
	if not _styles.has(style):
		_styles[style] = _make_style(style)
	_attach(torso, "Workwear", _styles[style][0])
	_attach(head, "FaceDetails", _styles[style][1])

static func _attach(joint: Node3D, part_name: String, mesh: ArrayMesh) -> void:
	var part := MeshInstance3D.new()
	part.name = part_name
	part.mesh = mesh
	joint.add_child(part)

static func _surface() -> SurfaceTool:
	if _cloth == null:
		_cloth = StandardMaterial3D.new()
		_cloth.vertex_color_use_as_albedo = true
		_cloth.vertex_color_is_srgb = true
		_cloth.roughness = 1.0
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(_cloth)
	return surface

# Each panel is a shallow, tapered prism. The lower edge can sit off-center
# for a folded kerchief, an asymmetric fringe or a pocket flap.
static func _panel(s: SurfaceTool, center: Vector3, top: float, bottom: float, height: float, depth: float, shift: float, color: Color) -> void:
	var corners := PackedVector3Array()
	for z in [-depth * 0.5, depth * 0.5]:
		corners.append(center + Vector3(-top * 0.5, height * 0.5, z))
		corners.append(center + Vector3(top * 0.5, height * 0.5, z))
		corners.append(center + Vector3(shift + bottom * 0.5, -height * 0.5, z))
		corners.append(center + Vector3(shift - bottom * 0.5, -height * 0.5, z))
	for face in [[4,5,6,7],[1,0,3,2],[0,1,5,4],[7,6,2,3],[0,4,7,3],[5,1,2,6]]:
		var normal := (corners[face[2]] - corners[face[0]]).cross(corners[face[1]] - corners[face[0]]).normalized()
		for i in [0,1,2,0,2,3]:
			s.set_normal(normal)
			s.set_color(color)
			s.add_vertex(corners[face[i]])

static func _make_style(style: String) -> Array[ArrayMesh]:
	var collar := Color("#d96b45")
	var skin := Color("#c08f6b")
	var hair := Color("#503b31")
	var width := 0.42
	var front := 0.18
	var height := 0.57
	match style:
		"miner":
			collar = Color("#edac46")
			width = 0.55
			front = 0.165
		"lumberjack":
			collar = Color("#438d89")
			skin = Color("#a36950")
			hair = Color("#994e37")
			width = 0.57
			front = 0.229
			height = 0.55
		"hauler":
			collar = Color("#518aab")
			skin = Color("#915e43")
			hair = Color("#433835")
			front = 0.177
			height = 0.515
		"female_colonist":
			collar = Color("#dfa543")
			width = 0.405
			front = 0.166
	var body := _surface()
	# Wrap the folded neckerchief over both shoulders so it reads from above.
	_panel(body, Vector3(0,height-0.035,0), width, width*0.92, 0.075, front*2.05, 0, collar.darkened(0.12))
	_panel(body, Vector3(0,height-0.125,front), width*0.85, 0.032, 0.19, 0.022, -0.035, collar)
	_panel(body, Vector3(-width*0.11,height-0.091,front+0.013), width*0.43, 0.016, 0.10, 0.011, 0.05, collar.lightened(0.22))
	_panel(body, Vector3(width*0.26,height*0.47,front), 0.121, 0.104, 0.113, 0.027, 0, Color("#614835"))
	_panel(body, Vector3(width*0.26,height*0.54,front+0.015), 0.133, 0.077, 0.041, 0.014, 0, Color("#a37950"))
	_panel(body, Vector3(0,0.058,front+0.007), 0.078, 0.078, 0.057, 0.023, 0, Color("#d6aa63"))
	if style == "lumberjack":
		# Vertical and horizontal woven bands on the shirt, behind the suspenders.
		for x in [-0.083, 0.083]:
			_panel(body, Vector3(x,0.292,0.185), 0.020, 0.020, 0.30, 0.010, 0, Color("#70483e"))
		for y in [0.202,0.325]:
			_panel(body, Vector3(0,y,0.191), 0.31, 0.31, 0.020, 0.008, 0, Color("#875145"))
	var face := _surface()
	var half_width := 0.215 if style == "hauler" else 0.23
	_panel(face, Vector3(0,0.201,0.221), 0.046, 0.065, 0.073, 0.050, 0, skin)
	for side in [-1.0,1.0]:
		_panel(face, Vector3(side*half_width,0.207,0.004), 0.057, 0.037, 0.093, 0.090, 0, skin)
	if style == "miner":
		# A stitched cap band helps the gray crown read against stone terrain.
		_panel(face, Vector3(0,0.445,0), 0.49, 0.48, 0.045, 0.46, 0, Color("#735642"))
		_panel(face, Vector3(0,0.452,0.235), 0.081, 0.064, 0.062, 0.02, 0, Color("#ce9c55"))
	else:
		# Chunky, side-swept locks give the flat hairline a stepped silhouette.
		_panel(face, Vector3(-0.066,0.421,0.204), 0.267, 0.133, 0.105, 0.062, -0.045, hair)
		_panel(face, Vector3(-0.153,0.373,0.211), 0.112, 0.052, 0.094, 0.057, -0.024, hair.lightened(0.09))
	body.index()
	face.index()
	return [body.commit(),face.commit()]
