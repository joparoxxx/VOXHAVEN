extends SceneTree
const CL1 = preload("res://colony/cl1_visual_library.gd")
const Rustic = preload("res://colony/rustic_colonist_visual.gd")
const View = preload("res://colony/colonist_view.gd")
const State = preload("res://colony/colonist_state.gd")
const Tools = preload("res://colony/tool_registry.gd")
var failures: Array[String] = []

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)
		push_error(message)

func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	for id in CL1.IDS:
		var scene := CL1.scene_for(id)
		check(scene != null, id + ": import")
		if scene == null: continue
		var m := scene.instantiate() as Node3D
		check(m != null, id + ": Node3D")
		if m == null: continue
		root.add_child(m)
		check(CL1.has_all_clips(m), id + ": five clips")
		for socket in CL1.SOCKETS:
			check(m.find_child(socket, true, false) is Node3D, id + ": " + socket)
		var meshes := m.find_children("*", "MeshInstance3D", true, false)
		check(meshes.size() >= 6 and meshes.size() <= 9, id + ": mesh instances")
		for node in meshes:
			var mesh := node as MeshInstance3D
			check(mesh.mesh != null, id + ": mesh data")
			if mesh.mesh == null: continue
			for surface in range(mesh.mesh.get_surface_count()):
				var material := mesh.get_active_material(surface) as StandardMaterial3D
				check(material != null and material.albedo_texture != null, id + ": texture")
		for node in m.find_children("*", "AnimationPlayer", true, false):
			var player := node as AnimationPlayer
			for clip in CL1.CLIPS:
				var key := CL1.clip_key(player, clip)
				if key == &"": continue
				var animation := player.get_animation(key)
				check(animation.length > 0.0 and animation.get_track_count() > 0, id + ": " + clip)
				animation.loop_mode = Animation.LOOP_LINEAR
				player.play(key)
				player.advance(0.0)
				player.advance(animation.length * 0.5)
				player.advance(animation.length)
				check(player.is_playing(), id + ": loop " + clip)
		m.free()
	# Test the actual view, not only the imported scenes.
	for role in ["Miner", "Woodcutter", "Hauler", "Generalist"]:
		var c := State.new(1, "CL1 test", Vector3i.ZERO)
		c.job_role = role
		var view := View.new()
		root.add_child(view)
		view.setup(c)
		check(view.using_cl1, role + ": no legacy fallback")
		check(view.model.find_child("Workwear",true,false) != null,role + ": dressed in runtime view")
		check(view.model.scale.is_equal_approx(Vector3.ONE), role + ": scale")
		var active_id := view.active_model_id
		c.position = Vector3i(1,0,0)
		c.activity = "Walking"
		view.sync_state(c, 0.1, 0.1)
		check(absf(view.position.x-0.9) < 0.001, role + ": unchanged movement")
		check(view.active_model_id == active_id, role + ": stable model during movement")
		for player in view.animation_players:
			if CL1.clip_key(player, "Walk") != &"":
				check(absf(player.speed_scale-4.0/CL1.nominal_speed(active_id)) < 0.01, role + ": gait speed")
		if role == "Hauler":
			check(view.equipment != null and not view.equipment.visible, "Hauler: empty hands")
			c.activity = "Carrying resources"
			view.sync_state(c, 0.1)
			check(view.equipment != null and view.equipment.visible, "Hauler: crate visible")
		if role == "Generalist":
			for activity in ["Mining", "Chopping", "Carrying resources", "Idle"]:
				c.activity = activity
				view.sync_state(c, 0.1)
				check(view.using_cl1 and view.active_model_id == CL1.model_id(role, c.id, activity), "Generalist: " + activity)
		view.free()
	var shared_costumes := {}
	for id in CL1.IDS:
		var model := CL1.scene_for(id).instantiate() as Node3D
		View.CL1_COSTUME.fit(model,id)
		var torso := model.find_child("body",true,false).get_node_or_null("Workwear") as MeshInstance3D
		var head := model.find_child("head",true,false).get_node_or_null("FaceDetails") as MeshInstance3D
		check(torso != null and head != null,id + ": costume follows both animated joints")
		if torso != null and head != null:
			check(torso.mesh.get_surface_count() == 1 and head.mesh.get_surface_count() == 1,id + ": batched detail geometry")
			shared_costumes[torso.mesh] = true
		model.free()
	check(shared_costumes.size() == 5,"Equipment variants reuse the five body styles")
	check_rustic_variants()
	check_hair_geometry()
	check_equipped_tools()
	print("CL1 Godot import and view integration: ", "PASS" if failures.is_empty() else "FAIL")
	quit(0 if failures.is_empty() else 1)

