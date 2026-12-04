extends VBoxContainer

signal changed(values: Dictionary)

const Look = preload("res://ui/components/hud_theme.gd")
const Preferences = preload("res://ui/settings/preferences.gd")
var values := Preferences.load_values()
var status: Label

func _ready() -> void:
	add_theme_constant_override("separation", 7)
	add_child(Look.title("Vídeo e áudio", 20, Look.GOLD))
	check("Tela cheia", "fullscreen")
	choices("Resolução da janela", "resolution", ["Atual", "1280 × 720", "1366 × 768", "1920 × 1080", "2560 × 1080"], [-1, 0, 1, 2, 3])
	choices("Limite de FPS", "fps", ["Sem limite", "30", "60", "120"], Preferences.FPS_LIMITS)
	slider("Volume geral", "volume", 0, 100)
	add_child(Look.title("Interface e leitura", 20, Look.GOLD))
	check("Animações de interface", "motion")
	check("Movimento e tremor da câmera", "combat_motion")
	check("Efeitos de combate intensos", "combat_fx")
	check("Digitação nos diálogos", "typing")
	check("Minimapa acompanha a direção", "heading")
	slider("Zoom do minimapa", "map_zoom", 100, 180)
	slider("Tamanho do texto de diálogo", "text_size", 16, 22)
	slider("Tamanho da HUD", "hud_scale", 80, 100)
	slider("Opacidade da HUD", "hud_opacity", 65, 100)
	status = Look.copy("", 14)
	add_child(status)

func row(caption: String) -> HBoxContainer:
	var line := HBoxContainer.new()
	add_child(line)
	var label := Look.copy(caption)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(label)
	return line

func check(caption: String, key: String) -> void:
	var control := CheckBox.new()
	control.text = caption
	control.set_pressed_no_signal(values[key])
	control.toggled.connect(commit.bind(key))
	add_child(control)

func choices(caption: String, key: String, labels: Array[String], ids: Array) -> void:
	var picker := OptionButton.new()
	for label: String in labels:
		picker.add_item(label)
	picker.select(ids.find(values[key]))
	picker.item_selected.connect(func(index: int) -> void: commit(ids[index], key))
	row(caption).add_child(picker)

func slider(caption: String, key: String, low: int, high: int) -> void:
	var line := row(caption)
	var bar := HSlider.new()
	bar.custom_minimum_size.x = 84
	bar.min_value = low
	bar.max_value = high
	bar.step = 1
	bar.set_value_no_signal(values[key])
	bar.accessibility_name = caption
	line.add_child(bar)
	var current := Look.title(str(values[key]), 14, Look.IVORY)
	current.custom_minimum_size.x = 32
	line.add_child(current)
	bar.value_changed.connect(func(value: float) -> void:
		current.text = str(roundi(value))
		commit(roundi(value), key))

func commit(value: Variant, key: String) -> void:
	values[key] = value
	Preferences.apply(values)
	var result := Preferences.save(values)
	status.text = "Preferências salvas." if result == OK else "Falha ao salvar preferências."
	changed.emit(values)
