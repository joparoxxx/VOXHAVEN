extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Beacon = preload("res://colony/colony_beacon.gd")
const Resources = preload("res://colony/resource_types.gd")
const Save = preload("res://world/world_save.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void: super(42)
	func block_at(p: Vector3i) -> int: return int(edits.get(p,Block.AIR))

func _initialize() -> void:
	var world := FlatWorld.new()
	var site := Vector3i(3,50,0)
	world.set_block(site+Vector3i.DOWN,World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.logistics.terrain = world
	var beacon = colony.beacon
	var ok := not beacon.place(site)
	colony.logistics.inventory[Resources.DRESSED_STONE] = 4
	colony.logistics.inventory[Resources.COPPER_INGOT] = 2
	colony.logistics.stock_claims[99] = {"block":Resources.DRESSED_STONE,"count":2}
	ok = ok and not beacon.place(site)
	colony.logistics.stock_claims.erase(99)
	ok = ok and beacon.place(site) and not beacon.place(site)
	ok = ok and int(colony.logistics.inventory[Resources.DRESSED_STONE]) == 0
	ok = ok and beacon.work_multiplier(site) == 0.5
	ok = ok and beacon.work_multiplier(site+Vector3i(8,0,0)) == 0.5
	ok = ok and beacon.work_multiplier(site+Vector3i(9,0,0)) == 1.0
	ok = ok and beacon.work_multiplier(site+Vector3i(0,9,0)) == 1.0
	var saved: Dictionary = beacon.snapshot()
	var path := "user://beacon-save-test.json"
	ok = ok and Save.save(world,path,[],{},{},{},[],{},{},{},false,[],[],{},0,{},{},saved)
	ok = ok and Save.restore_beacon(path) == saved
	DirAccess.remove_absolute(path)
	var copy := Beacon.new()
	copy.logistics = colony.logistics
	copy.restore(saved)
	ok = ok and copy.position == site and copy.work_multiplier(site) == 0.5
	copy.restore({"position":["bad",50,0]})
	ok = ok and copy.position == null
	ok = ok and beacon.remove() and not beacon.remove()
	ok = ok and int(colony.logistics.inventory[Resources.DRESSED_STONE]) == 4
	ok = ok and int(colony.logistics.inventory[Resources.COPPER_INGOT]) == 2
	print("Haven Beacon: ","PASS" if ok else "FAIL")
	quit(0 if ok else 1)
