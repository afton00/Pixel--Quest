extends VBoxContainer

signal choice(command: int, target: int)
signal locate(code: int)

const Dialogue = preload("res://characters/npcs/resident_dialogue.gd")
const Look = preload("res://ui/components/hud_theme.gd")
const Portraits = preload("res://characters/npcs/resident_portraits.gd")
const Routine = preload("res://characters/npcs/resident_routine.gd")
const PortraitStage = preload("res://ui/components/resident_portrait_stage.gd")

var portrait: TextureRect
var identity: Label
var details: Label
var line: Label
var answers: VBoxContainer
var history_box: RichTextLabel
var history_toggle: Button
var code := 0
var _time := 0.0
var _typewriter := true
var _raw_history := PackedStringArray()
var _last_sent := 0
var directory: ItemList
var locate_button: Button
var _portrait_stage: PortraitStage

func _ready() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	portrait = TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.custom_minimum_size = Vector2(184, 184)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(portrait)
	var prose := VBoxContainer.new()
	prose.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prose.add_theme_constant_override("separation", 8)
	row.add_child(prose)
	identity = Look.copy("", 25, Look.GOLD)
	details = Look.copy("", 15, Look.MINT)
	line = Look.copy("", 16, Look.IVORY)
	line.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	for item in [identity, details, line]:
		prose.add_child(item)
	answers = VBoxContainer.new()
	answers.add_theme_constant_override("separation", 6)
	add_child(answers)
	history_toggle = Look.button("Histórico")
	history_toggle.pressed.connect(toggle_history)
	add_child(history_toggle)
	history_box = RichTextLabel.new()
	history_box.custom_minimum_size.y = 122
	history_box.scroll_following = true
	add_child(history_box)
	history_box.hide()
	directory = ItemList.new()
	directory.custom_minimum_size.y = 147.0
	directory.accessibility_name = "Moradores"
	directory.item_selected.connect(func(_index: int) -> void: locate_button.disabled = false)
	add_child(directory)
	directory.hide()
	locate_button = Look.button("Marcar localização")
	locate_button.pressed.connect(func() -> void:
		var pick := directory.get_selected_items()
		if not pick.is_empty():
			locate.emit(int(directory.get_item_metadata(pick[0]))))
	add_child(locate_button)
	locate_button.hide()

func show_directory(city: Resource, people: Array) -> void:
	reset_view()
	code = 0
	identity.text = "Moradores · " + String(city.title.get_slice(" · ", city.title.get_slice_count(" · ") - 1))
	details.text = "Hora e local mudam ao longo do dia."
	line.text = "Marque um morador no minimapa. Se ele estiver dentro de um lote, a marca indica o endereço da entrada."
	line.visible_ratio = 1
	portrait.hide()
	history_toggle.hide()
	directory.clear()
	for resident in people:
		if not resident.initialized:
			continue
		var detail: String = city.lots[resident.indoor_lot].name if resident.indoor_lot >= 0 else Routine.LABELS[resident.state]
		directory.add_item("%s · %s" % [resident.citizen.name, detail])
		directory.set_item_metadata(directory.item_count - 1, resident.citizen.code)
	locate_button.disabled = true
	directory.show()
	locate_button.show()
	directory.grab_focus()

func show_ranger(hour: float, storm: bool, station_known: bool, animated: bool) -> void:
	reset_view()
	code = 0
	identity.text = "Patrulheira das Nascentes"
	details.text = "Estação dos Rastros · Patrulha florestal"
	portrait.texture = Portraits.ranger()
	portrait.show()
	history_toggle.hide()
	_typewriter = animated
	_time = 0.0
	line.visible_ratio = 0.0 if animated else 1.0
	var opening := "Vigio o córrego quando a trilha escurece. A corrente ainda carrega sinais da chuva de ontem." if hour >= 19.0 or hour < 6.0 else "Se você ficar um minuto parado, a floresta muda de som. Foi assim que achei a passagem por cima das raízes."
	if storm:
		opening = "A chuva empurrou a ronda para o abrigo. Daqui embaixo ainda consigo comparar o nível das margens."
	line.text = opening + ("\n\nO mapa da Estação já está com você. Compare a clareira, a crista e o leito do córrego." if station_known else "\n\nA Estação dos Rastros tem um mapa do percurso. Examine a placa para preparar sua visita.")

