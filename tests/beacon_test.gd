extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Beacon = preload("res://colony/colony_beacon.gd")
const Resources = preload("res://colony/resource_types.gd")
const Save = preload("res://world/world_save.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void: super(42)
	func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",label)

func _initialize() -> void:
	var world := FlatWorld.new()
	var site := Vector3i(3,50,0)
	world.set_block(site+Vector3i.DOWN,World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.logistics.terrain = world
	var beacon = colony.beacon
	check(not beacon.place(site),"no placement without materials")
	colony.logistics.inventory[Resources.DRESSED_STONE] = 4
	colony.logistics.inventory[Resources.COPPER_INGOT] = 2
	colony.logistics.stock_claims[99] = {"block":Resources.DRESSED_STONE,"count":2}
	check(not beacon.place(site),"cannot spend reserved stock")
	colony.logistics.stock_claims.erase(99)
	check(beacon.place(site),"place after available materials")
	check(not beacon.place(site),"duplicate placement blocked")
	check(int(colony.logistics.inventory[Resources.DRESSED_STONE]) == 0,"stone spent")
	check(beacon.work_multiplier(site) == 0.5,"boost at site")
	check(beacon.work_multiplier(site+Vector3i(8,0,0)) == 0.5,"boost at radius edge")
	check(beacon.work_multiplier(site+Vector3i(9,0,0)) == 1.0,"no boost outside radius")
	check(beacon.work_multiplier(site+Vector3i(0,9,0)) == 1.0,"no boost beyond vertical range")
	var saved: Dictionary = beacon.snapshot()
	var path := "user://beacon-save-test.json"
	check(Save.save(world,path,[],{},{},{},[],{},{},{},false,[],[],{},0,{},{},saved),"save succeeded")
	var copy := Beacon.new()
	copy.logistics = colony.logistics
	copy.restore(Save.restore_beacon(path))
	check(copy.position == site,"save restored site")
	check(copy.work_multiplier(site) == 0.5,"restored beacon active")
	DirAccess.remove_absolute(path)
	copy.restore({"position":["bad",50,0]})
	check(copy.position == null,"malformed site rejected")
	check(beacon.remove(),"removal succeeded")
	check(not beacon.remove(),"duplicate removal rejected")
	check(int(colony.logistics.inventory[Resources.DRESSED_STONE]) == 4,"stone refunded")
	check(int(colony.logistics.inventory[Resources.COPPER_INGOT]) == 2,"copper refunded")
	print("Haven Beacon: ","PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)
