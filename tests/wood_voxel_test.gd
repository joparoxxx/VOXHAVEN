extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Save = preload("res://world/world_save.gd")
const Atlas = preload("res://world/terrain_atlas.gd")
const Mining = preload("res://colony/mining_jobs.gd")
const Worker = preload("res://colony/colonist_state.gd")
const Resources = preload("res://colony/resource_types.gd")

func _initialize() -> void:
 var failures := 0
 var world := World.new(42)
 var p := Vector3i(0,60,0)
 var stand := p + Vector3i.LEFT
 var wood_block := 11
 if not world.set_block(p,wood_block) or world.block_at(p) != wood_block:
  printerr("FAIL: wooden voxel accepted")
  failures += 1
 var path := "user://wood_voxel_test.json"
 if not Save.save(world,path) or Save.restore(path) == null or Save.restore(path).block_at(p) != wood_block:
  printerr("FAIL: wooden voxel save roundtrip")
  failures += 1
 DirAccess.remove_absolute(path)
 var lookup := Atlas.build_lookup()
 var tile := Atlas.tile_rect(84)
 var lo := tile.position
 var hi := tile.end
 for face in Atlas.DIRS.size():
  var direction: Vector3 = Atlas.DIRS[face]
  var corners := PackedVector2Array([Vector2(lo.x,hi.y),hi,Vector2(hi.x,lo.y),lo])
  if direction.y == 0.0:
   corners = PackedVector2Array([Vector2(lo.x,hi.y),lo,Vector2(hi.x,lo.y),hi])
  if Atlas.tile_for_face(wood_block,direction) != 84 or lookup.get(Vector2i(wood_block,face)) != corners:
   printerr("FAIL: wooden voxel atlas face ",direction)
   failures += 1
 world.set_block(stand + Vector3i.DOWN,World.Block.STONE)
 world.set_block(stand,World.Block.AIR)
 world.set_block(stand + Vector3i.UP,World.Block.AIR)
 var jobs := Mining.new()
 jobs.terrain = world
 var worker := Worker.new(1,"Builder",stand)
 jobs.designations[p] = worker.id
 jobs.assignments[worker.id] = p
 jobs.work_positions[worker.id] = stand
 if not jobs.complete(worker) or world.block_at(p) != World.Block.AIR or int(jobs.drops.get(p,{}).get("block",-1)) != Resources.WOOD or int(jobs.drops.get(p,{}).get("count",0)) != 2:
  printerr("FAIL: demolition returns exactly two wood")
  failures += 1
 world.set_block(p,wood_block)
 jobs.designations[p] = worker.id
 jobs.assignments[worker.id] = p
 jobs.work_positions[worker.id] = stand
 jobs.drops.clear()
 for i in Mining.MAX_DROPS:
  jobs.drops[Vector3i(1000+i,1,0)] = {"block":World.Block.STONE,"count":1}
 if jobs.complete(worker) or world.block_at(p) != wood_block or jobs.drops.size() != Mining.MAX_DROPS:
  printerr("FAIL: full drop registry preserves wooden voxel")
  failures += 1
 print("Wooden voxel: ","PASS" if failures == 0 else "FAIL")
 quit(0 if failures == 0 else 1)