func layout_picker(candidates: Array) -> void:
	reset_view()
	code = 0
	identity.text = "Moradores próximos"
	details.text = ""
	line.text = "Com quem você quer conversar?"
	line.visible_ratio = 1.0
	portrait.hide()
	history_toggle.hide()
	for actor in candidates:
		var entry: Dictionary = actor.citizen
		add_option("%s · %s" % [entry.name, Routine.LABELS[actor.state]], Dialogue.OPEN, entry.code)
	focus_answer()

func show_page(page: Dictionary, animated: bool) -> void:
	var citizen := Dialogue.Catalog.find(int(page.get("npc", -1)))
	if citizen.is_empty():
		return
	reset_view()
	code = 0 if page.has("sample") else int(citizen.code)
	portrait.texture = Portraits.find(citizen)
	if page.has("performance") and DisplayServer.get_name() != "headless":
		if _portrait_stage == null:
			_portrait_stage = PortraitStage.new()
			add_child(_portrait_stage)
		_portrait_stage.display(citizen, page.performance)
		portrait.texture = _portrait_stage.get_texture()
	portrait.show()
	identity.text = citizen.name
	var trust: int = int(page.get("trust", 0))
	var relation := "Amizade" if page.get("friendship", false) else ("Cautela" if trust <= 1 else "Conhecidos")
	details.text = "%s · %d anos" % [citizen.job, citizen.age]
	if code != 0:
		details.text += "\n%s · Confiança %d/6 · Reputação %d" % [relation, trust, page.get("reputation", 0)]
	line.text = String(page.get("sample", page.get("line", "")))
	_raw_history = page.get("history", PackedStringArray())
	history_toggle.visible = not _raw_history.is_empty()
	_typewriter = animated
	_time = 0
	line.visible_ratio = 0.0 if animated else 1.0
	for item in page.get("choices", []):
		add_option(String(item.label), Dialogue.CHOOSE, code * Dialogue.CHOICES + int(item.code))
	for trial in page.get("trials", []):
		add_option(String(trial.label), Dialogue.TRIAL, int(citizen.code) * 2 + int(trial.code))
	focus_answer()

func reset_view() -> void:
	_last_sent = 0
	directory.hide()
	locate_button.hide()
	history_box.hide()
	history_toggle.text = "Histórico"
	for child in answers.get_children():
		answers.remove_child(child)
		child.queue_free()

func add_option(text: String, command: int, target: int) -> void:
	var button := Look.button(text)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.pressed.connect(func() -> void:
		if Time.get_ticks_msec() - _last_sent < 175:
			return
		_last_sent = Time.get_ticks_msec()
		show_entire_line()
		choice.emit(command, target))
	answers.add_child(button)

func focus_answer() -> void:
	if answers.get_child_count() > 0:
		var first := answers.get_child(0) as Button
		first.grab_focus()

func show_entire_line() -> bool:
	if line.visible_ratio >= 1.0:
		return false
	line.visible_ratio = 1
	return true

func toggle_history() -> void:
	history_box.visible = not history_box.visible
	history_toggle.text = "Fechar histórico" if history_box.visible else "Histórico"
	if history_box.visible:
		history_box.text = "\n\n".join(_raw_history)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var speaking := _typewriter and line.visible_ratio < 1.0
	if speaking:
		_time += delta
		line.visible_characters = mini(line.get_total_character_count(), floori(_time * 65.0))
	if _portrait_stage != null and portrait.texture is ViewportTexture:
		_portrait_stage.read_frame(delta, line.visible_characters, speaking)
