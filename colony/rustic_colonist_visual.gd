extends RefCounted
## Original rustic voxel appearance. Reuse the existing CL1 animated joints,
## sockets and equipment; replace ONLY the six visible body mesh batches.
## No generated GLB, no texture dependency, no save or simulation changes.
const Defenders = preload("res://colony/defender_loadout.gd")
const VARIANT_COUNT := 24
# Detail geometry is still one surface per joint; enforce a measured mesh cap.
const BODY_TRIANGLE_CAP := 1100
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
		"Shield Guard": return Color("465d6f")
		"Sword Guard": return Color("6f5540")
		"Lookout Archer": return Color("52684d")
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
		var outfit_key := role
		if part == "head" and role not in ["Miner","Farmer"]:
			outfit_key = ""
		elif part.begins_with("leg") and role not in Defenders.ROLES:
			outfit_key = ""
		var key := "%s|%s|%s|%s|%s" % [body_style,part,person["variant"],outfit_key,str(bounds)]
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

# Six owner-approved hair silhouettes, in a 16-cell normalized head volume.
# A shared occupancy field makes a connected crown, sidewalls and stepped
# fringe; greedy meshing emits only exposed rectangles, never buried faces.
const HAIR_GRID := 16

static func _hair_fill(cells: Dictionary, lo: Vector3i, hi: Vector3i) -> void:
	for x in range(lo.x,hi.x):
		for y in range(lo.y,hi.y):
			for z in range(lo.z,hi.z):
				cells[Vector3i(x,y,z)] = true

static func hair_cells(style: int) -> Dictionary:
	var cells := {}
	if style == 4:
		# Bald / shaved: horseshoe at the temples and rear, bare crown.
		_hair_fill(cells,Vector3i(1,5,1),Vector3i(15,11,3))
		for x in [1,13]:
			_hair_fill(cells,Vector3i(x,5,2),Vector3i(x+2,11,11))
		return cells
	# Flat, broad contiguous crown and rear volume. Outer step is a deliberate
	# block profile, not separate floating strands or a thin helmet.
	_hair_fill(cells,Vector3i(1,13,1),Vector3i(15,15,15))
	_hair_fill(cells,Vector3i(2,15,2),Vector3i(14,16,14))
	var back_bottom := 4 if style in [2,5] else 6
	_hair_fill(cells,Vector3i(1,back_bottom,1),Vector3i(15,13,3))
	_hair_fill(cells,Vector3i(2,back_bottom-1,2),Vector3i(14,back_bottom+2,4))
	# Side curtains with an ear opening. Long bob and silver elder reach jaw.
	var side_bottom := 3 if style in [2,5] else 6
	for x in [1,13]:
		_hair_fill(cells,Vector3i(x,side_bottom,2),Vector3i(x+2,13,7))
		_hair_fill(cells,Vector3i(x,9,6),Vector3i(x+2,13,14))
		_hair_fill(cells,Vector3i(x,7 if style in [2,5] else 9,11),Vector3i(x+2,13,15))
	# Irregular front hairline. Center openings keep the eyes and brows clear.
	var fringe: Array = [10,10,11,11,12,13,13,12,11,11,10,10,10,10]
	match style:
		1: fringe = [10,10,10,11,11,11,12,12,13,13,13,12,11,10]
		2: fringe = [9,10,11,11,11,12,13,13,12,11,11,11,10,9]
		3: fringe = [10,10,11,12,11,10,11,12,13,12,11,10,10,10]
		5: fringe = [9,10,11,12,11,10,12,13,12,10,11,12,10,9]
	for i in range(fringe.size()):
		var bottom: int = fringe[i]
		_hair_fill(cells,Vector3i(i+1,bottom,13),Vector3i(i+2,14,15))
	if style == 3:
		# Two chunky raised locks join the crown and step down into the fringe.
		_hair_fill(cells,Vector3i(2,14,6),Vector3i(7,16,13))
		_hair_fill(cells,Vector3i(9,14,4),Vector3i(14,16,12))
		_hair_fill(cells,Vector3i(1,12,12),Vector3i(5,15,16))
		_hair_fill(cells,Vector3i(10,12,11),Vector3i(15,15,16))
	return cells

