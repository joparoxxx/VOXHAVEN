extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Nav = preload("res://colony/navigation.gd")
const Mining = preload("res://colony/mining_jobs.gd")
const Decor = preload("res://world/terrain_decor.gd")
const Save = preload("res://world/world_save.gd")
const Mesher = preload("res://world/chunk_mesh.gd")

func _initialize() -> void:
	var world := World.new(123)
	var ok := World.CHUNK_SIZE == 16 and World.Block.WATER == 10
	var x := 0
	var z := 0
	var found := false
	for gz in range(-160,161,8):
		if found: break
		for gx in range(-160,161,8):
			if world.surface_at(gx,gz) < World.WATER_LEVEL:
				x = gx
				z = gz
				found = true
				break
	ok = ok and found
	if found:
		var p := Vector3i(x,World.WATER_LEVEL,z)
		ok = ok and world.block_at(p) == World.Block.WATER
		ok = ok and world.block_at(p+Vector3i.UP) == World.Block.AIR
		var mine := Mining.new()
		mine.terrain = world
		ok = ok and not mine.designate(p)
		ok = ok and not Nav.standable(world,p+Vector3i.UP)
		ok = ok and not Nav.standable(world,p)
		var chunk := world.chunk_of(p)
		var arrays := Mesher.generate(world,chunk)
		var water_mesh := Mesher.upload_water(arrays)
		ok = ok and water_mesh.get_surface_count() > 0
		var root := Vector3i(x,world.surface_at(x,z),z)
		ok = ok and world.block_at(root+Vector3i.UP) == World.Block.WATER
		# A living tree cannot be spawned underneath the water line.
		ok = ok and not Decor.tree_positions(world,chunk).has(root+Vector3i.UP)
		var path := "user://voxhaven-water-test.json"
		var placed := Vector3i(x,World.WATER_LEVEL+2,z)
		ok = ok and world.set_block(placed,World.Block.WATER)
		ok = ok and Save.save(world,path)
		var restored := Save.restore(path)
		ok = ok and restored != null
		if restored != null:
			ok = ok and restored.block_at(placed) == World.Block.WATER
			ok = ok and restored.block_at(p) == World.Block.WATER
		DirAccess.remove_absolute(path)
	if not ok:
		print("Static water diagnostic: found=",found," sample=",Vector2i(x,z))
	print("Water blocks, navigation, mesh and old-save persistence: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
