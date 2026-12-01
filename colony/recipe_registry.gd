extends RefCounted
## Stable item/recipe IDs; do not reuse terrain block IDs for processed items.
const Resources = preload("res://colony/resource_types.gd")
const SAW_PLANKS := 1
const World = preload("res://world/voxel_world.gd")
const DRESS_STONE := 2
const SMELT_COPPER := 3
const RECIPES := {
	SAW_PLANKS: {"input":Resources.WOOD,"input_count":1,"output":Resources.PLANKS,"output_count":2,"seconds":2.0,"role":"Builder","work":"build"},
	DRESS_STONE: {"input":World.Block.STONE,"input_count":1,"output":Resources.DRESSED_STONE,"output_count":1,"seconds":3.0,"role":"Builder","work":"build"},
	SMELT_COPPER: {"input":World.Block.COPPER,"input_count":1,"output":Resources.COPPER_INGOT,"output_count":1,"seconds":4.0,"role":"Builder","work":"build"}
}
static func recipe(id: int) -> Dictionary:
	return RECIPES.get(id,{})
