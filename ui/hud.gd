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

const Expedition = preload("res://quests/expedition.gd")
const Bag = preload("res://items/bag.gd")
const Coast = preload("res://world/cistern.gd")

const Vigil = preload("res://quests/bell_vigil.gd")
const Quest = preload("res://quests/valley_quest.gd")
const MapView = preload("res://ui/valley_map.gd")
const PROFILE = preload("res://assets/interface/explorador.svg")
const GUIDE = preload("res://assets/interface/iara.svg")
const FRAME = preload("res://assets/textures/interface/bronze_frame.png")
const SWORD = preload("res://assets/textures/interface/blade.png")
const SHIELD = preload("res://assets/textures/interface/guard.png")
const DASH = preload("res://assets/textures/interface/dash.png")
const MAGIC = preload("res://assets/textures/interface/seal.png")

const GOLD := Color("#e8be88")
const IVORY := Color("#fbebc9")
const MINT := Color("#94e3c6")
const MUTED := Color("#c1b3bd")
const INK := Color("#1b1b28")
const LINE := Color("#82694f")

var status_label: Label
var visual_panel: PanelContainer
var video_tiers: OptionButton
var video_dither: CheckBox
var effect_status: Label
var region_title: Label
var bag_panel: PanelContainer
var field_panel: PanelContainer
var field_text: Label
var field_action: Button
var expedition_text: Label
var expedition_objective: Label
var item_details: Array[Label] = []
var item_buttons: Array[Button] = []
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
var valve_panel: PanelContainer
var shade: ColorRect
var flow_labels: Array[Label] = []
var per_bed_labels: Array[Label] = []
var adjust_buttons: Array[Array] = []
var valve_feedback: Label
var reservoir_label: Label
var run_button: Button

func _ready() -> void:
	layer = 2
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	make_region(root)
	make_objective(root)
	make_controls(root)
	make_valve(root)
	make_overlays()
	show_quest(Quest.OFFERED)

func make_region(root: Control) -> void:
	var block := PanelContainer.new()
	block.position = Vector2(24, 24)
	block.custom_minimum_size.x = 179
	block.add_theme_stylebox_override("panel", pixel_frame(12.0))
	root.add_child(block)
	var stack := VBoxContainer.new()
	block.add_child(stack)
	region_title = title("VALE DO DESPERTAR", 13, GOLD)
	stack.add_child(region_title)
	map_view = MapView.new()
	stack.add_child(map_view)
	status_label = title("", 11, MUTED)
	stack.add_child(status_label)

func make_objective(root: Control) -> void:
	var block := PanelContainer.new()
	root.add_child(block)
	block.anchor_left = 1
	block.anchor_right = 1
	block.offset_left = -329
	block.offset_right = -24
	block.offset_top = 24
	block.add_theme_stylebox_override("panel", pixel_frame(15.0))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 7)
	block.add_child(stack)
	stack.add_child(title("◆   DIÁRIO DE MISSÕES    [ L ]", 12, GOLD))
	objective_title = title("Água para o Arquivo", 21, IVORY)
	stack.add_child(objective_title)
	objective = title("Encontre a comporta junto às hortas e restaure a irrigação.", 16, MUTED)
	objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(objective)
	vigil_objective = wrapped("", 13)
	vigil_objective.add_theme_color_override("font_color", GOLD)
	stack.add_child(vigil_objective)
	vigil_objective.hide()
	expedition_objective = wrapped("", 13)
	expedition_objective.add_theme_color_override("font_color", MINT)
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
	strip.add_theme_stylebox_override("panel", pixel_frame(10.0))
	bottom.add_child(strip)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 7)
	strip.add_child(line)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", style(Color("#30283c"), Color("#c29366"), 1.0, 3))
	line.add_child(frame)
	frame.add_child(texture(PROFILE, 68))
	var vitals := VBoxContainer.new()
	vitals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vitals.add_theme_constant_override("separation", 2)
	line.add_child(vitals)
	portrait_name = title("EXPLORADOR", 15, GOLD)
	vitals.add_child(portrait_name)
	health = meter(vitals, "PV", 100, Color("#ad5c63"))
	health_label = title("", 12, MUTED)
	vitals.get_child(1).add_child(health_label)
	mana_bar = meter(vitals, "PM", 80, Color("#8082c6"))
	energy_bar = meter(vitals, "EN", 100, Color("#be965a"))
	xp_bar = meter(vitals, "XP", 100, Color("#78a38b"))
	xp_label = title("", 11, MUTED)
	vitals.get_child(4).add_child(xp_label)
	effect_status = title("", 11, MINT)
	vitals.add_child(effect_status)
	attack_label = input_tile(line, SWORD, "J", "Ataque")
	guard_label = input_tile(line, SHIELD, "RMB / K", "Defesa")
	dash_label = input_tile(line, DASH, "ESPAÇO", "Esquiva")
	magic_label = input_tile(line, MAGIC, "F", "Selo")

	quick_bar = HBoxContainer.new()
	quick_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	quick_bar.add_theme_constant_override("separation", 6)
	bottom.add_child(quick_bar)
	quick_tool("Diário [L]", &"journal")
	quick_tool("Bolsa [B]", &"bag")
	quick_tool("Equip. [I]", &"gear")
	quick_tool("Talentos [T]", &"talent")
	quick_tool("Chat [C]", &"chat")
	quick_tool("Visual [V]", &"visual")
	quick_tool("Menu", &"menu")
	bottom.add_child(world_label("WASD / setas  mover     ·     E  interagir     ·     rolagem  zoom", 13))

