extends RefCounted
## Presentation-only CL1 catalog. No simulation or save data changes.
const Tools = preload("res://colony/tool_registry.gd")
const DIR := "res://assets/block_library/characters/models/"
const IDS := ["male_colonist", "female_colonist", "miner__muscular__pickaxe", "lumberjack__bulky__axe", "hauler__short__crate", "male_colonist_pickaxe", "male_colonist_axe", "male_colonist_crate", "female_colonist_pickaxe", "female_colonist_axe", "female_colonist_crate"]
const CLIPS := ["Idle", "Walk", "Punch", "Walk_Hold", "Idle_Hold"]
const SOCKETS := ["socket_hand_l", "socket_hand_r", "socket_back", "socket_head"]
# Measured nominal speeds of approved in-place cycles, at scale 1.0.
const STANDARD_STRIDE_SPEED := 1.881674098921381
const BULKY_STRIDE_SPEED := 1.8064071100408565
const SHORT_STRIDE_SPEED := 1.5617893961791518
static var _scenes: Dictionary = {}

static func is_mining(activity: String) -> bool:
	return activity == "Mining" or activity == "Digging"

static func model_id(role: String, identifier: int, activity: String) -> String:
	match role:
		"Miner": return "miner__muscular__pickaxe"
		"Woodcutter": return "lumberjack__bulky__axe"
		"Hauler": return "hauler__short__crate"
	# Generalists can do any job. Keep hair/body/outfit identical between variants.
	var base := "male_colonist" if posmod(identifier - 1, 2) == 0 else "female_colonist"
	if is_mining(activity): return base + "_pickaxe"
	if activity == "Chopping": return base + "_axe"
	if activity == "Carrying resources": return base + "_crate"
	return base

# An explicit selection overrides the role's baked tool, without changing
# dedicated bodies for empty hands or a matching tool. Cargo takes priority.
static func equipped_model_id(role: String, identifier: int, activity: String, tool: int) -> String:
	if role == "Hauler" and activity == "Carrying resources": return model_id(role,identifier,activity)
	if tool == Tools.AUTO:
		if role == "Builder":
			return "male_colonist" if posmod(identifier-1,2) == 0 else "female_colonist"
		return model_id(role,identifier,activity)
	var base := "male_colonist" if posmod(identifier-1,2) == 0 else "female_colonist"
	if Tools.base_tool(tool) == Tools.PICKAXE:
		return "miner__muscular__pickaxe" if role == "Miner" else base+"_pickaxe"
	if Tools.base_tool(tool) == Tools.AXE:
		return "lumberjack__bulky__axe" if role == "Woodcutter" else base+"_axe"
	if role in ["Miner","Woodcutter","Hauler"]: return model_id(role,identifier,"Idle")
	return base

static func nominal_speed(id: String) -> float:
	match id:
		"lumberjack__bulky__axe": return BULKY_STRIDE_SPEED
		"hauler__short__crate": return SHORT_STRIDE_SPEED
	return STANDARD_STRIDE_SPEED

static func scene_for(id: String) -> PackedScene:
	if not IDS.has(id): return null
	if _scenes.has(id): return _scenes[id] as PackedScene
	var path := DIR + id + ".glb"
	if not ResourceLoader.exists(path, "PackedScene"): return null
	var scene := load(path) as PackedScene
	if scene != null: _scenes[id] = scene
	return scene

static func clip_key(player: AnimationPlayer, wanted: String) -> StringName:
	for key in player.get_animation_list():
		if String(key).get_file().to_lower() == wanted.to_lower(): return StringName(key)
	return &""

static func has_all_clips(model: Node3D) -> bool:
	var found: Dictionary = {}
	for node in model.find_children("*", "AnimationPlayer", true, false):
		var player := node as AnimationPlayer
		for clip in CLIPS:
			if clip_key(player, clip) != &"": found[clip] = true
	return found.size() == CLIPS.size()
