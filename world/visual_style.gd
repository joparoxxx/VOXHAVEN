extends RefCounted
## Presentation only: bounded defaults for the Compatibility renderer.
const NAMES := ["Low","Medium","High","Custom"]
const DEFAULT := 1
const SETTINGS := "user://visual_settings.cfg"

static func preset(index: int) -> Dictionary:
	match index:
		0: return {"relief":false,"shadows":false,"wind":false,"water":false,"particles":12,"fog":false,"weather":0,"sky":false,"clouds":false,"lightning":false}
		2: return {"relief":true,"shadows":true,"wind":true,"water":true,"particles":64,"fog":true,"weather":4,"sky":true,"clouds":true,"lightning":false}
		_: return {"relief":true,"shadows":false,"wind":true,"water":true,"particles":32,"fog":false,"weather":4,"sky":true,"clouds":true,"lightning":false}

static func normalized(raw: Dictionary) -> Dictionary:
	var result := preset(DEFAULT)
	for key in ["relief","shadows","wind","water","fog","sky","clouds","lightning"]:
		if raw.has(key) and raw[key] is bool: result[key] = raw[key]
	if raw.has("particles") and raw["particles"] is int:
		result["particles"] = clampi(int(raw["particles"]),0,64)
	if raw.has("weather") and raw["weather"] is int: result["weather"] = clampi(int(raw["weather"]),0,4)
	return result

static func load_settings(path: String = SETTINGS) -> Dictionary:
	var config := ConfigFile.new()
	if config.load(path) != OK: return {"index":DEFAULT,"options":preset(DEFAULT)}
	var value: Variant = config.get_value("graphics","preset",DEFAULT)
	var index := clampi(int(value),0,3) if value is int else DEFAULT
	var raw: Variant = config.get_value("graphics","custom",{})
	return {"index":index,"options":normalized(raw) if index == 3 and raw is Dictionary else preset(index)}

static func save_settings(index: int, options: Dictionary, path: String = SETTINGS) -> bool:
	var config := ConfigFile.new()
	config.set_value("graphics","preset",clampi(index,0,3))
	config.set_value("graphics","custom",normalized(options))
	return config.save(path) == OK

static func relief_visible(options: Dictionary, zoom: float) -> bool:
	return bool(options.get("relief",true)) and zoom <= 20.0

static func lighting(env: Environment, sun: DirectionalLight3D, hour: float, daylight: float, options: Dictionary, full_view: bool = true) -> void:
	var twilight := maxf(0.0,1.0-minf(absf(hour-6.5),absf(hour-17.5))/2.5)
	env.background_color = Color("34465c").lerp(Color("91b7d0"),daylight).lerp(Color("ce9676"),twilight*0.42)
	env.ambient_light_color = Color("b0c1e4").lerp(Color.WHITE,daylight)
	env.ambient_light_energy = lerpf(0.38,0.58,daylight)
	sun.light_energy = lerpf(0.12,1.0,daylight)
	sun.light_color = Color("a9bbec").lerp(Color.WHITE,daylight).lerp(Color("ffd0a1"),twilight*0.68)
	sun.rotation_degrees = Vector3(-lerpf(25.0,58.0,daylight),lerpf(-65.0,25.0,clampf((hour-6.0)/12.0,0.0,1.0)),0.0)
	sun.shadow_enabled = bool(options.get("shadows",false)) and full_view
	sun.directional_shadow_max_distance = 48.0
	env.fog_enabled = bool(options.get("fog",false)) and full_view
	env.fog_light_color = env.background_color
	var mode := int(options.get("weather",0)) if full_view else 0
	var mist := maxf(0.0,1.0-absf(hour-6.0)/2.0)
	var cover := 0.0
	match mode:
		1: cover = 0.45
		2: cover = 0.28
		3: cover = 0.68
		4: cover = 0.32
	env.fog_density = 0.004 + mist*0.007 + cover*0.012
	if mode != 0:
		env.background_color = env.background_color.lerp(Color("697d8a"),cover)
		env.fog_light_color = env.background_color
		sun.light_energy *= 1.0-cover*0.6
		env.ambient_light_energy *= 1.0-cover*0.22
