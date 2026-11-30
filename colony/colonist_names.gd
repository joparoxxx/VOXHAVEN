extends RefCounted
## Original curated offline name pool. Edit this list to add future names.
const MAX_LENGTH := 24
const POOL := [
	"Alden", "Amara", "Anika", "Arlo", "Asha", "Aster", "Bastian", "Briar",
	"Cai", "Calla", "Cedar", "Cora", "Dahlia", "Dante", "Dara", "Dax",
	"Elara", "Elian", "Ember", "Enzo", "Esme", "Faye", "Felix", "Finn",
	"Flora", "Freya", "Gael", "Galen", "Hana", "Hazel", "Hugo", "Ilya",
	"Iris", "Isla", "Jace", "Jade", "Jasper", "Juno", "Kael", "Kai",
	"Kaya", "Kian", "Kira", "Lark", "Leo", "Lina", "Liora", "Luca",
	"Luna", "Maeve", "Mara", "Milo", "Mira", "Nara", "Nico", "Nila",
	"Nora", "Nova", "Oren", "Orin", "Pax", "Pia", "Quinn", "Raya",
	"Reed", "Remi", "Rin", "Riven", "Robin", "Rowan", "Sage", "Selah",
	"Sera", "Silas", "Skye", "Sol", "Tala", "Tarin", "Terra", "Theo",
	"Tobin", "Vale", "Vera", "Wren", "Yara", "Yuki", "Zane", "Zia",
	"Ari", "Belen", "Cielo", "Dalisay", "Hiraya", "Isagani", "Lakan", "Laya",
	"Liway", "Mayari", "Sinta", "Sinag", "Alon", "Bituin", "Danum", "Habagat",
	"Kidlat", "Luntian", "Sampaguita", "Silayan", "Amina", "Basil", "Cleo", "Dorian",
	"Eira", "Gio", "Idris", "Leif", "Mavis", "Niam", "Orla", "Rosa",
]

static func initial_names(seed_value: int, count: int) -> Array[String]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var available: Array = POOL.duplicate()
	var result: Array[String] = []
	for i in count:
		if available.is_empty():
			result.append("Colonist %d" % (i+1))
		else:
			var index := rng.randi_range(0,available.size()-1)
			result.append(str(available.pop_at(index)))
	return result

static func validated(value: String) -> String:
	var clean := value.strip_edges()
	if clean.is_empty() or clean.length() > MAX_LENGTH:
		return ""
	for i in clean.length():
		var code := clean.unicode_at(i)
		if code < 32 or (code >= 127 and code <= 159) or code == 8232 or code == 8233:
			return ""
	return clean

static func suggestion(excluded: Array[String]) -> String:
	var available: Array[String] = []
	for candidate in POOL:
		if not excluded.has(candidate):
			available.append(candidate)
	if available.is_empty():
		return ""
	return str(available.pick_random())
