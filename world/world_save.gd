extends RefCounted
const Defenders = preload("res://colony/defender_loadout.gd")
const World = preload("res://world/voxel_world.gd")
const Clock = preload("res://colony/world_clock.gd")
const VERSION := 1

static func save(world: World, path: String, mining_jobs: Array = [], logistics_state: Dictionary = {}, woodcut_state: Dictionary = {}, dig_state: Dictionary = {}, worker_roles: Array = [], build_state: Dictionary = {}, worker_names: Dictionary = {}, worker_tools: Dictionary = {}, recovery_started: bool = false, farm_rows: Array = [], water_rows: Array = [], worker_needs: Dictionary = {}, clock_ticks: int = Clock.START_TICK, craft_state: Dictionary = {}, worker_equipment: Dictionary = {}, beacon_state: Dictionary = {}, worker_settings: Dictionary = {}) -> bool:
	return write_snapshot(path,capture(world,mining_jobs,logistics_state,woodcut_state,dig_state,worker_roles,build_state,worker_names,worker_tools,recovery_started,farm_rows,water_rows,worker_needs,clock_ticks,craft_state,worker_equipment,beacon_state,worker_settings))

static func capture(world: World, mining_jobs: Array = [], logistics_state: Dictionary = {}, woodcut_state: Dictionary = {}, dig_state: Dictionary = {}, worker_roles: Array = [], build_state: Dictionary = {}, worker_names: Dictionary = {}, worker_tools: Dictionary = {}, recovery_started: bool = false, farm_rows: Array = [], water_rows: Array = [], worker_needs: Dictionary = {}, clock_ticks: int = Clock.START_TICK, craft_state: Dictionary = {}, worker_equipment: Dictionary = {}, beacon_state: Dictionary = {}, worker_settings: Dictionary = {}) -> Dictionary:
	# Detach all nested containers before the main simulation can mutate them.
	return {"version":VERSION,"seed":world.world_seed,"generator_version":world.generator_version,"generation_settings":world.generation_settings,"edits":world.edits,"mining_designations":mining_jobs,"logistics":logistics_state,"woodcut":woodcut_state,"dig":dig_state,"worker_roles":worker_roles,"build":build_state,"worker_names":worker_names,"worker_tools":worker_tools,"recovery_started":recovery_started,"farm":farm_rows,"water_sites":water_rows,"worker_needs":worker_needs,"clock_ticks":clock_ticks,"craft":craft_state,"worker_equipment":worker_equipment,"worker_settings":worker_settings,"beacon":beacon_state,"furniture":world.furniture,"land_claims":world.land_claims.snapshot()}.duplicate(true)

static func write_snapshot(path: String, snapshot: Dictionary) -> bool:
	var records: Array = []
	for p in snapshot["edits"]:
		records.append([p.x,p.y,p.z,snapshot["edits"][p]])
	var furnishing_rows: Array = []
	for p in snapshot["furniture"]:
		var item: Dictionary = snapshot["furniture"][p]
		furnishing_rows.append([p.x,p.y,p.z,str(item["kind"]),bool(item["open"])])
	var designations: Array = []
	for p in snapshot["mining_designations"]:
		if p is Vector3i:
			designations.append([p.x,p.y,p.z])
	var payload := snapshot.duplicate()
	payload["edits"] = records
	payload["furniture"] = furnishing_rows
	payload["mining_designations"] = designations
	var file := FileAccess.open(path + ".tmp",FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(payload))
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		DirAccess.remove_absolute(path+".tmp")
		return false
	return DirAccess.rename_absolute(path+".tmp",path) == OK

static func restore(path: String) -> World:
	var file := FileAccess.open(path,FileAccess.READ)
	if file == null: return null
	var data = JSON.parse_string(file.get_as_text())
	if not data is Dictionary: return null
	if data.get("version") != VERSION or not data.get("edits") is Array: return null
	if not data.get("seed") is float and not data.get("seed") is int: return null
	var generator = data.get("generator_version",World.GENERATOR_V1)
	if not (generator is int or generator is float) or not is_finite(float(generator)) or float(generator) != floor(float(generator)) or int(generator) not in [World.GENERATOR_V1,World.GENERATOR_V2,World.GENERATOR_V3]: return null
	var settings = data.get("generation_settings",{})
	if not settings is Dictionary: return null
	# Unknown generator revisions are never silently interpreted as V1.
	var world := World.new(int(data.seed),int(generator),settings)
	for row in data.edits:
		if not row is Array or row.size()!=4: return null
		for value in row:
			if not value is float and not value is int: return null
			if float(value)!=floor(float(value)): return null
		if not world.set_block(Vector3i(int(row[0]),int(row[1]),int(row[2])),int(row[3])): return null
	var furnishing_rows = data.get("furniture",[])
	if not furnishing_rows is Array or furnishing_rows.size() > World.MAX_FURNITURE: return null
	for row in furnishing_rows:
		if not row is Array or row.size() != 5 or not row[3] is String or not row[4] is bool: return null
		for value in [row[0],row[1],row[2]]:
			if not (value is float or value is int) or not is_finite(float(value)) or float(value) != floor(float(value)): return null
		var p := Vector3i(int(row[0]),int(row[1]),int(row[2]))
		var kind: String = row[3]
		if kind not in ["bed","door"] or (kind == "bed" and bool(row[4])): return null
		if not world.place_furniture(p,kind): return null
		if kind == "door" and not bool(row[4]) and not world.set_door_open(p,false): return null
	if not world.land_claims.restore(data.get("land_claims",[])): return null
	return world

