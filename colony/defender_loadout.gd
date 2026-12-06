extends RefCounted

const Resources = preload("res://colony/resource_types.gd")
const Tools = preload("res://colony/tool_registry.gd")

const ROLES := ["Shield Guard","Sword Guard","Lookout Archer"]
const TIERS := ["Wood","Stone","Iron","Gold","Diamond","Heavensteal"]
const MATERIALS := [Resources.WOOD,Resources.DRESSED_STONE,Resources.IRON_INGOT,Resources.GOLD_INGOT,Resources.DIAMOND,Resources.HEAVENSTEEL_INGOT]
const TIER_COST := 4

static func purchase_material(tier: int, next_tier: bool) -> int:
	var index := tier + int(next_tier)
	return int(MATERIALS[index]) if index < MATERIALS.size() else 0

static func purchase_cost(rank: int, next_tier: bool) -> int:
	return TIER_COST if next_tier else Tools.enhancement_cost(rank)
