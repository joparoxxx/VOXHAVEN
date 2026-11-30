extends RefCounted
## BL-R7.2: original source-derived props; visual resources only.
## No persisted block IDs or placement rules. Main-thread lazy mesh cache.
const Data = preload("res://world/props_data.gd")
const ATLAS_PATH := "res://assets/block_library/shared/textures/bl_r7_props_atlas.png"
static var _cache: Dictionary = {}
static var _material: StandardMaterial3D

static func asset_ids() -> PackedStringArray:
	return PackedStringArray(Data.IDS)

static func resolve(id: String) -> Vector2i:
	var index: int = Data.IDS.find(id)
	if index < 0:
		return Vector2i(-1,-1)
	return Vector2i(Data.MATERIAL_INDEX[index],Data.SHAPE_INDEX[index])

static func mesh_for(id: String) -> ArrayMesh:
	var key: Vector2i = resolve(id)
	if key.x < 0:
		return null
	if _cache.has(key):
		return _cache[key] as ArrayMesh
	if _material == null:
		var atlas: Texture2D = load(ATLAS_PATH) as Texture2D
		if atlas == null:
			push_error("BL-R7 props atlas unavailable")
			return null
		_material = StandardMaterial3D.new()
		_material.albedo_texture = atlas
		_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_material.roughness = 1.0
		_material.metallic = 0.0
	var packed: PackedByteArray = Marshalls.base64_to_raw(Data.QUADS_BASE64[key.y])
	if packed.is_empty() or packed.size()%22 != 0:
		return null
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for offset in range(0,packed.size(),22):
		var tile: int = key.x if packed[offset+21] == 255 else packed[offset+21]
		var tx: int = (tile%6)*40+4
		var ty: int = floori(float(tile)/6.0)*40+4
		var base: int = verts.size()
		var code: int = packed[offset+12]
		var n := Vector3.ZERO
		n[code>>1] = 1.0 if (code&1)==1 else -1.0
		for j in 4:
			var k: int = offset+j*3
			verts.append(Vector3(packed[k]-128,packed[k+1]-128,packed[k+2]-128)/16.0)
			normals.append(n)
			uvs.append(Vector2(tx+packed[offset+13+j*2]*2,ty+packed[offset+14+j*2]*2)/256.0)
		for j in [0,1,2,0,2,3]:
			indices.append(base+int(j))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,_material)
	_cache[key] = mesh
	return mesh

static func instantiate(id: String) -> MeshInstance3D:
	var mesh: ArrayMesh = mesh_for(id)
	if mesh == null:
		return null
	var visual := MeshInstance3D.new()
	visual.name = id
	visual.mesh = mesh
	return visual
