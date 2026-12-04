extends SceneTree
const Events = preload("res://colony/event_director.gd")
const Clock = preload("res://colony/world_clock.gd")
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Climate = preload("res://colony/climate.gd")
const Resources = preload("res://colony/resource_types.gd")

func _initialize() -> void:
	var life := _lifecycle()
	var fairness := _fairness()
	var integration := _integration()
	print("Event forecast, offer, cooldown, deterministic save: ","PASS" if life else "FAIL")
	print("Nonlethal event fairness, mode and malformed save: ","PASS" if fairness else "FAIL")
	print("Event modifiers through colony clock and production save: ","PASS" if integration else "FAIL")
	quit(0 if life and fairness and integration else 1)

func _lifecycle() -> bool:
	var d := Events.new()
	d.reset(0)
	d.evaluate(Events.GRACE-1,123,3,true,true,true,0)
	if d.state != "idle": return false
	d.evaluate(Events.GRACE,123,3,true,true,true,0)
	if d.state != "forecast" or d.multiplier("growth") != 1.0 or d.notice().is_empty(): return false
	var saved: Dictionary = JSON.parse_string(JSON.stringify(d.snapshot()))
	var copy := Events.new()
	copy.restore(saved,Events.GRACE)
	if copy.snapshot() != d.snapshot(): return false
	d.evaluate(d.deadline,123,3,true,true,true,0)
	copy.evaluate(copy.deadline,123,3,true,true,true,0)
	if d.snapshot() != copy.snapshot() or d.state != "offered": return false
	var tick := d.deadline-1
	if not d.respond(tick,true) or d.respond(tick,true): return false
	if d.multiplier("growth") <= 1.0 and d.multiplier("water") <= 1.0: return false
	if not d.acknowledge() or not d.notice().is_empty(): return false
	copy.restore(JSON.parse_string(JSON.stringify(d.snapshot())),tick)
	if copy.snapshot() != d.snapshot(): return false
	var end := d.deadline
	d.evaluate(end,123,3,true,true,true,0)
	if d.state != "idle" or d.multiplier("growth") != 1.0 or d.next_eligible != end+Events.COOLDOWN: return false
	d.evaluate(d.next_eligible-1,123,3,true,true,true,0)
	if d.state != "idle": return false
	d.evaluate(d.next_eligible,123,3,true,true,true,0)
	d.evaluate(d.deadline,123,3,true,true,true,0)
	return d.respond(d.deadline-1,false) and d.state == "idle" and d.history.size() <= Events.HISTORY_CAP

func _fairness() -> bool:
	var challenge := Events.new()
	var found := false
	for seed_value in range(30):
		challenge.reset(0)
		challenge.toggle_mode(0)
		challenge.evaluate(Events.GRACE,seed_value,3,true,true,true,1)
		if challenge.event_id in ["dry_spell","heavy_rain"]:
			found = true
			break
	if not found: return false
	challenge.evaluate(challenge.deadline,1,3,true,true,true,1)
	if challenge.state != "active" or challenge.multiplier("growth") >= 1.0: return false
	challenge.evaluate(challenge.deadline-1,1,3,true,true,false,1)
	if challenge.state != "idle" or challenge.multiplier("growth") != 1.0: return false
	var d := Events.new()
	d.restore({"state":"active","id":"unknown","sequence":1,"next":0,"deadline":1000},100)
	if d.state != "idle": return false
	d.reset(0)
	d.toggle_mode(0)
	d.evaluate(Events.GRACE,123,3,true,true,false,1)
	if d.event_id in ["dry_spell","heavy_rain"]: return false
	d.reset(0)
	d.evaluate(Events.GRACE,123,3,false,false,true,0)
	return d.state == "idle"

func _integration() -> bool:
	var c := Colony.new()
	c.initialize(Vector3i(0,50,0))
	c.terrain = World.new(123)
	c.enable_environment()
	c.enable_recovery()
	# Deterministic offer with actual farm eligibility, no workers executing.
	c.events.evaluate(c.events.next_eligible,123,3,true,false,true,0)
	c.clock.restore(c.events.deadline)
	c.events.evaluate(c.clock.ticks,123,3,true,false,true,0)
	if c.events.state != "offered" or not c.respond_event(true): return false
	c._update_environment()
	var base := Climate.growth_rate(c.climate_state)
	if not is_equal_approx(c.farm.climate_growth,base*1.15): return false
	var stock_before := c.logistics.inventory.duplicate()
	var data: Dictionary = JSON.parse_string(JSON.stringify(c.production_snapshot()))
	var restored := Colony.new()
	restored.initialize(Vector3i(0,50,0))
	restored.terrain = World.new(123)
	restored.enable_environment()
	restored.clock.restore(c.clock.ticks)
	restored.restore_production(data)
	restored._update_environment()
	if restored.events.snapshot() != c.events.snapshot() or not is_equal_approx(restored.farm.climate_growth,c.farm.climate_growth): return false
	var frozen := restored.events.snapshot()
	restored.advance(0.0)
	if restored.events.snapshot() != frozen: return false
	c.clock.restore(c.events.deadline)
	c.events.evaluate(c.clock.ticks,123,3,true,false,true,0)
	c._update_environment()
	c._apply_event_rates()
	return is_equal_approx(c.farm.climate_growth,Climate.growth_rate(c.climate_state)) and c.logistics.inventory == stock_before
