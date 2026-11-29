extends RefCounted
## BL-R6 presentation library. Three immutable meshes and one shared material.
## Built lazily on the main thread, never in chunk meshing workers.
const Data = preload("res://world/tree_mesh_data.gd")
const ATLAS = preload("res://assets/block_library/shared/textures/bl_r6_tree_atlas.png")
const SPECIES = ["oak","birch","spruce"]
static var _meshes: Array[ArrayMesh] = []
static var _material: StandardMaterial3D

static func mesh_for(index: int) -> ArrayMesh:
	if index < 0 or index >= SPECIES.size():
		return null
	if _meshes.is_empty():
		_material = StandardMaterial3D.new()
		_material.albedo_texture = ATLAS
		_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_material.roughness = 1.0
		_material.metallic = 0.0
		_meshes.resize(SPECIES.size())
	if _meshes[index] == null:
		var vertices := PackedVector3Array()
		var normals := PackedVector3Array()
		var uvs := PackedVector2Array()
		var indices := PackedInt32Array()
		for quad in Data.QUADS[index]:
			var base: int = vertices.size()
			for j in 4:
				vertices.append(quad[j])
				normals.append(quad[4])
				uvs.append(quad[5+j])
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
