extends SceneTree
## UI layout and navigation regression, not gameplay changes.
const MobileScroll = preload("res://world/mobile_scroll.gd")
const MobileHud = preload("res://world/mobile_hud_panel.gd")
const WorldView = preload("res://world/world_view.gd")
const Management = preload("res://world/colony_management.gd")
const Profile = preload("res://world/colonist_profile.gd")
const Chat = preload("res://world/haven_chat_panel.gd")
const Resources = preload("res://colony/resource_types.gd")
const Colony = preload("res://colony/colony_simulation.gd")
const Frontier = preload("res://assets/ui/frontier/frontier_theme.gd")
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool,message: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)

func _run() -> void:
	root.size = Vector2i(960,540)
	# Exercise the actual dock helper twice on the same parent, as WorldView does.
	var view := WorldView.new()
	var hud := Control.new()
	root.add_child(hud)
	hud.size = Vector2(960,540)
	var theme := Frontier.make_theme()
	for id in Frontier.ICON_REGIONS:
		var tex := Frontier.icon(id)
		check(tex.atlas == Frontier.ICON_ATLAS and tex.get_width() == 128 and tex.get_height() == 128,"vector icon region "+id)
	check(Frontier.ICON_REGIONS.has("haven") and Frontier.ICON_REGIONS.has("mine") and Frontier.ICON_REGIONS.has("population"),"primary icon IDs present")
	check(theme.get_constant("icon_max_width","Button") == 32,"mobile icon display size")
	check(Frontier.COMPACT_ARROW.get_width() == 24 and Frontier.COMPACT_ARROW.get_height() == 24,"dropdown arrow uses compact native size")

	# Test the real feedback bindings without invoking gameplay commands.
	var tap := Button.new()
	tap.custom_minimum_size = Vector2(56,56)
	hud.add_child(tap)
	Frontier.decorate(tap,"mine")
	Frontier.Feedback.bind_button(tap)
	check(tap.button_down.get_connections().size() == 1,"tap feedback attaches once")
	var original_size := tap.size
	var original_color := tap.self_modulate
	tap.button_down.emit()
	check(tap.self_modulate != original_color,"touch down immediately darkens button")
	var down := tap.get_meta(Frontier.Feedback.TWEEN) as Tween
	tap.button_up.emit()
	check(not down.is_valid(),"release replaces press tween")
	var release := tap.get_meta(Frontier.Feedback.TWEEN) as Tween
	release.custom_step(0.25)
	check(tap.self_modulate.is_equal_approx(original_color),"release restores original color")
	check(tap.size == original_size and tap.scale == Vector2.ONE,"tap preserves touch geometry")
	tap.button_down.emit()
	tap.hide()
	check(tap.self_modulate.is_equal_approx(original_color) and not tap.has_meta(Frontier.Feedback.TWEEN),"hidden button cancels feedback")
	tap.show()
	tap.disabled = true
	tap.button_down.emit()
	check(not tap.has_meta(Frontier.Feedback.TWEEN),"disabled buttons do not animate")
	tap.free()
	var top := view._dock_hud_panel(hud,theme,false)
	var bottom := view._dock_hud_panel(hud,theme,true)
	check(hud.resized.get_connections().size() == 2,"both HUD docks own distinct resize callbacks")
	check(top.get_theme_stylebox("panel") is StyleBoxEmpty and bottom.get_theme_stylebox("panel") is StyleBoxEmpty,"HUD dock backgrounds are transparent")
	check(top.mouse_filter == Control.MOUSE_FILTER_IGNORE and bottom.mouse_filter == Control.MOUSE_FILTER_IGNORE,"empty HUD space passes world gestures")
	top.offset_left = 0
	bottom.offset_left = 0
	hud.size = Vector2(1000,540)
	await process_frame
	check(top.offset_left == 12 and bottom.offset_left == 12,"resize updates both dock margins")
	var navigation := MobileHud.new()
	navigation.theme = theme
	MobileHud.apply_theme(theme)
	hud.add_child(navigation)
	var compact := Button.new()
	compact.theme = theme
	Frontier.decorate(compact,"clock")
	MobileHud.compact_button(compact, Vector2(82,48))
	hud.add_child(compact)
	check(compact.custom_minimum_size == Vector2(82,48) and compact.get_theme_stylebox("normal").content_margin_top == 3.0,"compact dock keeps the 48px touch target with smaller padding")
	compact.free()
	var commands: Array[String] = []
	navigation.command_requested.connect(func(command: String): commands.append(command))
	navigation.open_page("Work",false)
	navigation.fit(Vector2(960,540),Vector4(12,12,12,12))
	await process_frame
	check(navigation.get_rect().end.x <= 948 and navigation.get_rect().end.y <= 528,"work panel fits the safe bounds")
	var mine_button: Button
	for child in navigation.find_children("*","Button",true,false):
		if child.text == "Mine": mine_button = child
	check(mine_button != null,"work page routes Mine directly")
	if mine_button != null: mine_button.pressed.emit()
	check(commands == ["mine_area"],"Mine opens the selection-first route")
	navigation.open_page("Build",false)
	for child in navigation.find_children("*","Button",true,false):
		if child.text in ["Place block on a face","Place area"]: child.pressed.emit()
	check(commands == ["mine_area","place_block","place_area"],"Build exposes separate face and area tools")
	navigation.open_page("Menu",false)
	check(not navigation.find_children("*","Button",true,false).any(func(button: Button): return button.text == "Debug sandbox"),"release navigation omits debug entry")
	navigation.open_page("Menu",true)
	check(navigation.find_children("*","Button",true,false).any(func(button: Button): return button.text == "Debug sandbox"),"debug navigation exposes sandbox")
	navigation.review("Mine","Four blocks selected")
	check(navigation.context.visible and navigation.detail.text == "Four blocks selected","review presents live selection details")
	navigation.close()
	check(not navigation.visible and navigation.page.is_empty(),"closing returns to the map")
	view.status = Label.new()
	hud.add_child(view.status)
	view.world.set_block(Vector3i(0,25,0),1)
	view._begin_hud_area("Mine")
	view._record_selection(Vector3i(0,25,0))
	check(view.selection_stage == 1 and view.area_intent.is_empty(),"first corner cannot queue work")
	view._record_selection(Vector3i(1,25,1))
	check(view.action_mode == "Select" and view.area_intent == "Mine" and view.selection_count() == 4,"second corner opens Mine review")
	view._begin_hud_area("Place")
	view._record_selection(Vector3i(0,25,0))
	view._record_selection(Vector3i(0,25,0))
	check(view.area_intent == "Place","Build opens placement review")
	view.select_action("Pan")
	check(view.selection_stage == 0 and view.preferred_area_intent.is_empty(),"return to map clears unsubmitted intent")
	await _test_touch_scroll()
	hud.free()
	view.free()
	var colony := Colony.new()
	colony.initialize(Vector3i(0,50,0))
	var menu := Management.new()
	menu.theme = Frontier.make_theme()
	root.add_child(menu)
	var seen := {}
	for group in Management.GROUPS:
		for index in group[1]:
			check(not seen.has(index),"section is not duplicated")
			seen[index] = true
	check(seen.size() == Management.SECTIONS.size(),"all management sections reachable")
	for index in Management.SECTIONS.size():
		menu.show_section(index)
		var expected := []
		for row in Management.PAGES[menu.section_name()]:
			if not str(row[3]).is_empty(): expected.append(row[0])
		var shown := []
		for card in menu.cards.get_children():
			if not card.has_meta("command") or str(card.get_meta("command")).is_empty(): continue
			shown.append(str(card.get_meta("action_title")))
			var button := card.get_node("CardBody/Action") as Button
			check(button.custom_minimum_size.y >= 56,"large action target")
			check(button.mouse_filter == Control.MOUSE_FILTER_PASS,"action permits scrolling")
		expected.sort()
		shown.sort()
		check(shown == expected,"all active actions visible in one scroll list")
		check(menu.cards.get_parent() == menu.action_scroll,"no pagination")
	var journal := Management.SECTIONS.size()-1
	menu.show_section(journal)
	menu.popup_centered(Vector2i(700,440))
	await process_frame
	check(menu.section_name() == "Quest Journal" and menu.tabs.current_tab == 1,"quest journal opens directly on mission progress")
	var journal_view := WorldView.new()
	journal_view.colony = colony
	journal_view.colony_management = menu
	colony.quests.record("chop",Resources.WOOD,3)
	menu.section_changed.connect(journal_view._refresh_management)
	menu.quest_filter.select(colony.quests.CATEGORIES.find("Daily"))
	menu.quest_filter.item_selected.emit(menu.quest_filter.selected)
	check(menu.summary.text.contains("Stone Supply") and not menu.summary.text.contains("First Timber"),"Daily filter shows only daily missions")
	menu.quest_filter.select(0)
	menu.quest_filter.item_selected.emit(0)
	check(menu.summary.text.contains("First Timber — Reward ready"),"quest progress reaches the journal")
	check(menu.summary.text.contains("Camp needs") and menu.summary.text.contains("claim First Timber"),"Journal shows the next promotion requirements")
	menu.command_requested.connect(journal_view._management_command)
	var journal_commands: Array[String] = []
	menu.command_requested.connect(func(command: String): journal_commands.append(command))
	var claim_card: Node
	var tracker_card: Node
	for card in menu.cards.get_children():
		if card.get_meta("command","") == "quest_claim": claim_card = card
		if card.get_meta("command","") == "quest_tracker": tracker_card = card
	check(claim_card != null and tracker_card != null,"journal has claim and tracker actions")
	journal_view.quest_tracker = Label.new()
	journal_view.add_child(journal_view.quest_tracker)
	colony.quests.changed.connect(journal_view._update_quest_tracker)
	journal_view._update_quest_tracker()
	check(journal_view.quest_tracker.visible and journal_view.quest_tracker.text == "First Timber · Reward ready","compact tracker defaults to one ready reward")
	colony.quests.record("transport",Resources.WOOD,2)
	if claim_card != null:
		(claim_card.get_node("CardBody/Action") as Button).pressed.emit()
		check(menu.visible and journal_commands.has("quest_claim"),"claim keeps the quest journal open for feedback")
		check(menu.summary.text.contains("First Timber reward claimed") and colony.logistics.inventory.get(Resources.PLANKS,0) == 2,"journal claim credits the reward and shows feedback")
		check(journal_view.quest_tracker.text == "First Haul · 2/3","after a claim the HUD features a mission in progress")
	if tracker_card != null:
		(tracker_card.get_node("CardBody/Action") as Button).pressed.emit()
		check(not journal_view.quest_tracker.visible,"tracker can be hidden")
	menu.hide()
	journal_view.free()
	check(ProjectSettings.get_setting("display/window/stretch/aspect") == "expand","expand aspect")
	menu.show_section(9)
	menu.popup_centered(Vector2i(700,440))
	await process_frame
	await process_frame
	check(menu.size.y <= root.size.y,"management fits landscape window")
	_capture("ui_management_actions")
	for dimensions in [Vector2i(1280,720),Vector2i(2400,1080),Vector2i(1600,720)]:
		root.size = dimensions
		await process_frame
		await process_frame
		check(menu.size.y <= root.size.y and menu.size.x <= root.size.x,"management fits %s" % str(dimensions))
		check(menu.action_scroll.get_v_scroll_bar().max_value > menu.action_scroll.get_v_scroll_bar().page,"production list scrolls %s" % str(dimensions))
		_capture("ui_management_%dx%d" % [dimensions.x,dimensions.y])
	root.size = Vector2i(960,540)
	await process_frame
	menu.tabs.current_tab = 1
	menu.set_live_summary("Workshop  |  2 queued batches\nFurnace  |  Waiting for fuel")
	await process_frame
	_capture("ui_management_data")
	menu.hide()
	var profile := Profile.new()
	profile.theme = Frontier.make_theme()
	root.add_child(profile)
	profile.bind_colony(colony,0)
	profile.popup_centered(Vector2i(550,440))
	await process_frame
	check(profile.profile_tabs.get_tab_count() == 5,"five profile pages")
	check(profile.role_selector.mouse_filter == Control.MOUSE_FILTER_PASS and profile.role_selector.action_mode == BaseButton.ACTION_MODE_BUTTON_RELEASE,"profile dropdown allows swipe without opening on finger down")
	check(profile.size.y <= root.size.y,"profile fits landscape window")
	for tab in 5:
		profile.profile_tabs.current_tab = tab
		await process_frame
		check(profile.name_label.is_visible_in_tree(),"fixed colonist header")
		_capture("ui_profile_%d" % tab)
	profile.hide()
	var chat := Chat.new()
	chat.theme = Frontier.make_theme()
	root.add_child(chat)
	chat.setup(colony)
	chat.popup_centered(Vector2i(460,360))
	await process_frame
	chat.entry.text = "Mag-ipon ng 100 wood"
	chat._preview()
	check(not chat.apply_button.disabled and colony.haven.state == "idle","preview remains non-mutating")
	_capture("ui_haven_chat")
	chat.hide()
	check(chat.apply_button.disabled,"closing clears pending confirmation")
	menu.queue_free()
	profile.queue_free()
	chat.queue_free()
	await process_frame
	print("UI layout failures: ",failures)
	quit(0 if failures == 0 else 1)

