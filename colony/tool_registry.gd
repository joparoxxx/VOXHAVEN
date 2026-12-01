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
const COPPER_UPGRADE_COST := 2
const COPPER_MINING_MULTIPLIER := 0.75
const IDS := [AUTO,HANDS,PICKAXE,AXE,MALLET,COPPER_PICKAXE]

static func valid(id: int) -> bool:
	return id in IDS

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
		AXE: return "Starter axe"
		MALLET: return "Building mallet"
		_: return "Empty hands"

static func allows(id: int, work: String) -> bool:
	# Auto keeps old saves and the generalist test/sandbox behavior unchanged.
	if id == AUTO: return true
	match work:
		"ore": return id in [PICKAXE,COPPER_PICKAXE]
		"dig": return id in [PICKAXE,MALLET,COPPER_PICKAXE]
		"chop": return id == AXE
		"build": return id == MALLET
		_: return false

static func duration_multiplier(id: int, work: String) -> float:
	# A pickaxe can clear ordinary terrain, but the Builder's mallet is faster.
	# All automatic/default work times remain the verified baseline.
	if id == COPPER_PICKAXE:
		if work == "ore": return COPPER_MINING_MULTIPLIER
		if work == "dig": return 1.5*COPPER_MINING_MULTIPLIER
	return 1.5 if id == PICKAXE and work == "dig" else 1.0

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
