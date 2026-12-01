extends RefCounted
## Shared offline item IDs. Terrain block IDs remain unchanged and wood is an item.
const WOOD := 100
const FOOD := 101
const DRINKING_WATER := 102
const PLANKS := 103
const DRESSED_STONE := 104
const COPPER_INGOT := 105

static func is_valid(item_id: int) -> bool:
	return (item_id > 0 and item_id <= 9) or item_id in [WOOD,FOOD,DRINKING_WATER,PLANKS,DRESSED_STONE,COPPER_INGOT]

static func display_name(item_id: int) -> String:
	if item_id == WOOD:
		return "Wood"
	if item_id == FOOD: return "Food"
	if item_id == DRINKING_WATER: return "Drinking water"
	if item_id == PLANKS: return "Planks"
	if item_id == DRESSED_STONE: return "Dressed Stone"
	if item_id == COPPER_INGOT: return "Copper Ingot"
	const LABELS := ["Air","Grass","Dirt","Stone","Sand","Snow","Dark stone","Copper","Silver","Gold"]
	return LABELS[item_id] if item_id > 0 and item_id < LABELS.size() else "Block %d" % item_id
