extends RefCounted
## Original unified rustic voxel terrain atlas. All pixels generated once on
## the main thread. No external art or changes to persisted block IDs.
const World = preload("res://world/voxel_world.gd")
const GRID := 16
const PALETTES := {
	1:["648f3c","719b43","83aa50","557e35","90b45a"],
	2:["78543a","866344","916c4b","69482f","a17a54"],
	3:["777d7a","858b86","969993","686f6b","a5a8a0"],
	4:["c6ad75","d0b882","ddc795","b79c65","e3cda0"],
	5:["d7dfdb","e5ebe5","f1f1e9","bacbcd","edf0ee"],
	6:["44474a","505354","5b5e5d","393c40","686967"],
	7:["777b73","858980","92968b","656c65","9da197"],
	8:["777b79","858b87","969d98","656b6a","a3aaa5"],
	9:["77776a","868678","999886","69695e","a4a18e"],
	10:["477f91","528f9c","609ba5","396e83","72a9b0"],
	11:["946b43","a67d51","b58c5c","795434","c29867"],
	12:["757a76","858983","92958d","656b66","a0a39b"],
	13:["737b79","808984","929a90","626c69","a2a99e"],
	14:["45434b","55515b","635c6a","383740","71667b"]
}
const MINERALS := {
	7:["9b6844","b77e51","d19a64","76543c"],
	8:["9baeb1","bdccca","dbe2db","788d92"],
	9:["b58b37","d6aa4c","e9c36a","8c6a2e"],
	12:["967a65","b2947d","c5ac94","776456"],
	13:["478d94","72bfc0","a8e1d5","376a75"],
	14:["776097","9d80bd","c2a5da","5c4a78"]
}

static func hash_cell(x: int,y: int,seed: int) -> int:
	var h: int = ((x*73856093) ^ (y*19349663) ^ (seed*83492791)) & 0x7fffffff
	return ((h ^ (h >> 13))*1274126177) & 0x7fffffff

static func color_at(block: int,face: int,variant: int,x: int,y: int) -> Color:
	var seed := block*47+face*19+variant*101
	var source := block
	# y=0 is upper edge of the side face. Grass wraps into brown earth
	# in uneven steps, but never paints the whole side green.
	if block == World.Block.GRASS:
		var band := 4 + hash_cell(x/2,0,seed)%3
		if face == 2 or (face == 1 and y >= band): source = World.Block.DIRT
	var palette: Array = PALETTES[source]
	var cluster := hash_cell(x/2,y/2,seed)%100
	var fine := hash_cell(x,y,seed+17)%100
	var shade := 0
	if cluster < 20: shade = 1
	elif cluster < 33: shade = 3
	elif cluster < 42: shade = 2
	elif fine < 8: shade = 4
	elif fine > 93: shade = 3
	var col := Color(palette[shade])
	if source == World.Block.GRASS and face == 1:
		col = col.darkened(0.10)
	if source == World.Block.OAK_PLANK:
		# Four broad plank courses and sparse stepped end joints.
		var seam := y%4 == 0 or (x == (4+int(y/4)*5)%16 and y%4 != 0)
		if seam: col = Color("62462e")
		elif y%4 == 1: col = Color("b18a59")
		else: col = Color(palette[0 if hash_cell(x/4,y,seed)%3 != 0 else 1])
	elif MINERALS.has(source):
		# Distinct clustered ore inclusions, with a darker rim and a lit face.
		for i in range(5):
			var ox := 2+hash_cell(i,4,seed)%12
			var oy := 2+hash_cell(i,9,seed)%12
			var dx := x-ox
			var dy := y-oy
			if abs(dx) <= 1 and abs(dy) <= 1 and not (abs(dx) == 1 and abs(dy) == 1):
				var ore: Array = MINERALS[source]
				col = Color(ore[2 if dy < 0 else (3 if dy > 0 else 1)])
	return col

static func paint_tile(image: Image,tile: int,block: int,face: int,variant: int) -> void:
	var origin := Vector2i((tile%12)*40,int(tile/12)*40)
	for y in range(40):
		for x in range(40):
			# 32px face + 4px edge-extruded gutter. Sharp 2px voxel cells.
			var px := clampi(x-4,0,31)/2
			var py := clampi(y-4,0,31)/2
			image.set_pixelv(origin+Vector2i(x,y),color_at(block,face,variant,px,py))
