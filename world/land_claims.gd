extends RefCounted
## Offline territory metadata, independent from terrain and work orders.
const LIMIT := 64
const COORD_LIMIT := 100000
signal expanded(new_chunks: int)
var owned: Dictionary = {}

func valid_key(key: Vector2i) -> bool:
	return absi(key.x) <= COORD_LIMIT and absi(key.y) <= COORD_LIMIT

func set_claims(keys: Array[Vector2i], claimed: bool) -> bool:
	var next := owned.duplicate()
	for key in keys:
		if not valid_key(key): return false
		if claimed: next[key] = true
		else: next.erase(key)
	if next.size() > LIMIT: return false
	var added := next.size()-owned.size()
	owned = next
	if added > 0: expanded.emit(added)
	return true

func contains(key: Vector2i) -> bool:
	return owned.has(key)

func snapshot() -> Array:
	var rows: Array = []
	for key in owned:
		rows.append([key.x,key.y])
	return rows

func restore(raw: Variant) -> bool:
	if not raw is Array or raw.size() > LIMIT: return false
	var keys: Array[Vector2i] = []
	for row in raw:
		if not row is Array or row.size() != 2: return false
		for value in row:
			if not (value is int or value is float) or not is_finite(float(value)) or floor(float(value)) != float(value) or absf(float(value)) > COORD_LIMIT: return false
		var key := Vector2i(int(row[0]),int(row[1]))
		if key not in keys: keys.append(key)
	owned.clear()
	for key in keys: owned[key] = true
	return true