func check_rustic_variants() -> void:
	var variants := {}
	for i in range(1,25):
		var p := Rustic.identity(i)
		variants[p["variant"]] = true
		check(p == Rustic.identity(i),"Stable appearance for ID %d" % i)
	check(variants.size() == 24,"24 deterministic character appearances")
	check(Rustic.identity(1) != Rustic.identity(2),"Adjacent colonists differ")
	for role in ["Miner","Woodcutter","Builder","Hauler","Farmer","Generalist"]:
		var c := State.new(7,"Rustic test",Vector3i.ZERO)
		c.job_role = role
		var view := View.new()
		root.add_child(view)
		view.setup(c)
		check(view.using_cl1 and CL1.has_all_clips(view.model),role+": original rig and animations")
		var triangles := 0
		for part in Rustic.PARTS:
			var source := view.model.find_child("batch_"+part,true,false) as MeshInstance3D
			var name_text: String = {"body":"Workwear","head":"FaceDetails"}.get(part,"Rustic_"+part)
			var replacement := view.model.find_child(name_text,true,false) as MeshInstance3D
			check(source != null and not source.visible and replacement != null,role+": replaces visual batch "+part)
			if replacement != null and replacement.mesh != null:
				check(replacement.mesh.get_surface_count() == 1,role+": one material surface per animated joint")
				triangles += int(replacement.mesh.surface_get_array_index_len(0)/3)
		check(triangles >= 500 and triangles <= Rustic.BODY_TRIANGLE_CAP,role+": detailed body triangle budget (%d)" % triangles)
		var face := view.model.find_child("FaceDetails",true,false) as MeshInstance3D
		if face != null:
			var before := face.mesh
			Rustic.apply(view.model,view.active_model_id,c.id,role)
			check(face.mesh == before,role+": appearance mesh reused")
		view.free()

func check_hair_geometry() -> void:
	var signatures := {}
	for style in range(6):
		var cells := Rustic.hair_cells(style)
		check(not cells.is_empty(),"hair silhouette %d nonempty" % style)
		signatures[str(cells.keys())] = true
		# Verify the complete hair mass is connected and stays inside the head envelope.
		var pending: Array = [cells.keys()[0]]
		var seen := {pending[0]:true}
		while not pending.is_empty():
			var p: Vector3i = pending.pop_back()
			check(p.x >= 0 and p.y >= 0 and p.z >= 0 and p.x < Rustic.HAIR_GRID and p.y < Rustic.HAIR_GRID and p.z < Rustic.HAIR_GRID,"hair cell inside envelope")
			for direction in [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.UP,Vector3i.DOWN,Vector3i.FORWARD,Vector3i.BACK]:
				var neighbor: Vector3i = p+direction
				if cells.has(neighbor) and not seen.has(neighbor):
					seen[neighbor] = true
					pending.append(neighbor)
		check(seen.size() == cells.size(),"hair silhouette %d is connected" % style)
		var crown := Vector3i(8,15,8)
		check(cells.has(crown) == (style != 4),"shaved variant has bare crown")
	check(signatures.size() == 6,"six distinct hair silhouettes")
	# Render every identity through its real imported body to verify the cap,
	# including the longer silver beard and different male/female bounds.
	for i in range(1,25):
		var c := State.new(i,"Hair test",Vector3i.ZERO)
		c.job_role = "Generalist"
		var view := View.new()
		root.add_child(view)
		view.setup(c)
		var triangles := 0
		for part in Rustic.PARTS:
			var name_text: String = {"body":"Workwear","head":"FaceDetails"}.get(part,"Rustic_"+part)
			var replacement := view.model.find_child(name_text,true,false) as MeshInstance3D
			if replacement != null and replacement.mesh != null:
				triangles += int(replacement.mesh.surface_get_array_index_len(0)/3)
		check(triangles > 0 and triangles <= Rustic.BODY_TRIANGLE_CAP,"hair variant %d within body budget (%d)" % [i,triangles])
		view.free()

func check_equipped_tools() -> void:
	var c := State.new(1,"Equipment view test",Vector3i.ZERO)
	c.job_role = "Miner"
	var view := View.new()
	root.add_child(view)
	view.setup(c)
	var original := view.model
	c.tool_id = Tools.HANDS
	view.sync_state(c,0.1)
	check(view.model == original and view.equipment != null and not view.equipment.visible,"Miner empty hands hides baked tool without replacing body")
	c.tool_id = Tools.PICKAXE
	view.sync_state(c,0.1)
	check(view.model == original and view.equipment != null and view.equipment.visible,"Miner pickaxe restores baked tool")
	c.tool_id = Tools.AXE
	view.sync_state(c,0.1)
	check(view.using_cl1 and view.active_model_id == "male_colonist_axe" and view.equipment != null and view.equipment.visible,"Explicit axe uses existing approved variant")
	c.job_role = "Builder"
	c.tool_id = Tools.AUTO
	c.activity = "Building"
	view.sync_state(c,0.1)
	check(view.using_cl1 and view.active_model_id == "male_colonist" and view.attached_mallet != null,"Builder uses existing mallet scene")
	if view.attached_mallet != null:
		check(view.attached_mallet.get_parent().name == "socket_hand_r" and view.attached_mallet.scale.is_equal_approx(Vector3.ONE*View.MALLET_SCALE),"Mallet on scaled animated socket")
		var mallet := view.attached_mallet
		view.sync_state(c,0.1)
		check(view.attached_mallet == mallet,"No per-frame mallet instantiation")
		c.tool_id = Tools.HANDS
		view.sync_state(c,0.1)
		check(view.attached_mallet == mallet and not mallet.visible,"Empty hands hides attached mallet")
	c.job_role = "Hauler"
	c.tool_id = Tools.AXE
	c.activity = "Carrying resources"
	view.sync_state(c,0.1)
	check(view.active_model_id == "hauler__short__crate" and view.equipment != null and view.equipment.visible,"Cargo overrides tool while carrying")
	view.free()
