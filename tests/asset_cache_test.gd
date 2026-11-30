extends SceneTree
const Plants = preload("res://world/small_vegetation.gd")
const Data = preload("res://world/small_vegetation_data.gd")
const Architecture = preload("res://world/architecture_visual_library.gd")
const Props = preload("res://world/props_visual_library.gd")
const Shared = preload("res://world/architecture_prop_material.gd")
const OLD_ATLAS := "res://assets/block_library/shared/textures/bl_r7_architecture_atlas.png"

# Independent pre-BL-R8.2 decoder: compare complete rendered arrays against
# the old per-instance algorithm, not only triangle counts or bounds.
func reference_mesh(plants: Dictionary, origin: Vector3) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for cell in plants:
		var id: int = int(plants[cell])
		if id < 0 or id >= Data.QUADS_BASE64.size():
			continue
		var shift: Vector3 = Vector3(cell)-origin+Vector3(0.5,0,0.5)
		var packed: PackedByteArray = Marshalls.base64_to_raw(Data.QUADS_BASE64[id])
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
	return mesh


func same_geometry(a: ArrayMesh,b: ArrayMesh) -> bool:
	if a.get_surface_count() != b.get_surface_count():
		return false
	if a.get_surface_count() == 0:
		return true
	var aa: Array = a.surface_get_arrays(0)
	var bb: Array = b.surface_get_arrays(0)
	for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX]:
		if aa[slot] != bb[slot]:
			return false
	return a.get_aabb() == b.get_aabb()

func _initialize() -> void:
	var ok: bool = Plants.decoded_template_count() == 0
	var tested: int = 0
	for id in Data.QUADS_BASE64.size():
		var cells: Dictionary = {Vector3i(-15,23,18):id,Vector3i(-11,25,22):id}
		var origin := Vector3(-16,0,16)
		var expected: ArrayMesh = reference_mesh(cells,origin)
		var actual: ArrayMesh = Plants.build_mesh(cells,origin)
		ok = ok and same_geometry(expected,actual) and actual.get_surface_count() == 1
		ok = ok and Plants.decoded_template_count() == id+1
		ok = ok and same_geometry(actual,Plants.build_mesh(cells,origin))
		tested += 1
	var mixed: Dictionary = {Vector3i(-31,27,-29):0,Vector3i(-27,26,-25):18,Vector3i(-23,25,-21):10,Vector3i(-19,25,-17):0,Vector3i(-19,26,-17):-1}
	ok = ok and same_geometry(reference_mesh(mixed,Vector3(-32,0,-32)),Plants.build_mesh(mixed,Vector3(-32,0,-32)))
	ok = ok and Plants.build_mesh({},Vector3.ZERO).get_surface_count() == 0
	ok = ok and tested == 19 and Plants.decoded_template_count() == 19
	print("BL-R8.2 plant templates: ",tested," exact reference comparisons; cache entries=",Plants.decoded_template_count())
	# Original source PNG is retained; verify all 20 full padded cells, not
	# only the visible interior. This source check runs in repository CI.
	var old: Image = Image.load_from_file(OLD_ATLAS)
	var expanded: Image = Image.load_from_file(Shared.ATLAS_PATH)
	if old == null or expanded == null or old.is_empty() or expanded.is_empty():
		ok = false
	else:
		old.convert(Image.FORMAT_RGBA8)
		expanded.convert(Image.FORMAT_RGBA8)
		ok = ok and old.get_size() == Vector2i(256,256) and expanded.get_size() == old.get_size()
		for tile in 20:
			var region := Rect2i((tile%6)*40,floori(float(tile)/6.0)*40,40,40)
			ok = ok and old.get_region(region).get_data() == expanded.get_region(region).get_data()
	var building: ArrayMesh = Architecture.mesh_for(Architecture.asset_ids()[0])
	var prop: ArrayMesh = Props.mesh_for(Props.asset_ids()[0])
	if building == null or prop == null:
		ok = false
	else:
		ok = ok and building.surface_get_material(0) == prop.surface_get_material(0)
		ok = ok and building.surface_get_material(0) == Shared.material_for()
		ok = ok and Shared.material_for().albedo_texture != null
	print("BL-R8.2 exact geometry, padded cells and shared material: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
