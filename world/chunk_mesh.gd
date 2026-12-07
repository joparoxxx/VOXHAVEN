extends RefCounted
const World = preload("res://world/voxel_world.gd")
const Atlas = preload("res://world/terrain_atlas.gd")
const Relief = preload("res://world/terrain_relief.gd")
const DIRS = [Vector3i(1,0,0),Vector3i(-1,0,0),Vector3i(0,1,0),Vector3i(0,-1,0),Vector3i(0,0,1),Vector3i(0,0,-1)]
const COLORS = [Color.TRANSPARENT,Color("638b42"),Color("79563b"),Color("85858a"),Color("d6bf83"),Color("e4eef4"),Color("45434b"),Color("b77950"),Color("a9b8c2"),Color("d8ad42"),Color("4e8299"),Color("9b7141"),Color("9c9a93"),Color("77cddd"),Color("8871b5")]
# Original atlas supplies final material colors; no extra tint.

# Alpha water is visual-only: never included in terrain collision meshes.
# Water geometry rides alongside the solid mesh in the same worker pass.
# Water vertex red channel carries the shoreline mask, not a material tint.
const WATER_COLOR := Color(0.0,0.0,0.0,1.0)

static func _sample_block(world: World, data: PackedByteArray, origin: Vector3i, q: Vector3i) -> int:
	if q.x >= 0 and q.x < World.CHUNK_SIZE and q.z >= 0 and q.z < World.CHUNK_SIZE and q.y >= 0 and q.y < World.HEIGHT:
		return int(data[(q.y*World.CHUNK_SIZE+q.z)*World.CHUNK_SIZE+q.x])
	return world.block_at(origin+q)

static func water_shore_at_corner(world: World, data: PackedByteArray, origin: Vector3i, corner: Vector3i) -> float:
	# All four cells around a world-space corner agree, even across chunk seams.
	for dz in [-1,0]:
		for dx in [-1,0]:
			var block := _sample_block(world,data,origin,corner+Vector3i(dx,0,dz))
			if block != World.Block.AIR and block != World.Block.WATER:
				return 1.0
	return 0.0

static func water_top_shore(world: World, data: PackedByteArray, origin: Vector3i, p: Vector3i) -> PackedFloat32Array:
	# Matches the +Y face order in _append_face: x-/z+, x+/z+, x+/z-, x-/z-.
	return PackedFloat32Array([
		water_shore_at_corner(world,data,origin,p+Vector3i(0,0,1)),
		water_shore_at_corner(world,data,origin,p+Vector3i(1,0,1)),
		water_shore_at_corner(world,data,origin,p+Vector3i(1,0,0)),
		water_shore_at_corner(world,data,origin,p)
	])

# Vertex ambient occlusion, respecting the visible layer and chunk seams.
static func _ao_occupied(world: World, data: PackedByteArray, origin: Vector3i, q: Vector3i, ceiling: int) -> bool:
	if q.y > ceiling: return false
	var block := _sample_block(world,data,origin,q)
	return block != World.Block.AIR and block != World.Block.WATER

static func face_ao(world: World, data: PackedByteArray, origin: Vector3i, p: Vector3i, d: Vector3i, ceiling: int) -> PackedFloat32Array:
	var u := Vector3i.UP if d.y == 0 else Vector3i.RIGHT
	var v := Vector3i(Vector3(d).cross(Vector3(u)))
	var outside := p+d
	var sides := [_ao_occupied(world,data,origin,outside-u,ceiling),_ao_occupied(world,data,origin,outside+u,ceiling),_ao_occupied(world,data,origin,outside-v,ceiling),_ao_occupied(world,data,origin,outside+v,ceiling)]
	var values := PackedFloat32Array()
	for i in 4:
		var su := -1 if i == 0 or i == 3 else 1
		var sv := -1 if i < 2 else 1
		var a: bool = sides[0 if su < 0 else 1]
		var b: bool = sides[2 if sv < 0 else 3]
		var corner := _ao_occupied(world,data,origin,outside+u*su+v*sv,ceiling)
		var level := 3 if a and b else int(a)+int(b)+int(corner)
		values.append(1.0-0.085*level)
	return values

static func _append_face(vertices: PackedVector3Array,normals: PackedVector3Array,colors: PackedColorArray,uvs: PackedVector2Array,indices: PackedInt32Array,p: Vector3i,d: Vector3i,tint: Color,uv_corners: PackedVector2Array,is_water: bool,lower_water: bool = true,shore: PackedFloat32Array = PackedFloat32Array(),ao: PackedFloat32Array = PackedFloat32Array()) -> void:
	var n := Vector3(d)
	var u := Vector3.UP if d.y == 0 else Vector3.RIGHT
	var v := n.cross(u)
	var center := Vector3(p)+Vector3.ONE*0.5+n*0.5
	var points := [center-u*0.5-v*0.5,center+u*0.5-v*0.5,center+u*0.5+v*0.5,center-u*0.5+v*0.5]
	var base := vertices.size()
	for i in 4:
		var vertex: Vector3 = points[i]
		if is_water and lower_water and vertex.y > float(p.y)+0.5:
			vertex.y -= 0.12
		vertices.append(vertex)
		normals.append(n)
		var shade := ao[i] if ao.size() == 4 else 1.0
		colors.append(Color(shore[i],0.0,0.0,1.0) if shore.size() == 4 else Color(tint.r*shade,tint.g*shade,tint.b*shade,tint.a))
		uvs.append(uv_corners[i] if uv_corners.size()==4 else Vector2.ZERO)
	for idx in [0,2,1,0,3,2]:
		indices.append(base+idx)

static func build(world: World, chunk: Vector2i) -> ArrayMesh:
	return upload(generate(world,chunk))

