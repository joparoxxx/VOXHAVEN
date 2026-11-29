extends RefCounted
const World = preload("res://world/voxel_world.gd")
const TreeVisual = preload("res://world/tree_visual_library.gd")
# Retained Cube World scenes and scale as a visual fallback. BL-R6 meshes
# are authored directly in block units and need no additional scale.
const TREE_SCALE := 0.56
const TREES = [preload("res://assets/library/Quaternius_Cube_World/Environment/Tree_1.gltf"), preload("res://assets/library/Quaternius_Cube_World/Environment/Tree_2.gltf"), preload("res://assets/library/Quaternius_Cube_World/Environment/Tree_3.gltf")]

static func tree_positions(world: World, key: Vector2i, harvested: Dictionary = {}) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	for z in range(2,16,4):
		for x in range(2,16,4):
			var gx := key.x*16+x
			var gz := key.y*16+z
			if world.biome_at(gx,gz) != World.Biome.FOREST: continue
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(Vector3i(gx,world.world_seed,gz))
			if rng.randf()>0.45: continue
			var p := Vector3i(gx,world.surface_at(gx,gz),gz)
			if world.block_at(p)==World.Block.GRASS and world.block_at(p+Vector3i.UP)==World.Block.AIR and not harvested.has(p+Vector3i.UP):
				result.append(p+Vector3i.UP)
	return result

static func populate(world: World, key: Vector2i, parent: Node3D, harvested: Dictionary = {}) -> void:
	for p in tree_positions(world,key,harvested):
		var index: int = posmod(hash(p), TREES.size())
		var shared_mesh: ArrayMesh = TreeVisual.mesh_for(index)
		var tree: Node3D
		if shared_mesh != null:
			var visual := MeshInstance3D.new()
			visual.mesh = shared_mesh
			visual.name = "Tree_" + TreeVisual.SPECIES[index]
			tree = visual
		else:
			tree = TREES[index].instantiate() as Node3D
			if tree == null: continue
			tree.scale = Vector3.ONE * TREE_SCALE
		parent.add_child(tree)
		tree.position = Vector3(p)-parent.position+Vector3(0.5,0,0.5)
