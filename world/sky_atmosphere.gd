extends RefCounted
## Original stylized backdrop. No world geometry, save state or gameplay.
const SHADER = preload("res://world/sky_atmosphere.gdshader")
const BACKGROUND_LAYER := -100
var backdrop: CanvasLayer
var panel: ColorRect
var material: ShaderMaterial
var phase := 0.0
var storm_time := 0.0
var flash := 0.0
var elapsed_since_update := 0.0
var active := false
var viewport_size := Vector2(1280,720)

static func palette(hour: float, daylight: float, mode: int) -> Dictionary:
	var twilight := maxf(0.0,1.0-minf(absf(hour-6.5),absf(hour-17.5))/2.5)
	var top := Color("172740").lerp(Color("638fbd"),daylight)
	var bottom := Color("34465c").lerp(Color("b8d6e2"),daylight)
	bottom = bottom.lerp(Color("e6aa83"),twilight*0.72)
	top = top.lerp(Color("6b789b"),twilight*0.32)
	var cover := 0.0
	match mode:
		1: cover = 0.55
		2: cover = 0.38
		3: cover = 0.82
		4: cover = 0.35
	top = top.lerp(Color("414d61"),cover)
	bottom = bottom.lerp(Color("8796a1"),cover)
	return {"top":top,"horizon":bottom,"cover":cover}

# A dedicated background canvas is composited behind 3D by BG_CANVAS.
# Avoid the Godot 4.5 GLES3 sky pass and its viewport/cubemap UV ambiguity.
func attach(parent: Node) -> void:
	if is_instance_valid(backdrop): return
	backdrop = CanvasLayer.new()
	backdrop.name = "AtmosphereBackdrop"
	backdrop.layer = BACKGROUND_LAYER
	parent.add_child(backdrop)
	panel = ColorRect.new()
	panel.name = "SkyGradient"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.focus_mode = Control.FOCUS_NONE
	panel.color = Color.WHITE
	material = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("viewport_size",viewport_size)
	panel.material = material
	backdrop.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.hide()

func set_viewport_size(value: Vector2) -> void:
	if value.x <= 0.0 or value.y <= 0.0 or value == viewport_size: return
	viewport_size = value
	if material != null: material.set_shader_parameter("viewport_size",viewport_size)

func apply(env: Environment, hour: float, daylight: float, options: Dictionary, full_view: bool) -> void:
	active = full_view and bool(options.get("sky",true)) and is_instance_valid(backdrop)
	if is_instance_valid(backdrop): backdrop.visible = active
	if not active:
		env.background_mode = Environment.BG_COLOR
		return
	var mode := int(options.get("weather",0))
	var colors := palette(hour,daylight,mode)
	env.background_canvas_max_layer = BACKGROUND_LAYER
	env.background_mode = Environment.BG_CANVAS
	material.set_shader_parameter("zenith",colors["top"])
	material.set_shader_parameter("horizon",colors["horizon"])
	material.set_shader_parameter("day",daylight)
	material.set_shader_parameter("hour",hour)
	material.set_shader_parameter("cloud_enabled",1.0 if options.get("clouds",true) else 0.0)
	material.set_shader_parameter("overcast",colors["cover"])
	material.set_shader_parameter("cloud_phase",phase)
	material.set_shader_parameter("flash",flash if mode == 3 and options.get("lightning",false) else 0.0)

func tick(delta: float, options: Dictionary, full_view: bool) -> void:
	if not full_view or not active:
		flash = 0.0
		storm_time = 0.0
		return
	if bool(options.get("clouds",true)): phase = fposmod(phase+maxf(0.0,delta)*0.48,4000.0)
	var storm := int(options.get("weather",0)) == 3 and bool(options.get("lightning",false))
	if storm:
		storm_time = fposmod(storm_time+maxf(0.0,delta),14.0)
		# Single gentle pulse per 14 seconds. No strobing or full-screen white.
		flash = 0.18*maxf(0.0,1.0-absf(storm_time-12.0)/0.28)
	else:
		storm_time = 0.0
		flash = 0.0
	if material == null: return
	elapsed_since_update += delta
	# Throttle background animation uniforms, except during the brief flash.
	if elapsed_since_update >= 0.125 or flash > 0.0:
		elapsed_since_update = 0.0
		material.set_shader_parameter("cloud_phase",phase)
		material.set_shader_parameter("flash",flash)
