extends RefCounted
## Deterministic climate derived from persisted world seed and clock.
## Four 6-hour weather windows per day, four days per season. No RNG save,
## real-time catchup, voxel mutations, or hazards.
const Clock = preload("res://colony/world_clock.gd")
const World = preload("res://world/voxel_world.gd")
const Nav = preload("res://colony/navigation.gd")
const WINDOW_TICKS := 600
const SEASON_DAYS := 4
const SEASONS := ["Spring","Summer","Autumn","Winter"]
const WEATHER := ["Clear","Cloudy","Rain"]
const CLEAR := 0
const CLOUDY := 1
const RAIN := 2
const BIOME_NAMES := ["Grassland","Forest","Desert","Frozen","Mountain","Volcanic","Jungle","Swamp","Autumn forest"]

static func sample(seed_value: int,ticks: int) -> Dictionary:
	var slot := maxi(0,ticks)/WINDOW_TICKS
	var day_index := maxi(0,ticks)/Clock.TICKS_PER_DAY
	var season := int(day_index/SEASON_DAYS)%SEASONS.size()
	# Stateless bounded integer mixing. No platform-dependent random sequence.
	var a := posmod(seed_value,10007)
	var b := posmod(slot,10007)
	var roll := posmod(a*37+b*53+b*b*17,101)
	var rain_chance := [32,18,28,20]
	var weather := RAIN if roll < int(rain_chance[season]) else (CLOUDY if roll < int(rain_chance[season])+30 else CLEAR)
	return {"slot":slot,"season":season,"weather":weather,"season_day":int(day_index)%SEASON_DAYS+1}

static func growth_rate(state: Dictionary) -> float:
	var base: float = [1.0,0.95,1.0,0.85][int(state["season"])]
	return base*(1.10 if int(state["weather"]) == RAIN else 1.0)

static func collection_rate(state: Dictionary) -> float:
	return (1.10 if int(state["weather"]) == RAIN else 1.0)*(0.9 if int(state["season"]) == 1 else 1.0)

static func summary(seed_value: int,ticks: int) -> String:
	var state := sample(seed_value,ticks)
	var next := sample(seed_value,(int(state["slot"])+1)*WINDOW_TICKS)
	var next_hour := ((int(state["slot"])+1)%4)*6
	return "%s %d/%d | %s | Forecast %02d:00 %s" % [SEASONS[int(state["season"])],state["season_day"],SEASON_DAYS,WEATHER[int(state["weather"])],next_hour,WEATHER[int(next["weather"])]]

static func render_mode(state: Dictionary) -> int:
	match int(state["weather"]):
		RAIN: return 1
		CLOUDY: return 4
	return 0

# Query only an inspected column, never rewrite terrain or promise a cave
# is connected. A candidate opening is an existing supported two-high stand.
static func region_info(world: World,p: Vector3i) -> String:
	var biome := world.biome_at(p.x,p.z)
	var surface := world.surface_at(p.x,p.z)
	var candidate := -1
	for y in range(maxi(1,p.y-4),mini(World.HEIGHT-2,p.y+4)+1):
		var stand := Vector3i(p.x,y,p.z)
		if y < surface and Nav.standable(world,stand):
			candidate = y
			break
	var result := "%s | Generated surface Y%d" % [BIOME_NAMES[clampi(biome,0,BIOME_NAMES.size()-1)],surface]
	if candidate >= 0: result += " | Underground stand Y%d (route not verified)" % candidate
	return result
