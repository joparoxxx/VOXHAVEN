extends RefCounted
## Original rustic voxel appearance. Reuse the existing CL1 animated joints,
## sockets and equipment; replace ONLY the six visible body mesh batches.
## No generated GLB, no texture dependency, no save or simulation changes.
const VARIANT_COUNT := 24
const PARTS := ["head","body","arm_l","arm_r","leg_l","leg_r"]
const SKINS := ["e3b994","c69b75","b4815c","986749","744a35","57392b"]
const HAIR := ["352720","554034","80543b","aa794c","b6a68f","e5dfd1"]
const CLOTH := ["735745","6b5040","65705a","8b5c46","8a7651","505b57"]
const BOOTS := Color("393a32")
const BELT := Color("51382a")
const GOLD := Color("bfa063")
static var _cache: Dictionary = {}
static var _material: StandardMaterial3D

static func identity(identifier: int) -> Dictionary:
	var v := posmod(identifier - 1, VARIANT_COUNT)
	var hair_style := posmod(v / 2, 6)
	var hair_color := posmod(v * 5 + int(v / 6), HAIR.size())
	# Elder is a visual appearance only, not a gameplay age.
	if hair_style == 5: hair_color = 5
	var beard := 0
	if v % 2 == 0:
		beard = posmod(int(v / 2),4)
		if hair_style == 5: beard = 3
	return {"variant":v,"skin":Color(SKINS[posmod(v * 5 + int(v / 6), SKINS.size())]),"hair":Color(HAIR[hair_color]),"hair_style":hair_style,"beard":beard,"cloth":Color(CLOTH[posmod(v * 3 + int(v / 4),CLOTH.size())]),"eyes":Color("392e25") if v % 3 == 0 else Color("453c29")}

static func outfit(role: String, person: Dictionary) -> Color:
	match role:
		"Miner": return Color("55504a")
		"Woodcutter", "Timber": return Color("59664b")
		"Builder": return Color("925c43")
		"Hauler": return Color("a08050")
		"Farmer": return Color("777b4c")
	return person["cloth"]

static func apply(model: Node3D, model_id: String, identifier: int, role: String) -> void:
	var person := identity(identifier)
	var body_style := model_id.get_slice("__",0).trim_suffix("_pickaxe").trim_suffix("_axe").trim_suffix("_crate")
	for part in PARTS:
		var original := model.find_child("batch_"+part,true,false) as MeshInstance3D
		if original == null or original.mesh == null: continue
		var parent := original.get_parent() as Node3D
		if parent == null: continue
		var detail_name: String = {"body":"Workwear","head":"FaceDetails"}.get(part,"Rustic_"+part)
		var replacement := parent.get_node_or_null(detail_name) as MeshInstance3D
		if replacement == null:
			replacement = MeshInstance3D.new()
			replacement.name = detail_name
			replacement.transform = original.transform
			parent.add_child(replacement)
		var bounds := original.mesh.get_aabb()
		# Key includes actual joint geometry bounds, preventing an equipment
		# variant from accidentally reusing an incompatible body mesh.
		var key := "%s|%s|%s|%s|%s" % [body_style,part,person["variant"],role if part.begins_with("arm") or part == "body" else "",str(bounds)]
		if not _cache.has(key):
			_cache[key] = _build(part,bounds,person,role,body_style)
		replacement.mesh = _cache[key]
		original.hide()

static func _surface() -> SurfaceTool:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 1.0
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_material(_material)
	return s

# Normalized cuboids inside each source part's local AABB. Chunky shapes,
# no tiny texture noise. Each joint is one indexed vertex-colored surface.
static func _box(s: SurfaceTool, b: AABB, center: Vector3, size: Vector3, color: Color) -> void:
	var c := b.position + b.size * center
	var h := b.size * size * 0.5
	var points := PackedVector3Array([
		c+Vector3(-h.x,-h.y,-h.z),c+Vector3(h.x,-h.y,-h.z),
		c+Vector3(h.x,h.y,-h.z),c+Vector3(-h.x,h.y,-h.z),
		c+Vector3(-h.x,-h.y,h.z),c+Vector3(h.x,-h.y,h.z),
		c+Vector3(h.x,h.y,h.z),c+Vector3(-h.x,h.y,h.z)])
	for face in [[4,7,6,5],[0,1,2,3],[3,2,6,7],[0,4,5,1],[0,3,7,4],[1,5,6,2]]:
		var normal := (points[face[2]]-points[face[0]]).cross(points[face[1]]-points[face[0]]).normalized()
		var shade := color
		if normal.y > 0.5: shade = color.lightened(0.08)
		elif normal.y < -0.5: shade = color.darkened(0.16)
		elif absf(normal.x) > 0.5: shade = color.darkened(0.06)
		for i in [0,1,2,0,2,3]:
			s.set_normal(normal)
			s.set_color(shade)
			s.add_vertex(points[face[i]])