static func _hair_surface(s: SurfaceTool,b: AABB,style: int,color: Color) -> void:
	var cells := hair_cells(style)
	# Sweep each face direction, greedily merge adjacent exposed cells in 2D.
	for axis in range(3):
		var u := (axis+1)%3
		var v := (axis+2)%3
		for direction in [-1,1]:
			var normal := Vector3.ZERO
			normal[axis] = float(direction)
			var step := Vector3i.ZERO
			step[axis] = direction
			var shade := color
			if normal.y > 0.5: shade = color.lightened(0.08)
			elif normal.y < -0.5: shade = color.darkened(0.16)
			elif absf(normal.x) > 0.5: shade = color.darkened(0.06)
			for plane in range(HAIR_GRID):
				var mask := PackedByteArray()
				mask.resize(HAIR_GRID*HAIR_GRID)
				for j in range(HAIR_GRID):
					for i in range(HAIR_GRID):
						var p := Vector3i.ZERO
						p[axis] = plane
						p[u] = i
						p[v] = j
						if cells.has(p) and not cells.has(p+step):
							mask[j*HAIR_GRID+i] = 1
				for j in range(HAIR_GRID):
					for i in range(HAIR_GRID):
						if mask[j*HAIR_GRID+i] == 0: continue
						var w := 1
						while i+w < HAIR_GRID and mask[j*HAIR_GRID+i+w] != 0: w += 1
						var h := 1
						while j+h < HAIR_GRID:
							var full := true
							for k in range(w):
								if mask[(j+h)*HAIR_GRID+i+k] == 0:
									full = false
									break
							if not full: break
							h += 1
						for dy in range(h):
							for dx in range(w): mask[(j+dy)*HAIR_GRID+i+dx] = 0
						var a := Vector3.ZERO
						a[axis] = float(plane+1 if direction > 0 else plane)
						a[u] = float(i)
						a[v] = float(j)
						var du := Vector3.ZERO
						du[u] = float(w)
						var dv := Vector3.ZERO
						dv[v] = float(h)
						var vertices := [a,a+du,a+du+dv,a+dv]
						var order := [0,3,2,0,2,1] if direction > 0 else [0,1,2,0,2,3]
						for index in order:
							s.set_normal(normal)
							s.set_color(shade)
							s.add_vertex(b.position+b.size*(vertices[index]/float(HAIR_GRID)))

