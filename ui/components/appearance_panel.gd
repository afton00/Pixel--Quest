extends PanelContainer

const Appearance = preload("res://characters/appearance.gd")

signal appearance_requested(slot: int, value: int)
signal close_requested

const Look = preload("res://ui/components/hud_theme.gd")
const PREVIEW_LAYER := 1 << 19
const FIELD_LABELS := [
	"Rosto", "Cabelo", "Pele", "Olhos", "Corpo", "Roupas", "Armadura", "Capacete",
	"Botas", "Luvas", "Acessório",
]
const OPTIONS := [
	["Equilibrado", "Marcante", "Delicado"],
	["Topete", "Cachos presos", "Corte reto"],
	["Bronzeada", "Clara", "Escura"],
	["Verde", "Castanho", "Azul"],
	["Base", "Esguio", "Robusto"],
	["De serviço", "De viagem", "Cerimonial"],
	["Leve", "Reforçada", "De gala"],
	["Sem elmo", "Leve", "De classe"],
	["Padrão", "Largas", "Altas"],
	["Padrão", "Rebitadas", "Sem dedos"],
	["Bolsa", "Medalhão", "Sacola"],
]
const HAIR_BY_CLASS := {
	"explorer": ["Cachos presos", "Corte reto", "Topete"],
	"arcanist": ["Corte reto", "Topete", "Cachos presos"],
}

var choice_buttons: Array[Array] = []
var _values := PackedInt32Array()
var _available: bool = false
var _status: Label
var _preview: SubViewport
var _camera: Camera3D
var _rotate: Button
var _body: CharacterBody3D
var _hair_class: String = ""
var _painted: Array[GeometryInstance3D] = []
var _angle: float = .46
var _next_angle: float = .46

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	offset_left = -390
	offset_right = 390
	offset_top = -245
	offset_bottom = 245
	add_theme_stylebox_override("panel", Look.pixel_frame(16))

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 9)
	add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	var title := Look.title("Aparência", 27, Look.IVORY)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close := Look.button("Fechar · Esc")
	close.pressed.connect(close_requested.emit)
	header.add_child(close)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(body)
	_build_preview(body)
	_build_options(body)
	visibility_changed.connect(_update_preview_visibility)
	_refresh_choices()

func _build_preview(parent: Container) -> void:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 225
	column.add_theme_constant_override("separation", 7)
	parent.add_child(column)

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Look.style(Color("#181c2b"), Look.LINE, 1.0, 3))
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(frame)
	var display := SubViewportContainer.new()
	display.stretch = true
	display.stretch_shrink = 2
	display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(display)
	_preview = SubViewport.new()
	_preview.size = Vector2i(111, 174)
	_preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
	display.add_child(_preview)
	_camera = Camera3D.new()
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = 2.67
	_camera.near = 0.05
	_camera.far = 12
	_camera.cull_mask = PREVIEW_LAYER
	_camera.environment = _preview_environment()
	_preview.add_child(_camera)
	_camera.make_current()

	_rotate = Look.button("Girar vista")
	_rotate.tooltip_text = "Veja o personagem de outro ângulo."
	_rotate.disabled = true
	_rotate.pressed.connect(func() -> void: _next_angle = fposmod(_next_angle + PI / 3.0, TAU))
	column.add_child(_rotate)

func _preview_environment() -> Environment:
	var atmosphere := Environment.new()
	atmosphere.background_mode = Environment.BG_COLOR
	atmosphere.background_color = Color("#242939")
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.ambient_light_color = Color("#ecddce")
	atmosphere.ambient_light_energy = 0.72
	return atmosphere

