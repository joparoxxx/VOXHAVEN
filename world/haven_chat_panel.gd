extends AcceptDialog
## Local command preview/confirmation. No network or persistent raw chat.
const Feedback = preload("res://assets/ui/frontier/tap_feedback.gd")
const Parser = preload("res://ai/offline_command_parser.gd")
var colony
var entry: LineEdit
var transcript: RichTextLabel
var progress: Label
var apply_button: Button
var pending: Dictionary = {}
var history: Array[String] = []

func setup(simulation) -> void:
	colony = simulation
	title = "Haven Intelligence · Offline"
	ok_button_text = "Close"
	exclusive = true
	var rows := VBoxContainer.new()
	rows.custom_minimum_size = Vector2(300,180)
	rows.add_theme_constant_override("separation",6)
	add_child(rows)
	progress = Label.new()
	progress.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(progress)
	transcript = RichTextLabel.new()
	transcript.bbcode_enabled = false
	transcript.custom_minimum_size.y = 72
	transcript.size_flags_vertical = Control.SIZE_EXPAND_FILL
	transcript.scroll_following = true
	rows.add_child(transcript)
	entry = LineEdit.new()
	entry.max_length = Parser.MAX_TEXT
	entry.placeholder_text = "Mag-ipon ng 100 wood"
	entry.custom_minimum_size.y = 56
	rows.add_child(entry)
	entry.text_submitted.connect(func(_value: String): _preview())
	var actions := HBoxContainer.new()
	rows.add_child(actions)
	var preview_button := Button.new()
	preview_button.text = "Preview"
	preview_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview_button.custom_minimum_size.y = 56
	actions.add_child(preview_button)
	preview_button.pressed.connect(_preview)
	apply_button = Button.new()
	apply_button.text = "Confirm"
	apply_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	apply_button.custom_minimum_size.y = 56
	apply_button.disabled = true
	actions.add_child(apply_button)
	apply_button.pressed.connect(_confirm)
	entry.text_changed.connect(func(_value: String):
		pending.clear()
		apply_button.disabled = true)
	visibility_changed.connect(func():
		if not visible:
			pending.clear()
			apply_button.disabled = true)
	Feedback.bind_tree(self)
	_append("Haven: Type a Wood target, status, pause, resume or cancel. Preview before confirming.")
	refresh()

func _append(message: String) -> void:
	history.append(message)
	if history.size() > 10: history.pop_front()
	transcript.text = "\n\n".join(history)

func _preview() -> void:
	var raw := entry.text.strip_edges()
	if raw.is_empty(): return
	pending.clear()
	apply_button.disabled = true
	var intent := Parser.parse(raw)
	_append("Player: "+raw)
	_append("Haven: "+colony.haven.preview(intent,colony))
	if Parser.valid(intent) and intent["action"] not in ["status","help"]:
		pending = intent
		apply_button.disabled = false
	refresh()

func _confirm() -> void:
	if pending.is_empty(): return
	var intent := pending.duplicate()
	pending.clear()
	apply_button.disabled = true
	_append("Haven: "+colony.haven.execute(intent,colony))
	entry.clear()
	refresh()

func refresh() -> void:
	if progress != null and colony != null: progress.text = colony.haven.status(colony)
