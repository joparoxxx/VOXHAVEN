extends RefCounted
## Presentation-only tap response. Animate color rather than geometry so a
## scrolling list, hit rectangle and minimum touch target never move.
const BOUND := &"frontier_feedback_bound"
const BASE := &"frontier_feedback_base"
const TWEEN := &"frontier_feedback_tween"
const TAB_TWEEN := &"frontier_tab_tween"
const PRESS_TINT := Color(0.76,0.81,0.70,1.0)
const RELEASE_TINT := Color(1.12,1.08,0.97,1.0)

static func bind_button(button: BaseButton) -> void:
	if button.has_meta(BOUND): return
	button.set_meta(BOUND,true)
	button.set_meta(BASE,button.self_modulate)
	button.button_down.connect(func(): _press(button))
	button.button_up.connect(func(): _release(button))
	button.visibility_changed.connect(func():
		if not button.is_visible_in_tree(): _reset(button))

static func bind_tree(node: Node) -> void:
	if node is BaseButton:
		bind_button(node as BaseButton)
	if node is TabContainer:
		bind_tabs(node as TabContainer)
	for child in node.get_children(true):
		bind_tree(child)

static func _stop(node: Node,key: StringName) -> void:
	if not node.has_meta(key): return
	var previous := node.get_meta(key) as Tween
	if previous != null and previous.is_valid(): previous.kill()
	node.remove_meta(key)

static func _reset(button: BaseButton) -> void:
	_stop(button,TWEEN)
	var original: Color = button.get_meta(BASE)
	button.self_modulate = original

static func _begin(button: BaseButton) -> Tween:
	_stop(button,TWEEN)
	var tween := button.create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	button.set_meta(TWEEN,tween)
	return tween

static func _press(button: BaseButton) -> void:
	if button.disabled or not button.is_inside_tree() or not button.is_visible_in_tree(): return
	var original: Color = button.get_meta(BASE)
	var tween := _begin(button)
	button.self_modulate = original * PRESS_TINT
	# The native pressed style stays active while held; the tint settles even
	# if a touch is cancelled by a scroll gesture before a release arrives.
	tween.tween_property(button,"self_modulate",original,0.18)

static func _release(button: BaseButton) -> void:
	if button.disabled or not button.is_inside_tree() or not button.is_visible_in_tree():
		_reset(button)
		return
	var original: Color = button.get_meta(BASE)
	var tween := _begin(button)
	tween.tween_property(button,"self_modulate",original * RELEASE_TINT,0.045)
	tween.tween_property(button,"self_modulate",original,0.12)

static func bind_tabs(tabs: TabContainer) -> void:
	if tabs.has_meta(BOUND): return
	tabs.set_meta(BOUND,true)
	tabs.tab_changed.connect(func(index: int):
		if not tabs.is_visible_in_tree() or index < 0 or index >= tabs.get_tab_count(): return
		var page := tabs.get_tab_control(index)
		_stop(page,TAB_TWEEN)
		if not page.has_meta(BASE): page.set_meta(BASE,page.modulate)
		var original: Color = page.get_meta(BASE)
		page.modulate = Color(original.r,original.g,original.b,original.a * 0.83)
		var tween := page.create_tween()
		tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		page.set_meta(TAB_TWEEN,tween)
		tween.tween_property(page,"modulate",original,0.14))
