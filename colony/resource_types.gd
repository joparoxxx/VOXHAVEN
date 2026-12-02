extends RefCounted
## Shared offline item IDs. Terrain block IDs remain unchanged and wood is an item.
const WOOD := 100
const FOOD := 101
const DRINKING_WATER := 102
const PLANKS := 103
const DRESSED_STONE := 104
const COPPER_INGOT := 105
const IRON_INGOT := 106
const GOLD_INGOT := 107
const DIAMOND := 108
const HEAVENSTEEL_INGOT := 109
const ITEMS := [1,2,3,4,5,6,7,8,9,12,13,14,WOOD,FOOD,DRINKING_WATER,PLANKS,DRESSED_STONE,COPPER_INGOT,IRON_INGOT,GOLD_INGOT,DIAMOND,HEAVENSTEEL_INGOT]

static func is_valid(item_id: int) -> bool:
	return item_id in ITEMS

static func display_name(item_id: int) -> String:
	if item_id == WOOD:
		return "Wood"
	if item_id == FOOD: return "Food"
	if item_id == DRINKING_WATER: return "Drinking water"
	if item_id == PLANKS: return "Planks"
	if item_id == DRESSED_STONE: return "Dressed Stone"
	if item_id == COPPER_INGOT: return "Copper Ingot"
	if item_id == IRON_INGOT: return "Iron Ingot"
	if item_id == GOLD_INGOT: return "Gold Ingot"
	if item_id == DIAMOND: return "Diamond"
	if item_id == HEAVENSTEEL_INGOT: return "Heavensteel Ingot"
	if item_id == 12: return "Iron Ore"
	if item_id == 13: return "Diamond Ore"
	if item_id == 14: return "Heavensteel Ore"
	const LABELS := ["Air","Grass","Dirt","Stone","Sand","Snow","Dark stone","Copper","Silver","Gold"]
	return LABELS[item_id] if item_id > 0 and item_id < LABELS.size() else "Block %d" % item_id
