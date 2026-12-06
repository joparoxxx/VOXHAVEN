extends RefCounted
# BL-R4: stable runtime IDs, four coordinate-selected variants for terrain.
const Art = preload("res://world/rustic_terrain_art.gd")
const World = preload("res://world/voxel_world.gd")
const TEXTURE_PATH := "res://assets/block_library/shared/textures/bl_v1_detail_atlas.png"
const ATLAS_SIZE := 512
const TILE_SIZE := 32
const PADDING := 4
const STRIDE := 40
const COLUMNS := 12
const VARIANT_STRIDE := 16
static var _runtime_texture: Texture2D
const DIRS = [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]

static func variant_count(block: int) -> int:
	return 4 if block >= World.Block.GRASS and block <= World.Block.DARK_STONE else 1

static func variant_for(p: Vector3i) -> int:
	# Stable across chunk boundaries, negative coordinates and reloads.
	var h: int = ((p.x * 73856093) ^ (p.y * 19349663) ^ (p.z * 83492791)) & 0xffffffff
	h = ((h ^ (h >> 16)) * 0x45d9f3b) & 0xffffffff
	return (h ^ (h >> 16)) & 3

static func variant_key(block: int, p: Vector3i) -> int:
	return block + variant_for(p) * VARIANT_STRIDE if variant_count(block) == 4 else block

static func tile_for_face(block: int, direction: Vector3, variant: int = 0) -> int:
	var face := 0 if direction.y > 0.5 else (2 if direction.y < -0.5 else 1)
	if block == World.Block.IRON_ORE: return 85+face
	if block == World.Block.DIAMOND_ORE: return 88+face
	if block == World.Block.HEAVENSTEEL_ORE: return 91+face
	if block == World.Block.OAK_PLANK: return 84
	return (block - 1) * 3 + face if variant == 0 else 30 + (variant - 1) * 18 + (block - 1) * 3 + face

static func tile_rect(tile: int) -> Rect2:
	var x := float((tile % COLUMNS) * STRIDE + PADDING)
	var y := float(floori(float(tile) / float(COLUMNS)) * STRIDE + PADDING)
	return Rect2(Vector2(x,y) / float(ATLAS_SIZE), Vector2.ONE * float(TILE_SIZE) / float(ATLAS_SIZE))

static func build_lookup() -> Dictionary:
	var lookup := {}
	for block in range(1, World.Block.HEAVENSTEEL_ORE + 1):
		for variant in variant_count(block):
			for i in DIRS.size():
				var direction: Vector3 = DIRS[i]
				var rect := tile_rect(tile_for_face(block,direction,variant))
				var lo := rect.position
				var hi := rect.end
				var key := Vector2i(block + variant * VARIANT_STRIDE,i)
				if direction.y == 0.0:
					lookup[key] = PackedVector2Array([Vector2(lo.x,hi.y),lo,Vector2(hi.x,lo.y),hi])
				else:
					lookup[key] = PackedVector2Array([Vector2(lo.x,hi.y),hi,Vector2(hi.x,lo.y),lo])
	return lookup

static func texture_with_mipmaps() -> Texture2D:
	if _runtime_texture != null: return _runtime_texture
	var image := Image.create_empty(ATLAS_SIZE,ATLAS_SIZE,false,Image.FORMAT_RGBA8)
	image.fill(Color("777970"))
	for block in range(1,World.Block.HEAVENSTEEL_ORE+1):
		for variant in variant_count(block):
			for face in range(3):
				if block == World.Block.OAK_PLANK and face != 0: continue
				var direction: Vector3 = [Vector3.UP,Vector3.RIGHT,Vector3.DOWN][face]
				Art.paint_tile(image,tile_for_face(block,direction,variant),block,face,variant)
	image.generate_mipmaps()
	_runtime_texture = ImageTexture.create_from_image(image)
	return _runtime_texture
