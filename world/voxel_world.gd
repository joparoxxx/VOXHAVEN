extends RefCounted
## Deterministic terrain data. Coordinates are global, including negative chunks.
const LandClaims = preload("res://world/land_claims.gd")
var land_claims := LandClaims.new()
const CHUNK_SIZE := 16
const HEIGHT := 64
const WATER_LEVEL := 22
# WATER is appended, never inserted, to preserve persisted block identifiers.
enum Block { AIR, GRASS, DIRT, STONE, SAND, SNOW, DARK_STONE, COPPER, SILVER, GOLD, WATER, OAK_PLANK, IRON_ORE, DIAMOND_ORE, HEAVENSTEEL_ORE }
enum Biome { GRASSLAND, FOREST, DESERT, FROZEN, MOUNTAIN, VOLCANIC, JUNGLE, SWAMP, AUTUMN }
const GENERATOR_V1 := 1
const GENERATOR_V2 := 2
const GENERATOR_V3 := 3
const START_HEIGHT := 26
const TERRAIN_NAMES := ["Balanced","Flatlands","Mountainous","Islands","Continental"]
const ABUNDANCE_NAMES := ["Low","Normal","High"]
const DEFAULT_SETTINGS := {"terrain":0,"water":1,"ore":1,"trees":1}
var generator_version: int
var generation_settings: Dictionary = {}
# Main-thread world queries reuse bounded immutable column profiles. Mesh
# snapshots disable caching to avoid shared mutable dictionaries in workers.
const COLUMN_CACHE_LIMIT := 2048
var cache_columns := true
var _column_cache: Dictionary = {}
# Bounded FIFO ring: evict one cold column, not the entire cache.
var _column_cache_keys: Array[Vector2i] = []
var _column_cache_cursor := 0
var macro := FastNoiseLite.new()
var ridges := FastNoiseLite.new()
var rivers := FastNoiseLite.new()
var caverns := FastNoiseLite.new()
var world_seed: int
var elevation := FastNoiseLite.new()
var climate := FastNoiseLite.new()
var moisture := FastNoiseLite.new()
var caves := FastNoiseLite.new()
var ore := FastNoiseLite.new()
var edits: Dictionary = {}
var furniture: Dictionary = {} # anchor -> {kind, open}
var furniture_cells: Dictionary = {} # occupied cell -> anchor
const MAX_FURNITURE := 64
# Incremented only by terrain edits; invalidates cached colonist ground checks.
var edit_revision := 0

func _init(seed_value: int = 1, generator: int = GENERATOR_V1, settings: Dictionary = {}) -> void:
	world_seed = seed_value
	generator_version = generator
	generation_settings = normalized_settings(settings) if generator >= GENERATOR_V2 else {}
	var fields := [elevation, climate, moisture, caves, ore]
	var frequencies := [0.018, 0.006, 0.008, 0.065, 0.12]
	for i in fields.size():
		fields[i].seed = world_seed + i * 7919
		fields[i].frequency = frequencies[i]
	if generator_version >= GENERATOR_V2:
		var extra := [macro,ridges,rivers,caverns]
		var rates := [0.0035,0.009,0.008,0.036]
		for i in extra.size():
			extra[i].seed = world_seed + 40111 + i*7919
			extra[i].frequency = rates[i]

static func normalized_settings(settings: Dictionary) -> Dictionary:
	var result := DEFAULT_SETTINGS.duplicate()
	for key in result:
		var value = settings.get(key,result[key])
		if not (value is int or value is float) or not is_finite(float(value)) or floor(float(value)) != float(value): continue
		var limit := TERRAIN_NAMES.size() if key == "terrain" else ABUNDANCE_NAMES.size()
		if float(value) >= 0.0 and float(value) < float(limit): result[key] = int(value)
	return result

