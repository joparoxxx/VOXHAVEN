extends SceneTree
const DIR := "res://assets/block_library/equipment/hauler/"
const IDS := ["wood_hand_carry","stone_shoulder_sack","copper_carrier_frame","iron_wheelbarrow","diamond_hauler_cart","heavensteal_haven_sled"]
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func inspect_scene(path: String, expected_triangles: int = -1) -> void:
	var packed := load(path) as PackedScene
	if packed == null:
		check(false,"missing scene " + path)
		return
	var instance := packed.instantiate() as Node3D
	root.add_child(instance)
	var meshes := instance.find_children("*", "MeshInstance3D", true, false)
	check(not meshes.is_empty(),"visible meshes " + path)
	var triangles := 0
	for node in meshes:
		var mesh := (node as MeshInstance3D).mesh
		if mesh == null:
			check(false,"mesh missing " + path)
			continue
		check(mesh.get_surface_count() == 1,"single material surface " + path)
		for surface in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(surface)
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			triangles += indices.size()/3
			var aabb := mesh.get_aabb()
			check(aabb.size.x > 0 and aabb.size.y > 0 and aabb.size.z > 0,"positive bounds " + path)
	check(triangles > 0 and triangles <= 200,"triangle budget " + path)
	if expected_triangles >= 0: check(triangles == expected_triangles,"rank geometry " + path)
	if path.contains("iron_wheelbarrow"): check(instance.find_child("wheel_center",true,false) != null,"wheelbarrow rotating node")
	if path.contains("diamond_hauler_cart"):
		check(instance.find_child("wheel_left",true,false) != null and instance.find_child("wheel_right",true,false) != null,"cart rotating nodes")
	instance.free()

func _initialize() -> void:
	for id in IDS: inspect_scene(DIR + "models/" + id + ".glb")
	for rank in range(1,11): inspect_scene(DIR + "ranks/hauler_rank_%02d.glb" % rank,rank*12)
	print("Hauler model visual import: ","PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
