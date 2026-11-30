extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Decor = preload("res://world/terrain_decor.gd")
const TreeVisual = preload("res://world/tree_visual_library.gd")

# Recover world-cell origins from both representations, checking mesh identity,
# exact transform and explicit local culling bounds for every instance.
func snapshot(parent: Node3D) -> Dictionary:
	var result: Dictionary = {}
	for child in parent.get_children():
		if child is MultiMeshInstance3D:
			var batch: MultiMesh = child.multimesh
			for i in batch.instance_count:
				var t: Transform3D = batch.get_instance_transform(i)
				var p: Vector3i = Vector3i(t.origin+parent.position-Vector3(0.5,0,0.5))
				var bounds: AABB = batch.mesh.get_aabb()
				var local_bounds := AABB(bounds.position+t.origin,bounds.size)
				if t.basis != Basis.IDENTITY or not batch.custom_aabb.grow(0.001).encloses(local_bounds) or result.has(p):
					printerr("Invalid batch instance: ",p," transform=",t," bounds=",batch.custom_aabb," required=",local_bounds)
					return {}
				result[p] = batch.mesh
		elif child is MeshInstance3D:
			var visual: MeshInstance3D = child
			var p: Vector3i = Vector3i(visual.position+parent.position-Vector3(0.5,0,0.5))
			if result.has(p) or visual.scale != Vector3.ONE:
				return {}
			result[p] = visual.mesh
	return result

func _initialize() -> void:
	# Godot 4.5.1's dummy mesh storage discards MultiMesh transforms and AABBs.
	# Refuse to run against that backend rather than bypassing assertions.
	if DisplayServer.get_name() == "headless":
		printerr("Tree batching test requires a real rendering backend (use xvfb + gl_compatibility).")
		quit(1)
		return
	var probe := MultiMesh.new()
	probe.transform_format = MultiMesh.TRANSFORM_3D
	probe.instance_count = 1
	var expected := Transform3D(Basis.IDENTITY,Vector3(2.5,25.0,-3.5))
	probe.set_instance_transform(0,expected)
	var expected_bounds := AABB(Vector3(-1,0,-1),Vector3(4,30,4))
	probe.custom_aabb = expected_bounds
	if probe.get_instance_transform(0) != expected or probe.custom_aabb != expected_bounds:
		printerr("Tree batching test renderer failed transform/AABB round-trip.")
		quit(1)
		return
	var world := World.new(123)
	var old_nodes: int = 0
	var new_nodes: int = 0
	var total: int = 0
	var batched_chunks: int = 0
	var ok: bool = true
	var checked_harvest: bool = false
	for z in range(-8,9):
		for x in range(-8,9):
			var key := Vector2i(x,z)
			var cells: Array[Vector3i] = Decor.tree_positions(world,key)
			if cells.is_empty():
				continue
			var a := Node3D.new()
			var b := Node3D.new()
			a.position = Vector3(x*16,0,z*16)
			b.position = a.position
			Decor.populate_trees(cells,a,false)
			Decor.populate_trees(cells,b,true)
			var before: Dictionary = snapshot(a)
			var after: Dictionary = snapshot(b)
			if before.size() != cells.size() or after != before:
				printerr("Tree snapshot mismatch chunk=",key," expected=",cells.size()," individual=",before.size()," batched=",after.size())
				ok = false
			var species: Dictionary = {}
			for p in cells:
				var index: int = Decor.tree_visual_index(p)
				species[index] = true
				ok = ok and after.get(p) == TreeVisual.mesh_for(index)
			ok = ok and a.get_child_count() == cells.size() and b.get_child_count() == species.size()
			old_nodes += a.get_child_count()
			new_nodes += b.get_child_count()
			total += cells.size()
			if b.get_child_count() < a.get_child_count():
				batched_chunks += 1
				if not checked_harvest:
					var harvested: Dictionary = {cells[0]:true}
					var remaining: Array[Vector3i] = Decor.tree_positions(world,key,harvested)
					var rebuilt := Node3D.new()
					rebuilt.position = b.position
					Decor.populate_trees(remaining,rebuilt,true)
					var actual: Dictionary = snapshot(rebuilt)
					before.erase(cells[0])
					ok = ok and actual == before and not actual.has(cells[0])
					rebuilt.free()
					checked_harvest = true
			a.free()
			b.free()
	ok = ok and total > 0 and batched_chunks > 0 and checked_harvest and new_nodes < old_nodes
	print("BL-R8 tree batching seed 123, 17x17 chunk sample: trees=",total," individual_nodes=",old_nodes," batched_nodes=",new_nodes," batched_chunks=",batched_chunks)
	print("BL-R8 tree batching exact transforms, mesh identity, bounds and harvested rebuild: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