# Immutable, coordinate-based column profile: height, biome, local water
# plane, starter-region flag. No RNG order dependence or cross-thread cache.
func _column_v2(x: int,z: int) -> Vector4i:
	var region := macro.get_noise_2d(x,z)
	var detail := elevation.get_noise_2d(x,z)
	var ridge := 1.0-absf(ridges.get_noise_2d(x,z))
	var mountain := smoothstep(0.05,0.48,region)
	var h := 26.0+region*13.0+detail*7.0+mountain*ridge*17.0
	match int(generation_settings["terrain"]):
		1: h = 25.0+region*6.0+detail*3.0
		2: h = 27.0+region*17.0+detail*8.0+ridge*mountain*23.0
		3: h = 20.0+region*23.0+detail*6.0
		4: h = 26.0+region*23.0+detail*7.0+ridge*mountain*12.0
	var water_y := WATER_LEVEL+(int(generation_settings["water"])-1)*2
	# Shallow, winding, static channels cut through lowlands. This is not
	# hydrological flow; high elevations and the starter site stay protected.
	var channel := absf(rivers.get_noise_2d(x,z))
	var width := 0.085+float(int(generation_settings["water"])-1)*0.025
	if h < water_y+8.0 and channel < width:
		h = minf(h,lerpf(float(water_y-2),h,smoothstep(0.015,width,channel)))
	var temperature := climate.get_noise_2d(x,z)-maxf(0.0,h-35.0)*0.012
	var wetness := moisture.get_noise_2d(x,z)
	var biome := Biome.GRASSLAND
	if temperature < -0.28: biome = Biome.FROZEN
	elif h > 38.0:
		biome = Biome.VOLCANIC if temperature > 0.2 and region > 0.30 else Biome.MOUNTAIN
	elif temperature > 0.27:
		biome = Biome.JUNGLE if wetness > 0.10 else Biome.DESERT
	elif wetness > 0.27 and h < water_y+4.0: biome = Biome.SWAMP
	elif wetness > 0.10:
		biome = Biome.AUTUMN if temperature < -0.10 else Biome.FOREST
	# An intentionally playable starter region, deterministic for all seeds
	# and presets. Blend to natural relief outside the protected region.
	var radius := maxi(absi(x),absi(z))
	if radius < 40:
		var blend := smoothstep(20.0,40.0,float(radius))
		h = lerpf(float(START_HEIGHT)+detail*2.0,h,blend)
		if radius <= 20:
			h = float(START_HEIGHT)
			biome = Biome.GRASSLAND
			water_y = WATER_LEVEL
			if x <= -10 and absi(z) <= 8: biome = Biome.FOREST
			if z <= -10 and absi(x) <= 4: biome = Biome.MOUNTAIN
			var pond := Vector2(x-16,z).length()
			if pond <= 8.0: h = minf(h,19.0+maxf(0.0,float(roundi(pond))-2.0))
			return Vector4i(clampi(roundi(h),4,HEIGHT-3),biome,water_y,1)
	return Vector4i(clampi(roundi(h),4,HEIGHT-3),biome,water_y,0)

func _profile(x: int,z: int) -> Vector4i:
	if not cache_columns: return _column_v2(x,z)
	var key := Vector2i(x,z)
	if _column_cache.has(key): return _column_cache[key]
	var profile := _column_v2(x,z)
	if _column_cache_keys.size() < COLUMN_CACHE_LIMIT:
		_column_cache_keys.append(key)
	else:
		_column_cache.erase(_column_cache_keys[_column_cache_cursor])
		_column_cache_keys[_column_cache_cursor] = key
		_column_cache_cursor = (_column_cache_cursor+1)%COLUMN_CACHE_LIMIT
	_column_cache[key] = profile
	return profile

func water_level_at(x: int,z: int) -> int:
	return _profile(x,z).z if generator_version >= GENERATOR_V2 else WATER_LEVEL

func is_foundation(p: Vector3i) -> bool:
	return generator_version >= GENERATOR_V2 and p.y == 0

