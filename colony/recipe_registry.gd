extends RefCounted
## Stable item/recipe IDs; do not reuse terrain block IDs for processed items.
const Resources = preload("res://colony/resource_types.gd")
const SAW_PLANKS := 1
const RECIPES := {SAW_PLANKS: {"input":Resources.WOOD,"input_count":1,"output":Resources.PLANKS,"output_count":2,"seconds":2.0,"role":"Builder","work":"build"}}
static func recipe(id: int) -> Dictionary:
	return RECIPES.get(id,{})