## Optional in version 1 saves. Missing/invalid entries are ignored.
static func restore_mining_jobs(path: String) -> Array[Vector3i]:
	var result: Array[Vector3i] = []
	if not FileAccess.file_exists(path):
		return result
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or data.get("version") != VERSION:
		return result
	var rows = data.get("mining_designations", [])
	if not rows is Array:
		return result
	for row in rows:
		if not row is Array or row.size() != 3:
			continue
		var valid := true
		for value in row:
			if (not value is float and not value is int) or float(value) != floor(float(value)):
				valid = false
		if not valid:
			continue
		var p := Vector3i(int(row[0]),int(row[1]),int(row[2]))
		if p.y >= 0 and p.y < World.HEIGHT and not result.has(p):
			result.append(p)
	return result

## Older world files omit this optional resource state.
static func restore_logistics(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("version") == VERSION and data.get("logistics", {}) is Dictionary:
		return data.get("logistics", {})
	return {}

## Optional tree harvesting and pending woodcut jobs in version-1 saves.
static func restore_woodcut(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("version") == VERSION and data.get("woodcut", {}) is Dictionary:
		return data.get("woodcut", {})
	return {}

## Optional staged excavation plans (version 1 format, older worlds load as usual).
static func restore_dig(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("version") == VERSION and data.get("dig", {}) is Dictionary:
		return data.get("dig", {})
	return {}

## Optional per-colonist occupation; older save files keep default assignments.
static func restore_build_orders(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("version") == VERSION and data.get("build",{}) is Dictionary:
		return data.get("build",{})
	return {}

static func restore_worker_roles(path: String) -> Array[String]:
	var result: Array[String] = []
	if not FileAccess.file_exists(path):
		return result
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or data.get("version") != VERSION:
		return result
	var roles = data.get("worker_roles",[])
	if not roles is Array or roles.size() > 3:
		return result
	for role in roles:
		if role is String and (role in ["Miner","Woodcutter","Hauler","Builder","Farmer","Generalist","Medic"] or role in Defenders.ROLES):
			result.append(role)
		else:
			return []
	return result

## Optional stable-ID names; older saves keep their deterministic defaults.
static func restore_worker_names(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("version") == VERSION and data.get("worker_names",{}) is Dictionary:
		return data.get("worker_names",{})
	return {}

## Optional stable tool IDs. Missing fields retain automatic starter kits.
static func restore_worker_tools(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("version") == VERSION and data.get("worker_tools",{}) is Dictionary:
		return data.get("worker_tools",{})
	return {}

## Older version-1 worlds receive the starter provisions once on migration.
static func restore_recovery_started(path: String) -> bool:
	if not FileAccess.file_exists(path): return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data is Dictionary and data.get("version") == VERSION and data.get("recovery_started",false) == true

static func restore_farm(path: String) -> Array:
	if not FileAccess.file_exists(path): return []
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("version") == VERSION and data.get("farm",[]) is Array:
		return data.get("farm",[])
	return []

static func restore_water_sites(path: String) -> Array:
	if not FileAccess.file_exists(path): return []
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("version") == VERSION and data.get("water_sites",[]) is Array:
		return data.get("water_sites",[])
	return []

static func restore_worker_equipment(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("version") == VERSION and data.get("worker_equipment",{}) is Dictionary:
		return data.get("worker_equipment",{})
	return {}

static func restore_worker_needs(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("version") == VERSION and data.get("worker_needs",{}) is Dictionary:
		return data.get("worker_needs",{})
	return {}

static func restore_craft(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("version") == VERSION and data.get("craft",{}) is Dictionary:
		return data.get("craft",{})
	return {}

static func restore_beacon(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("version") == VERSION and data.get("beacon",{}) is Dictionary:
		return data.get("beacon",{})
	return {}

static func restore_clock_ticks(path: String) -> int:
	var clock := Clock.new()
	if FileAccess.file_exists(path):
		var data = JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary and data.get("version") == VERSION:
			clock.restore(data.get("clock_ticks",Clock.START_TICK))
	return clock.ticks

## Non-destructive recovery for incompatible/oversized old saved worlds.
## Rename only after choosing New World; backups remain readable with restore().
static func archive(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var base := path + ".backup-" + str(int(Time.get_unix_time_from_system()))
	var destination := base
	var serial := 1
	while FileAccess.file_exists(destination):
		destination = base + "-" + str(serial)
		serial += 1
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(destination)) != OK:
		return ""
	return destination

static func restore_worker_settings(path: String) -> Dictionary:
	if not FileAccess.file_exists(path): return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary and data.get("version") == VERSION and data.get("worker_settings",{}) is Dictionary:
		return data.get("worker_settings",{})
	return {}
