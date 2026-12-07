extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Mesher = preload("res://world/chunk_mesh.gd")
func _initialize() -> void:
	var world := World.new(123)
	var thread := Thread.new()
	if thread.start(Mesher.prepare_chunk.bind(world,Vector2i.ZERO,{},World.HEIGHT-1)) != OK:
		quit(1)
		return
	var result: Dictionary = thread.wait_to_finish()
	var generated: Array = result["arrays"]
	var mesh := Mesher.upload(generated)
	var ok: bool = World.CHUNK_SIZE == 16 and mesh.get_surface_count() == 1
	ok = ok and result["shape"] != null and result["shape"].get_faces() == mesh.get_faces()
	if ok:
		var arrays := mesh.surface_get_arrays(0)
		ok = arrays[Mesh.ARRAY_VERTEX].size() > 0 and arrays[Mesh.ARRAY_INDEX].size() % 6 == 0
		# Chunk mesh uses only local x/z within its 16x16 world footprint.
		for vertex in arrays[Mesh.ARRAY_VERTEX]:
			ok = ok and vertex.x >= 0.0 and vertex.x <= float(World.CHUNK_SIZE)
			ok = ok and vertex.z >= 0.0 and vertex.z <= float(World.CHUNK_SIZE)
	# Water exists in a separate alpha visual mesh; never part of solid
	# collision/terrain geometry, and 16x16 local bounds remain intact.
	var wet := World.new(99)
	var wet_cell := Vector3i(2,wet.surface_at(2,2)+1,2)
	wet.set_block(wet_cell,World.Block.WATER)
	var wet_arrays := Mesher.generate(wet,Vector2i.ZERO)
	var transparent := Mesher.upload_water(wet_arrays)
	ok = ok and transparent.get_surface_count() > 0
	var dry := Mesher.upload(wet_arrays)
	ok = ok and dry.get_surface_count() > 0
	var fixed_wet := World.new(99)
	fixed_wet.set_block(wet_cell,World.Block.AIR)
	var dry_arrays := Mesher.generate(fixed_wet,Vector2i.ZERO)
	# The water geometry must not be included in solid mesh indices.
	ok = ok and int(wet_arrays[Mesh.ARRAY_INDEX].size()) == int(dry_arrays[Mesh.ARRAY_INDEX].size())
	print("Chunk mesh test: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
