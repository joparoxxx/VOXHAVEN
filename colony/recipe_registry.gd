extends RefCounted
## Stable item/recipe IDs; do not reuse terrain block IDs for processed items.
const Resources = preload("res://colony/resource_types.gd")
const SAW_PLANKS := 1
const World = preload("res://world/voxel_world.gd")
const DRESS_STONE := 2
const SMELT_COPPER := 3
const SMELT_IRON := 4
const SMELT_GOLD := 5
const CUT_DIAMOND := 6
const REFINE_HEAVENSTEEL := 7
const RECIPES := {
	SAW_PLANKS: {"input":Resources.WOOD,"input_count":1,"output":Resources.PLANKS,"output_count":2,"seconds":2.0,"role":"Builder","work":"build"},
	DRESS_STONE: {"input":World.Block.STONE,"input_count":1,"output":Resources.DRESSED_STONE,"output_count":1,"seconds":3.0,"role":"Builder","work":"build"},
	SMELT_COPPER: {"input":World.Block.COPPER,"input_count":1,"output":Resources.COPPER_INGOT,"output_count":1,"seconds":4.0,"role":"Builder","work":"build"},
	SMELT_IRON: {"input":World.Block.IRON_ORE,"input_count":1,"output":Resources.IRON_INGOT,"output_count":1,"seconds":5.0,"role":"Builder","work":"build"},
	SMELT_GOLD: {"input":World.Block.GOLD,"input_count":1,"output":Resources.GOLD_INGOT,"output_count":1,"seconds":4.0,"role":"Builder","work":"build"},
	CUT_DIAMOND: {"input":World.Block.DIAMOND_ORE,"input_count":1,"output":Resources.DIAMOND,"output_count":1,"seconds":6.0,"role":"Builder","work":"build"},
	REFINE_HEAVENSTEEL: {"input":World.Block.HEAVENSTEEL_ORE,"input_count":1,"output":Resources.HEAVENSTEEL_INGOT,"output_count":1,"seconds":8.0,"role":"Builder","work":"build"}
}
static func recipe(id: int) -> Dictionary:
	return RECIPES.get(id,{})

static func requires_furnace(id: int) -> bool:
	return id in [SMELT_COPPER,SMELT_IRON,SMELT_GOLD,REFINE_HEAVENSTEEL]
