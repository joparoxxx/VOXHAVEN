extends RefCounted
# BL-R6.3: presentation-only plants. A single combined surface per chunk.
const World = preload("res://world/voxel_world.gd")
const Data = preload("res://world/small_vegetation_data.gd")
const ATLAS = preload("res://assets/block_library/shared/textures/bl_r6_small_vegetation.png")
const MAX_PER_CHUNK := 6
const FOREST_POOL = [10,11,16,17,18,17,0,1,2,3,6,8]
const MEADOW_POOL = [12,13,14,15,17,17,18,18]
static var _packed: Array[PackedByteArray] = []
static var _material: StandardMaterial3D

static func placements(world: World, key: Vector2i) -> Dictionary:
	var result: Dictionary = {}
	# Offset from the established 4x4 tree grid; never change tree/harvest keys.
	for z in range(1,16,4):
		for x in range(1,16,4):
			var gx: int = key.x*World.CHUNK_SIZE+x
			var gz: int = key.y*World.CHUNK_SIZE+z
			var h: int = hash(Vector3i(gx,world.world_seed,gz))
			if posmod(h,5) >= 3:
				continue
			var biome: int = world.biome_at(gx,gz)
			if biome != World.Biome.FOREST and biome != World.Biome.GRASSLAND:
				continue
			var p := Vector3i(gx,world.surface_at(gx,gz)+1,gz)
			if world.block_at(p-Vector3i.UP) != World.Block.GRASS or world.block_at(p) != World.Block.AIR:
				continue
			var pool: Array = FOREST_POOL if biome == World.Biome.FOREST else MEADOW_POOL
			result[p] = int(pool[posmod(hash(Vector3i(gz,gx,p.y)),pool.size())])
			if result.size() >= MAX_PER_CHUNK:
				return result
	return result

static func _ensure_resources() -> void:
	if not _packed.is_empty():
		return
	for encoded in Data.QUADS_BASE64:
		_packed.append(Marshalls.base64_to_raw(encoded))
	_material = StandardMaterial3D.new()
	_material.albedo_texture = ATLAS
	_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_material.roughness = 1.0
	_material.metallic = 0.0

static func build_mesh(plants: Dictionary, origin: Vector3) -> ArrayMesh:
	_ensure_resources()
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for cell in plants:
		var id: int = int(plants[cell])
		if id < 0 or id >= _packed.size():
			continue
		var shift: Vector3 = Vector3(cell)-origin+Vector3(0.5,0,0.5)
		var packed: PackedByteArray = _packed[id]
		for offset in range(0,packed.size(),15):
			var base: int = vertices.size()
			var code: int = packed[offset+12]
			var n := Vector3.ZERO
			n[code >> 1] = 1.0 if (code & 1) == 1 else -1.0
			var tile: int = packed[offset+13]
			var x: int = (tile % 5)*24+4
			var y: int = floori(float(tile)/5.0)*24+4
			var flags: int = packed[offset+14]
			for j in 4:
				var k: int = offset+j*3
				vertices.append(Vector3(packed[k]-128,packed[k+1]-128,packed[k+2]-128)/16.0+shift)
				normals.append(n)
				uvs.append(Vector2(x+16*((flags >> (2*j)) & 1),y+16*((flags >> (2*j+1)) & 1))/128.0)
			for j in [0,1,2,0,2,3]:
				indices.append(base+int(j))
	var mesh := ArrayMesh.new()
	if not vertices.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,_material)
	return mesh

static func populate(world: World, key: Vector2i, parent: Node3D) -> void:
	var plants := placements(world,key)
	if plants.is_empty():
		return
	var mesh := build_mesh(plants,parent.position)
	if mesh.get_surface_count() == 0:
		return
	var visual := MeshInstance3D.new()
	visual.name = "SmallVegetation"
	visual.mesh = mesh
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(visual)
