extends AcceptDialog
## Job selection uses existing stable save IDs; unfinished roles stay disabled.
const Colony = preload("res://colony/colony_simulation.gd")
const ROLE_IDS := ["Miner","Woodcutter","Hauler","Builder"]
signal colonist_selected(index: int)
signal job_changed(index: int)

var colony: Colony
var selected_index := 0
var name_label: Label
var status_label: Label
var role_selector: OptionButton
var role_description: Label

func _ready() -> void:
	title = "Colonist Profile"
	ok_button_text = "Close"
	var contents := VBoxContainer.new()
	contents.custom_minimum_size = Vector2(360,0)
	add_child(contents)
	var navigation := HBoxContainer.new()
	contents.add_child(navigation)
	var previous := Button.new()
	previous.text = "<"
	previous.custom_minimum_size = Vector2(52,48)
	navigation.add_child(previous)
	previous.pressed.connect(change_colonist.bind(-1))
	name_label = Label.new()
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	navigation.add_child(name_label)
	var next := Button.new()
	next.text = ">"
	next.custom_minimum_size = Vector2(52,48)
	navigation.add_child(next)
	next.pressed.connect(change_colonist.bind(1))
	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contents.add_child(status_label)
	var job_label := Label.new()
	job_label.text = "Job"
	contents.add_child(job_label)
	role_selector = OptionButton.new()
	role_selector.custom_minimum_size.y = 48
	role_selector.add_item("Miner",0)
	role_selector.add_item("Timber (Woodcutter)",1)
	role_selector.add_item("Hauler",2)
	role_selector.add_item("Builder",3)
	role_selector.item_selected.connect(select_role)
	contents.add_child(role_selector)
	role_description = Label.new()
	role_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	contents.add_child(role_description)
	refresh()

func bind_colony(value: Colony, index: int) -> void:
	colony = value
	selected_index = clampi(index,0,maxi(0,colony.colonists.size()-1))
	refresh()

func change_colonist(delta: int) -> void:
	if colony == null or colony.colonists.is_empty():
		return
	selected_index = posmod(selected_index+delta,colony.colonists.size())
	refresh()
	colonist_selected.emit(selected_index)

func select_role(index: int) -> void:
	if colony == null or selected_index >= colony.colonists.size() or index < 0 or index >= ROLE_IDS.size():
		refresh()
		return
	var worker = colony.colonists[selected_index]
	if colony.set_role(worker.id,ROLE_IDS[index]):
		job_changed.emit(selected_index)
	refresh()

func refresh() -> void:
	if name_label == null or colony == null or colony.colonists.is_empty() or selected_index >= colony.colonists.size():
		return
	var worker = colony.colonists[selected_index]
	name_label.text = worker.display_name
	status_label.text = "%s\nHealth %.0f | Stamina %.0f\nHunger %.0f | Thirst %.0f" % [worker.activity,worker.health,worker.stamina,worker.hunger,worker.thirst]
	var index := ROLE_IDS.find(worker.job_role)
	if index >= 0:
		role_selector.select(index)
	match worker.job_role:
		"Miner": role_description.text = "Searches nearby for reachable copper, silver and gold."
		"Woodcutter": role_description.text = "Searches nearby for trees and cuts them for wood."
		"Hauler": role_description.text = "Collects and delivers reachable resource drops."
		"Builder": role_description.text = "Digs marked terrain and builds queued dirt blocks using stored dirt."
		_: role_description.text = "Job is not available in this profile yet."
