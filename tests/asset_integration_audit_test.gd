extends SceneTree
# Cross-check generator manifests against runtime IDs and resource paths.
# Source-file checks run in the repository, not inside the exported APK.
const Registry = preload("res://core/asset_registry.gd")
const World = preload("res://world/voxel_world.gd")
const Atlas = preload("res://world/terrain_atlas.gd")
const Trees = preload("res://world/tree_visual_library.gd")
const Decor = preload("res://world/terrain_decor.gd")
const Plants = preload("res://world/small_vegetation.gd")
const PlantData = preload("res://world/small_vegetation_data.gd")
const Architecture = preload("res://world/architecture_visual_library.gd")
const Props = preload("res://world/props_visual_library.gd")
const CL1 = preload("res://colony/cl1_visual_library.gd")
const MANIFEST_DIR := "res://assets/block_library/shared/registries/"
var failures: Array[String] = []

func check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
		printerr("Asset audit: ",label)

func read_json(filename: String) -> Variant:
	var path: String = MANIFEST_DIR+filename
	if not FileAccess.file_exists(path):
		check(false,"Missing "+path)
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func rows(filename: String, field: String) -> Array:
	var value: Variant = read_json(filename)
	if value is Dictionary and value.get(field) is Array:
		return value[field]
	check(false,"Invalid manifest "+filename+" / "+field)
	return []

func compare_ids(entries: Array, expected: PackedStringArray, label: String, field: String = "id") -> void:
	var seen: Dictionary = {}
	for row in entries:
		if not row is Dictionary:
			check(false,label+" malformed row")
			continue
		var id: String = str(row.get(field,""))
		check(not id.is_empty() and not seen.has(id) and expected.has(id),label+" invalid/duplicate ID "+id)
		seen[id] = true
	check(seen.size() == expected.size(),label+" manifest/runtime count mismatch")
	for id in expected:
		check(seen.has(id),label+" missing "+id)

func _initialize() -> void:
	var registry: Node = Registry.new()
	registry.rebuild()
	check(registry.paths.size() == 1183,"Legacy catalog count")
	var visual_ids: PackedStringArray = registry.visual_asset_ids()
	check(visual_ids.size() == 310,"Visual catalog count")
	var seen: Dictionary = {}
	for id in visual_ids:
		check(not seen.has(id) and not registry.paths.has(id),"ID collision "+id)
		seen[id] = true
	check(registry.instantiate_asset("unknown_visual_asset") == null,"Unknown ID accepted")
	compare_ids(rows("bl_r7_architecture.json","assets"),Architecture.asset_ids(),"Architecture")
	compare_ids(rows("bl_r7_props.json","assets"),Props.asset_ids(),"Props")
	compare_ids(rows("bl_r6_all_trees.json","trees"),PackedStringArray(Trees.SPECIES),"Tree species","species")
	compare_ids(rows("bl_r6_small_vegetation.json","assets"),PackedStringArray(PlantData.IDS),"Plants")
	var terrain: Array = rows("bl_r4_runtime.json","entries")
	var tiles: Dictionary = {}
	var block_ids: Dictionary = {}
	for row in terrain:
		var block: int = int(row.get("block_id",-1))
		var variant: int = int(row.get("variant",-1))
		var tile: int = int(row.get("tile",-1))
		var face: String = str(row.get("face",""))
		check(block >= 1 and block <= World.Block.WATER,"Invalid persisted block")
		check(variant >= 0 and variant < Atlas.variant_count(block),"Invalid variant")
		check(face in ["top","side","bottom"],"Invalid face")
		var direction: Vector3 = Vector3.UP if face == "top" else (Vector3.DOWN if face == "bottom" else Vector3.RIGHT)
		check(tile == Atlas.tile_for_face(block,direction,variant) and not tiles.has(tile),"Incorrect/duplicate tile "+str(tile))
		tiles[tile] = true
		block_ids[block] = true
	check(terrain.size() == 84 and tiles.size() == 84 and block_ids.size() == 10,"Terrain counts")
	check(World.Block.AIR == 0 and World.Block.WATER == 10 and World.CHUNK_SIZE == 16,"Persisted block/chunk contract")
	check(Decor.FOREST_SPECIES.size() == 6 and Plants.MAX_PER_CHUNK == 6,"Vegetation placement contract")
	var cl1: Variant = read_json("cl1_runtime.json")
	if cl1 is Array:
		compare_ids(cl1,PackedStringArray(CL1.IDS),"CL1")
		for row in cl1:
			var id: String = str(row.get("id",""))
			var path: String = "res://"+str(row.get("path",""))
			check(path == CL1.DIR+id+".glb","CL1 path "+id)
			check(ResourceLoader.exists(path,"PackedScene"),"CL1 import "+id)
			check(FileAccess.get_sha256(path) == str(row.get("sha256","")),"CL1 source hash "+id)
	else:
		check(false,"Invalid CL1 manifest")
	for path in [Atlas.TEXTURE_PATH,Architecture.ATLAS_PATH]:
		check(ResourceLoader.exists(path,"Texture2D"),"Missing texture "+path)
	check(Architecture.ATLAS_PATH == Props.ATLAS_PATH,"Shared atlas path")
	var export := ConfigFile.new()
	if export.load("res://export_presets.cfg") == OK:
		check(export.get_value("preset.0","export_filter","") == "all_resources","Android resource export")
		check(str(export.get_value("preset.0","include_filter","")).contains("assets/ASSET_CATALOG.txt"),"Legacy catalog export inclusion")
		check(export.get_value("preset.0.options","architectures/arm64-v8a",false) == true,"ARM64 export")
	else:
		check(false,"Android export preset unavailable")
	registry.free()
	print("BL-R9 audit: legacy=1183 visual=310 terrain=10/84 tiles trees=10 plants=19 CL1=11; ","PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)
