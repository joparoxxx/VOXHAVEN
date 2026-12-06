extends SceneTree
const Atlas = preload("res://world/terrain_atlas.gd")
const World = preload("res://world/voxel_world.gd")
const Relief = preload("res://world/terrain_relief.gd")
const Art = preload("res://world/rustic_terrain_art.gd")
const Mesher = preload("res://world/chunk_mesh.gd")

func _initialize() -> void:
	var lookup := Atlas.build_lookup()
	var texture := Atlas.texture_with_mipmaps()
	var ok := lookup.size() == 192 and texture != null
	ok = ok and texture == Atlas.texture_with_mipmaps()
	# Every active block has its own material language; grass side retains earth.
	for block in range(1,World.Block.HEAVENSTEEL_ORE+1):
		ok = ok and Art.PALETTES.has(block)
	for x in range(16):
		var grass_top := Art.color_at(World.Block.GRASS,1,0,x,0)
		var dirt_bottom := Art.color_at(World.Block.GRASS,1,0,x,15)
		ok = ok and grass_top.g > grass_top.r and dirt_bottom.r > dirt_bottom.g
	for block in [World.Block.IRON_ORE,World.Block.DIAMOND_ORE,World.Block.HEAVENSTEEL_ORE]:
		ok = ok and Atlas.tile_for_face(block,Vector3.UP) >= 85
		ok = ok and Atlas.tile_for_face(block,Vector3.UP) != Atlas.tile_for_face(block,Vector3.RIGHT)
	ok = ok and World.Block.GRASS == 1 and World.Block.GOLD == 9 and World.Block.WATER == 10
	if texture != null:
		ok = ok and texture.get_width() == 512 and texture.get_height() == 512
	for block in range(1,11):
		for variant in (4 if block <= 6 else 1):
			for i in 6:
				var uv: PackedVector2Array = lookup.get(Vector2i(block+variant*16,i),PackedVector2Array())
				if uv.size() != 4:
					ok = false
					continue
				var face := 0 if i == 2 else (2 if i == 3 else 1)
				var tile := (block-1)*3+face if variant == 0 else 30+(variant-1)*18+(block-1)*3+face
				var x := float((tile % 12)*40+4)/512.0
				var y := float(floori(float(tile)/12.0)*40+4)/512.0
				var step := 32.0/512.0
				var expected: PackedVector2Array
				if i == 2 or i == 3:
					expected = PackedVector2Array([Vector2(x,y+step),Vector2(x+step,y+step),Vector2(x+step,y),Vector2(x,y)])
				else:
					expected = PackedVector2Array([Vector2(x,y+step),Vector2(x,y),Vector2(x+step,y),Vector2(x+step,y+step)])
				ok = ok and uv == expected
	for block in [World.Block.IRON_ORE,World.Block.DIAMOND_ORE,World.Block.HEAVENSTEEL_ORE]:
		for face in range(6): ok = ok and lookup.has(Vector2i(block,face))
	var counts := [0,0,0,0]
	for z in range(-64,64):
		for x in range(-64,64):
			counts[Atlas.variant_for(Vector3i(x,24,z))] += 1
	ok = ok and counts == [4054,4060,4196,4074]
	var world := World.new(123)
	for block in range(1,11):
		var p := Vector3i(1+((block-1)%5)*3,60,1+floori(float(block-1)/5.0)*3)
		world.set_block(p,block)
	var bare := Mesher.generate(world,Vector2i.ZERO)
	var textured := Mesher.generate(world,Vector2i.ZERO,lookup)
	for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_INDEX]:
		ok = ok and bare[slot] == textured[slot]
		ok = ok and bare[Mesh.ARRAY_MAX][slot] == textured[Mesh.ARRAY_MAX][slot]
	# All relief is in a separate, bounded and deterministic visual pass.
	var relief: Array = textured[Mesh.ARRAY_MAX + 1]
	var repeat_relief: Array = Mesher.generate(world,Vector2i.ZERO,lookup)[Mesh.ARRAY_MAX + 1]
	var relief_verts: PackedVector3Array = relief[Mesh.ARRAY_VERTEX]
	var relief_normals: PackedVector3Array = relief[Mesh.ARRAY_NORMAL]
	ok = ok and relief_verts.size() > 0 and relief_verts.size() <= Relief.MAX_PATCHES * Relief.TRIANGLES_PER_PATCH * 3
	ok = ok and relief_verts.size() % (Relief.TRIANGLES_PER_PATCH*3) == 0 and relief_normals.size() == relief_verts.size()
	ok = ok and relief_verts == repeat_relief[Mesh.ARRAY_VERTEX]
	ok = ok and bare[Mesh.ARRAY_MAX + 1][Mesh.ARRAY_VERTEX].is_empty()
	for normal in relief_normals:
		ok = ok and normal.is_finite() and is_equal_approx(normal.length(),1.0)
	var water: Array = textured[Mesh.ARRAY_MAX]
	var normals: PackedVector3Array = water[Mesh.ARRAY_NORMAL]
	var water_uv: PackedVector2Array = water[Mesh.ARRAY_TEX_UV]
	ok = ok and water_uv.size() > 0 and water_uv.size() == normals.size()
	for i in range(0,water_uv.size(),4):
		var face := Atlas.DIRS.find(normals[i])
		ok = ok and face >= 0
		if face >= 0:
			var expected: PackedVector2Array = lookup[Vector2i(World.Block.WATER,face)]
			for j in 4:
				ok = ok and water_uv[i+j].is_equal_approx(expected[j])
	# Cross both negative and positive chunk boundaries. Rebuild must reproduce UVs.
	for x in [-1,0,15,16]:
		world.set_block(Vector3i(x,60,10),World.Block.GRASS)
	var found := 0
	for chunk in [Vector2i(-1,0),Vector2i.ZERO,Vector2i(1,0)]:
		var a := Mesher.generate(world,chunk,lookup)
		var b := Mesher.generate(world,chunk,lookup)
		ok = ok and a[Mesh.ARRAY_TEX_UV] == b[Mesh.ARRAY_TEX_UV]
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var uvs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		for i in range(0,verts.size(),4):
			if ns[i] != Vector3.UP or not is_equal_approx(verts[i].y,61.0):
				continue
			var center := (verts[i]+verts[i+1]+verts[i+2]+verts[i+3])*0.25
			var gx: int = floori(center.x)+chunk.x*16
			if floori(center.z) != 10 or not gx in [-1,0,15,16]:
				continue
			var key := Atlas.variant_key(World.Block.GRASS,Vector3i(gx,60,10))
			var expected: PackedVector2Array = lookup[Vector2i(key,2)]
			for j in 4:
				ok = ok and uvs[i+j].is_equal_approx(expected[j])
			found += 1
	ok = ok and found == 4
	print("BL-R4 atlas: ",lookup.size()," UV faces; variants ",counts,"; boundary samples ",found,"; geometry and water: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
