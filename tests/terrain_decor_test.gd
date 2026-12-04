extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Decor = preload("res://world/terrain_decor.gd")
const TreeVisual = preload("res://world/tree_visual_library.gd")
const Plants = preload("res://world/small_vegetation.gd")
const PlantData = preload("res://world/small_vegetation_data.gd")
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
	# BL-R6.3: test all 19 packed meshes and the bounded chunk batch.
	var plant_count: int = 0
	var plant_material: Material = null
	ok = ok and PlantData.IDS.size() == 19 and PlantData.TRIANGLES.size() == 19
	for i in PlantData.IDS.size():
		var single: Dictionary = {Vector3i.ZERO:i}
		var plant_mesh: ArrayMesh = Plants.build_mesh(single,Vector3.ZERO)
		if plant_mesh.get_surface_count() != 1:
			ok = false
			continue
		var plant_bounds: AABB = plant_mesh.get_aabb()
		ok = ok and is_zero_approx(plant_bounds.position.y) and plant_bounds.size.y <= 1.0
		var pa: Array = plant_mesh.surface_get_arrays(0)
		var pv: PackedVector3Array = pa[Mesh.ARRAY_VERTEX]
		var pn: PackedVector3Array = pa[Mesh.ARRAY_NORMAL]
		var pu: PackedVector2Array = pa[Mesh.ARRAY_TEX_UV]
		var pi: PackedInt32Array = pa[Mesh.ARRAY_INDEX]
		ok = ok and pi.size() == int(PlantData.TRIANGLES[i])*3
		ok = ok and pi.size() <= 300 and pv.size() == pn.size() and pv.size() == pu.size()
		for j in range(0,pi.size(),3):
			ok = ok and (pv[pi[j+1]]-pv[pi[j]]).cross(pv[pi[j+2]]-pv[pi[j]]).dot(pn[pi[j]]) < 0.0
		for uv_pos in pu:
			ok = ok and uv_pos.x >= 0.0 and uv_pos.x <= 1.0 and uv_pos.y >= 0.0 and uv_pos.y <= 1.0
		if plant_material == null:
			plant_material = plant_mesh.surface_get_material(0)
		ok = ok and plant_material == plant_mesh.surface_get_material(0)
	for gz in range(-4,5):
		for gx in range(-4,5):
			var key := Vector2i(gx,gz)
			var plants: Dictionary = Plants.placements(a,key)
			ok = ok and plants == Plants.placements(b,key) and plants.size() <= Plants.MAX_PER_CHUNK
			var roots: Array[Vector3i] = Decor.tree_positions(a,key)
			var expected_indices: int = 0
			for p in plants:
				var pos: Vector3i = p
				var id: int = plants[p]
				ok = ok and a.chunk_of(pos) == key and not roots.has(pos)
				ok = ok and a.block_at(pos) == World.Block.AIR and a.block_at(pos-Vector3i.UP) == World.Block.GRASS
				ok = ok and id >= 0 and id < PlantData.IDS.size()
				expected_indices += int(PlantData.TRIANGLES[id])*3
				plant_count += 1
			if not plants.is_empty():
				var batch: ArrayMesh = Plants.build_mesh(plants,Vector3(gx*16,0,gz*16))
				ok = ok and batch.get_surface_count() == 1
				if batch.get_surface_count() == 1:
					var ba: Array = batch.surface_get_arrays(0)
					var bi: PackedInt32Array = ba[Mesh.ARRAY_INDEX]
					ok = ok and bi.size() == expected_indices and bi.size() <= 1800
	ok = ok and plant_count > 0
	print("BL-R6.3 small vegetation: ","PASS" if ok else "FAIL"," plants=",plant_count)
	print("BL-R6 shared tree meshes: ","PASS" if ok else "FAIL")
	print("Decoration test: ", "PASS" if ok else "FAIL", " trees=",count)
	quit(0 if ok else 1)
