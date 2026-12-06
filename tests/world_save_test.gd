extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Save = preload("res://world/world_save.gd")
func _initialize() -> void:
	var world := World.new(987)
	var p := Vector3i(-17,20,5)
	world.set_block(p,World.Block.GOLD)
	var claim_keys: Array[Vector2i] = [Vector2i(-2,0),Vector2i.ZERO]
	var claim_ok := world.land_claims.set_claims(claim_keys,true)
	var path := "user://world-test.json"
	var ok := claim_ok and Save.save(world,path)
	var restored := Save.restore(path)
	ok = ok and restored != null
	if restored != null:
		ok = ok and restored.land_claims.contains(Vector2i(-2,0)) and restored.land_claims.owned.size() == 2
		ok = ok and restored.land_claims.set_claims(claim_keys,false) and restored.land_claims.owned.is_empty()
		ok = ok and restored.world_seed == 987 and restored.block_at(p) == World.Block.GOLD
		ok = ok and restored.generate_chunk(Vector2i(-2,0)) == world.generate_chunk(Vector2i(-2,0))
	var oversized: Array[Vector2i] = []
	for i in range(World.LandClaims.LIMIT+1): oversized.append(Vector2i(i,0))
	ok = ok and not world.land_claims.set_claims(oversized,true) and world.land_claims.owned.size() == 2
	ok = ok and not world.land_claims.restore([[0.5,1]]) and world.land_claims.owned.size() == 2
	DirAccess.remove_absolute(path)
	print("World persistence: ", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
