extends RefCounted
const World = preload("res://world/voxel_world.gd")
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
const COPPER_UPGRADE_COST := 2
const COPPER_WORK_MULTIPLIER := 0.75
const COPPER_MINING_MULTIPLIER := COPPER_WORK_MULTIPLIER
const COPPER_IDS := [COPPER_PICKAXE,COPPER_AXE,COPPER_MALLET]
const IDS := [AUTO,HANDS,PICKAXE,AXE,MALLET,COPPER_PICKAXE,COPPER_AXE,COPPER_MALLET]

static func valid(id: int) -> bool:
	return id in IDS

static func is_copper(id: int) -> bool:
	return id in COPPER_IDS

static func base_tool(id: int) -> int:
	match id:
		COPPER_PICKAXE: return PICKAXE
		COPPER_AXE: return AXE
		COPPER_MALLET: return MALLET
		_: return id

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
	if is_copper(id) and allows(id,work): multiplier *= COPPER_WORK_MULTIPLIER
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