static func generate(world: World, chunk: Vector2i, atlas: Dictionary = {}, layer_y: int = World.HEIGHT-1) -> Array:
	var ceiling := clampi(layer_y,0,World.HEIGHT-1)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var relief_vertices := PackedVector3Array()
	var relief_normals := PackedVector3Array()
	var relief_uvs := PackedVector2Array()
	var relief_colors := PackedColorArray()
	var water_vertices := PackedVector3Array()
	var water_normals := PackedVector3Array()
	var water_colors := PackedColorArray()
	var water_uvs := PackedVector2Array()
	var water_indices := PackedInt32Array()
	var data := world.generate_chunk(chunk)
	var origin := Vector3i(chunk.x*World.CHUNK_SIZE,0,chunk.y*World.CHUNK_SIZE)
	for y in range(ceiling+1):
		for z in World.CHUNK_SIZE:
			for x in World.CHUNK_SIZE:
				var block := int(data[(y*World.CHUNK_SIZE+z)*World.CHUNK_SIZE+x])
				if block == World.Block.AIR:
					continue
				var p := Vector3i(x,y,z)
				var texture_key := block
				var variant_selected := false
				for d in DIRS:
					var q: Vector3i = p+d
					var neighbor: int
					if q.y > ceiling:
						neighbor = World.Block.AIR
					elif q.x >= 0 and q.x < World.CHUNK_SIZE and q.z >= 0 and q.z < World.CHUNK_SIZE and q.y >= 0 and q.y < World.HEIGHT:
						neighbor = int(data[(q.y*World.CHUNK_SIZE+q.z)*World.CHUNK_SIZE+q.x])
					else:
						neighbor = world.block_at(origin+q)
					if block == World.Block.WATER:
						if neighbor == World.Block.AIR:
							var water_corners: PackedVector2Array = atlas.get(Vector2i(block,DIRS.find(d)),PackedVector2Array())
							var shore := PackedFloat32Array()
							if d == Vector3i.UP:
								shore = water_top_shore(world,data,origin,p)
							# Lower only an exposed top. Full-height submerged side faces
							# meet the next water voxel without a vertical slit.
							var lower_water: bool = d == Vector3i.UP or p.y == ceiling or _sample_block(world,data,origin,p+Vector3i.UP) == World.Block.AIR
							_append_face(water_vertices,water_normals,water_colors,water_uvs,water_indices,p,d,WATER_COLOR,water_corners,true,lower_water,shore)
					elif neighbor != World.Block.AIR and neighbor != World.Block.WATER:
						continue
					else:
						# Pick once per exposed voxel; no new meshes or shader branches.
						if not variant_selected:
							variant_selected = true
							if not atlas.is_empty():
								texture_key = Atlas.variant_key(block,origin+p)
						var face_index := DIRS.find(d)
						var corners: PackedVector2Array = atlas.get(Vector2i(texture_key,face_index),PackedVector2Array())
						if corners.is_empty() and texture_key != block:
							corners = atlas.get(Vector2i(block,face_index),PackedVector2Array())
						var ao := PackedFloat32Array()
						if corners.size() == 4: ao = face_ao(world,data,origin,p,d,ceiling)
						_append_face(vertices,normals,colors,uvs,indices,p,d,Color.WHITE if corners.size()==4 else COLORS[block],corners,false,true,PackedFloat32Array(),ao)
						if ceiling == World.HEIGHT-1 and not atlas.is_empty() and relief_vertices.size() < Relief.MAX_PATCHES * Relief.TRIANGLES_PER_PATCH * 3:
							Relief.append_patch(relief_vertices,relief_normals,relief_uvs,relief_colors,p,d,origin+p,corners,block,ao)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var water_arrays := []
	water_arrays.resize(Mesh.ARRAY_MAX)
	water_arrays[Mesh.ARRAY_VERTEX] = water_vertices
	water_arrays[Mesh.ARRAY_NORMAL] = water_normals
	water_arrays[Mesh.ARRAY_COLOR] = water_colors
	water_arrays[Mesh.ARRAY_TEX_UV] = water_uvs
	water_arrays[Mesh.ARRAY_INDEX] = water_indices
	# Preserve solid and water slots; append visual-only relief as a third pass.
	arrays.append(water_arrays)
	arrays.append(Relief.pack(relief_vertices,relief_normals,relief_uvs,relief_colors))
	return arrays

# Prepare the solid collision from the same triangle indices as the visual
# mesh. The worker owns this shape until publication on the main thread.
static func prepare_chunk(world: World, key: Vector2i, atlas: Dictionary, layer_y: int) -> Dictionary:
	var arrays := generate(world,key,atlas,layer_y)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var shape: ConcavePolygonShape3D
	if not indices.is_empty():
		var faces := PackedVector3Array()
		faces.resize(indices.size())
		for i in indices.size():
			faces[i] = vertices[indices[i]]
		shape = ConcavePolygonShape3D.new()
		shape.set_faces(faces)
	return {"arrays":arrays,"shape":shape}

static func upload(arrays: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if not arrays[Mesh.ARRAY_VERTEX].is_empty():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays.slice(0,Mesh.ARRAY_MAX))
	return mesh

static func upload_water(arrays: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if arrays.size() > Mesh.ARRAY_MAX:
		var water: Array = arrays[Mesh.ARRAY_MAX]
		if not water[Mesh.ARRAY_VERTEX].is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,water)
	return mesh

static func upload_relief(arrays: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if arrays.size() > Mesh.ARRAY_MAX + 1:
		var relief: Array = arrays[Mesh.ARRAY_MAX + 1]
		if not relief[Mesh.ARRAY_VERTEX].is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,relief)
	return mesh
