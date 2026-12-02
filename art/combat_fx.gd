extends RefCounted

const Art = preload("res://art/surfaces.gd")
const PIXEL = preload("res://shaders/combat/pixel_effect.gdshader")
const NAMES: Array[StringName] = [&"energia", &"espada", &"gelo", &"eletricidade", &"terra", &"vento",
	&"agua", &"arcano", &"projetil", &"explosao", &"cura", &"escudo", &"area", &"rastro", &"fogo"]
const COLORS: Array[Color] = [Color("#adc0f0"), Color("#ffdda4"), Color("#96dbef"), Color("#f3e1a7"), Color("#bd956d"),
	Color("#b4d3be"), Color("#69cfcc"), Color("#d29df9"), Color("#e6c3f5"), Color("#eea365"),
	Color("#9fe3a8"), Color("#b8d9fc"), Color("#ed6d58"), Color("#dcb197"), Color("#fa8766")]
static var plane: PlaneMesh
static var effect_count: int = 0

static func emit_at(parent: Node3D, point: Vector3, kind: StringName, size: float = 2.4,
	life: float = .39, rotation_y: float = 0, movement: Vector3 = Vector3.ZERO) -> void:
	if DisplayServer.get_name() == "headless" or effect_count >= 22:
		return
	var index := NAMES.find(kind)
	if index < 0:
		return
	if plane == null:
		plane = PlaneMesh.new()
		plane.size = Vector2(2, 2)
	var effect := MeshInstance3D.new()
	effect.mesh = plane
	effect.position = point
	effect.rotation.y = rotation_y
	effect.scale = Vector3(size * .5, 1.0, size * .5)
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = PIXEL
	material.set_shader_parameter("motes", Art.texture("veil"))
	material.set_shader_parameter("symbol", index)
	material.set_shader_parameter("tint", COLORS[index])
	effect.material_override = material
	effect_count += 1
	parent.add_child(effect)
	effect.tree_exited.connect(func() -> void: effect_count -= 1, CONNECT_ONE_SHOT)
	var animation := effect.create_tween()
	animation.set_parallel()
	animation.tween_method(func(value: float) -> void: material.set_shader_parameter("progress", value), 0.0, 1.0, life)
	if movement != Vector3.ZERO:
		animation.tween_property(effect, "position", point + movement, life)
	animation.chain().tween_callback(effect.queue_free)

static func warning(color: Color, radius: float, channel: bool = false, half_band: float = .83) -> ShaderMaterial:
	var signal_material := ShaderMaterial.new()
	signal_material.shader = preload("res://shaders/combat/telegraph.gdshader")
	signal_material.set_shader_parameter("warning", color)
	signal_material.set_shader_parameter("radius", radius)
	signal_material.set_shader_parameter("channel", channel)
	signal_material.set_shader_parameter("half_band", half_band)
	return signal_material