# Reuse existing block IDs: shore sand, thicker soils, rock outcrops,
# independent clustered ore fields and two cave scales. New ore types
# need separate registry/tool/recipe integration, not visual placeholders.
func _block_v2(p: Vector3i,column: Vector4i) -> int:
	var h := column.x
	var biome := column.y
	if p.y == 0: return Block.DARK_STONE
	if p.y > h: return Block.WATER if p.y <= column.z else Block.AIR
	if p.y == h:
		if column.w == 1 and p.z in [-10,-11] and absi(p.x) <= 2: return Block.COPPER
		if biome == Biome.FROZEN: return Block.SNOW
		if biome == Biome.MOUNTAIN: return Block.STONE
		if biome == Biome.VOLCANIC: return Block.DARK_STONE
		if biome == Biome.DESERT or h <= column.z+1: return Block.SAND
		return Block.GRASS
	var depth := h-p.y
	if column.w == 1 and p.z <= -10 and absi(p.x) <= 4 and depth <= 3:
		return Block.COPPER if depth == 1 and absi(p.x) <= 2 else Block.STONE
	if depth <= 3:
		return Block.SAND if biome == Biome.DESERT or h <= column.z+1 else Block.DIRT
	# Keep the starter roof and ground intact. Caves never cut foundation.
	if p.y > 2 and depth >= 5 and (column.w == 0 or depth >= 9):
		var tube := caves.get_noise_3d(p.x,p.y,p.z)
		var room := caverns.get_noise_3d(p.x,p.y,p.z)
		if (absf(tube) < 0.075 and room > 0.18) or room > 0.48: return Block.AIR
	var abundance := float(int(generation_settings["ore"])-1)*0.055
	# V3 only: keep every V1/V2 generated voxel unchanged.
	if generator_version == GENERATOR_V3:
		if p.y <= 5 and ore.get_noise_3d(p.x+307,p.y+91,p.z-263) > 0.62-abundance: return Block.HEAVENSTEEL_ORE
		if p.y <= 11 and ore.get_noise_3d(p.x-191,p.y+113,p.z+227) > 0.51-abundance: return Block.DIAMOND_ORE
		if p.y <= 23 and ore.get_noise_3d(p.x+89,p.y-67,p.z+143) > 0.38-abundance: return Block.IRON_ORE
	if p.y < 10 and ore.get_noise_3d(p.x+139,p.y,p.z-83) > 0.53-abundance: return Block.GOLD
	if p.y < 18 and ore.get_noise_3d(p.x-71,p.y+47,p.z+101) > 0.43-abundance: return Block.SILVER
	if ore.get_noise_3d(p.x,p.y,p.z) > 0.34-abundance: return Block.COPPER
	return Block.DARK_STONE if p.y < 8 or biome == Biome.VOLCANIC else Block.STONE

func biome_at(x: int, z: int) -> int:
	if generator_version >= GENERATOR_V2: return _profile(x,z).y
	var t := climate.get_noise_2d(x, z)
	var m := moisture.get_noise_2d(x, z)
	if t < -0.3: return Biome.FROZEN
	if t > 0.35: return Biome.DESERT if m < 0.1 else Biome.VOLCANIC
	if elevation.get_noise_2d(x, z) > 0.4: return Biome.MOUNTAIN
	return Biome.FOREST if m > 0.12 else Biome.GRASSLAND

func surface_at(x: int, z: int) -> int:
	if generator_version >= GENERATOR_V2: return _profile(x,z).x
	return clampi(24 + roundi(elevation.get_noise_2d(x, z) * 18), 4, HEIGHT - 2)

func block_at(p: Vector3i) -> int:
	if p.y < 0 or p.y >= HEIGHT: return Block.AIR
	if edits.has(p): return edits[p]
	if generator_version >= GENERATOR_V2: return _block_v2(p,_profile(p.x,p.z))
	var h := surface_at(p.x, p.z)
	if p.y > h: return Block.WATER if p.y <= WATER_LEVEL else Block.AIR
	var biome := biome_at(p.x, p.z)
	if p.y == h:
		match biome:
			Biome.DESERT: return Block.SAND
			Biome.FROZEN: return Block.SNOW
			Biome.MOUNTAIN: return Block.STONE
			Biome.VOLCANIC: return Block.DARK_STONE
			_: return Block.GRASS
	if p.y >= h - 3: return Block.SAND if biome == Biome.DESERT else Block.DIRT
	if p.y > 2 and caves.get_noise_3d(p.x, p.y, p.z) > 0.42: return Block.AIR
	var v := ore.get_noise_3d(p.x, p.y, p.z)
	if p.y < 10 and v > 0.55: return Block.GOLD
	if p.y < 18 and v > 0.45: return Block.SILVER
	if v > 0.35: return Block.COPPER
	return Block.DARK_STONE if p.y < 8 else Block.STONE

