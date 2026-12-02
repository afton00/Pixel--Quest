extends PanelContainer

signal adjust_requested(channel: int, quantity: int)
signal test_requested
signal close_requested

const Look = preload("res://ui/components/hud_theme.gd")
const Irrigation = preload("res://education/irrigation.gd")

var flow_labels: Array[Label] = []
var per_bed_labels: Array[Label] = []
var adjust_buttons: Array[Array] = []
var valve_feedback: Label
var reservoir_label: Label
var run_button: Button

func _ready() -> void:
	add_theme_stylebox_override("panel", Look.style(Look.INK, Look.GOLD, 1.0, 22))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 10)
	add_child(stack)
	var top := HBoxContainer.new()
	stack.add_child(top)
	var header := Look.title("Regulador de irrigação", 29, Look.IVORY)
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(header)
	var dismiss := Look.button("Fechar  ·  Esc")
	top.add_child(dismiss)
	dismiss.pressed.connect(func() -> void: close_requested.emit())
	var description := Look.title("Distribua toda a água do reservatório. Cada canteiro precisa receber a mesma vazão.", 16, Look.MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(description)
	reservoir_label = Look.title("", 17, Look.GOLD)
	stack.add_child(reservoir_label)
	var rows := HBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	stack.add_child(rows)
	add_horticulture(rows, "Horta do Rio", 1, 0)
	add_horticulture(rows, "Horta da Trilha", 2, 1)
	valve_feedback = Look.title("", 16, Look.MINT)
	valve_feedback.custom_minimum_size.y = 56
	valve_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(valve_feedback)
	run_button = Look.button("Testar irrigação")
	run_button.custom_minimum_size.y = 43
	stack.add_child(run_button)
	run_button.pressed.connect(func() -> void: test_requested.emit())
	hide()

func add_horticulture(row: Control, garden_name: String, beds: int, channel: int) -> void:
	var background := PanelContainer.new()
	background.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	background.add_theme_stylebox_override("panel", Look.style(Color("#2d293b"), Look.LINE, 1.0, 11))
	row.add_child(background)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 5)
	background.add_child(stack)
	stack.add_child(Look.title(garden_name, 19, Look.IVORY))
	stack.add_child(Look.title("%d canteiro%s" % [beds, "s" if beds != 1 else ""], 14, Look.MUTED))
	var controls := HBoxContainer.new()
	stack.add_child(controls)
	var reduce := Look.button("−")
	var increase := Look.button("+")
	controls.add_child(reduce)
	var flow := Look.title("", 17, Look.MINT, HORIZONTAL_ALIGNMENT_CENTER)
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(flow)
	controls.add_child(increase)
	flow_labels.append(flow)
	reduce.pressed.connect(func() -> void: adjust_requested.emit(channel, -1))
	increase.pressed.connect(func() -> void: adjust_requested.emit(channel, 1))
	adjust_buttons.append([reduce, increase])
	var per_bed := Look.title("", 13, Look.MUTED)
	stack.add_child(per_bed)
	per_bed_labels.append(per_bed)

func show_irrigation(model: Irrigation) -> void:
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