func world_label(text: String, size: int = 16) -> Label:
	var label := title(text, size, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	label.add_theme_color_override("font_outline_color", Color("#141321"))
	label.add_theme_constant_override("outline_size", 6)
	return label

func quick_tool(text: String, key: StringName) -> void:
	var action := button(text)
	action.add_theme_font_size_override("font_size", 13)
	action.focus_mode = Control.FOCUS_NONE
	action.pressed.connect(func() -> void: overlay_requested.emit(key))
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
	var legend := title(key, 11, MUTED)
	legend.custom_minimum_size.x = 17
	row.add_child(legend)
	var fill := ProgressBar.new()
	fill.max_value = max_value
	fill.show_percentage = false
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fill.custom_minimum_size.y = 8
	fill.add_theme_stylebox_override("background", style(Color("#302c3b"), Color("#43394c"), 1.0, 0))
	fill.add_theme_stylebox_override("fill", style(color, color.lightened(0.2), 1.0, 0))
	row.add_child(fill)
	return fill

func input_tile(parent: Control, icon: Texture2D, key: String, name_text: String) -> Label:
	var plate := PanelContainer.new()
	plate.custom_minimum_size.x = 71
	plate.add_theme_stylebox_override("panel", style(Color("#292435"), LINE, 1.0, 4))
	parent.add_child(plate)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 1)
	plate.add_child(stack)
	stack.add_child(title(key, 11, GOLD, HORIZONTAL_ALIGNMENT_CENTER))
	stack.add_child(texture(icon, 34))
	var action := title(name_text, 13, IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	stack.add_child(action)
	return action

func make_valve(root: Control) -> void:
	shade = ColorRect.new()
	shade.color = Color(0.030, 0.024, 0.054, 0.74)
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
	background.add_theme_stylebox_override("panel", style(Color("#2d293b"), LINE, 1.0, 11))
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


func set_valve_open(open: bool) -> void:
	if open:
		close_overlay()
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
	if session_status in ["SESSÃO MULTIPLAYER LOCAL", "SESSÃO PRIVADA TLS"]:
		status_label.text += "  ·  %d/%d" % [player_count, 12]

func show_actor(actor: CharacterBody3D, camera: Camera3D) -> void:
	portrait_name.text = "%s  ·  NÍV. %d" % [actor.alias, 1 + floori(actor.experience / 100.0)]
	health.value = actor.health
	health_label.text = "%d/100" % actor.health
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
	var health_ratio := float(health.value) / 100.0
	var mana_ratio := float(mana_bar.value) / 80.0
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
	dialogue_action = button("Aceitar missão")
	stack.add_child(dialogue_action)
	dialogue_action.pressed.connect(func() -> void:
		quest_requested.emit(dialogue_choice)
		close_overlay())
	journal_panel = overlay("Diário de missões")
	stack = journal_panel.get_node("Conteudo")
	stack.add_child(title(Quest.TITLE, 20, GOLD))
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
		var kit_button := button(["Vigia da Cinza · Espada e escudo", "Batedor do Musgo · Malho e broquel"][index])
		kit_button.pressed.connect(func() -> void: equip_requested.emit(index))
		stack.add_child(kit_button)
	talent_panel = overlay("Talentos")
	stack = talent_panel.get_node("Conteudo")
	talent_text = wrapped("", 17)
	stack.add_child(talent_text)
	talent_button = button("Aprender Passo de Trilha")
	talent_button.pressed.connect(func() -> void: talent_requested.emit())
	stack.add_child(talent_button)
	make_bag_overlay()
	make_visual_overlay()
	field_panel = overlay("Vila do Despertar")
	var field := field_panel.get_node("Conteudo") as VBoxContainer
	field_text = wrapped("", 17)
	field.add_child(field_text)
	field_action = button("Registrar percurso")
	field_action.pressed.connect(func() -> void:
		exp_requested.emit(Expedition.MIRO, 0)
		close_overlay())
	field.add_child(field_action)
	chat_panel = overlay("Chat da sessão")
	stack = chat_panel.get_node("Conteudo")
	chat_history = wrapped("Mensagens rápidas entre exploradores na sessão local.", 15)
	stack.add_child(chat_history)
	for index in range(4):
		var phrase := button(["Olá!", "Vamos à comporta.", "Boa partida!", "Preciso de ajuda no pátio."][index])
		phrase.pressed.connect(func() -> void: phrase_requested.emit(index))
		stack.add_child(phrase)

func overlay(header: String, icon: Texture2D = null) -> PanelContainer:
	var panel := PanelContainer.new()
	shade.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -285
	panel.offset_right = 285
	panel.offset_top = -132
	panel.add_theme_stylebox_override("panel", pixel_frame(19.0))
	var stack := VBoxContainer.new()
	stack.name = "Conteudo"
	stack.add_theme_constant_override("separation", 11)
	panel.add_child(stack)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	stack.add_child(row)
	if icon != null:
		row.add_child(texture(icon, 54))
	var name_label := title(header, 26, IVORY)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var close := button("Fechar · Esc")
	close.pressed.connect(close_overlay)
	row.add_child(close)
	panel.hide()
	return panel

func wrapped(text: String, font_size: int) -> Label:
	var copy := title(text, font_size, IVORY)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return copy

func close_overlay() -> void:
	for panel in [valve_panel, dialogue_panel, journal_panel, gear_panel, talent_panel, chat_panel, bag_panel, field_panel, visual_panel]:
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

func show_quest(stage: int) -> void:
	var steps := ["Missão disponível", "Em andamento", "Pronta para entregar", "Concluída"]
	objective.text = Quest.OBJECTIVES[stage]
	journal_text.text = "%s\n\n%s" % [steps[stage], Quest.OBJECTIVES[stage]]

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
	control.add_theme_stylebox_override("normal", style(Color("#45384f"), LINE, 1.0, 6))
	control.add_theme_stylebox_override("hover", style(Color("#5c4560"), MINT, 1.0, 6))
	control.add_theme_stylebox_override("pressed", style(Color("#362a39"), MINT, 1.0, 6))
	control.add_theme_stylebox_override("disabled", style(Color("#2b2733"), LINE, 0.85, 6))
	return control

func style(color: Color, line: Color, opacity: float, padding: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(color, opacity)
	box.border_color = line
	box.set_border_width_all(1)
	box.set_corner_radius_all(3 if padding > 0 else 1)
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box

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
	var stack := bag_panel.get_node("Conteudo") as VBoxContainer
	for index in range(Bag.LABELS.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		stack.add_child(row)
		var info := wrapped("", 15)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		item_details.append(info)
		var action := button("Usar")
		action.pressed.connect(func() -> void: exp_requested.emit(Expedition.USE, index))
		row.add_child(action)
		action.visible = index != Bag.MAP
		item_buttons.append(action)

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

func show_campaign(actor: CharacterBody3D, underground: bool, phase: int, switches: int, online: bool) -> void:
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
		expedition_objective.text = line.trim_prefix("Cisterna · ") if underground else line
		expedition_text.text = line
	objective.visible = not underground
	objective_title.text = "Cisterna das Marés" if underground else "Água para o Arquivo"
	region_title.text = "CISTERNA DAS MARÉS" if underground else "VALE DO DESPERTAR"
	map_view.underground = underground
	map_view.cartography = state.map_stage
	if bag_panel.visible:
		for index in range(Bag.LABELS.size()):
			item_details[index].text = "%s  ×%d\n%s" % [Bag.LABELS[index], state.count(index), Bag.DESCRIPTIONS[index]]
			item_buttons[index].disabled = state.count(index) == 0 or (index == Bag.HERB and actor.health == 100)
		item_buttons[Bag.CHARM].text = "Guardar" if state.charm else "Equipar"

func pixel_frame(margin: float) -> StyleBoxTexture:
	var frame := StyleBoxTexture.new()
	frame.texture = FRAME
	frame.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	frame.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		frame.set_texture_margin(side, 10.0)
		frame.set_content_margin(side, margin)
	return frame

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
