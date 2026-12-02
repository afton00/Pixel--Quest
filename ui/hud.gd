extends CanvasLayer

signal adjust_requested(channel: int, quantity: int)
signal test_requested
signal close_requested

const GOLD := Color("#efd096")
const IVORY := Color("#fbebc9")
const MINT := Color("#94e3c6")
const MUTED := Color("#c2ccbf")
const INK := Color("#152725")
const LINE := Color("#47625a")

var status_label: Label
var objective: Label
var prompt: Label
var toast: Label
var toast_left: float = 0
var health: ProgressBar
var health_label: Label
var dash_label: Label
var attack_label: Label
var player_count: int = 0
var session_status: String = ""
var valve_panel: PanelContainer
var shade: ColorRect
var flow_labels: Array[Label] = []
var per_bed_labels: Array[Label] = []
var adjust_buttons: Array[Array] = []
var valve_feedback: Label
var reservoir_label: Label
var run_button: Button

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	make_region(root)
	make_objective(root)
	make_controls(root)
	make_valve(root)

func make_region(root: Control) -> void:
	var block := PanelContainer.new()
	block.position = Vector2(24, 24)
	block.custom_minimum_size.x = 261
	block.add_theme_stylebox_override("panel", style(INK, LINE, 0.94, 13))
	root.add_child(block)
	var stack := VBoxContainer.new()
	block.add_child(stack)
	var signature := HBoxContainer.new()
	signature.add_theme_constant_override("separation", 8)
	stack.add_child(signature)
	var logo := TextureRect.new()
	logo.texture = preload("res://icon.svg")
	logo.custom_minimum_size = Vector2(31, 31)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	signature.add_child(logo)
	signature.add_child(title("N E X O R I A", 18, GOLD))
	stack.add_child(title("Vale do Despertar", 26, IVORY))
	status_label = title("", 13, MUTED)
	stack.add_child(status_label)

func make_objective(root: Control) -> void:
	var block := PanelContainer.new()
	root.add_child(block)
	block.anchor_left = 1
	block.anchor_right = 1
	block.offset_left = -367
	block.offset_right = -24
	block.offset_top = 24
	block.add_theme_stylebox_override("panel", style(INK, LINE, 0.94, 15))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 7)
	block.add_child(stack)
	stack.add_child(title("◆   MISSÃO DO VALE", 13, GOLD))
	stack.add_child(title("Água para o Arquivo", 22, IVORY))
	objective = title("Encontre a comporta junto às hortas e restaure a irrigação.", 16, MUTED)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(objective)