static func _build(part: String,b: AABB,p: Dictionary,role: String,style: String) -> ArrayMesh:
	var s := _surface()
	var skin: Color = p["skin"]
	var hair: Color = p["hair"]
	var coat := outfit(role,p)
	var variant: int = p["variant"]
	var leather := Color("79523a")
	var trim := coat.lightened(0.16)
	if part == "head":
		# Broad face, layered cheeks, chunky ears and carved voxel hair.
		_box(s,b,Vector3(0.5,0.46,0.48),Vector3(0.80,0.88,0.76),skin)
		for x in [0.064,0.936]:
			_box(s,b,Vector3(x,0.44,0.52),Vector3(0.12,0.21,0.23),skin.darkened(0.09))
		_box(s,b,Vector3(0.5,0.18,0.86),Vector3(0.62,0.26,0.045),skin.darkened(0.065))
		var hair_style: int = p["hair_style"]
		_hair_surface(s,b,hair_style,hair)
		var eye_y := 0.55 + 0.025*float(variant%3)
		var eye_width := 0.18 + 0.025*float(variant%2)
		for x in [0.30,0.70]:
			_box(s,b,Vector3(x,eye_y,0.875),Vector3(eye_width,0.145,0.042),Color("efe1cb"))
			_box(s,b,Vector3(x,eye_y-0.012,0.905),Vector3(0.095,0.112,0.030),p["eyes"])
			_box(s,b,Vector3(x-0.023,eye_y+0.025,0.924),Vector3(0.035,0.038,0.015),Color("fff0dc"))
			_box(s,b,Vector3(x,eye_y+0.105,0.894),Vector3(0.23,0.06,0.055),hair)
			_box(s,b,Vector3(x,eye_y-0.116,0.879),Vector3(0.18,0.038,0.025),skin.darkened(0.16))
		_box(s,b,Vector3(0.5,0.43,0.916),Vector3(0.14,0.14,0.13),skin.lightened(0.08))
		var beard: int = p["beard"]
		if beard > 0:
			for x in [0.38,0.62]:
				_box(s,b,Vector3(x,0.30,0.911),Vector3(0.26,0.085,0.10),hair)
		if beard >= 2:
			_box(s,b,Vector3(0.5,0.135,0.879),Vector3(0.68,0.24,0.18),hair)
			for x in [0.16,0.84]:
				_box(s,b,Vector3(x,0.29,0.82),Vector3(0.18,0.34,0.27),hair)
			_box(s,b,Vector3(0.5,0.12,0.973),Vector3(0.34,0.13,0.045),hair.lightened(0.10))
		if beard == 3:
			_box(s,b,Vector3(0.5,0.065,0.91),Vector3(0.44,0.13,0.15),hair)
		_box(s,b,Vector3(0.5,0.24,0.982 if beard >= 2 else 0.904),Vector3(0.18,0.040,0.025),Color("53372b"))
		# Job accents stay close to head bounds and retain identity details.
		if role == "Miner":
			_box(s,b,Vector3(0.5,0.935,0.49),Vector3(0.99,0.115,0.96),Color("524b43"))
			_box(s,b,Vector3(0.5,0.875,0.94),Vector3(0.22,0.15,0.12),Color("bfa063"))
			_box(s,b,Vector3(0.5,0.875,1.012),Vector3(0.12,0.08,0.025),Color("ebd6a2"))
		elif role == "Farmer":
			_box(s,b,Vector3(0.5,0.91,0.50),Vector3(1.04,0.085,1.02),Color("bd995e"))
			_box(s,b,Vector3(0.5,0.976,0.50),Vector3(0.75,0.09,0.73),Color("d5b77e"))
	elif part == "body":
		var depth := 0.84
		var center := 0.47
		if style == "hauler":
			center = 0.62
			depth = 0.61
			_box(s,b,Vector3(0.5,0.53,0.15),Vector3(0.74,0.62,0.28),Color("73503a"))
			_box(s,b,Vector3(0.5,0.66,0.035),Vector3(0.78,0.26,0.08),Color("98734d"))
		var front := center+depth*0.5
		_box(s,b,Vector3(0.5,0.48,center),Vector3(0.94,0.94,depth),coat)
		# Upper tunic shoulder, undershirt and lower coat hem.
		_box(s,b,Vector3(0.5,0.865,center),Vector3(0.99,0.19,depth+0.035),coat.darkened(0.19))
		_box(s,b,Vector3(0.5,0.055,center),Vector3(0.96,0.10,depth+0.025),coat.darkened(0.14))
		_box(s,b,Vector3(0.5,0.17,center),Vector3(0.98,0.105,depth+0.045),BELT)
		_box(s,b,Vector3(0.5,0.17,front+0.045),Vector3(0.17,0.11,0.055),GOLD)
		_box(s,b,Vector3(0.5,0.17,front+0.078),Vector3(0.08,0.053,0.018),BELT)
		# Squared, layered collar and visible shirt placket.
		for x in [0.35,0.65]:
			_box(s,b,Vector3(x,0.84,front+0.043),Vector3(0.27,0.19,0.07),trim)
		_box(s,b,Vector3(0.5,0.55,front+0.032),Vector3(0.10,0.46,0.045),coat.darkened(0.24))
		if role == "Shield Guard":
			for x in [0.22,0.78]:
				_box(s,b,Vector3(x,0.80,front+0.057),Vector3(0.26,0.19,0.089),Color("7f9599"))
			for y in [0.34,0.44,0.55]:
				_box(s,b,Vector3(0.50,y,front+0.099),Vector3(0.66,0.041,0.045),Color("859a9a"))
			_box(s,b,Vector3(0.50,0.54,front+0.039),Vector3(0.77,0.52,0.09),Color("647b84"))
			_box(s,b,Vector3(0.50,0.57,front+0.091),Vector3(0.21,0.15,0.035),GOLD)
		elif role == "Sword Guard":
			_box(s,b,Vector3(0.42,0.53,front+0.035),Vector3(0.58,0.46,0.053),Color("5b6461"))
			for y in [0.41,0.55,0.69]:
				_box(s,b,Vector3(0.42,y,front+0.074),Vector3(0.52,0.055,0.026),Color("77847c"))
			for x in [0.25,0.75]:
				_box(s,b,Vector3(x,0.60,front+0.047),Vector3(0.17,0.46,0.064),Color("af8759"))
			_box(s,b,Vector3(0.5,0.34,front+0.049),Vector3(0.66,0.105,0.056),Color("452f29"))
		elif role == "Lookout Archer":
			_box(s,b,Vector3(0.5,0.87,center),Vector3(1.02,0.15,depth+0.09),Color("354b3b"))
			_box(s,b,Vector3(0.27,0.67,front+0.065),Vector3(0.24,0.22,0.075),Color("68846d"))
			_box(s,b,Vector3(0.73,0.27,front+0.075),Vector3(0.24,0.24,0.092),Color("957449"))
			for i in 5:
				_box(s,b,Vector3(0.22+0.14*i,0.77-0.101*i,front+0.05),Vector3(0.18,0.17,0.045),Color("b39164"))
		match role:
			"Miner":
				# Heavy leather chest patch, shoulder straps and metal rivets.
				_box(s,b,Vector3(0.5,0.49,front+0.052),Vector3(0.64,0.48,0.08),leather.darkened(0.12))
				for x in [0.22,0.78]:
					_box(s,b,Vector3(x,0.63,front+0.09),Vector3(0.105,0.47,0.055),Color("a47b51"))
					_box(s,b,Vector3(x,0.43,front+0.128),Vector3(0.07,0.075,0.025),GOLD)
			"Woodcutter","Timber":
				# Forest coat with tan braces and broad woven color bands.
				for y in [0.40,0.62]:
					_box(s,b,Vector3(0.5,y,front+0.025),Vector3(0.82,0.07,0.035),coat.darkened(0.26))
				for x in [0.24,0.76]:
					_box(s,b,Vector3(x,0.59,front+0.055),Vector3(0.12,0.53,0.055),Color("9a7149"))
			"Builder":
				# Terracotta tunic under a leather apron with reinforced pocket.
				_box(s,b,Vector3(0.5,0.45,front+0.054),Vector3(0.70,0.59,0.075),leather)
				_box(s,b,Vector3(0.5,0.36,front+0.10),Vector3(0.42,0.20,0.04),leather.darkened(0.23))
				_box(s,b,Vector3(0.5,0.46,front+0.126),Vector3(0.46,0.05,0.025),leather.lightened(0.13))
			"Hauler":
				for x in [0.22,0.78]:
					_box(s,b,Vector3(x,0.61,front+0.043),Vector3(0.16,0.55,0.065),leather.darkened(0.17))
					_box(s,b,Vector3(x,0.48,front+0.088),Vector3(0.13,0.10,0.035),GOLD)
			"Farmer":
				_box(s,b,Vector3(0.5,0.72,front+0.045),Vector3(0.47,0.20,0.055),Color("b7aa80"))
				_box(s,b,Vector3(0.55,0.60,front+0.065),Vector3(0.17,0.19,0.055),Color("b7aa80"))
			_:
				# Different base outfits: vest, lapelled coat or sash.
				if variant%3 == 0:
					for x in [0.25,0.75]:
						_box(s,b,Vector3(x,0.53,front+0.045),Vector3(0.35,0.49,0.065),coat.darkened(0.21))
				elif variant%3 == 1:
					_box(s,b,Vector3(0.5,0.27,front+0.035),Vector3(0.78,0.12,0.05),Color("9e7653"))
				else:
					_box(s,b,Vector3(0.5,0.75,front+0.040),Vector3(0.42,0.18,0.055),Color("c1b293"))
		# Buttons and pocket above the visible workwear rather than buried inside it.
		for y in [0.36,0.58,0.73]:
			_box(s,b,Vector3(0.48,y,front+0.11),Vector3(0.063,0.055,0.035),GOLD)
		_box(s,b,Vector3(0.78,0.30,front+0.045),Vector3(0.20,0.18,0.07),leather.darkened(0.13))
		_box(s,b,Vector3(0.78,0.39,front+0.086),Vector3(0.23,0.06,0.035),leather.lightened(0.10))
	elif part.begins_with("arm"):
		_box(s,b,Vector3(0.5,0.66,0.5),Vector3(0.91,0.66,0.91),coat.darkened(0.12))
		_box(s,b,Vector3(0.5,0.86,0.5),Vector3(0.99,0.23,0.99),coat.darkened(0.23))
		_box(s,b,Vector3(0.5,0.37,0.5),Vector3(0.95,0.11,0.96),trim)
		_box(s,b,Vector3(0.5,0.25,0.5),Vector3(0.88,0.17,0.88),Color("6d4a36"))
		_box(s,b,Vector3(0.5,0.115,0.5),Vector3(0.82,0.23,0.82),skin)
		if role == "Shield Guard" or (role == "Sword Guard" and part == "arm_r"):
			_box(s,b,Vector3(0.5,0.88,0.5),Vector3(1.10,0.17,1.09),Color("70858c"))
			_box(s,b,Vector3(0.5,0.78,0.5),Vector3(1.02,0.13,1.02),Color("546b75"))
		if role in Defenders.ROLES:
			_box(s,b,Vector3(0.5,0.27,0.95),Vector3(0.59,0.18,0.09),Color("9a8257") if role == "Lookout Archer" else Color("748282"))
			_box(s,b,Vector3(0.5,0.275,1.01),Vector3(0.13,0.06,0.034),GOLD)
		if role in ["Miner","Builder"]:
			_box(s,b,Vector3(0.5,0.255,0.966),Vector3(0.42,0.10,0.05),GOLD.darkened(0.12))
	else:
		_box(s,b,Vector3(0.5,0.65,0.43),Vector3(0.91,0.70,0.83),Color("50473a"))
		_box(s,b,Vector3(0.5,0.18,0.50),Vector3(0.97,0.36,0.98),BOOTS)
		_box(s,b,Vector3(0.5,0.31,0.5),Vector3(0.98,0.10,0.95),Color("746456"))
		_box(s,b,Vector3(0.5,0.046,0.5),Vector3(1.0,0.092,1.0),Color("292b27"))
		_box(s,b,Vector3(0.5,0.20,0.952),Vector3(0.79,0.12,0.07),Color("545548"))
		if role in ["Shield Guard","Sword Guard"]:
			var shin := Color("61777e") if role == "Shield Guard" else Color("626a62")
			_box(s,b,Vector3(0.5,0.38,0.963),Vector3(0.63,0.31,0.1),shin)
			_box(s,b,Vector3(0.5,0.50,1.0),Vector3(0.70,0.08,0.036),shin.lightened(0.14))
		elif role == "Lookout Archer":
			_box(s,b,Vector3(0.5,0.39,0.50),Vector3(0.94,0.20,0.87),Color("736344"))
	s.index()
	return s.commit()