func _test_touch_scroll() -> void:
	var emulating := Input.emulate_touch_from_mouse
	Input.emulate_touch_from_mouse = true
	var scroller := MobileScroll.new()
	scroller.position = Vector2(16,16)
	scroller.size = Vector2(220,155)
	root.add_child(scroller)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(rows)
	var select := OptionButton.new()
	select.add_item("Option")
	select.custom_minimum_size.y = 64
	rows.add_child(select)
	var button := Button.new()
	button.text = "Action"
	button.custom_minimum_size.y = 64
	rows.add_child(button)
	var taps: Array[bool] = []
	button.pressed.connect(func(): taps.append(true))
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 210
	rows.add_child(spacer)
	MobileScroll.allow_swipe_from_rows(rows)
	await process_frame
	await process_frame
	var origin := select.get_global_rect().get_center()
	_touch_mouse_button(origin,true)
	check(not select.get_popup().visible,"finger down does not open the dropdown")
	var motion := InputEventMouseMotion.new()
	motion.device = InputEvent.DEVICE_ID_EMULATION
	motion.position = origin - Vector2(0,30)
	motion.relative = Vector2(0,-30)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion,true)
	_touch_mouse_button(motion.position,false)
	check(scroller.scroll_vertical > 0,"swipe from a dropdown scrolls the content")
	check(not select.get_popup().visible,"scroll drag cancels dropdown activation")
	scroller.scroll_vertical = 0
	await process_frame
	origin = select.get_global_rect().get_center()
	_touch_mouse_button(origin,true)
	_touch_mouse_button(origin,false)
	await process_frame
	check(select.get_popup().visible,"a normal tap still opens the dropdown")
	select.get_popup().hide()
	await process_frame
	origin = button.get_global_rect().get_center()
	_touch_mouse_button(origin,true)
	motion.position = origin - Vector2(0,36)
	motion.relative = Vector2(0,-36)
	root.push_input(motion,true)
	_touch_mouse_button(motion.position,false)
	check(scroller.scroll_vertical > 0 and taps.is_empty(),"swipe from a button scrolls without running its action")
	scroller.scroll_vertical = 0
	await process_frame
	origin = button.get_global_rect().get_center()
	_touch_mouse_button(origin,true)
	_touch_mouse_button(origin,false)
	check(taps.size() == 1,"button still runs once on a normal tap")
	scroller.free()
	Input.emulate_touch_from_mouse = emulating

func _touch_mouse_button(position: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.device = InputEvent.DEVICE_ID_EMULATION
	event.position = position
	event.global_position = position
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	root.push_input(event,true)

func _capture(name_text: String) -> void:
	if DisplayServer.get_name() == "headless": return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://visual_test_output"))
	var image := root.get_texture().get_image()
	if image != null and not image.is_empty(): image.save_png("res://visual_test_output/"+name_text+".png")
