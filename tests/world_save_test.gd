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
	var ok := claim_ok and Save.save(world,path) and _background_snapshot()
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

func _background_snapshot() -> bool:
	var world := World.new(42)
	var edited := Vector3i(0,60,0)
	var stock := {"inventory":{"100":4}}
	var path := "user://background-world-test.json"
	world.set_block(edited,World.Block.STONE)
	var snapshot := Save.capture(world,[edited],stock)
	var writer := Thread.new()
	if writer.start(Save.write_snapshot.bind(path,snapshot)) != OK: return false
	world.set_block(edited,World.Block.GOLD)
	stock["inventory"]["100"] = 7
	var wrote := bool(writer.wait_to_finish())
	var restored := Save.restore(path)
	var ok := wrote and restored != null and restored.block_at(edited) == World.Block.STONE
	ok = ok and Save.restore_mining_jobs(path) == [edited]
	ok = ok and Save.restore_logistics(path).get("inventory",{}).get("100") == 4.0
	ok = ok and Save.save(world,path,[],stock)
	restored = Save.restore(path)
	ok = ok and restored != null and restored.block_at(edited) == World.Block.GOLD
	ok = ok and Save.restore_logistics(path).get("inventory",{}).get("100") == 7.0
	DirAccess.remove_absolute(path)
	return ok
