extends Node
const Architecture = preload("res://world/architecture_visual_library.gd")
const Props = preload("res://world/props_visual_library.gd")
const CATALOG = "res://assets/ASSET_CATALOG.txt"
var paths: Dictionary = {}

func _ready() -> void:
	rebuild()

func rebuild() -> void:
	paths.clear()
	var file := FileAccess.open(CATALOG, FileAccess.READ)
	if file == null:
		push_error("Asset catalog unavailable")
		return
	while not file.eof_reached():
		var line := file.get_line().strip_edges()
		if line.begins_with("assets/library/") and line.get_extension().to_lower() in ["glb", "gltf"]:
			paths[line] = "res://" + line

# Enumerate visual-only IDs separately; the legacy path catalog and saved
# World.Block values are deliberately not expanded by asset discovery.
func visual_asset_ids() -> PackedStringArray:
	var ids: PackedStringArray = Architecture.asset_ids()
	ids.append_array(Props.asset_ids())
	return ids

func instantiate_asset(id: String) -> Node3D:
	if not paths.has(id):
		if Architecture.resolve(id).x >= 0:
			return Architecture.instantiate(id)
		return Props.instantiate(id)
	var resource := load(paths[id]) as PackedScene
	if resource == null:
		return null
	var node := resource.instantiate()
	if node is Node3D:
		return node
	node.free()
	return null
