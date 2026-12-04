extends VBoxContainer

const Sim = preload("res://education/academy/phenomena.gd")
const Model = preload("res://ui/components/phenomena_model.gd")
const Look = preload("res://ui/components/hud_theme.gd")

var _model: Model
var _choices: OptionButton
var _sliders: Array[HSlider] = []
var _captions: Array[Label] = []
var _readout: Label
var _series: CheckButton
var _play: Button
var _running := true

func _ready() -> void:
	add_theme_constant_override("separation", 9)
	_choices = OptionButton.new()
	for index in Sim.TOPICS.size():
		_choices.add_item(Sim.TOPICS[index][0])
	_choices.item_selected.connect(select)
	add_child(_choices)
	_model = Model.new()
	add_child(_model)
	for index in 2:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		add_child(row)
		var caption := Look.copy("", 14, Look.IVORY)
		caption.custom_minimum_size.x = 270
		row.add_child(caption)
		_captions.append(caption)
		var slider := HSlider.new()
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.value_changed.connect(_variable_changed)
		row.add_child(slider)
		_sliders.append(slider)
	_readout = Look.copy("", 15, Look.MINT)
	_readout.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_readout.custom_minimum_size.y = 44
	add_child(_readout)
	var actions := HBoxContainer.new()
	add_child(actions)
	_play = Look.button("Pausar")
	_play.pressed.connect(_toggle)
	actions.add_child(_play)
	var replay := Look.button("Reiniciar")
	replay.pressed.connect(func() -> void: _model.clock = 0.0)
	actions.add_child(replay)
	_series = CheckButton.new()
	_series.text = "Circuito em paralelo"
	_series.toggled.connect(func(parallel: bool) -> void: _model.alternate = parallel)
	actions.add_child(_series)
	select(0)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _running:
		_model.clock += delta * (4.0 if _model.topic in [5, 7] else 1.0)
		var limit := Sim.duration(_model.topic, _model.a, _model.b)
		if _model.clock > limit + 1.0:
			_model.clock = 0.0
	_model.queue_redraw()
	_show_values()

func select(topic: int) -> void:
	_choices.select(topic)
	_model.topic = topic
	var spec: Array = Sim.TOPICS[topic]
	for index in 2:
		var start := 1 + index * 4
		var slider := _sliders[index]
		slider.min_value = spec[start + 1]
		slider.max_value = spec[start + 2]
		slider.step = .1 if topic in [1, 6] or (topic == 10 and index == 1) else 1.0
		slider.set_value_no_signal(spec[start + 3])
	_series.visible = topic == 3
	_variable_changed(0.0)

func _variable_changed(_value: float) -> void:
	var spec: Array = Sim.TOPICS[_model.topic]
	_model.a = _sliders[0].value
	_model.b = _sliders[1].value
	_model.clock = 0.0
	for index in 2:
		_captions[index].text = "%s  ·  %s" % [spec[1 + index * 4], str(_sliders[index].value)]

func _toggle() -> void:
	_running = not _running
	_play.text = "Pausar" if _running else "Continuar"

func _show_values() -> void:
	var t := minf(_model.clock, Sim.duration(_model.topic, _model.a, _model.b))
	var values := Sim.read(_model.topic, _model.a, _model.b, t, _model.alternate)
	match _model.topic:
		0: _readout.text = "a = F/m  ·  %.2f m/s²   |   v = %.2f m/s   |   Energia cinética = %.2f J" % [values.acc, values.v, values.energy]
		1: _readout.text = "Lançamento a 45° sem resistência do ar  ·  %.2f m de alcance   |   %.2f m de altura" % [values.x, values.y]
		2: _readout.text = "P = F/A  ·  %.0f Pa. Uma área maior distribui a mesma força." % values.pressure
		3: _readout.text = "Dois resistores iguais  ·  Equivalente %.2f Ω   |   %.2f A   |   %.2f W" % [values.resistance, values.current, values.power]
		4: _readout.text = "%.2f volta(s) da movida por volta da motora, em sentido oposto." % values.ratio
		5: _readout.text = "Repetir: avançar e virar 90°  ·  Instrução %d   |   Giros %d" % [values.step, values.turns]
		6: _readout.text = "Modelo de órbita circular em torno de uma estrela solar  ·  Período %.2f ano(s)." % values.period
		7: _readout.text = "Modelo simplificado  ·  Presas %.1f   |   Predadores %.1f. O alimento altera as duas populações." % [values.prey, values.predators]
		8: _readout.text = "V = vazão × tempo, até a borda  ·  %.2f L   |   %.0f%% da capacidade" % [values.volume, values.fraction * 100]
		9: _readout.text = "Densidade %.2f g/cm³  ·  %s em água a 1 g/cm³" % [values.density, "flutua" if values.floats else ("em equilíbrio" if is_equal_approx(values.density, 1.0) else "afunda")]
		10: _readout.text = "Água pura a 1 atm  ·  %.1f °C  |  %.0f kJ  |  %.0f%% gelo  |  %.0f%% vapor" % [values.temperature, values.energy, values.solid * 100, values.steam * 100]