## Small persisted furnishing registry; terrain chunk meshes remain voxel-only.
func furniture_footprint(p: Vector3i, kind: String) -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	if kind == "door":
		cells.append(p)
		cells.append(p+Vector3i.UP)
	elif kind == "bed":
		cells.append(p)
		cells.append(p+Vector3i.BACK)
	return cells

func can_place_furniture(p: Vector3i, kind: String) -> bool:
	if furniture.size() >= MAX_FURNITURE: return false
	var cells := furniture_footprint(p,kind)
	if cells.size() != 2: return false
	for cell in cells:
		if cell.y <= 0 or cell.y >= HEIGHT-2 or block_at(cell) != Block.AIR or furniture_cells.has(cell): return false
		if kind == "bed" and (block_at(cell+Vector3i.UP) != Block.AIR or furniture_cells.has(cell+Vector3i.UP)): return false
		if kind == "bed" or cell == p:
			if block_at(cell+Vector3i.DOWN) in [Block.AIR,Block.WATER]: return false
	return true

func place_furniture(p: Vector3i, kind: String) -> bool:
	if not can_place_furniture(p,kind): return false
	furniture[p] = {"kind":kind,"open":kind == "door"}
	for cell in furniture_footprint(p,kind): furniture_cells[cell] = p
	edit_revision += 1
	return true

func furniture_anchor(cell: Vector3i) -> Variant:
	return furniture_cells.get(cell,null)

func furniture_blocks(cell: Vector3i) -> bool:
	if not furniture_cells.has(cell): return false
	var entry: Dictionary = furniture[furniture_cells[cell]]
	return entry["kind"] == "bed" or not bool(entry["open"])

func furniture_support(cell: Vector3i) -> bool:
	var above := cell+Vector3i.UP
	if not furniture_cells.has(above): return false
	var anchor: Vector3i = furniture_cells[above]
	var entry: Dictionary = furniture[anchor]
	return entry["kind"] == "bed" or above == anchor

func set_door_open(p: Vector3i, opened: bool, occupied: Array = []) -> bool:
	if not furniture.has(p) or furniture[p]["kind"] != "door": return false
	if not opened:
		for cell in furniture_footprint(p,"door"):
			if occupied.has(cell): return false
	if bool(furniture[p]["open"]) != opened:
		furniture[p]["open"] = opened
		edit_revision += 1
	return true

func remove_furniture(p: Vector3i) -> bool:
	if not furniture.has(p): return false
	var kind: String = furniture[p]["kind"]
	for cell in furniture_footprint(p,kind): furniture_cells.erase(cell)
	furniture.erase(p)
	edit_revision += 1
	return true

func set_block(p: Vector3i, block: int) -> bool:
	if p.y < 0 or p.y >= HEIGHT or block < 0 or block > Block.HEAVENSTEEL_ORE: return false
	if is_foundation(p): return false
	if block != Block.AIR and furniture_cells.has(p): return false
	if block == Block.AIR and furniture_support(p): return false
	if not edits.has(p) or int(edits[p]) != block:
		edit_revision += 1
	edits[p] = block
	return true

func chunk_of(p: Vector3i) -> Vector2i:
	return Vector2i(floori(float(p.x) / CHUNK_SIZE), floori(float(p.z) / CHUNK_SIZE))

