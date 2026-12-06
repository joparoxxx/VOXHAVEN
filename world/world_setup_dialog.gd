extends ConfirmationDialog
const MobileScroll = preload("res://world/mobile_scroll.gd")
## New worlds opt in to V2. Preview is a bounded coordinate sample, not a
## rendered chunk or an edit to the current settlement.
const World = preload("res://world/voxel_world.gd")
const SAMPLE_SIDE := 49
const SAMPLE_STEP := 8
const COLORS := [
	Color("8aa766"),Color("4a7752"),Color("d2bc7b"),Color("d7e3eb"),
	Color("90949c"),Color("48434a"),Color("356b43"),Color("617f69"),Color("b29855")
]
var seed_edit: LineEdit
var choices: Dictionary = {}
var preview: TextureRect
var feedback: Label
var last_config: Dictionary = {}

func _ready() -> void:
	title = "Create new world"
	ok_button_text = "Back up & start"
	var scroll := MobileScroll.new()
	scroll.custom_minimum_size = Vector2(350,320)
	add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",8)
	scroll.add_child(rows)
	var hint := Label.new()
	hint.text = "The current world is archived before creating a new one. Existing saves keep their original generator."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(hint)
	var seed_row := HBoxContainer.new()
	rows.add_child(seed_row)
	seed_edit = LineEdit.new()
	seed_edit.placeholder_text = "Integer seed"
	seed_edit.max_length = 11
	seed_edit.text = "123"
	seed_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seed_edit.custom_minimum_size.y = 44
	seed_row.add_child(seed_edit)
	var random_button := Button.new()
	random_button.text = "Random"
	random_button.custom_minimum_size.y = 44
	seed_row.add_child(random_button)
	random_button.pressed.connect(func(): seed_edit.text = str(randi_range(1,2147483647)); _mark_dirty())
	seed_edit.text_changed.connect(func(_text: String): _mark_dirty())
	for key in ["terrain","water","ore","trees"]:
		var row := HBoxContainer.new()
		rows.add_child(row)
		var label := Label.new()
		label.text = key.capitalize()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var choice := OptionButton.new()
		choice.custom_minimum_size = Vector2(170,44)
		var names: Array = World.TERRAIN_NAMES if key == "terrain" else World.ABUNDANCE_NAMES
		for label_text in names: choice.add_item(label_text)
		choice.select(int(World.DEFAULT_SETTINGS[key]))
		row.add_child(choice)
		choices[key] = choice
		choice.item_selected.connect(func(_index: int): _mark_dirty())
	var update := Button.new()
	update.text = "Preview seed & terrain"
	update.custom_minimum_size.y = 44
	rows.add_child(update)
	update.pressed.connect(refresh_preview)
	preview = TextureRect.new()
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.custom_minimum_size.y = 180
	rows.add_child(preview)
	feedback = Label.new()
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(feedback)
	MobileScroll.allow_swipe_from_rows(rows)
	_mark_dirty()

func configuration() -> Dictionary:
	var value := seed_edit.text.strip_edges()
	if not value.is_valid_int(): return {}
	var seed_value := int(value)
	if seed_value < -2147483648 or seed_value > 2147483647: return {}
	var settings := {}
	for key in choices: settings[key] = choices[key].selected
	return {"seed":seed_value,"settings":World.normalized_settings(settings)}

func _mark_dirty() -> void:
	last_config.clear()
	if feedback == null: return
	var valid := not configuration().is_empty()
	feedback.text = "Select Preview to inspect the map." if valid else "Enter a signed 32-bit integer seed."
	get_ok_button().disabled = not valid
	preview.texture = null

func refresh_preview() -> void:
	var config := configuration()
	if config.is_empty():
		_mark_dirty()
		return
	var world := World.new(int(config["seed"]),World.GENERATOR_V3,config["settings"])
	var img := Image.create(SAMPLE_SIDE,SAMPLE_SIDE,false,Image.FORMAT_RGB8)
	var land := 0
	var center := floori(float(SAMPLE_SIDE)/2.0)
	for z in SAMPLE_SIDE:
		for x in SAMPLE_SIDE:
			var gx := (x-center)*SAMPLE_STEP
			var gz := (z-center)*SAMPLE_STEP
			var h := world.surface_at(gx,gz)
			var water_y := world.water_level_at(gx,gz)
			var color: Color = Color("548baa") if h < water_y else COLORS[world.biome_at(gx,gz)]
			if h >= water_y:
				land += 1
				color = color.lerp(Color.WHITE,clampf(float(h-26)/120.0,0.0,0.25))
			img.set_pixel(x,z,color)
	for d in range(-1,2):
		img.set_pixel(center+d,center,Color("fff0a0"))
		img.set_pixel(center,center+d,Color("fff0a0"))
	preview.texture = ImageTexture.create_from_image(img)
	feedback.text = "%d x %d block sample • %d%% land • yellow = starter colony. Blue = water. Approximate biome colors." % [(SAMPLE_SIDE-1)*SAMPLE_STEP,(SAMPLE_SIDE-1)*SAMPLE_STEP,roundi(100.0*land/(SAMPLE_SIDE*SAMPLE_SIDE))]
	last_config = config
