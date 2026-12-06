extends ScrollContainer
## Let Godot own touch drag, momentum, and cancellation of child button taps.

func _init() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	scroll_deadzone = 8

static func allow_swipe_from(button: BaseButton) -> void:
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	# OptionButton normally opens on press, before the scroll can distinguish
	# a tap from a swipe. Delay all row actions until a valid release.
	button.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE

static func allow_swipe_from_rows(container: Control) -> void:
	for child in container.find_children("*","BaseButton",true,false):
		allow_swipe_from(child as BaseButton)