func make_controls(root: Control) -> void:
	var bottom := VBoxContainer.new()
	root.add_child(bottom)
	bottom.anchor_left = 0.5
	bottom.anchor_right = 0.5
	bottom.anchor_top = 1
	bottom.anchor_bottom = 1
	bottom.offset_left = -278
	bottom.offset_right = 278
	bottom.offset_top = -18
	bottom.offset_bottom = -18
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.add_theme_constant_override("separation", 8)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast = title("", 16, GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	bottom.add_child(toast)
	prompt = title("", 17, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	bottom.add_child(prompt)
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", style(INK, LINE, 0.97, 10))
	bottom.add_child(strip)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	strip.add_child(line)
	var avatar := TextureRect.new()
	avatar.texture = preload("res://icon.svg")
	avatar.custom_minimum_size = Vector2(49, 49)
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	line.add_child(avatar)
	var vitals := VBoxContainer.new()
	vitals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(vitals)
	vitals.add_child(title("EXPLORADOR", 13, GOLD))
	health = ProgressBar.new()
	health.custom_minimum_size.y = 9
	health.max_value = 100
	health.show_percentage = false
	health.add_theme_stylebox_override("background", style(Color("#402f2d"), Color("#402f2d"), 1.0, 0))
	health.add_theme_stylebox_override("fill", style(Color("#d67b67"), Color("#d67b67"), 1.0, 0))
	vitals.add_child(health)
	health_label = title("100 / 100 PV", 12, MUTED)
	vitals.add_child(health_label)
	attack_label = input_tile(line, "LMB / J", "Ataque")
	dash_label = input_tile(line, "ESPAÇO", "Esquiva")
	var controls := title("WASD / setas  mover       •       E  interagir       •       rolagem  zoom", 14, IVORY,
		HORIZONTAL_ALIGNMENT_CENTER)
	controls.add_theme_color_override("font_outline_color", Color("#172927"))
	controls.add_theme_constant_override("outline_size", 5)
	bottom.add_child(controls)

func input_tile(parent: Control, key: String, name_text: String) -> Label:
	var plate := PanelContainer.new()
	plate.custom_minimum_size.x = 102
	plate.add_theme_stylebox_override("panel", style(Color("#233c36"), LINE, 1.0, 7))
	parent.add_child(plate)
	var stack := VBoxContainer.new()
	plate.add_child(stack)
	stack.add_child(title(key, 12, GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	var action := title(name_text, 15, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	stack.add_child(action)
	return action

func make_valve(root: Control) -> void:
	shade = ColorRect.new()
	shade.color = Color(0.035, 0.08, 0.08, 0.72)
	root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	valve_panel = PanelContainer.new()
	shade.add_child(valve_panel)
	valve_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	valve_panel.offset_left = -305
	valve_panel.offset_right = 305
	valve_panel.offset_top = -220
	valve_panel.add_theme_stylebox_override("panel", style(INK, GOLD, 1.0, 22))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	valve_panel.add_child(stack)
	var top := HBoxContainer.new()
	stack.add_child(top)
	var header := title("Regulador de irrigação", 29, IVORY)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(header)
	var close := button("Fechar  ·  Esc")
	top.add_child(close)
	close.pressed.connect(func() -> void: close_requested.emit())
	var description := title("Distribua toda a água do reservatório. Cada canteiro precisa receber a mesma vazão.", 16, MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(description)
	reservoir_label = title("", 17, GOLD)
	stack.add_child(reservoir_label)
	var rows := HBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	stack.add_child(rows)
	add_horticulture(rows, "Horta do Rio", 1, 0)
	add_horticulture(rows, "Horta da Trilha", 2, 1)
	valve_feedback = title("", 16, MINT)
	valve_feedback.custom_minimum_size.y = 56
	valve_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(valve_feedback)
	run_button = button("Testar irrigação")
	run_button.custom_minimum_size.y = 43
	stack.add_child(run_button)
	run_button.pressed.connect(func() -> void: test_requested.emit())
	set_valve_open(false)

func add_horticulture(row: Control, garden_name: String, beds: int, channel: int) -> void:
	var background := PanelContainer.new()
	background.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	background.add_theme_stylebox_override("panel", style(Color("#203a34"), LINE, 1.0, 11))
	row.add_child(background)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	background.add_child(stack)
	stack.add_child(title(garden_name, 19, IVORY))
	stack.add_child(title("%d canteiro%s" % [beds, "s" if beds != 1 else ""], 14, MUTED))
	var controls := HBoxContainer.new()
	stack.add_child(controls)
	var reduce := button("−")
	var increase := button("+")
	controls.add_child(reduce)
	var flow := title("", 17, MINT, HORIZONTAL_ALIGNMENT_CENTER)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(flow)
	controls.add_child(increase)
	flow_labels.append(flow)
	reduce.pressed.connect(func() -> void: adjust_requested.emit(channel, -1))
	increase.pressed.connect(func() -> void: adjust_requested.emit(channel, 1))
	adjust_buttons.append([reduce, increase])
	var per_bed := title("", 13, MUTED)
	stack.add_child(per_bed)
	per_bed_labels.append(per_bed)

func show_irrigation(model: Node) -> void:
	var flow: Vector2i = model.flow
	var remaining: int = model.budget() - flow.x - flow.y
	reservoir_label.text = "Etapa %d de 2  ·  Disponível: %d de %d L/min" % [model.stage + 1, remaining, model.budget()]
	for index in range(flow_labels.size()):
		flow_labels[index].text = "%d L/min" % flow[index]
		per_bed_labels[index].text = ("%.1f L/min por canteiro" % (float(flow[index]) / float(index + 1))).replace(".", ",")
		adjust_buttons[index][0].disabled = model.completed or flow[index] == 0
		adjust_buttons[index][1].disabled = model.completed or remaining == 0
	run_button.disabled = model.completed
	valve_feedback.text = model.feedback
	objective.text = "Irrigação restaurada. Siga pelo arco de pedra até o arquivo." if model.completed else "Ajuste a vazão para que todos os canteiros recebam a mesma água."

func set_valve_open(open: bool) -> void:
	shade.visible = open
	valve_panel.visible = open
	prompt.visible = not open
	if open:
		run_button.grab_focus()
	else:
		get_viewport().gui_release_focus()

func set_status(new_status: String) -> void:
	session_status = new_status
	update_status()

func set_player_count(count: int) -> void:
	player_count = count
	update_status()

func update_status() -> void:
	status_label.text = session_status
	if session_status == "SESSÃO MULTIPLAYER LOCAL":
		status_label.text += "  ·  %d/%d" % [player_count, 8]

func show_actor(current: int, dash_cd: float, attack_cd: float) -> void:
	health.value = current
	health_label.text = "%d / 100 PV" % current
	dash_label.text = "Esquiva" if dash_cd <= 0.02 else "%.1fs" % dash_cd
	attack_label.text = "Ataque" if attack_cd <= 0.02 else "%.1fs" % attack_cd

func show_toast(message: String) -> void:
	toast.text = message
	toast_left = 2.0

func _process(delta: float) -> void:
	if toast_left > 0:
		toast_left -= delta
		if toast_left <= 0:
			toast.text = ""

func title(content: String, point_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = alignment
	label.add_theme_font_size_override("font_size", point_size)
	label.add_theme_color_override("font_color", color)
	return label

func button(content: String) -> Button:
	var control := Button.new()
	control.text = content
	control.custom_minimum_size.x = 36
	control.add_theme_font_size_override("font_size", 16)
	control.add_theme_color_override("font_color", IVORY)
	control.add_theme_color_override("font_hover_color", Color.WHITE)
	control.add_theme_stylebox_override("normal", style(Color("#315249"), LINE, 1.0, 6))
	control.add_theme_stylebox_override("hover", style(Color("#3c6859"), MINT, 1.0, 6))
	control.add_theme_stylebox_override("pressed", style(Color("#254139"), MINT, 1.0, 6))
	control.add_theme_stylebox_override("disabled", style(Color("#213730"), LINE, 0.85, 6))
	return control

func style(color: Color, line: Color, opacity: float, padding: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(color, opacity)
	box.border_color = line
	box.set_border_width_all(1)
	box.set_corner_radius_all(7 if padding > 0 else 2)
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box
