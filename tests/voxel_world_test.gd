extends SceneTree
const World = preload("res://world/voxel_world.gd")
func _initialize() -> void:
	var a := World.new(123)
	var b := World.new(123)
	# Regression: a chunk is always 16x16 horizontal block columns,
	# regardless of the loading radius or viewport.
	var ok: bool = World.CHUNK_SIZE == 16
	ok = ok and a.generate_chunk(Vector2i(-1, 0)) == b.generate_chunk(Vector2i(-1, 0))
	ok = ok and a.generate_chunk(Vector2i.ZERO).size() == World.CHUNK_SIZE * World.CHUNK_SIZE * World.HEIGHT
	ok = ok and a.chunk_of(Vector3i(15,0,15)) == Vector2i.ZERO
	ok = ok and a.chunk_of(Vector3i(16,0,16)) == Vector2i.ONE
	ok = ok and a.chunk_of(Vector3i(-16,0,-16)) == Vector2i(-1,-1)
	ok = ok and a.chunk_of(Vector3i(-1, 0, -17)) == Vector2i(-1, -2)
	var p := Vector3i(-1, a.surface_at(-1, 0), 0)
	ok = ok and a.set_block(p, World.Block.AIR)
	ok = ok and a.block_at(p) == World.Block.AIR
	ok = ok and not a.set_block(Vector3i(0, -1, 0), World.Block.STONE)
	var data := a.generate_chunk(Vector2i(-1, 0))
	ok = ok and data[(p.y * 16) * 16 + 15] == World.Block.AIR
	# The optimized chunk generator must match the procedural block_at
	# reference exactly, including negative chunk coordinates and terrain edits.
	# Performance work cannot alter seed, caves, ore, biome or the 16x16 layout.
	# Surface water is a new appended ID; old block IDs and saves are stable.
	ok = ok and World.Block.GOLD == 9 and World.Block.WATER == 10
	ok = ok and World.CHUNK_SIZE == 16 and World.WATER_LEVEL < World.HEIGHT
	var wet_x := 0
	var wet_z := 0
	var found_basin := false
	for z in range(-160,161,8):
		if found_basin: break
		for x in range(-160,161,8):
			if a.surface_at(x,z) < World.WATER_LEVEL:
				wet_x = x
				wet_z = z
				found_basin = true
				break
	ok = ok and found_basin
	if found_basin:
		var water_cell := Vector3i(wet_x,World.WATER_LEVEL,wet_z)
		ok = ok and a.block_at(water_cell) == World.Block.WATER
		ok = ok and a.block_at(water_cell+Vector3i.UP) == World.Block.AIR
		var wet_chunk := a.generate_chunk(a.chunk_of(water_cell))
		var lx := posmod(wet_x,World.CHUNK_SIZE)
		var lz := posmod(wet_z,World.CHUNK_SIZE)
		var pos_idx := (World.WATER_LEVEL*World.CHUNK_SIZE+lz)*World.CHUNK_SIZE+lx
		ok = ok and int(wet_chunk[pos_idx]) == World.Block.WATER
		var above := Vector3i(wet_x,World.WATER_LEVEL+1,wet_z)
		ok = ok and a.set_block(above,World.Block.WATER)
		ok = ok and a.block_at(above) == World.Block.WATER
		ok = ok and a.set_block(above,World.Block.AIR)
	var mismatch := ""
	for key in [Vector2i.ZERO,Vector2i(-1,2)]:
		var generated := a.generate_chunk(key)
		for y in World.HEIGHT:
			for z in World.CHUNK_SIZE:
				for x in World.CHUNK_SIZE:
					var index := (y*World.CHUNK_SIZE+z)*World.CHUNK_SIZE+x
					var global_cell := Vector3i(key.x*World.CHUNK_SIZE+x,y,key.y*World.CHUNK_SIZE+z)
					if int(generated[index]) != a.block_at(global_cell):
						ok = false
						mismatch = str(global_cell)
						break
				if not ok: break
			if not ok: break
		if not ok: break
	if not ok:
		print("Chunk-vs-block reference mismatch: ",mismatch)
	print("Voxel data test: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
