extends RefCounted
## BL-R6 presentation library. Ten immutable meshes and one shared material.
## Built lazily on the main thread, never in chunk meshing workers.
const Data = preload("res://world/tree_mesh_data_compact.gd")
const ATLAS = preload("res://assets/block_library/shared/textures/bl_r6_all_tree_atlas.png")
const SPECIES = ["oak","birch","spruce","dark_oak","jungle","acacia","cherry_blossom","mangrove","willow","palm"]
static var _meshes: Array[ArrayMesh] = []
static var _material: ShaderMaterial
static var _wind_strength := 0.035

static func set_wind(enabled: bool) -> void:
	_wind_strength = 0.035 if enabled else 0.0
	if _material != null: _material.set_shader_parameter("wind_strength",_wind_strength)

static func mesh_for(index: int) -> ArrayMesh:
	if index < 0 or index >= SPECIES.size():
		return null
	if _meshes.is_empty():
		_material = ShaderMaterial.new()
		_material.shader = preload("res://world/vegetation_wind.gdshader")
		_material.set_shader_parameter("atlas",ATLAS)
		_material.set_shader_parameter("wind_strength",_wind_strength)
		_meshes.resize(SPECIES.size())
	if _meshes[index] == null:
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()
		var packed: PackedByteArray = Marshalls.base64_to_raw(Data.QUADS_BASE64[index])
		if packed.is_empty() or packed.size() % 15 != 0:
			return null
		for offset in range(0,packed.size(),15):
			var base: int = vertices.size()
			var normal_code: int = packed[offset+12]
			var n := Vector3.ZERO
			n[normal_code >> 1] = 1.0 if (normal_code & 1) == 1 else -1.0
			var tile: int = packed[offset+13]
			var x: int = (tile % 6)*40+4
			var y: int = floori(float(tile)/6.0)*40+4
			var flags: int = packed[offset+14]
			for j in 4:
				var k: int = offset+j*3
				vertices.append(Vector3(packed[k]-128,packed[k+1]-128,packed[k+2]-128)/16.0)
				normals.append(n)
				uvs.append(Vector2(x+32*((flags >> (2*j)) & 1),y+32*((flags >> (2*j+1)) & 1))/256.0)
			for j in [0,1,2,0,2,3]:
				indices.append(base+int(j))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,_material)
		_meshes[index] = mesh
	return _meshes[index]
