extends RefCounted
## Calendar independent from transient AI retry timers. One tick = 0.25s.
const DAY_SECONDS := 600.0
const TICKS_PER_DAY := 2400
const START_TICK := 800 # 08:00 on day one
const MAX_TICK := 2400000000 # bounded save input, ~1 million days
var ticks: int = START_TICK

func advance_tick() -> void:
	ticks = mini(MAX_TICK,ticks+1)

func restore(value: Variant) -> void:
	ticks = START_TICK
	if not (value is int or value is float) or not is_finite(float(value)): return
	if float(value) != floor(float(value)) or float(value) < 0.0 or float(value) > MAX_TICK: return
	ticks = int(value)

func day() -> int:
	return floori(float(ticks)/TICKS_PER_DAY)+1

func hour() -> float:
	return float(posmod(ticks,TICKS_PER_DAY))*24.0/TICKS_PER_DAY

func clock_label() -> String:
	var minutes := floori(float(posmod(ticks,TICKS_PER_DAY))*1440.0/TICKS_PER_DAY)
	return "Day %d | %02d:%02d" % [day(),floori(float(minutes)/60.0),minutes%60]

func period() -> String:
	var h := hour()
	if h < 5.0 or h >= 19.0: return "Night"
	if h < 7.0: return "Dawn"
	if h < 17.0: return "Daylight"
	return "Dusk"

# Gradual twilight; preserve a readable ambient floor at night.
func daylight() -> float:
	var h := hour()
	return smoothstep(5.0,8.0,h)*(1.0-smoothstep(16.0,19.0,h))
