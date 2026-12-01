extends RefCounted
## Read-only, bounded snapshot. No simulation work or queued notifications.
const Resources = preload("res://colony/resource_types.gd")
const Balance = preload("res://colony/needs_balance.gd")
const Needs = preload("res://colony/needs_recovery.gd")

static func current(colony) -> PackedStringArray:
	var rows := PackedStringArray()
	if not colony.recovery_enabled: return rows
	var logistics = colony.logistics
	var living: int = colony.living_workers()
	if living == 0: return rows
	var low: int = living*Balance.LOW_PER_WORKER
	if logistics.available_units(Resources.DRINKING_WATER) < low:
		rows.append("Low drinking water — designate shoreline and assign a Hauler.")
	if logistics.available_units(Resources.FOOD) < low:
		rows.append("Low food — designate farm plots and assign a Farmer and Hauler.")
	if logistics.free_units() <= 0:
		rows.append("Storage full — review capacity in Storage settings.")
	elif not logistics.accepts(Resources.FOOD) or not logistics.accepts(Resources.DRINKING_WATER):
		rows.append("Storage filter blocks supplies — allow all resources in Storage.")
	var farmer := false
	var hauler := false
	var urgent := 0
	for c in colony.colonists:
		if c.health <= 0.0: continue
		farmer = farmer or c.job_role == "Farmer"
		hauler = hauler or c.job_role == "Hauler"
		if c.hunger >= Balance.WARNING or c.thirst >= Balance.WARNING or c.health <= 25.0 or c.stamina <= Needs.REST_START:
			urgent += 1
	if not farmer and logistics.available_units(Resources.FOOD) < low:
		rows.append("No available Farmer — change an occupation in Profile.")
	if not hauler and (logistics.available_units(Resources.FOOD) < low or logistics.available_units(Resources.DRINKING_WATER) < low):
		rows.append("No available Hauler — change an occupation in Profile.")
	if urgent > 0:
		rows.append("%d colonist(s) need attention — inspect wellbeing profiles." % urgent)
	return rows
