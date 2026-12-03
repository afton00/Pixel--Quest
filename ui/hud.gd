extends CanvasLayer

signal adjust_requested(channel: int, quantity: int)
signal test_requested
signal close_requested
signal quest_requested(action: int)
signal overlay_requested(key: StringName)
signal equip_requested(kit: int)
signal phrase_requested(index: int)
signal talent_requested
signal visual_requested(profile: int, dots: bool)
signal exp_requested(action: int, target: int)
signal advanced_command(code: int)
signal appearance_requested(slot: int, value: int)

const Expedition = preload("res://quests/expedition.gd")
const Look = preload("res://ui/components/hud_theme.gd")
const ValvePanel = preload("res://ui/components/irrigation_panel.gd")
const ValveScene = preload("res://ui/components/irrigation_panel.tscn")
const BagContents = preload("res://ui/components/inventory_contents.gd")
const BagScene = preload("res://ui/components/inventory_contents.tscn")
const CombatBook = preload("res://ui/components/combat_book.gd")
const AppearancePanel = preload("res://ui/components/appearance_panel.gd")
const World = preload("res://world/exploration.gd")

const Vigil = preload("res://quests/bell_vigil.gd")
const Quest = preload("res://quests/valley_quest.gd")
const MapView = preload("res://ui/valley_map.gd")
const PROFILE = preload("res://assets/interface/explorador.svg")
const GUIDE = preload("res://assets/interface/iara.svg")
const SWORD = preload("res://assets/textures/interface/blade.png")
const SHIELD = preload("res://assets/textures/interface/guard.png")
const DASH = preload("res://assets/textures/interface/dash.png")
const MAGIC = preload("res://assets/textures/interface/seal.png")


var status_label: Label
var visual_panel: PanelContainer
var video_tiers: OptionButton
var video_dither: CheckBox
var effect_status: Label
var region_title: Label
var weather_label: Label
var bag_panel: PanelContainer
var bag_contents: BagContents
var field_panel: PanelContainer
var field_text: Label
var field_action: Button
var expedition_text: Label
var expedition_objective: Label
var infobox := ""
var map_view: MapView
var portrait_name: Label
var mana_bar: ProgressBar
var energy_bar: ProgressBar
var xp_bar: ProgressBar
var xp_label: Label
var magic_label: Label
var guard_label: Label
var dialogue_panel: PanelContainer
var dialogue_action: Button
var dialogue_text: Label
var dialogue_choice: int = 0
var journal_panel: PanelContainer
var journal_text: Label
var gear_panel: PanelContainer
var gear_text: Label
var talent_panel: PanelContainer
var talent_button: Button
var talent_text: Label
var chat_panel: PanelContainer
var chat_history: Label
var chat_text: Array[String] = []
var quick_bar: HBoxContainer
var actor_locus: Control
var objective: Label
var current_objective: String = ""
var objective_title: Label
var vigil_text: Label
var vigil_objective: Label
var prompt: Label
var toast: Label
var toast_left: float = 0
var health: ProgressBar
var health_label: Label
var dash_label: Label
var attack_label: Label
var player_count: int = 0
var session_status: String = ""
var valve_panel: ValvePanel
var shade: ColorRect
var combat_book: CombatBook
var appearance_panel: AppearancePanel
var fieldwork_panel: PanelContainer
var fieldwork_title: Label
var fieldwork_observation: Label
var fieldwork_question: Label
var fieldwork_result: Label
var fieldwork_buttons: Array[Button] = []
var fieldwork_site: int = -1
var adjust_buttons: Array[Array]:
	get:
		return valve_panel.adjust_buttons

func _ready() -> void:
	layer = 2
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	combat_book = CombatBook.new()
	combat_book.command_requested.connect(advanced_command.emit)
	combat_book.close_requested.connect(close_overlay)
	make_region(root)
	make_objective(root)
	make_controls(root)
	make_valve(root)
	make_overlays()
	shade.add_child(combat_book)
	combat_book.hide()
	appearance_panel = AppearancePanel.new()
	appearance_panel.name = "Aparencia"
	appearance_panel.appearance_requested.connect(appearance_requested.emit)
	appearance_panel.close_requested.connect(close_overlay)
	shade.add_child(appearance_panel)
	appearance_panel.hide()
	show_quest(Quest.OFFERED)

