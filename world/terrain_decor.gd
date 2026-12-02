extends RefCounted
const World = preload("res://world/voxel_world.gd")
const TreeVisual = preload("res://world/tree_visual_library.gd")
const SmallVegetation = preload("res://world/small_vegetation.gd")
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
			var biome := world.biome_at(gx,gz)
			var density := 0.45
			var starter := false
			if world.generator_version == World.GENERATOR_V2:
				# Preserve the same 4x4 resource grid so tree-protection and
				# harvesting continue using identical world-space coordinates.
				if maxi(absi(gx),absi(gz)) <= 8: continue
				starter = gx == -10 and absi(gz) <= 6
				match biome:
					World.Biome.FOREST: density = 0.58
					World.Biome.JUNGLE: density = 0.78
					World.Biome.SWAMP,World.Biome.AUTUMN: density = 0.45
					World.Biome.FROZEN: density = 0.30
					World.Biome.GRASSLAND: density = 0.09
					World.Biome.DESERT: density = 0.04
					_: density = 0.0
				density *= [0.55,1.0,1.35][int(world.generation_settings["trees"])]
			elif biome != World.Biome.FOREST: continue
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(Vector3i(gx,world.world_seed,gz))
			if not starter and rng.randf() >= density: continue
			var p := Vector3i(gx,world.surface_at(gx,gz),gz)
			var ground := world.block_at(p)
			var allowed := ground == World.Block.GRASS or (world.generator_version == World.GENERATOR_V2 and ((biome == World.Biome.FROZEN and ground == World.Block.SNOW) or (biome == World.Biome.DESERT and ground == World.Block.SAND)))
			if allowed and world.block_at(p+Vector3i.UP)==World.Block.AIR and not harvested.has(p+Vector3i.UP):
				result.append(p+Vector3i.UP)
	return result

# Visual-only selection. Forest uses six compatible species; tropical and dry
# species remain in the library for future biomes. Position/harvest keys unchanged.
const FOREST_SPECIES = [0,1,2,3,6,8]

static func tree_visual_index(p: Vector3i,world: World = null) -> int:
	var pool: Array = FOREST_SPECIES
	if world != null and world.generator_version == World.GENERATOR_V2:
		match world.biome_at(p.x,p.z):
			World.Biome.FROZEN: pool = [2]
			World.Biome.JUNGLE: pool = [4,9]
			World.Biome.SWAMP: pool = [7,8]
			World.Biome.DESERT: pool = [5,9]
			World.Biome.AUTUMN: pool = [0,1,6]
			World.Biome.GRASSLAND: pool = [0,1,5]
	return int(pool[posmod(hash(p),pool.size())])

# Reuse the existing mesh and exact tree positions. Batch only repeated species
# within one chunk so no cross-chunk culling or lifetime dependencies arise.
static func populate_trees(positions: Array[Vector3i], parent: Node3D, use_instancing: bool = true, world: World = null) -> void:
	var groups: Dictionary = {}
	for p in positions:
		var index: int = tree_visual_index(p,world)
		if not groups.has(index):
			groups[index] = []
		groups[index].append(p)
	for species in groups:
		var index: int = int(species)
		var cells: Array = groups[index]
		var shared_mesh: ArrayMesh = TreeVisual.mesh_for(index)
		if shared_mesh != null and use_instancing and cells.size() > 1:
			var instances := MultiMesh.new()
			instances.transform_format = MultiMesh.TRANSFORM_3D
			instances.mesh = shared_mesh
			instances.instance_count = cells.size()
			var bounds: AABB = shared_mesh.get_aabb()
			var combined := AABB()
			for i in cells.size():
				var origin: Vector3 = Vector3(cells[i])-parent.position+Vector3(0.5,0,0.5)
				instances.set_instance_transform(i,Transform3D(Basis.IDENTITY,origin))
				var translated := AABB(bounds.position+origin,bounds.size)
				combined = translated if i == 0 else combined.merge(translated)
			instances.custom_aabb = combined
			var batch := MultiMeshInstance3D.new()
			batch.name = "TreeBatch_" + TreeVisual.SPECIES[index]
			batch.multimesh = instances
			batch.extra_cull_margin = 0.08
			parent.add_child(batch)
			continue
		for cell in cells:
			var p: Vector3i = cell
			var tree: Node3D
			if shared_mesh != null:
				var visual := MeshInstance3D.new()
				visual.mesh = shared_mesh
				visual.extra_cull_margin = 0.08
				visual.name = "Tree_" + TreeVisual.SPECIES[index]
				tree = visual
			else:
				tree = TREES[posmod(hash(p), TREES.size())].instantiate() as Node3D
				if tree == null:
					continue
				tree.scale = Vector3.ONE * TREE_SCALE
			parent.add_child(tree)
			tree.position = Vector3(p)-parent.position+Vector3(0.5,0,0.5)

static func populate(world: World, key: Vector2i, parent: Node3D, harvested: Dictionary = {}) -> void:
	populate_trees(tree_positions(world,key,harvested),parent,not OS.get_cmdline_user_args().has("--individual-trees"),world)
	SmallVegetation.populate(world,key,parent)
