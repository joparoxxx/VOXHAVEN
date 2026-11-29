extends RefCounted
# Original BL-R3/BL3 textures, packed in persisted World.Block ID order.
const World = preload("res://world/voxel_world.gd")
const TEXTURE_PATH := "res://assets/block_library/shared/textures/bl_r3_runtime_atlas.png"
const ATLAS_SIZE := 256
const TILE_SIZE := 32
const PADDING := 4
const STRIDE := 40
const COLUMNS := 6
const DIRS = [Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]

static func tile_for_face(block: int, direction: Vector3) -> int:
	var face := 0 if direction.y > 0.5 else (2 if direction.y < -0.5 else 1)
	return (block - 1) * 3 + face

static func tile_rect(tile: int) -> Rect2:
	var x := float((tile % COLUMNS) * STRIDE + PADDING)
	var y := float(floori(float(tile) / float(COLUMNS)) * STRIDE + PADDING)
	return Rect2(Vector2(x,y) / float(ATLAS_SIZE), Vector2.ONE * float(TILE_SIZE) / float(ATLAS_SIZE))

static func build_lookup() -> Dictionary:
	var lookup := {}
	for block in range(1, World.Block.WATER + 1):
		for i in DIRS.size():
			var direction: Vector3 = DIRS[i]
			var rect := tile_rect(tile_for_face(block,direction))
			var lo := rect.position
			var hi := rect.end
			# Map grass fringe to the physical top of the voxel.
			if direction.y == 0.0:
				lookup[Vector2i(block,i)] = PackedVector2Array([Vector2(lo.x,hi.y),lo,Vector2(hi.x,lo.y),hi])
			else:
				lookup[Vector2i(block,i)] = PackedVector2Array([Vector2(lo.x,hi.y),hi,Vector2(hi.x,lo.y),lo])
	return lookup