func make_region(root: Control) -> void:
	var block := PanelContainer.new()
	block.position = Vector2(24, 24)
	block.custom_minimum_size.x = 179
	block.add_theme_stylebox_override("panel", Look.pixel_frame(12.0))
	root.add_child(block)
	var stack := VBoxContainer.new()
	block.add_child(stack)
	region_title = Look.title("VALE DO DESPERTAR", 13, Look.GOLD)
	stack.add_child(region_title)
	weather_label = Look.title("", 11, Look.MINT)
	weather_label.hide()
	stack.add_child(weather_label)
	map_view = MapView.new()
	stack.add_child(map_view)
	status_label = Look.title("", 11, Look.MUTED)
	stack.add_child(status_label)

func make_objective(root: Control) -> void:
	var block := PanelContainer.new()
	root.add_child(block)
	block.anchor_left = 1
	block.anchor_right = 1
	block.offset_left = -329
	block.offset_right = -24
	block.offset_top = 24
	block.add_theme_stylebox_override("panel", Look.pixel_frame(15.0))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 7)
	block.add_child(stack)
	stack.add_child(Look.title("◆   DIÁRIO DE MISSÕES    [ L ]", 12, Look.GOLD))
	objective_title = Look.title("Água para o Arquivo", 21, Look.IVORY)
	stack.add_child(objective_title)
	objective = Look.title("Encontre a comporta junto às hortas e restaure a irrigação.", 16, Look.MUTED)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(objective)
	vigil_objective = wrapped("", 13)
	vigil_objective.add_theme_color_override("font_color", Look.GOLD)
	stack.add_child(vigil_objective)
	vigil_objective.hide()
	expedition_objective = wrapped("", 13)
	expedition_objective.add_theme_color_override("font_color", Look.MINT)
	stack.add_child(expedition_objective)


func make_controls(root: Control) -> void:
	actor_locus = Control.new()
	actor_locus.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(actor_locus)
	actor_locus.draw.connect(draw_actor_locus)
	var bottom := VBoxContainer.new()
	root.add_child(bottom)
	bottom.anchor_left = 0.5
	bottom.anchor_right = 0.5
	bottom.anchor_top = 1
	bottom.anchor_bottom = 1
	bottom.offset_left = -356
	bottom.offset_right = 356
	bottom.offset_top = -18
	bottom.offset_bottom = -18
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.add_theme_constant_override("separation", 5)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast = world_label("")
	bottom.add_child(toast)
	prompt = world_label("")
	bottom.add_child(prompt)
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", Look.pixel_frame(10.0))
	bottom.add_child(strip)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 7)
	strip.add_child(line)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Look.style(Color("#30283c"), Color("#c29366"), 1.0, 3))
	line.add_child(frame)
	frame.add_child(texture(PROFILE, 68))
	var vitals := VBoxContainer.new()
	vitals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vitals.add_theme_constant_override("separation", 2)
	line.add_child(vitals)
	portrait_name = Look.title("EXPLORADOR", 15, Look.GOLD)
	vitals.add_child(portrait_name)
	health = meter(vitals, "PV", 100, Color("#ad5c63"))
	health_label = Look.title("", 12, Look.MUTED)
	vitals.get_child(1).add_child(health_label)
	mana_bar = meter(vitals, "PM", 80, Color("#8082c6"))
	energy_bar = meter(vitals, "EN", 100, Color("#be965a"))
	xp_bar = meter(vitals, "XP", 100, Color("#78a38b"))
	xp_label = Look.title("", 11, Look.MUTED)
	vitals.get_child(4).add_child(xp_label)
	effect_status = Look.title("", 11, Look.MINT)
	vitals.add_child(effect_status)
	attack_label = input_tile(line, SWORD, "J", "Ataque")
	guard_label = input_tile(line, SHIELD, "RMB / K", "Defesa")
	dash_label = input_tile(line, DASH, "ESPAÇO", "Esquiva")
	magic_label = input_tile(line, MAGIC, "F", "Selo")
	combat_book.make_hotbar(bottom)

	quick_bar = HBoxContainer.new()
	quick_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	quick_bar.add_theme_constant_override("separation", 6)
	bottom.add_child(quick_bar)
	quick_tool("Diário [L]", &"journal")
	quick_tool("Bolsa [B]", &"bag")
	quick_tool("Equip. [I]", &"gear")
	quick_tool("Aparência [U]", &"appearance")
	quick_tool("Talentos [T]", &"talent")
	quick_tool("Combate [P]", &"combat")
	quick_tool("Chat [C]", &"chat")
	quick_tool("Visual [V]", &"visual")
	quick_tool("Menu", &"menu")
	bottom.add_child(world_label("WASD / setas  mover     ·     E  interagir     ·     rolagem  zoom", 13))

