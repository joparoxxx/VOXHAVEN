extends SceneTree
const World = preload("res://world/voxel_world.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Resources = preload("res://colony/resource_types.gd")

class FlatWorld extends "res://world/voxel_world.gd":
	func _init() -> void:
		super(1)
	func surface_at(_x: int, _z: int) -> int:
		return 49
	func block_at(p: Vector3i) -> int:
		return int(edits.get(p, Block.AIR))

var failures := 0
func _initialize() -> void:
	var world := FlatWorld.new()
	world.set_block(Vector3i(0,49,0),World.Block.STONE)
	world.set_block(Vector3i(1,49,0),World.Block.STONE)
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	colony.terrain = world
	colony.mining.terrain = world
	colony.logistics.terrain = world
	var target := Vector3i(1,49,0)
	colony.mining.drops[target] = {"block":World.Block.GOLD,"count":2}
	colony.mining.designate(target)
	# Isolate the one-worker conservation fixture; initialize spawns all three
	# at the same cell until WorldView assigns distinct positions.
	colony.colonists[1].health = 0.0
	colony.colonists[2].health = 0.0
	var miner = colony.colonists[0]
	_check(colony.mining.reserve(miner),"mining job reserved")
	_check(colony.mining.complete(miner),"mine succeeds with another item at drop cell")
	_check(_drop_total(colony,World.Block.GOLD) == 2 and _drop_total(colony,World.Block.STONE) == 1,"mining preserves both item types")
	var position := Vector3i(0,50,0)
	colony.mining.drops[position] = {"block":World.Block.GOLD,"count":3}
	colony.logistics.carried[miner.id] = {"block":Resources.WOOD,"count":4}
	colony.logistics.release(miner.id,position)
	_check(_drop_total(colony,World.Block.GOLD) == 5 and _drop_total(colony,Resources.WOOD) == 4,"carrier release keeps mixed drops on ground")
	_check(colony.logistics.stored_units() == 0,"carrier release does not teleport drops into storage")
	colony.mining.drops.clear()
	for i in range(512):
		colony.mining.drops[Vector3i(i,48,10)] = {"block":World.Block.GOLD,"count":1}
	colony.logistics.carried[miner.id] = {"block":Resources.WOOD,"count":4}
	colony.logistics.release(miner.id,Vector3i(0,48,10))
	_check(colony.logistics.carried.has(miner.id) and _drop_total(colony,World.Block.GOLD) == 512,"full drop registry retains carried item")
	var snapshot := colony.logistics.snapshot()
	var restored := Colony.new()
	restored.initialize(Vector3i(0,50,0))
	restored.logistics.restore(snapshot)
	_check(_drop_total(restored,World.Block.GOLD) == 512 and int(restored.logistics.inventory.get(Resources.WOOD,0)) == 4,"full-registry save preserves carried resources")
	world.set_block(target,World.Block.STONE)
	colony.mining.designate(target)
	_check(colony.mining.reserve(miner),"mining job reserved while drops full")
	_check(not colony.mining.complete(miner) and world.block_at(target) == World.Block.STONE,"full registry does not destroy a block")
	_ledger_test()
	print("Resource conservation: ","PASS" if failures == 0 else "FAIL")
	quit(0 if failures == 0 else 1)

func _drop_total(colony: Colony, item: int) -> int:
	var result := 0
	for entry in colony.mining.drops.values():
		if int(entry["block"]) == item:
			result += int(entry["count"])
	return result

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _ledger_test() -> void:
	var c := Colony.new()
	c.initialize(Vector3i(0,50,0))
	var l = c.logistics
	l.inventory[Resources.WOOD] = 10
	l.satellites[1] = {"inventory":{Resources.WOOD:5}}
	l.stock_claims[1] = {"block":Resources.WOOD,"count":2}
	l.blueprint_source_claims[2] = {"site":1,"block":Resources.WOOD,"count":2}
	l.carried[3] = {"block":Resources.WOOD,"count":4}
	c.mining.drops[Vector3i(1,50,1)] = {"block":Resources.WOOD,"count":3}
	var target := Vector3i(2,50,2)
	c.builder.delivered_wood[target] = c.builder.WOOD_COST
	c.builder.delivered_material[target] = Resources.PLANKS
	c.craft.buffered = 1
	c.furnace.in_transit = true
	c.furnace.fuel_paid = true
	var before: Dictionary = l.inventory.duplicate()
	var rows := c.inventory_ledger()
	var wood: Dictionary = rows[Resources.WOOD]
	_check(wood["main"] == 10 and wood["satellite"] == 5 and wood["reserved"] == 4 and wood["available_main"] == 8,"Ledger separates main/satellite stock and claims")
	_check(wood["ground"] == 3 and wood["cargo"] == 4 and wood["production"] == 2 and wood["total"] == 24,"Ledger counts cargo, drops and escrow once")
	_check(rows[Resources.PLANKS]["build"] == 4 and rows[World.Block.COPPER]["production"] == 1,"Ledger reports typed build and furnace transit")
	_check(l.inventory == before and c.inventory_ledger() == rows,"Ledger is a read-only snapshot")
