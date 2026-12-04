extends SceneTree
const Props = preload("res://world/props_visual_library.gd")
const Data = preload("res://world/props_data.gd")
const Registry = preload("res://core/asset_registry.gd")

func _initialize() -> void:
	var ids: PackedStringArray = Props.asset_ids()
	var ok: bool = ids.size() == 150 and Data.SHAPES.size() == 14 and Data.MATERIAL_INDEX.size() == 150
	var atlas: Texture2D = load(Props.ATLAS_PATH) as Texture2D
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
		var key: Vector2i = Props.resolve(id)
		if key.x < 0 or key.y < 0:
			ok = false
			continue
		var mesh: ArrayMesh = Props.mesh_for(id)
		if mesh == null or mesh.get_surface_count() != 1:
			ok = false
			continue
		ok = ok and mesh == Props.mesh_for(id)
		var arrays: Array = mesh.surface_get_arrays(0)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		ok = ok and indices.size() == int(Data.TRIANGLES[key.y])*3 and indices.size() <= 600
		ok = ok and vertices.size() == normals.size() and vertices.size() == uv.size()
		var bounds: AABB = mesh.get_aabb()
		ok = ok and is_zero_approx(bounds.position.y)
		ok = ok and bounds.position.x <= 0.0 and bounds.position.z <= 0.0
		var packed: PackedByteArray = Marshalls.base64_to_raw(Data.QUADS_BASE64[key.y])
		for q in range(0,packed.size(),22):
			var tile: int = key.x if packed[q+21] == 255 else packed[q+21]
			var lo := Vector2((tile%6)*40+4,floori(float(tile)/6.0)*40+4)/256.0
			var hi: Vector2 = lo+Vector2.ONE*32.0/256.0
			for k in 4:
				var uv_pos: Vector2 = uv[floori(float(q)/22.0)*4+k]
				ok = ok and uv_pos.x >= lo.x and uv_pos.y >= lo.y and uv_pos.x <= hi.x and uv_pos.y <= hi.y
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
	ok = ok and tested == 150 and Props.mesh_for("unknown") == null and Props.mesh_for("functional_iron_panel_bed") == null and Props.mesh_for("oak_plank_bed") == null
	registry.free()
	print("BL-R7 props: ",tested,"/150; shared material, atlas UV density, normals, bounds and cache: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
