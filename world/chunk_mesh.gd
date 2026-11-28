extends RefCounted
const World = preload("res://world/voxel_world.gd")
const DIRS = [Vector3i(1,0,0),Vector3i(-1,0,0),Vector3i(0,1,0),Vector3i(0,-1,0),Vector3i(0,0,1),Vector3i(0,0,-1)]
const COLORS = [Color.TRANSPARENT,Color("638b42"),Color("79563b"),Color("85858a"),Color("d6bf83"),Color("e4eef4"),Color("45434b"),Color("b77950"),Color("a9b8c2"),Color("d8ad42")]
# Tint reused Cube World pixels for biomes/ore materials without adding new textures.
const TINTS = [Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE,Color("d6bf83"),Color.WHITE,Color("6b6872"),Color("d9a07b"),Color("cad5df"),Color("f6d36e")]

# Alpha water is visual-only: never included in terrain collision meshes.
# Water geometry rides alongside the solid mesh in the same worker pass.
const WATER_COLOR := Color(0.14,0.51,0.81,0.62)

static func _append_face(vertices: PackedVector3Array,normals: PackedVector3Array,colors: PackedColorArray,uvs: PackedVector2Array,indices: PackedInt32Array,p: Vector3i,d: Vector3i,tint: Color,uv_corners: PackedVector2Array = PackedVector2Array(),is_water: bool = false) -> void:
	var n := Vector3(d)
	var u := Vector3.UP if d.y == 0 else Vector3.RIGHT
	var v := n.cross(u)
	var center := Vector3(p)+Vector3.ONE*0.5+n*0.5
	var points := [center-u*0.5-v*0.5,center+u*0.5-v*0.5,center+u*0.5+v*0.5,center-u*0.5+v*0.5]
	var base := vertices.size()
	for i in 4:
		var vertex: Vector3 = points[i]
		if is_water and vertex.y > float(p.y)+0.5:
			vertex.y -= 0.12
		vertices.append(vertex)
		normals.append(n)
		colors.append(tint)
		uvs.append(uv_corners[i] if uv_corners.size()==4 else Vector2.ZERO)
	for idx in [0,2,1,0,3,2]:
		indices.append(base+idx)

static func build(world: World, chunk: Vector2i) -> ArrayMesh:
	return upload(generate(world,chunk))

static func generate(world: World, chunk: Vector2i, atlas: Dictionary = {}) -> Array:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var water_vertices := PackedVector3Array()
	var water_normals := PackedVector3Array()
	var water_colors := PackedColorArray()
	var water_uvs := PackedVector2Array()
	var water_indices := PackedInt32Array()
	var data := world.generate_chunk(chunk)
	var origin := Vector3i(chunk.x*World.CHUNK_SIZE,0,chunk.y*World.CHUNK_SIZE)
	for y in World.HEIGHT:
		for z in World.CHUNK_SIZE:
			for x in World.CHUNK_SIZE:
				var block := int(data[(y*World.CHUNK_SIZE+z)*World.CHUNK_SIZE+x])
				if block == World.Block.AIR:
					continue
				var p := Vector3i(x,y,z)
				for d in DIRS:
					var q: Vector3i = p+d
					var neighbor: int
					if q.x >= 0 and q.x < World.CHUNK_SIZE and q.z >= 0 and q.z < World.CHUNK_SIZE and q.y >= 0 and q.y < World.HEIGHT:
						neighbor = int(data[(q.y*World.CHUNK_SIZE+q.z)*World.CHUNK_SIZE+q.x])
					else:
						neighbor = world.block_at(origin+q)
					if block == World.Block.WATER:
						if neighbor == World.Block.AIR:
							_append_face(water_vertices,water_normals,water_colors,water_uvs,water_indices,p,d,WATER_COLOR,PackedVector2Array(),true)
					elif neighbor != World.Block.AIR and neighbor != World.Block.WATER:
						continue
					else:
						var corners: PackedVector2Array = atlas.get(Vector2i(block,DIRS.find(d)),PackedVector2Array())
						_append_face(vertices,normals,colors,uvs,indices,p,d,TINTS[block] if corners.size()==4 else COLORS[block],corners)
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
	# Backward-compatible first Mesh.ARRAY_MAX slots; last is water mesh.
	arrays.append(water_arrays)
	return arrays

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
