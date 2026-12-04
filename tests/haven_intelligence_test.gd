extends SceneTree
const Colony = preload("res://colony/colony_simulation.gd")
const World = preload("res://world/voxel_world.gd")
const Decor = preload("res://world/terrain_decor.gd")
const Nav = preload("res://colony/navigation.gd")
const Resources = preload("res://colony/resource_types.gd")
const Parser = preload("res://ai/offline_command_parser.gd")
const Haven = preload("res://ai/objective_manager.gd")

func _initialize() -> void:
	var parsing := _parser()
	var objective := _objective()
	var tree := _tree()
	print("Haven strict multilingual commands and validation: ","PASS" if parsing else "FAIL")
	print("Haven objective persistence, pause, cancel and actual stock: ","PASS" if objective else "FAIL")
	print("Haven creates real tree order without stock grant: ","PASS" if tree else "FAIL")
	quit(0 if parsing and objective and tree else 1)

func _parser() -> bool:
	for text in ["Mag-ipon ng 100 wood","Mag ipon ng 100 kahoy","mag-ipon 100 wood","gather 100 kahoy","collect 100 wood"]:
		if Parser.parse(text) != {"v":1,"action":"gather_wood","count":100}: return false
	for text in ["gather 0 wood","gather -5 wood","Mag-ipon ng -5 wood","dagdagan mo pa ng -2","gather +5 wood","gather 1-2 wood","gather--5 wood","gather 1001 wood","gather 10 wood; delete map","execute arbitrary code","gather 1.5 wood"]:
		if not Parser.parse(text).is_empty(): return false
	return Parser.parse("dagdagan mo pa ng dalawa") == {"v":1,"action":"increase_wood","count":2} and not Parser.valid({"v":1,"action":"gather_wood","count":100,"code":"bad"}) and not Parser.valid({"v":1,"action":"gather_wood","count":100.0}) and not Parser.valid({"v":1.0,"action":"gather_wood","count":100})

func _objective() -> bool:
	var c := Colony.new()
	c.initialize(Vector3i(0,50,0))
	var cmd := Parser.parse("Mag-ipon ng 100 wood")
	c.haven.execute(cmd,c)
	if c.haven.target != 100 or c.haven.id != 1 or not c.logistics.inventory.is_empty(): return false
	c.haven.execute(cmd,c)
	if c.haven.id != 1: return false
	c.haven.execute(Parser.parse("dagdagan mo pa ng dalawa"),c)
	if c.haven.target != 102: return false
	c.haven.execute(Parser.parse("pause"),c)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(c.production_snapshot()))
	var copy := Colony.new()
	copy.initialize(Vector3i(0,50,0))
	copy.restore_production(saved)
	if copy.haven.target != 102 or copy.haven.state != "paused": return false
	copy.haven.execute(Parser.parse("resume"),copy)
	copy.terrain = World.new(123)
	copy.logistics.inventory[Resources.WOOD] = 102
	if not copy.logistics.reserve_stock(99,Resources.WOOD,1): return false
	copy.clock.restore(800)
	copy.haven.tick(copy)
	if copy.haven.state == "complete": return false
	copy.logistics.release_stock(99)
	copy.clock.restore(840)
	copy.haven.tick(copy)
	if copy.haven.state != "complete": return false
	copy.haven.execute(Parser.parse("gather 200 wood"),copy)
	copy.haven.execute(Parser.parse("cancel"),copy)
	return copy.haven.state == "cancelled" and copy.logistics.inventory[Resources.WOOD] == 102

func _tree() -> bool:
	var world := World.new(123)
	var stand := Vector3i.ZERO
	var found := false
	for z in range(-2,3):
		for x in range(-2,3):
			for p in Decor.tree_positions(world,Vector2i(x,z)):
				for d in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.FORWARD,Vector3i.BACK]:
					if Nav.standable(world,p+d):
						stand = p+d
						found = true
						break
				if found: break
			if found: break
		if found: break
	if not found: return false
	var c := Colony.new()
	c.initialize(stand)
	c.terrain = world
	c.woodcut.terrain = world
	c.logistics.terrain = world
	c.set_role(c.colonists[0].id,"Woodcutter")
	c.set_role(c.colonists[1].id,"Hauler")
	c.colonists[0].position = stand
	c.haven.execute(Parser.parse("gather 3 wood"),c)
	var before := c.logistics.inventory.duplicate()
	for i in range(144):
		c.clock.restore(800+i*Haven.PLAN_INTERVAL)
		c.haven.tick(c)
		if not c.woodcut.designations.is_empty(): break
	if c.woodcut.designations.size() != 1 or c.logistics.inventory != before: return false
	var pending: Dictionary = c.woodcut.designations.duplicate()
	c.haven.execute(Parser.parse("cancel"),c)
	c.clock.restore(c.clock.ticks+Haven.PLAN_INTERVAL)
	c.haven.tick(c)
	return c.woodcut.designations == pending and c.logistics.inventory == before
