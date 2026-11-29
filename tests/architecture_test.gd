extends SceneTree
const Architecture = preload("res://world/architecture_visual_library.gd")
const Data = preload("res://world/architecture_data.gd")
const Registry = preload("res://core/asset_registry.gd")

func _initialize() -> void:
	var ids: PackedStringArray = Architecture.asset_ids()
	var ok: bool = ids.size() == 160 and Data.SHAPES.size() == 11 and Data.MATERIALS.size() == 20
	var atlas: Texture2D = load(Architecture.ATLAS_PATH) as Texture2D
	ok = ok and atlas != null
	if atlas != null:
		ok = ok and atlas.get_width() == 256 and atlas.get_height() == 256
	var seen: Dictionary = {}
	var shared: Material = null
	var registry: Node = Registry.new()
	var tested: int = 0
	for id in ids:
		ok = ok and not seen.has(id)
		seen[id] = true
		var key: Vector2i = Architecture.resolve(id)
		if key.x < 0 or key.y < 0:
			ok = false
			continue
		var mesh: ArrayMesh = Architecture.mesh_for(id)
		if mesh == null or mesh.get_surface_count() != 1:
			ok = false
			continue
		ok = ok and mesh == Architecture.mesh_for(id)
		var arrays: Array = mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		ok = ok and indices.size() == int(Data.TRIANGLES[key.y])*3 and indices.size() <= 600
		ok = ok and vertices.size() == normals.size() and vertices.size() == uv.size()
		var bounds: AABB = mesh.get_aabb()
		ok = ok and is_zero_approx(bounds.position.y)
		if key.y < 5:
			ok = ok and bounds.position.x >= 0.0 and bounds.position.z >= 0.0 and bounds.end.x <= 1.0 and bounds.end.y <= 1.0 and bounds.end.z <= 1.0
		var lo := Vector2((key.x%6)*40+4,floori(float(key.x)/6.0)*40+4)/256.0
		var hi: Vector2 = lo+Vector2.ONE*32.0/256.0
		for t in uv:
			ok = ok and t.x >= lo.x and t.y >= lo.y and t.x <= hi.x and t.y <= hi.y
		for j in range(0,indices.size(),3):
			var a: int = indices[j]
			var b: int = indices[j+1]
			var c: int = indices[j+2]
			ok = ok and (vertices[b]-vertices[a]).cross(vertices[c]-vertices[a]).dot(normals[a]) < 0.0
			ok = ok and is_equal_approx((uv[b]-uv[a]).length()*8.0,(vertices[b]-vertices[a]).length())
			ok = ok and is_equal_approx((uv[c]-uv[a]).length()*8.0,(vertices[c]-vertices[a]).length())
		if shared == null:
			shared = mesh.surface_get_material(0)
			var standard: StandardMaterial3D = shared as StandardMaterial3D
			ok = ok and standard != null
			if standard != null:
				ok = ok and standard.albedo_texture == atlas
		ok = ok and shared != null and shared == mesh.surface_get_material(0)
		var visual: Node3D = registry.instantiate_asset(id)
		if visual == null:
			ok = false
		else:
			ok = ok and visual is MeshInstance3D and (visual as MeshInstance3D).mesh == mesh
			visual.free()
		tested += 1
	ok = ok and tested == 160 and Architecture.mesh_for("unknown") == null and Architecture.mesh_for("structures_iron_panel_bridge") == null and Architecture.mesh_for("oak_plank_bridge") == null
	registry.free()
	print("BL-R7 architecture: ",tested,"/160; shared material, atlas UV density, normals, bounds and cache: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