## Build the exact same block array as block_at(), but cache height/biome
## per x/z column instead of recalculating five noise fields for every air
## cell. Chunks remain 16x16xHEIGHT, with identical edits and geology.
func generate_chunk(chunk: Vector2i) -> PackedByteArray:
	if generator_version >= GENERATOR_V2: return _generate_chunk_v2(chunk)
	var data := PackedByteArray()
	data.resize(CHUNK_SIZE * CHUNK_SIZE * HEIGHT)
	var column_heights := PackedInt32Array()
	column_heights.resize(CHUNK_SIZE * CHUNK_SIZE)
	var column_biomes := PackedInt32Array()
	column_biomes.resize(CHUNK_SIZE * CHUNK_SIZE)
	var x_origin := chunk.x * CHUNK_SIZE
	var z_origin := chunk.y * CHUNK_SIZE
	for z in CHUNK_SIZE:
		for x in CHUNK_SIZE:
			var offset := z * CHUNK_SIZE + x
			var gx := x_origin + x
			var gz := z_origin + z
			column_heights[offset] = surface_at(gx,gz)
			column_biomes[offset] = biome_at(gx,gz)
	for y in HEIGHT:
		for z in CHUNK_SIZE:
			for x in CHUNK_SIZE:
				var offset := z * CHUNK_SIZE + x
				var index := y * CHUNK_SIZE * CHUNK_SIZE + offset
				var p := Vector3i(x_origin+x,y,z_origin+z)
				if edits.has(p):
					data[index] = int(edits[p])
					continue
				var h := column_heights[offset]
				if y > h:
					data[index] = Block.WATER if y <= WATER_LEVEL else Block.AIR
					continue
				var biome := column_biomes[offset]
				if y == h:
					match biome:
						Biome.DESERT: data[index] = Block.SAND
						Biome.FROZEN: data[index] = Block.SNOW
						Biome.MOUNTAIN: data[index] = Block.STONE
						Biome.VOLCANIC: data[index] = Block.DARK_STONE
						_: data[index] = Block.GRASS
					continue
				if y >= h - 3:
					data[index] = Block.SAND if biome == Biome.DESERT else Block.DIRT
					continue
				if y > 2 and caves.get_noise_3d(p.x,p.y,p.z) > 0.42:
					data[index] = Block.AIR
					continue
				var ore_value := ore.get_noise_3d(p.x,p.y,p.z)
				if y < 10 and ore_value > 0.55:
					data[index] = Block.GOLD
				elif y < 18 and ore_value > 0.45:
					data[index] = Block.SILVER
				elif ore_value > 0.35:
					data[index] = Block.COPPER
				else:
					data[index] = Block.DARK_STONE if y < 8 else Block.STONE
	return data

# Evaluate expensive column fields only once per horizontal coordinate.
func _generate_chunk_v2(chunk: Vector2i) -> PackedByteArray:
	var data := PackedByteArray()
	data.resize(CHUNK_SIZE*CHUNK_SIZE*HEIGHT)
	for z in CHUNK_SIZE:
		for x in CHUNK_SIZE:
			var gx := chunk.x*CHUNK_SIZE+x
			var gz := chunk.y*CHUNK_SIZE+z
			var column := _column_v2(gx,gz)
			for y in HEIGHT:
				var p := Vector3i(gx,y,gz)
				data[(y*CHUNK_SIZE+z)*CHUNK_SIZE+x] = int(edits[p]) if edits.has(p) else _block_v2(p,column)
	return data

## Prefer flat grassland or forest with solid ground and headroom.
func find_spawn() -> Vector3i:
	if generator_version >= GENERATOR_V2:
		# Fresh worlds have a flat, dry origin; edited worlds get a bounded
		# safe surface search rather than an unchecked underwater fallback.
		for radius in range(0,65,2):
			for z in range(-radius,radius+1,2):
				for x in range(-radius,radius+1,2):
					if maxi(absi(x),absi(z)) != radius: continue
					var h := surface_at(x,z)
					var p := Vector3i(x,h,z)
					if block_at(p) in [Block.AIR,Block.WATER] or block_at(p+Vector3i.UP) != Block.AIR or block_at(p+Vector3i.UP*2) != Block.AIR: continue
					if furniture_blocks(p+Vector3i.UP) or furniture_blocks(p+Vector3i.UP*2): continue
					return p
	for radius in range(0,65,4):
		for z in range(-radius,radius+1,4):
			for x in range(-radius,radius+1,4):
				if maxi(absi(x),absi(z)) != radius: continue
				var biome := biome_at(x,z)
				if biome != Biome.GRASSLAND and biome != Biome.FOREST: continue
				var y := surface_at(x,z)
				var p := Vector3i(x,y,z)
				if block_at(p) != Block.GRASS or block_at(p+Vector3i.UP) != Block.AIR or block_at(p+Vector3i.UP*2) != Block.AIR or furniture_blocks(p+Vector3i.UP) or furniture_blocks(p+Vector3i.UP*2): continue
				var flat := true
				for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
					if absi(surface_at(x+d.x,z+d.y)-y)>1: flat = false
				if flat: return p
	return Vector3i(8,surface_at(8,8),8)