func world_label(text: String, size: int = 16) -> Label:
	var label := Look.title(text, size, Look.IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	label.add_theme_color_override("font_outline_color", Color("#141321"))
	label.add_theme_constant_override("outline_size", 6)
	return label

func quick_tool(text: String, key: StringName) -> void:
	var action := Look.button(text)
	action.add_theme_font_size_override("font_size", 13)
	action.focus_mode = Control.FOCUS_NONE
	match key:
		&"combat":
			action.pressed.connect(toggle_combat_book)
		&"appearance":
			action.pressed.connect(toggle_appearance)
		_:
			action.pressed.connect(overlay_requested.emit.bind(key))
	quick_bar.add_child(action)

func texture(asset: Texture2D, side: int) -> TextureRect:
	var image := TextureRect.new()
	image.texture = asset
	image.custom_minimum_size = Vector2(side, side)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image

func meter(parent: VBoxContainer, key: String, max_value: float, color: Color) -> ProgressBar:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	parent.add_child(row)
	var legend := Look.title(key, 11, Look.MUTED)
	legend.custom_minimum_size.x = 17
	row.add_child(legend)
	var fill := ProgressBar.new()
	fill.max_value = max_value
	fill.show_percentage = false
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fill.custom_minimum_size.y = 8
	fill.add_theme_stylebox_override("background", Look.style(Color("#302c3b"), Color("#43394c"), 1.0, 0))
	fill.add_theme_stylebox_override("fill", Look.style(color, color.lightened(0.2), 1.0, 0))
	row.add_child(fill)
	return fill

func input_tile(parent: Control, icon: Texture2D, key: String, name_text: String) -> Label:
	var plate := PanelContainer.new()
	plate.custom_minimum_size.x = 71
	plate.add_theme_stylebox_override("panel", Look.style(Color("#292435"), Look.LINE, 1.0, 4))
	parent.add_child(plate)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 1)
	plate.add_child(stack)
	stack.add_child(Look.title(key, 11, Look.GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	stack.add_child(texture(icon, 34))
	var action := Look.title(name_text, 13, Look.IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	stack.add_child(action)
	return action

func make_valve(root: Control) -> void:
	shade = ColorRect.new()
	shade.color = Color(0.030, 0.024, 0.054, 0.74)
	root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	valve_panel = ValveScene.instantiate() as ValvePanel
	shade.add_child(valve_panel)
	valve_panel.close_requested.connect(close_requested.emit)
	valve_panel.adjust_requested.connect(adjust_requested.emit)
	valve_panel.test_requested.connect(test_requested.emit)
	set_valve_open(false)

func show_irrigation(model: Node) -> void:
	valve_panel.show_irrigation(model)

func set_valve_open(open: bool) -> void:
	if open:
		close_overlay()
	shade.visible = open
	valve_panel.visible = open
	prompt.visible = not open
	if open:
		valve_panel.run_button.grab_focus()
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
	if session_status in ["SESSÃO MULTIPLAYER LOCAL", "SESSÃO PRIVADA TLS"]:
		status_label.text += "  ·  %d/%d" % [player_count, 12]

func show_actor(actor: CharacterBody3D, camera: Camera3D) -> void:
	appearance_panel.show_actor(actor, get_physics_process_delta_time())
	portrait_name.text = "%s  ·  NÍV. %d" % [actor.alias, 1 + floori(actor.experience / 100.0)]
	health.max_value = actor.max_health()
	mana_bar.max_value = actor.max_mana()
	energy_bar.max_value = actor.max_energy()
	health.value = actor.health
	health_label.text = "%d/%d" % [actor.health, actor.max_health()]
	mana_bar.value = actor.mana
	energy_bar.value = actor.energy
	xp_bar.value = actor.experience % 100
	xp_label.text = "%d/100" % (actor.experience % 100)
	dash_label.text = "Esquiva" if actor.dash_cooldown <= 0.02 else "%.1fs" % actor.dash_cooldown
	attack_label.text = "Ataque" if actor.attack_cooldown <= 0.02 else "%.1fs" % actor.attack_cooldown
	magic_label.text = "Selo" if actor.magic_cooldown <= 0.02 else "%.1fs" % actor.magic_cooldown
	guard_label.text = "Bloqueando" if actor.guarding else "Defesa"
	var status := "Defesa ativa" if actor.guarding else ""
	if actor.bag.charm:
		status = "Amuleto equipado" if status.is_empty() else status + "  ·  Amuleto equipado"
	if actor.mounted:
		status = "Cedrilho de Trilha  ·  M desmontar"
	if actor.health <= 30:
		status = "PV críticos" if status.is_empty() else status + "  ·  PV críticos"
	effect_status.visible = not status.is_empty()
	effect_status.text = status
	map_view.walker = actor.global_position
	map_view.queue_redraw()
	actor_locus.position = camera.unproject_position(actor.global_position + Vector3(0, .15, 0))
	actor_locus.queue_redraw()
	if gear_panel.visible:
		gear_text.text = "Equipado: %s" % ("Batedor do Musgo" if actor.kit == 1 else "Vigia da Cinza")
	if talent_panel.visible:
		talent_button.disabled = actor.quest_stage != Quest.DONE or actor.trail_step
		talent_text.text = "Passo de Trilha reduz o custo da esquiva de 25 para 19 EN."
		if actor.trail_step:
			talent_text.text += "\nTalento ativo."
		elif actor.quest_stage != Quest.DONE:
			talent_text.text += "\nConclua Água para o Arquivo para liberar este talento."

func draw_actor_locus() -> void:
	var health_ratio := float(health.value) / health.max_value
	var mana_ratio := float(mana_bar.value) / mana_bar.max_value
	for band: int in range(2):
		var start := 0.20 if band == 0 else 1.74
		var span := 1.08
		actor_locus.draw_arc(Vector2.ZERO, 34, start, start + span, 18, Color("#201c2a"), 5.0, true)
		var ratio := mana_ratio if band == 0 else health_ratio
		actor_locus.draw_arc(Vector2.ZERO, 34, start, start + span * ratio, 18,
			Color("#a49be1") if band == 0 else Color("#d48084"), 2.5, true)

func make_overlays() -> void:
	dialogue_panel = overlay("Iara Vidal", GUIDE)
	var stack := dialogue_panel.get_node("Conteudo") as VBoxContainer
	dialogue_text = wrapped("", 17)
	stack.add_child(dialogue_text)
	dialogue_action = Look.button("Aceitar missão")
	stack.add_child(dialogue_action)
	dialogue_action.pressed.connect(func() -> void:
		quest_requested.emit(dialogue_choice)
		close_overlay())
	journal_panel = overlay("Diário de missões")
	stack = journal_panel.get_node("Conteudo")
	stack.add_child(Look.title(Quest.DEFINITION.title, 20, Look.GOLD))
	journal_text = wrapped("", 17)
	stack.add_child(journal_text)
	vigil_text = wrapped("", 15)
	stack.add_child(vigil_text)
	expedition_text = wrapped("", 15)
	stack.add_child(expedition_text)
	gear_panel = overlay("Equipamento")
	stack = gear_panel.get_node("Conteudo")
	gear_text = wrapped("", 16)
	stack.add_child(gear_text)
	for index in range(2):
		var kit_button := Look.button(["Vigia da Cinza · Espada e escudo", "Batedor do Musgo · Malho e broquel"][index])
		kit_button.pressed.connect(func() -> void: equip_requested.emit(index))
		stack.add_child(kit_button)
	var avatar_button := Look.button("Editar aparência · U")
	avatar_button.pressed.connect(toggle_appearance)
	stack.add_child(avatar_button)
	talent_panel = overlay("Talentos")
	stack = talent_panel.get_node("Conteudo")
	talent_text = wrapped("", 17)
	stack.add_child(talent_text)
	talent_button = Look.button("Aprender Passo de Trilha")
	talent_button.pressed.connect(func() -> void: talent_requested.emit())
	stack.add_child(talent_button)
	make_bag_overlay()
	make_visual_overlay()
	field_panel = overlay("Vila do Despertar")
	var field := field_panel.get_node("Conteudo") as VBoxContainer
	field_text = wrapped("", 17)
	field.add_child(field_text)
	field_action = Look.button("Registrar percurso")
	field_action.pressed.connect(func() -> void:
		exp_requested.emit(Expedition.MIRO, 0)
		close_overlay())
	field.add_child(field_action)
	make_fieldwork_overlay()
	chat_panel = overlay("Chat da sessão")
	stack = chat_panel.get_node("Conteudo")
	chat_history = wrapped("Mensagens rápidas entre exploradores na sessão local.", 15)
	stack.add_child(chat_history)
	for index in range(4):
		var phrase := Look.button(["Olá!", "Vamos à comporta.", "Boa partida!", "Preciso de ajuda no pátio."][index])
		phrase.pressed.connect(func() -> void: phrase_requested.emit(index))
		stack.add_child(phrase)

func overlay(header: String, icon: Texture2D = null) -> PanelContainer:
	var panel := PanelContainer.new()
	shade.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -285
	panel.offset_right = 285
	panel.offset_top = -132
	panel.add_theme_stylebox_override("panel", Look.pixel_frame(19.0))
	var stack := VBoxContainer.new()
	stack.name = "Conteudo"
	stack.add_theme_constant_override("separation", 11)
	panel.add_child(stack)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	stack.add_child(row)
	if icon != null:
		row.add_child(texture(icon, 54))
	var name_label := Look.title(header, 26, Look.IVORY)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var close := Look.button("Fechar · Esc")
	close.pressed.connect(close_overlay)
	row.add_child(close)
	panel.hide()
	return panel

func wrapped(text: String, font_size: int) -> Label:
	var copy := Look.title(text, font_size, Look.IVORY)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return copy

func close_overlay() -> void:
	for panel in [valve_panel, dialogue_panel, journal_panel, gear_panel, talent_panel, chat_panel, bag_panel, field_panel, fieldwork_panel, visual_panel, combat_book, appearance_panel]:
		if panel != null:
			panel.hide()
	shade.hide()
	prompt.show()
	get_viewport().gui_release_focus()

func open_overlay(panel: PanelContainer) -> void:
	close_overlay()
	shade.show()
	panel.show()
	prompt.hide()

func set_appearance(values: PackedInt32Array, available: bool) -> void:
	appearance_panel.receive(values, available)

func toggle_appearance() -> void:
	if appearance_panel.visible:
		close_overlay()
	else:
		open_overlay(appearance_panel)
		appearance_panel.focus_entry()

func set_advanced_combat(state: Dictionary) -> void:
	combat_book.receive(state)

func toggle_combat_book() -> void:
	if combat_book.visible:
		close_overlay()
	else:
		open_overlay(combat_book)
		combat_book.focus_entry()

func show_quest(stage: int) -> void:
	var steps := ["Missão disponível", "Em andamento", "Pronta para entregar", "Concluída"]
	current_objective = Quest.DEFINITION.objectives[stage]
	objective.text = current_objective
	journal_text.text = "%s\n\n%s" % [steps[stage], Quest.DEFINITION.objectives[stage]]

func open_dialogue(stage: int) -> void:
	open_overlay(dialogue_panel)
	dialogue_text.text = Quest.SPEECH[stage]
	dialogue_choice = 1 if stage == Quest.RETURN else 0
	dialogue_action.visible = stage == Quest.OFFERED or stage == Quest.RETURN
	dialogue_action.text = "Registrar reparo" if stage == Quest.RETURN else "Aceitar missão"
	if dialogue_action.visible:
		dialogue_action.grab_focus()

func add_phrase(alias: String, line: String) -> void:
	chat_text.append("%s · %s" % [alias, line])
	if chat_text.size() > 5:
		chat_text.pop_front()
	chat_history.text = "\n".join(chat_text)
	show_toast(chat_text.back())

func show_toast(message: String) -> void:
	toast.text = message
	toast_left = 2.0

func make_fieldwork_overlay() -> void:
	fieldwork_panel = overlay("Caderno de campo")
	var column := fieldwork_panel.get_node("Conteudo") as VBoxContainer
	fieldwork_title = Look.title("", 20, Look.GOLD)
	column.add_child(fieldwork_title)
	fieldwork_observation = wrapped("", 15)
	column.add_child(fieldwork_observation)
	fieldwork_question = wrapped("", 16)
	column.add_child(fieldwork_question)
	for index in range(3):
		var answer := Look.button("")
		answer.clip_text = true
		answer.pressed.connect(func() -> void:
			exp_requested.emit(World.ANSWER, World.answer_target(fieldwork_site, index)))
		column.add_child(answer)
		fieldwork_buttons.append(answer)
	fieldwork_result = wrapped("", 15)
	fieldwork_result.add_theme_color_override("font_color", Look.MINT)
	column.add_child(fieldwork_result)

func show_exploration_feedback(result: Dictionary) -> void:
	var site_index: Variant = result.get("site")
	var message := String(result.get("message", ""))
	if site_index is not int or site_index < 0 or site_index >= World.SITES.size():
		show_toast(message)
		return
	if message.is_empty():
		var site := World.SITES[site_index]
		fieldwork_site = site_index
		fieldwork_title.text = site.title
		fieldwork_observation.text = site.observation
		fieldwork_question.text = site.question
		fieldwork_result.text = ""
		for index in fieldwork_buttons.size():
			var button := fieldwork_buttons[index]
			button.visible = index < site.answers.size()
			button.disabled = false
			if button.visible:
				button.text = site.answers[index]
		open_overlay(fieldwork_panel)
	elif fieldwork_panel.visible and fieldwork_site == site_index:
		fieldwork_result.text = message + ("\nDomínio registrado no caderno." if result.get("mastered", false) else "")
		for button in fieldwork_buttons:
			button.disabled = result.get("passed", false)

func show_region_context(title: String, forest: bool, weather: Dictionary) -> void:
	region_title.text = title.to_upper()
	weather_label.visible = forest
	map_view.forest = forest
	if not forest:
		return
	var names := {"clear": "Céu aberto", "breeze": "Vento no dossel", "rain": "Chuva", "mist": "Neblina"}
	var minutes := int(float(weather.get("hour", 0.0)) * 60.0)
	weather_label.text = "%02d:%02d  ·  %s" % [floori(minutes / 60.0), minutes % 60, names.get(weather.get("weather", ""), "")]

func _process(delta: float) -> void:
	if toast_left > 0:
		toast_left -= delta
		if toast_left <= 0:
			toast.text = ""

func show_vigil(online: bool, unlocked: bool, done: bool, mask: int, amount: float) -> void:
	vigil_objective.visible = online and unlocked and not done
	if done:
		vigil_text.text = "A Vigília dos Dois Sinos · Concluída · +40 XP"
	elif not online:
		vigil_text.text = "A Vigília dos Dois Sinos · Disponível em sessão com dois jogadores."
	elif not unlocked:
		vigil_text.text = "A Vigília dos Dois Sinos · Abre quando a irrigação for restaurada."
	else:
		var pads := int((mask & 1) != 0) + int((mask & 2) != 0)
		var prompt_text := "%d/2 placas · %.1f/3 s" % [pads, amount * Vigil.HOLD_SECONDS]
		vigil_objective.text = "Dois Sinos · " + prompt_text
		vigil_text.text = "A Vigília dos Dois Sinos\nOeste e Leste precisam soar juntos. Fique em uma placa e peça ao outro explorador para manter a outra por três segundos.\n" + prompt_text

func make_bag_overlay() -> void:
	bag_panel = overlay("Bolsa do explorador")
	bag_contents = BagScene.instantiate() as BagContents
	bag_panel.get_node("Conteudo").add_child(bag_contents)
	bag_contents.item_requested.connect(func(index: int) -> void:
		exp_requested.emit(Expedition.USE, index))

func open_cartographer(stage: int) -> void:
	open_overlay(field_panel)
	var lines: Array[String] = [
		"Sou Miro, cartógrafo do Arquivo. Norte fica no alto da carta. Comece na ponte oeste, atravesse a vila rumo à colina leste e siga para o marco norte. Repare como a rota é uma sequência de pontos reconhecíveis.",
		"Comece pela ponte oeste, perto do rio.",
		"Agora siga para a colina leste, do outro lado da vila.",
		"Procure o marco norte, no caminho do Arquivo.",
		"Você confirmou os três marcos. Aqui está a Carta do Vale. Ela mostra a Cisterna das Marés, junto ao Arquivo.",
		"A carta está na sua bolsa. A entrada da Cisterna fica além do portão da irrigação.",
	]
	field_text.text = lines[stage]
	field_action.visible = stage == 0 or stage == 4
	field_action.text = "Aceitar percurso" if stage == 0 else "Receber a Carta do Vale"

func open_herbalist() -> void:
	open_overlay(field_panel)
	field_text.text = "Sou Ayla. As folhas claras ao redor das barracas são Folhas de Bruma. Colha com E e use na bolsa quando precisar recuperar vida."
	field_action.hide()

func show_campaign(actor: CharacterBody3D, underground: bool, phase: int, switches: int, online: bool, forest: bool = false) -> void:
	var state: RefCounted = actor.bag
	var line := ""
	if underground:
		var tasks: Array[String] = ["Derrote os dois guardiões.",
			"Abra as duas válvulas. %s  ·  %d/2" % ["Uma por explorador." if online else "Acione uma de cada vez.", int((switches & 1) != 0) + int((switches & 2) != 0)],
			"Derrote o Guardião das Marés.", "Abra o tesouro na sala do Guardião."]
		line = "Cisterna · " + tasks[phase]
	else:
		var hints: Array[String] = ["Fale com Miro junto à trilha norte.", "Registre a ponte oeste.",
			"Registre a colina leste.", "Registre o marco norte.", "Volte a Miro.", "Leve a carta à Cisterna pelo Arquivo."]
		line = "Mapa do Vale · " + hints[state.map_stage]
	if state.cleared and (not underground or phase == 3):
		line = "Cisterna das Marés · Concluída"
	if line != infobox:
		infobox = line
		expedition_text.text = line
	var region_note := line.trim_prefix("Cisterna · ") if underground else line
	expedition_objective.text = "Marcos de viagem · E para interagir" if forest else region_note
	objective.visible = not underground
	if forest:
		objective_title.text = "Caderno de campo"
		objective.text = "Siga a trilha até a estação e examine o córrego, a clareira e a crista."
	else:
		objective_title.text = "Cisterna das Marés" if underground else "Água para o Arquivo"
		objective.text = current_objective
	map_view.underground = underground
	map_view.cartography = state.map_stage
	if bag_panel.visible:
		bag_contents.show_inventory(actor.bag, actor.health >= actor.max_health())

func make_visual_overlay() -> void:
	visual_panel = overlay("Aparência Pixel 3D")
	var stack := visual_panel.get_node("Conteudo") as VBoxContainer
	stack.add_child(wrapped("Perfil de renderização do mundo. A interface permanece nítida.", 15))
	video_tiers = OptionButton.new()
	for label in ["Econômico", "Equilibrado", "Detalhado"]:
		video_tiers.add_item(label)
	stack.add_child(video_tiers)
	video_dither = CheckBox.new()
	video_dither.text = "Dithering suave nas transições"
	stack.add_child(video_dither)
	video_tiers.item_selected.connect(func(index: int) -> void: visual_requested.emit(index, video_dither.button_pressed))
	video_dither.toggled.connect(func(on: bool) -> void: visual_requested.emit(video_tiers.selected, on))

func set_visual_settings(index: int, dots: bool) -> void:
	video_tiers.select(index)
	video_dither.set_pressed_no_signal(dots)
