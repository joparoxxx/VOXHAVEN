extends RefCounted
## BL-R7.1: original source-derived building shapes; visual resources only.
## No persisted block IDs or placement rules. Main-thread lazy mesh cache.
const Data = preload("res://world/architecture_data.gd")
const ATLAS_PATH := "res://assets/block_library/shared/textures/bl_r7_architecture_atlas.png"
static var _cache: Dictionary = {}
static var _material: StandardMaterial3D

static func asset_ids() -> PackedStringArray:
	var ids := PackedStringArray()
	for material_index in Data.MATERIALS.size():
		for shape_index in 5:
			ids.append(str(Data.MATERIALS[material_index])+"_"+str(Data.SHAPES[shape_index]))
	for shape_index in range(5,Data.SHAPES.size()):
		for material_index in 10:
			ids.append("structures_"+str(Data.MATERIALS[material_index])+"_"+str(Data.SHAPES[shape_index]))
	return ids

static func resolve(id: String) -> Vector2i:
	var structural: bool = id.begins_with("structures_")
	var name_id: String = id.trim_prefix("structures_") if structural else id
	for shape_index in range(5 if structural else 0,Data.SHAPES.size() if structural else 5):
		var suffix: String = "_"+str(Data.SHAPES[shape_index])
		if not name_id.ends_with(suffix):
			continue
		var material_index: int = Data.MATERIALS.find(name_id.trim_suffix(suffix))
		if material_index >= 0 and (not structural or material_index < 10):
			return Vector2i(material_index,shape_index)
	return Vector2i(-1,-1)

static func mesh_for(id: String) -> ArrayMesh:
	var key: Vector2i = resolve(id)
	if key.x < 0:
		return null
	if _cache.has(key):
		return _cache[key] as ArrayMesh
	if _material == null:
		# This library is preloaded by the autoload registry before a clean editor
		# import has registered the PNG resource. Load only when a mesh is needed.
		var atlas: Texture2D = load(ATLAS_PATH) as Texture2D
		if atlas == null:
			push_error("BL-R7 architecture atlas unavailable: " + ATLAS_PATH)
			return null
		_material = StandardMaterial3D.new()
		_material.albedo_texture = atlas
		_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_material.roughness = 1.0
		_material.metallic = 0.0
	var packed: PackedByteArray = Marshalls.base64_to_raw(Data.QUADS_BASE64[key.y])
	if packed.is_empty() or packed.size()%21 != 0:
		return null
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var tx: int = (key.x%6)*40+4
	var ty: int = floori(float(key.x)/6.0)*40+4
	for offset in range(0,packed.size(),21):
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
