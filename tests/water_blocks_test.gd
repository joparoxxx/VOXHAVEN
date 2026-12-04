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
	# BL-R5: isolated high-altitude fixture, including a negative chunk seam.
	var fixture := World.new(123)
	for gx in range(-2,2):
		for gz in range(4,8):
			fixture.set_block(Vector3i(gx,60,gz),World.Block.WATER)
	fixture.set_block(Vector3i(0,60,8),World.Block.STONE)
	var left := fixture.generate_chunk(Vector2i(-1,0))
	var right := fixture.generate_chunk(Vector2i.ZERO)
	var left_origin := Vector3i(-16,0,0)
	var right_origin := Vector3i.ZERO
	# Local coordinates 16 and 0 represent the same global corner.
	var left_shore := Mesher.water_shore_at_corner(fixture,left,left_origin,Vector3i(16,60,8))
	var right_shore := Mesher.water_shore_at_corner(fixture,right,right_origin,Vector3i(0,60,8))
	ok = ok and left_shore == 1.0 and right_shore == left_shore
	ok = ok and Mesher.water_shore_at_corner(fixture,right,right_origin,Vector3i(0,60,6)) == 0.0
	# Check all four mask values are written in the matching +Y vertex order.
	var arrays: Array = Mesher.generate(fixture,Vector2i.ZERO)[Mesh.ARRAY_MAX]
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var found_top := false
	for i in range(0,verts.size(),4):
		if norms[i] != Vector3.UP or not is_equal_approx(verts[i].y,60.88):
			continue
		var center := (verts[i]+verts[i+1]+verts[i+2]+verts[i+3])*0.25
		if floori(center.x) != 0 or floori(center.z) != 7:
			continue
		var expected := Mesher.water_top_shore(fixture,right,right_origin,Vector3i(0,60,7))
		for j in 4:
			ok = ok and is_equal_approx(colors[i+j].r,expected[j])
		found_top = true
	ok = ok and found_top
	# Stacked exposed side quads must meet at y=61, not y=60.88.
	fixture.set_block(Vector3i(5,60,5),World.Block.WATER)
	fixture.set_block(Vector3i(5,61,5),World.Block.WATER)
	var stacked: Array = Mesher.generate(fixture,Vector2i.ZERO)[Mesh.ARRAY_MAX]
	var sv: PackedVector3Array = stacked[Mesh.ARRAY_VERTEX]
	var sn: PackedVector3Array = stacked[Mesh.ARRAY_NORMAL]
	var lower_side := false
	var upper_side := false
	for i in range(0,sv.size(),4):
		if sn[i] != Vector3.RIGHT or not is_equal_approx(sv[i].x,6.0):
			continue
		var mid := (sv[i]+sv[i+1]+sv[i+2]+sv[i+3])*0.25
		if floori(mid.z) != 5:
			continue
		if is_equal_approx(mid.y,60.5):
			lower_side = is_equal_approx(maxf(maxf(sv[i].y,sv[i+1].y),maxf(sv[i+2].y,sv[i+3].y)),61.0)
		if mid.y > 61.0 and mid.y < 62.0:
			upper_side = is_equal_approx(minf(minf(sv[i].y,sv[i+1].y),minf(sv[i+2].y,sv[i+3].y)),61.0)
	ok = ok and lower_side and upper_side
	var shader := load("res://world/water_surface.gdshader") as Shader
	ok = ok and shader != null
	print("BL-R5 shore masks, stacked side continuity and shader resource: ","PASS" if ok else "FAIL")
	if not ok:
		print("Static water diagnostic: found=",found," sample=",Vector2i(x,z))
	print("Water blocks, navigation, mesh and old-save persistence: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
