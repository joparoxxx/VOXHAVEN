extends SceneTree
const Atlas = preload("res://world/terrain_atlas.gd")
const World = preload("res://world/voxel_world.gd")
const Mesher = preload("res://world/chunk_mesh.gd")

func _initialize() -> void:
	var lookup := Atlas.build_lookup()
	var texture := load(Atlas.TEXTURE_PATH) as Texture2D
	var ok := lookup.size() == 60 and texture != null
	ok = ok and World.Block.GRASS == 1 and World.Block.GOLD == 9 and World.Block.WATER == 10
	if texture != null:
		ok = ok and texture.get_width() == 256 and texture.get_height() == 256
	for block in range(1,11):
		for i in 6:
			var uv: PackedVector2Array = lookup.get(Vector2i(block,i),PackedVector2Array())
			if uv.size() != 4:
				ok = false
				continue
			var tile := (block-1)*3 + (0 if i == 2 else (2 if i == 3 else 1))
			var x := float((tile % 6)*40+4)/256.0
			var y := float(floori(float(tile)/6.0)*40+4)/256.0
			var step := 32.0/256.0
			var expected: PackedVector2Array
			if i == 2 or i == 3:
				expected = PackedVector2Array([Vector2(x,y+step),Vector2(x+step,y+step),Vector2(x+step,y),Vector2(x,y)])
			else:
				expected = PackedVector2Array([Vector2(x,y+step),Vector2(x,y),Vector2(x+step,y),Vector2(x+step,y+step)])
			ok = ok and uv == expected
	var world := World.new(123)
	for block in range(1,11):
		var p := Vector3i(1+((block-1)%5)*3,60,1+floori(float(block-1)/5.0)*3)
		world.set_block(p,block)
	var bare := Mesher.generate(world,Vector2i.ZERO)
	var textured := Mesher.generate(world,Vector2i.ZERO,lookup)
	for slot in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_INDEX]:
		ok = ok and bare[slot] == textured[slot]
		ok = ok and bare[Mesh.ARRAY_MAX][slot] == textured[Mesh.ARRAY_MAX][slot]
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
	print("BL-R3 atlas: ",lookup.size()," faces; geometry and water UVs: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
