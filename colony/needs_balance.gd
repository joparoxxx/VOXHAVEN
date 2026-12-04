extends RefCounted
## Provisional 1x simulation tuning; no permanent loss or real-time catch-up.
const HUNGER_PER_SECOND := 0.12
const THIRST_PER_SECOND := 0.18
const WARNING := 75.0
const FOOD_TARGET := 12
const WATER_TARGET := 18
const LOW_PER_WORKER := 1
# A fixed 600-second comparison window; not yet the world calendar.
const BENCHMARK_SECONDS := 600.0

static func warning_seconds(need: float, rate: float) -> float:
	return maxf(0.0,WARNING-need)/rate

static func reserve_seconds(units: int, living: int, relief: float, rate: float) -> float:
	if living <= 0: return 0.0
	return float(units)*relief/(float(living)*rate)
