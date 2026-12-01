extends RefCounted
## Stable primary-tool IDs. AUTO preserves the original role starter kit.
## These are freely available bootstrap tools, not stockpile item IDs.
const AUTO := -1
const HANDS := 0
const PICKAXE := 1
const AXE := 2
const MALLET := 3
const IDS := [AUTO,HANDS,PICKAXE,AXE,MALLET]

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
		AXE: return "Starter axe"
		MALLET: return "Building mallet"
		_: return "Empty hands"

static func allows(id: int, work: String) -> bool:
	# Auto keeps old saves and the generalist test/sandbox behavior unchanged.
	if id == AUTO: return true
	match work:
		"ore": return id == PICKAXE
		"dig": return id in [PICKAXE,MALLET]
		"chop": return id == AXE
		"build": return id == MALLET
		_: return false

static func duration_multiplier(id: int, work: String) -> float:
	# A pickaxe can clear ordinary terrain, but the Builder's mallet is faster.
	# All automatic/default work times remain the verified baseline.
	return 1.5 if id == PICKAXE and work == "dig" else 1.0
