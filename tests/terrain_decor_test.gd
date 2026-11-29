extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Decor = preload("res://world/terrain_decor.gd")
const TreeVisual = preload("res://world/tree_visual_library.gd")
func _initialize() -> void:
	var a := World.new(123)
	var b := World.new(123)
	var ok := Decor.TREE_SCALE > 0.0 and Decor.TREE_SCALE < 0.7
	var count := 0
	for z in range(-8,9):
		for x in range(-8,9):
			var key := Vector2i(x,z)
			var positions := Decor.tree_positions(a,key)
			ok = ok and positions == Decor.tree_positions(b,key)
			for p in positions:
				count += 1
				ok = ok and a.chunk_of(p)==key and a.block_at(p)==World.Block.AIR
				ok = ok and a.block_at(p-Vector3i.UP)==World.Block.GRASS
				var removed: Dictionary = {}
				removed[p] = true
				ok = ok and not Decor.tree_positions(a,key,removed).has(p)
	ok = ok and count>0
	# Test the actual runtime meshes without modifying placement or harvest rules.
	var material: Material = null
	var expected_triangles := [140,92,92,98,88,76,140,88,86,136]
	var expected_heights := [3.4375,3.75,4.3125,4.0,5.0,3.875,3.875,4.0,3.75,4.75]
	ok = ok and TreeVisual.SPECIES.size() == expected_triangles.size()
	for i in expected_triangles.size():
		var mesh: ArrayMesh = TreeVisual.mesh_for(i)
		if mesh == null:
			ok = false
			continue
		ok = ok and mesh == TreeVisual.mesh_for(i)
		ok = ok and mesh.get_surface_count() == 1
		var bounds: AABB = mesh.get_aabb()
		ok = ok and is_zero_approx(bounds.position.y)
		ok = ok and is_equal_approx(bounds.size.y,float(expected_heights[i]))
		ok = ok and bounds.size.x < 4.0 and bounds.size.z < 4.0
		var arrays: Array = mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		ok = ok and indices.size() == int(expected_triangles[i])*3
		ok = ok and verts.size() == normals.size() and verts.size() == uv.size()
		for j in range(0,indices.size(),3):
			var v0: Vector3 = verts[indices[j]]
			var v1: Vector3 = verts[indices[j+1]]
			var v2: Vector3 = verts[indices[j+2]]
			ok = ok and (v1-v0).cross(v2-v0).dot(normals[indices[j]]) < 0.0
		for t in uv:
			ok = ok and t.x >= 0.0 and t.x <= 1.0 and t.y >= 0.0 and t.y <= 1.0
		if material == null:
			material = mesh.surface_get_material(0)
		ok = ok and material != null and material == mesh.surface_get_material(0)
	# All forest choices are deterministic and available; other biomes are not added.
	var visual_choices: Dictionary = {}
	for gz in range(-32,33,4):
		for gx in range(-32,33,4):
			var p := Vector3i(gx,25,gz)
			var index: int = Decor.tree_visual_index(p)
			ok = ok and Decor.FOREST_SPECIES.has(index) and index == Decor.tree_visual_index(p)
			visual_choices[index] = true
	ok = ok and visual_choices.size() == Decor.FOREST_SPECIES.size()
	print("BL-R6 shared tree meshes: ","PASS" if ok else "FAIL")
	print("Decoration test: ", "PASS" if ok else "FAIL", " trees=",count)
	quit(0 if ok else 1)
