extends RefCounted
const World = preload("res://world/voxel_world.gd")
const Resources = preload("res://colony/resource_types.gd")
## Stable primary-tool IDs. AUTO preserves the original role starter kit.
## Starter tools are free; copper upgrade is backed by stored ingots. Tool IDs are not item IDs.
const AUTO := -1
const HANDS := 0
const PICKAXE := 1
const AXE := 2
const MALLET := 3
const COPPER_PICKAXE := 4
const COPPER_AXE := 5
const COPPER_MALLET := 6
const WOOD_PICKAXE := 7
const WOOD_AXE := 8
const WOOD_MALLET := 9
const STONE_PICKAXE := 10
const STONE_AXE := 11
const STONE_MALLET := 12
const WOOD_IDS := [WOOD_PICKAXE,WOOD_AXE,WOOD_MALLET]
const STONE_IDS := [STONE_PICKAXE,STONE_AXE,STONE_MALLET]
const WOOD_DURABILITY := 40
const STONE_DURABILITY := 120
const COPPER_DURABILITY := 250
const WOOD_REPAIR_COST := 2
const WOOD_WORK_MULTIPLIER := 1.25
const WORN_WOOD_MULTIPLIER := 1.5
const COPPER_UPGRADE_COST := 2
const COPPER_WORK_MULTIPLIER := 0.75
const COPPER_MINING_MULTIPLIER := COPPER_WORK_MULTIPLIER
const COPPER_IDS := [COPPER_PICKAXE,COPPER_AXE,COPPER_MALLET]
const IDS := [AUTO,HANDS,PICKAXE,AXE,MALLET,COPPER_PICKAXE,COPPER_AXE,COPPER_MALLET,WOOD_PICKAXE,WOOD_AXE,WOOD_MALLET,STONE_PICKAXE,STONE_AXE,STONE_MALLET]

static func valid(id: int) -> bool:
	return id in IDS

static func is_copper(id: int) -> bool:
	return id in COPPER_IDS

static func is_wood(id: int) -> bool:
	return id in WOOD_IDS

static func is_stone(id: int) -> bool:
	return id in STONE_IDS

static func material(id: int) -> int:
	if is_copper(id): return Resources.COPPER_INGOT
	if is_stone(id): return Resources.DRESSED_STONE
	return 0

static func cost(id: int) -> int:
	return 2 if material(id) != 0 else 0

static func max_durability(id: int) -> int:
	if is_wood(id): return WOOD_DURABILITY
	if is_stone(id): return STONE_DURABILITY
	if is_copper(id): return COPPER_DURABILITY
	return 0

static func wood_for(id: int) -> int:
	match base_tool(id):
		PICKAXE: return WOOD_PICKAXE
		AXE: return WOOD_AXE
		MALLET: return WOOD_MALLET
		_: return HANDS

static func base_tool(id: int) -> int:
	match id:
		COPPER_PICKAXE, WOOD_PICKAXE, STONE_PICKAXE: return PICKAXE
		COPPER_AXE, WOOD_AXE, STONE_AXE: return AXE
		COPPER_MALLET, WOOD_MALLET, STONE_MALLET: return MALLET
		_: return id

# Stable identifier for externally supplied standalone equipment assets.
# Empty for legacy/free selection IDs; pass the worker's effective_tool().
static func asset_id(id: int) -> String:
	var tier := ""
	if is_wood(id): tier = "wood"
	elif is_stone(id): tier = "stone"
	elif is_copper(id): tier = "copper"
	else: return ""
	match base_tool(id):
		PICKAXE: return tier+"_pickaxe"
		AXE: return tier+"_axe"
		MALLET: return tier+"_mallet"
	return ""

static func default_for_role(role: String) -> int:
	match role:
		"Miner": return PICKAXE
		"Woodcutter": return AXE
		"Builder": return MALLET
		_: return HANDS

static func label(id: int) -> String:
	match id:
		AUTO: return "Automatic starter kit"
		PICKAXE: return "Starter pickaxe"
		WOOD_PICKAXE: return "Wood pickaxe"
		WOOD_AXE: return "Wood axe"
		WOOD_MALLET: return "Wood mallet"
		STONE_PICKAXE: return "Stone pickaxe (2 dressed stone)"
		STONE_AXE: return "Stone axe (2 dressed stone)"
		STONE_MALLET: return "Stone mallet (2 dressed stone)"
		COPPER_PICKAXE: return "Copper pickaxe (2 ingots)"
		COPPER_AXE: return "Copper axe (2 ingots)"
		COPPER_MALLET: return "Copper mallet (2 ingots)"
		AXE: return "Starter axe"
		MALLET: return "Building mallet"
		_: return "Empty hands"

static func allows(id: int, work: String) -> bool:
	# Auto keeps old saves and the generalist test/sandbox behavior unchanged.
	if id == AUTO: return true
	var base := base_tool(id)
	match work:
		"ore": return base == PICKAXE
		"dig": return base in [PICKAXE,MALLET]
		"chop": return base == AXE
		"build": return base == MALLET
		_: return false

static func duration_multiplier(id: int, work: String) -> float:
	# A pickaxe can clear ordinary terrain, but the Builder's mallet is faster.
	# All automatic/default work times remain the verified baseline.
	var base := base_tool(id)
	var multiplier := 1.5 if base == PICKAXE and work == "dig" else 1.0
	if allows(id,work):
		if is_copper(id): multiplier *= COPPER_WORK_MULTIPLIER
		elif is_wood(id): multiplier *= WOOD_WORK_MULTIPLIER
	return multiplier

# Hardness is an additive time adjustment in simulated seconds. Keep the
# verified stone/copper baseline and the 0.25 s simulation tick.
static func hardness_seconds(block: int) -> float:
	match block:
		World.Block.GRASS, World.Block.DIRT, World.Block.SAND, World.Block.SNOW:
			return -0.25
		World.Block.DARK_STONE, World.Block.SILVER:
			return 0.25
		World.Block.GOLD:
			return 0.5
		_: return 0.0

static func is_ore(block: int) -> bool:
	return block in [World.Block.COPPER,World.Block.SILVER,World.Block.GOLD]

static func mining_duration(tool: int, block: int, base: float) -> float:
	var work := "ore" if is_ore(block) else "dig"
	return maxf(0.25,(base+hardness_seconds(block))*duration_multiplier(tool,work))

static func hardness_label(block: int) -> String:
	var extra := hardness_seconds(block)
	if extra < 0.0: return "Soft"
	if extra >= 0.5: return "Very hard"
	if extra > 0.0: return "Hard"
	return "Standard"