static func _build(part: String,b: AABB,p: Dictionary,role: String,style: String) -> ArrayMesh:
	var s := _surface()
	var skin: Color = p["skin"]
	var hair: Color = p["hair"]
	var coat := outfit(role,p)
	if part == "head":
		# Face and crown stay within the original rig's head clearance.
		_box(s,b,Vector3(0.5,0.46,0.48),Vector3(0.80,0.88,0.76),skin)
		var hair_style: int = p["hair_style"]
		if hair_style != 4:
			_box(s,b,Vector3(0.5,0.88,0.48),Vector3(0.89,0.23,0.85),hair)
			_box(s,b,Vector3(0.5,0.64,0.10),Vector3(0.84,0.46,0.16),hair.darkened(0.08))
			match hair_style:
				0:
					_box(s,b,Vector3(0.25,0.79,0.88),Vector3(0.35,0.16,0.12),hair)
				1:
					_box(s,b,Vector3(0.22,0.75,0.89),Vector3(0.24,0.25,0.12),hair)
					_box(s,b,Vector3(0.44,0.82,0.90),Vector3(0.20,0.13,0.12),hair)
				2:
					for x in [0.09,0.91]:
						_box(s,b,Vector3(x,0.45,0.46),Vector3(0.17,0.72,0.80),hair)
				3:
					for i in range(3):
						_box(s,b,Vector3(0.21+0.22*i,0.79+0.05*i,0.89),Vector3(0.22,0.17,0.13),hair)
				5:
					_box(s,b,Vector3(0.24,0.76,0.89),Vector3(0.30,0.20,0.13),hair)
					_box(s,b,Vector3(0.76,0.76,0.89),Vector3(0.30,0.20,0.13),hair)
		for x in [0.30,0.70]:
			_box(s,b,Vector3(x,0.56,0.872),Vector3(0.20,0.14,0.035),Color("f0dfc6"))
			_box(s,b,Vector3(x,0.55,0.90),Vector3(0.10,0.115,0.028),p["eyes"])
			_box(s,b,Vector3(x,0.65,0.88),Vector3(0.23,0.055,0.045),hair)
		_box(s,b,Vector3(0.5,0.43,0.91),Vector3(0.13,0.13,0.13),skin.lightened(0.08))
		var beard: int = p["beard"]
		if beard > 0:
			_box(s,b,Vector3(0.5,0.28,0.89),Vector3(0.53,0.11,0.09),hair)
		if beard >= 2:
			_box(s,b,Vector3(0.5,0.12,0.87),Vector3(0.65,0.22,0.16),hair)
			for x in [0.16,0.84]:
				_box(s,b,Vector3(x,0.31,0.77),Vector3(0.16,0.34,0.24),hair)
		if beard == 3:
			_box(s,b,Vector3(0.5,0.07,0.89),Vector3(0.43,0.13,0.15),hair)
		_box(s,b,Vector3(0.5,0.24,0.96),Vector3(0.18,0.035,0.024),Color("53372b"))
	elif part == "body":
		var front := 0.88
		var depth := 0.84
		var center := 0.47
		if style == "hauler":
			center = 0.62
			depth = 0.61
			front = 0.94
			_box(s,b,Vector3(0.5,0.53,0.15),Vector3(0.74,0.62,0.28),Color("73503a"))
		_box(s,b,Vector3(0.5,0.48,center),Vector3(0.94,0.94,depth),coat)
		_box(s,b,Vector3(0.5,0.17,center),Vector3(0.97,0.10,depth+0.03),BELT)
		_box(s,b,Vector3(0.5,0.17,front+0.03),Vector3(0.15,0.10,0.06),GOLD)
		# Angular lapels, stitched collar, and a broad leather work panel.
		_box(s,b,Vector3(0.35,0.87,front+0.01),Vector3(0.29,0.19,0.04),coat.darkened(0.26))
		_box(s,b,Vector3(0.65,0.87,front+0.01),Vector3(0.29,0.19,0.04),coat.darkened(0.26))
		if role in ["Builder","Hauler","Miner"]:
			_box(s,b,Vector3(0.5,0.51,front+0.015),Vector3(0.49,0.53,0.05),Color("79523a"))
		for y in [0.38,0.53,0.68]:
			_box(s,b,Vector3(0.46,y,front+0.05),Vector3(0.063,0.055,0.035),GOLD)
		_box(s,b,Vector3(0.75,0.34,front+0.04),Vector3(0.20,0.15,0.05),coat.darkened(0.19))
	elif part.begins_with("arm"):
		_box(s,b,Vector3(0.5,0.66,0.5),Vector3(0.94,0.66,0.96),coat.darkened(0.12))
		_box(s,b,Vector3(0.5,0.31,0.5),Vector3(0.86,0.16,0.88),Color("6d4a36"))
		_box(s,b,Vector3(0.5,0.13,0.5),Vector3(0.80,0.26,0.82),skin)
	else:
		_box(s,b,Vector3(0.5,0.65,0.43),Vector3(0.91,0.70,0.83),Color("50473a"))
		_box(s,b,Vector3(0.5,0.18,0.50),Vector3(0.99,0.36,0.98),BOOTS)
		_box(s,b,Vector3(0.5,0.31,0.5),Vector3(0.98,0.10,0.95),Color("746456"))
	s.index()
	return s.commit()
