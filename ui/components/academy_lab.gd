extends VBoxContainer

signal command(action: int, target: int)

const Academy = preload("res://education/academy/workshop.gd")
const Look = preload("res://ui/components/hud_theme.gd")
const Toolboard = preload("res://ui/components/academy_diagram.gd")

var heading: Label
var purpose: Label
var source: Label
var scene: Label
var report: Label
var guidance: Label
var status: Label
var controls: VBoxContainer
var instructions: Label
var diagram: Toolboard
var choices: Array[Control] = []
var launch: Button
var alternative: Button
var next: Button
var page: Dictionary = {}
var station := -1
var case_index := -1
var crew_role := -1
var state_values := PackedInt32Array()

func _ready() -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 422)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 9)
	scroll.add_child(content)
	heading = Look.title("", 22, Look.GOLD)
	purpose = Look.copy("", 14, Look.MUTED)
	instructions = Look.copy("", 15, Look.MINT)
	scene = Look.copy("", 16, Look.IVORY)
	status = Look.copy("", 14, Look.MINT)
	controls = VBoxContainer.new()
	controls.add_theme_constant_override("separation", 6)
	diagram = Toolboard.new()
	diagram.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	report = Look.copy("", 16, Look.IVORY)
	guidance = Look.copy("", 15, Look.GOLD)
	source = Look.copy("", 13, Look.MUTED)
	for element: Control in [heading, purpose, scene, status, report, guidance, controls, diagram, instructions, source]:
		content.add_child(element)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 9)
	add_child(buttons)
	launch = Look.button("Testar montagem", true)
	launch.pressed.connect(_submit)
	buttons.add_child(launch)
	next = Look.button("Próxima situação")
	next.pressed.connect(func() -> void: command.emit(Academy.OPEN, station))
	buttons.add_child(next)
	alternative = Look.button("Ensaio equivalente")
	alternative.pressed.connect(func() -> void: command.emit(Academy.PRACTICE, station))
	buttons.add_child(alternative)

func show_activity(data: Dictionary) -> void:
	var activity := Academy.Curriculum.find(int(data.get("academy", -1)))
	if activity == null:
		return
	var rerender: bool = station != data.academy or case_index != data.case or crew_role >= 0
	crew_role = -1
	station = data.academy
	case_index = data.case
	page = data
	state_values = data.values.duplicate()
	var scenario: Dictionary = activity.cases[case_index]
	heading.text = activity.title
	purpose.text = "%s · Caderno de %s\n%s" % [activity.discipline, activity.mentor, activity.objective]
	instructions.text = activity.application
	scene.text = scenario.scene
	report.text = data.text
	report.visible = not report.text.is_empty()
	guidance.text = data.guide
	guidance.visible = not guidance.text.is_empty()
	var step: String = "Ensaio equivalente" if case_index == Academy.PRACTICE_CASE else Academy.Curriculum.STAGE_NAMES[case_index]
	status.text = "%s · %d/3 evidências · %d testes" % [step, data.stage, data.attempts]
	source.text = "Referência · " + activity.source + "\nModelo didático · " + activity.review_required
	launch.text = "Testar montagem"
	launch.visible = true
	launch.disabled = data.tested
	alternative.visible = data.errors >= 3 or case_index == Academy.PRACTICE_CASE
	alternative.text = "Voltar à situação" if case_index == Academy.PRACTICE_CASE and data.stage < 3 else "Ensaio equivalente"
	alternative.disabled = case_index == Academy.PRACTICE_CASE and data.stage == 3
	next.visible = data.tested and data.passed and case_index < data.stage
	next.text = "Próxima situação" if data.stage < 3 else "Revisitar em treino"
	diagram.show()
	if rerender:
		_build_controls(activity, scenario)
	else:
		for index in choices.size():
			var control := choices[index]
			if control is SpinBox:
				control.set_value_no_signal(state_values[index])
			elif control is OptionButton:
				control.select(state_values[index])
	diagram.activity = activity
	diagram.scenario = scenario
	_refresh_diagram(data.tested)

func show_crew(role: int, label: String = "") -> void:
	crew_role = role
	station = -1
	case_index = -1
	heading.text = "Ponte das Duas Oficinas"
	purpose.text = "Engenharia · Cooperação nas duas margens"
	instructions.text = "Apoio %s · Combine a carga com a pessoa na margem oposta." % ("norte" if role == 0 else "sul")
	scene.text = "Vão de 6 m, carga de 12 N a 2 m do apoio norte. Os apoios somam 12 N. O apoio sul, vezes 6 m, precisa compensar 24 N·m."
	report.text = label
	report.show()
	guidance.show()
	guidance.text = "Os dois exploradores devem permanecer nos postos para concluir."
	status.text = ""
	source.text = "Modelo de equilíbrio estático · OpenStax"
	next.hide()
	alternative.hide()
	diagram.hide()
	launch.show()
	launch.disabled = false
	launch.text = "Fixar meu apoio"
	_clear_controls()
	state_values = PackedInt32Array([0])
	var row := _row("Reação do apoio (N)")
	_number(row, 0, 16)

func _build_controls(activity: Resource, scenario: Dictionary) -> void:
	_clear_controls()
	for index in activity.labels.size():
		var row := _row(Academy.Simulator.slot_label(activity, scenario, index))
		if activity.mechanic in ["board", "ph", "shadow", "robot", "logic"]:
			var options := OptionButton.new()
			options.fit_to_longest_item = false
			options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			options.accessibility_name = Academy.Simulator.slot_label(activity, scenario, index)
			for value in activity.limit + 1:
				options.add_item(Academy.Simulator.caption(activity, scenario, index, value))
			options.select(state_values[index])
			options.item_selected.connect(func(selected: int) -> void: _update(index, selected))
			row.add_child(options)
			choices.append(options)
		else:
			_number(row, index, activity.limit)

func _clear_controls() -> void:
	for child in controls.get_children():
		controls.remove_child(child)
		child.queue_free()
	choices.clear()

func _row(label: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	controls.add_child(row)
	var title := Look.copy(label, 15, Look.GOLD)
	title.custom_minimum_size.x = 157
	row.add_child(title)
	return row

func _number(row: HBoxContainer, index: int, upper: int) -> void:
	var dial := SpinBox.new()
	dial.max_value = upper
	dial.value = state_values[index]
	dial.allow_greater = false
	dial.allow_lesser = false
	dial.custom_minimum_size.x = 108
	row.add_child(dial)
	dial.value_changed.connect(func(value: float) -> void: _update(index, roundi(value)))
	choices.append(dial)

func _update(slot: int, value: int) -> void:
	state_values[slot] = value
	launch.disabled = false
	if crew_role < 0:
		report.text = ""
		report.hide()
		_refresh_diagram(false)

func _refresh_diagram(tested: bool) -> void:
	diagram.values = state_values.duplicate()
	diagram.tested = tested
	diagram.queue_redraw()

func _submit() -> void:
	launch.disabled = true
	if crew_role >= 0:
		command.emit(Academy.COOPERATE, crew_role * Academy.STRIDE + state_values[0])
	elif station >= 0:
		command.emit(Academy.RUN, Academy.encode(station, case_index, state_values))
