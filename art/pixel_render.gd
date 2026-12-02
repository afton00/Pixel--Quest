extends CanvasLayer

const SCREEN = preload("res://shaders/post_processing/pixel_screen.gdshader")
const LABELS: Array[String] = ["Econômico", "Equilibrado", "Detalhado"]
const SCALES: Array[float] = [.65, .82, 1.0]
const PIXELS: Array[float] = [3.0, 2.0, 1.0]
const TONES: Array[float] = [16.0, 22.0, 32.0]

var surface := ShaderMaterial.new()
var profile: int = 1
var dithering: bool = false
var original_scale: float

func _ready() -> void:
	layer = 0
	original_scale = get_viewport().scaling_3d_scale
	surface.shader = SCREEN
	var image := ColorRect.new()
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.material = surface
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(image)
	var settings := ConfigFile.new()
	settings.load("user://aparencia.cfg")
	var previous: Variant = settings.get_value("visual", "perfil", 1)
	var dots: Variant = settings.get_value("visual", "dithering", false)
	apply_profile(clampi(previous, 0, 2) if previous is int else 1, dots == true)

func apply_profile(index: int, dots: bool) -> bool:
	if index < 0 or index >= PIXELS.size():
		return false
	profile = index
	dithering = dots
	get_viewport().scaling_3d_scale = SCALES[index]
	surface.set_shader_parameter("pixel_size", PIXELS[index])
	surface.set_shader_parameter("tonal_steps", TONES[index])
	surface.set_shader_parameter("dithering", dots)
	return true

func store_profile(index: int, dots: bool) -> void:
	if not apply_profile(index, dots):
		return
	var settings := ConfigFile.new()
	settings.set_value("visual", "perfil", index)
	settings.set_value("visual", "dithering", dots)
	if settings.save("user://aparencia.cfg") != OK:
		push_warning("Não foi possível gravar a configuração visual.")

func _exit_tree() -> void:
	get_viewport().scaling_3d_scale = original_scale