func _build_options(parent: Container) -> void:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 3)
	parent.add_child(column)
	for slot in FIELD_LABELS.size():
		var heading := "Traços" if slot == 0 else ("Vestuário" if slot == 5 else "")
		if not heading.is_empty():
			column.add_child(Look.title(heading, 14, Look.GOLD))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		column.add_child(row)
		var caption := Look.title(FIELD_LABELS[slot], 14, Look.IVORY)
		caption.custom_minimum_size.x = 84
		caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(caption)
		var buttons: Array[Button] = []
		for value in OPTIONS[slot].size():
			var option := Look.button(OPTIONS[slot][value])
			option.name = "Slot%d_%d" % [slot, value]
			option.custom_minimum_size = Vector2(90, 27)
			option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			option.add_theme_font_size_override("font_size", 13)
			option.add_theme_color_override("font_pressed_color", Look.MINT)
			option.add_theme_stylebox_override("pressed", Look.style(Color("#313b46"), Look.MINT, 1.0, 4))
			_set_option_name(option, slot, OPTIONS[slot][value])
			option.toggle_mode = true
			option.pressed.connect(_request_change.bind(slot, value))
			row.add_child(option)
			buttons.append(option)
		choice_buttons.append(buttons)
	_status = Look.title("", 12, Look.MUTED)
	column.add_child(_status)

func _set_option_name(button: Button, slot: int, option_name: String) -> void:
	button.text = option_name
	button.tooltip_text = "%s · %s" % [FIELD_LABELS[slot], option_name]
	button.accessibility_name = button.tooltip_text

func _update_hair_labels(class_id: String) -> void:
	if class_id == _hair_class:
		return
	_hair_class = class_id
	var options: Array = HAIR_BY_CLASS.get(class_id, OPTIONS[1])
	for index in options.size():
		_set_option_name(choice_buttons[1][index], 1, options[index])

func receive(values: PackedInt32Array, available: bool) -> void:
	var can_edit := available and Appearance.valid(values)
	if values == _values and can_edit == _available:
		return
	_values = values.duplicate()
	_available = can_edit
	if _status != null:
		_refresh_choices()

func _refresh_choices() -> void:
	if not _available:
		_status.text = "Edição indisponível nesta sessão."
	elif _values.is_empty():
		_status.text = "Escolha uma opção para personalizar sua aparência."
	else:
		_status.text = "Escolhas salvas no personagem."
	for slot in choice_buttons.size():
		_refresh_slot(slot)

func _refresh_slot(slot: int) -> void:
	for index in choice_buttons[slot].size():
		var button: Button = choice_buttons[slot][index]
		button.disabled = not _available
		button.set_pressed_no_signal(_available and not _values.is_empty() and _values[slot] == index)

func _request_change(slot: int, value: int) -> void:
	if not _available:
		return
	_refresh_slot(slot)
	if _values.is_empty() or _values[slot] != value:
		appearance_requested.emit(slot, value)

func focus_entry() -> void:
	if _available:
		var option := 0 if _values.is_empty() else _values[0]
		var first: Button = choice_buttons[0][option]
		first.grab_focus()

func show_actor(actor: CharacterBody3D, delta: float) -> void:
	if not is_visible_in_tree():
		return
	if actor != _body:
		_clear_preview_layers()
		_body = actor
		_preview.world_3d = actor.get_world_3d()
	var avatar := actor.get("visuals") as Node3D
	if avatar == null:
		return
	var class_id: Variant = actor.get("visual_class")
	if actor.has_method("model_family"):
		class_id = actor.call("model_family")
		if class_id == "" and actor.get("kit") == 1:
			class_id = "explorer"
	_update_hair_labels(class_id if class_id is String else "")
	for node in avatar.find_children("*", "GeometryInstance3D", true, false):
		var geometry := node as GeometryInstance3D
		if (geometry.layers & PREVIEW_LAYER) == 0:
			geometry.layers |= PREVIEW_LAYER
			_painted.append(geometry)
	_rotate.disabled = false
	_preview.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	var seated := bool(actor.get("mounted"))
	var front := avatar.global_basis * Vector3.FORWARD
	var focus := actor.global_position + Vector3.UP * (1.38 if seated else .94)
	_angle = lerp_angle(_angle, _next_angle, 1.0 - exp(-12.0 * delta))
	_camera.size = 3.24 if seated else 2.67
	_camera.global_position = focus + front.rotated(Vector3.UP, _angle) * 3.2 + Vector3.UP * 0.66
	_camera.look_at(focus)

func _update_preview_visibility() -> void:
	if not is_visible_in_tree():
		_clear_preview_layers()
		_preview.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_rotate.disabled = true
		_preview.world_3d = null
		_body = null

func _clear_preview_layers() -> void:
	for geometry in _painted:
		if is_instance_valid(geometry):
			geometry.layers &= ~PREVIEW_LAYER
	_painted.clear()
