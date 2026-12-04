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
signal action_requested(action: StringName)
signal craft_requested
signal reconnect_requested

const Dungeons = preload("res://world/dungeons/director.gd")
const DungeonLobby = preload("res://ui/dungeons/lobby.gd")
const Saga = preload("res://quests/campaign/runtime.gd")
const SagaEpisode = preload("res://quests/campaign/episode.gd")
const SagaDialogue = preload("res://ui/campaign/dialogue.gd")
const Expedition = preload("res://quests/expedition.gd")
const Icons = preload("res://ui/components/icon_atlas.gd")
const Look = preload("res://ui/components/hud_theme.gd")
const ValvePanel = preload("res://ui/components/irrigation_panel.gd")
const ValveScene = preload("res://ui/components/irrigation_panel.tscn")
const BagContents = preload("res://ui/components/inventory_contents.gd")
const BagScene = preload("res://ui/components/inventory_contents.tscn")
const CombatBook = preload("res://ui/components/combat_book.gd")
const AppearancePanel = preload("res://ui/components/appearance_panel.gd")
const Academy = preload("res://education/academy/workshop.gd")
const AcademyPlan = preload("res://world/academy/layout.gd")
const AcademyLab = preload("res://ui/components/academy_lab.gd")
const Phenomena = preload("res://ui/components/phenomena_panel.gd")
const AcademyJournal = preload("res://ui/journals/academy_journal.gd")
const Residents = preload("res://characters/npcs/resident_dialogue.gd")
const ResidentPanel = preload("res://ui/components/resident_dialogue_panel.gd")
const City = preload("res://world/cities/city_commands.gd")
const Survey = preload("res://education/field/regional_survey.gd")
const Frontier = preload("res://world/frontier/layout.gd")
const World = preload("res://world/exploration.gd")

const Vigil = preload("res://quests/bell_vigil.gd")
const Quest = preload("res://quests/valley_quest.gd")
const MapView = preload("res://ui/valley_map.gd")
const Preferences = preload("res://ui/settings/preferences.gd")
const Settings = preload("res://ui/settings/settings_panel.gd")
const Knowledge = preload("res://ui/journals/knowledge.gd")
const Bestiary = preload("res://ui/journals/bestiary.gd")
const Atlas = preload("res://ui/journals/world_atlas.gd")
const MissionBook = preload("res://ui/journals/mission_book.gd")
const Equipment = preload("res://ui/components/equipment_view.gd")
const MissionCatalog = preload("res://quests/catalog.tres")
const Coast = preload("res://world/cistern.gd")
const Vale = preload("res://world/awakening_valley.gd")
const Bag = preload("res://items/bag.gd")
const Appearance = preload("res://characters/appearance.gd")
const SWORD = preload("res://assets/ui/chronicle/blade.png")
const CREST = preload("res://assets/ui/chronicle/crest.png")
const SHIELD = preload("res://assets/textures/interface/guard.png")
const DASH = preload("res://assets/textures/interface/dash.png")
const MAGIC = preload("res://assets/textures/interface/seal.png")


var preferences := Preferences.load_values()
var hud_widgets: Dictionary[Control, Vector2] = {}
var saga_allowed := false
var dungeon_panel: PanelContainer
var dungeon_lobby: DungeonLobby
var saga_panel: PanelContainer
var saga_dialogue: SagaDialogue
var academy_journal_panel: PanelContainer
var academy_journal: AcademyJournal
var academy_lab_panel: PanelContainer
var academy_lab: AcademyLab
var phenomena_panel: PanelContainer
var academy_allowed := false
var academy_marker := -1
var knowledge_panel: PanelContainer
var atlas_panel: PanelContainer
var bestiary_panel: PanelContainer
var professions_panel: PanelContainer
var library: Knowledge
var bestiary: Bestiary
var atlas: Atlas
var mission_book: MissionBook
var equipment_view: Equipment
var kit_actions: Array[Button] = []
var gear_status: Label
var portrait: TextureRect
var boss_panel: PanelContainer
var target_title: Label
var target_emblem: TextureRect
var target_warning: Label
var target_meter: ProgressBar
var craft_button: Button
var dialogue_history: Array[String] = []
var dialogue_notes: Label
var dialogue_elapsed := 0.0
var overlay_fade: Tween
var fading_panel: PanelContainer
var mana_value: Label
var energy_value: Label
var health_goal := 100.0
var mana_goal := 80.0
var energy_goal := 100.0
var experience_goal := 0.0
var damage_flash := 0.0
var guard_held := false
var status_label: Label
var connection_button: Button
var region_heading: String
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
var resident_waypoint := 0
var resident_panel: PanelContainer
var resident_view: ResidentPanel
var city_panel: PanelContainer
var city_contents: VBoxContainer
var city_activity: PanelContainer
var city_title: Label
var city_observation: Label
var city_question: Label
var city_result: Label
var city_service: Button
var city_service_status: Label
var city_buttons: Array[Button] = []
var city_lot := -1
var city_id := ""
var map_view: MapView
var portrait_name: Label
var portrait_role: Label
var village_portrait: TextureRect
var village_title: Label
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
var talent_panel: PanelContainer
var talent_button: Button
var talent_text: Label
var chat_panel: PanelContainer
var chat_history: Label
var chat_text: Array[String] = []
var quick_bar: HBoxContainer
var field_menu: MenuButton
var actor_locus: Control
var objective: Label
var current_objective: String = ""
var objective_title: Label
var vigil_text: Label
var vigil_objective: Label
var prompt: Label
var prompt_card: PanelContainer
var toast_card: PanelContainer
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
var survey_panel: PanelContainer
var survey_text: Label
var survey_heading: Label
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
	root.theme = Look.theme()
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	combat_book = CombatBook.new()
	combat_book.command_requested.connect(advanced_command.emit)
	combat_book.close_requested.connect(close_overlay)
	var sidebar := VBoxContainer.new()
	sidebar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sidebar.add_theme_constant_override("separation", 8)
	root.add_child(sidebar)
	sidebar.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	sidebar.offset_left = -273
	sidebar.offset_right = -20
	sidebar.offset_top = 20
	register_widget(sidebar, Vector2.RIGHT)
	make_region(sidebar)
	make_objective(sidebar)
	make_target(root)
	make_controls(root)
	make_valve(root)
	make_overlays()
	dungeon_panel = overlay("Expedições")
	dungeon_lobby = DungeonLobby.new()
	dungeon_panel.get_node("Conteudo").add_child(dungeon_lobby)
	dungeon_lobby.command.connect(func(action: int, target: int) -> void:
		close_overlay()
		exp_requested.emit(action, target))
	saga_panel = overlay("Registros da Fragmentação")
	saga_dialogue = SagaDialogue.new()
	saga_panel.get_node("Conteudo").add_child(saga_dialogue)
	saga_dialogue.selected.connect(func(target: int) -> void: exp_requested.emit(Saga.CHOOSE, target))
	shade.add_child(combat_book)
	combat_book.hide()
	appearance_panel = AppearancePanel.new()
	appearance_panel.name = "Aparencia"
	appearance_panel.appearance_requested.connect(appearance_requested.emit)
	appearance_panel.close_requested.connect(close_overlay)
	shade.add_child(appearance_panel)
	appearance_panel.hide()
	show_quest(Quest.OFFERED)
	apply_preferences(preferences)

func make_region(root: Control) -> void:
	var block := PanelContainer.new()
	block.add_theme_stylebox_override("panel", Look.field_surface(11))
	root.add_child(block)
	var stack := VBoxContainer.new()
	block.add_child(stack)
	region_title = Look.copy("Vale do Despertar", 15, Look.GOLD)
	stack.add_child(region_title)
	weather_label = Look.title("", 11, Look.MINT)
	weather_label.hide()
	stack.add_child(weather_label)
	map_view = MapView.new()
	stack.add_child(map_view)
	var map_button := Look.button("Mapa-múndi · N")
	map_button.add_theme_font_size_override("font_size", 13)
	map_button.custom_minimum_size.y = 28
	map_button.focus_mode = Control.FOCUS_NONE
	map_button.pressed.connect(overlay_requested.emit.bind(&"atlas"))
	stack.add_child(map_button)
	status_label = Look.title("", 11, Look.MUTED)
	stack.add_child(status_label)
	connection_button = Look.button("Tentar reconectar")
	connection_button.pressed.connect(reconnect_requested.emit)
	connection_button.hide()
	stack.add_child(connection_button)

func make_objective(root: Control) -> void:
	var block := PanelContainer.new()
	root.add_child(block)
	block.add_theme_stylebox_override("panel", Look.field_surface(11))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 7)
	block.add_child(stack)
	var journal := Look.button("Diário de missões · L")
	journal.add_theme_font_size_override("font_size", 13)
	journal.custom_minimum_size.y = 28
	journal.focus_mode = Control.FOCUS_NONE
	journal.pressed.connect(overlay_requested.emit.bind(&"journal"))
	stack.add_child(journal)
	objective_title = Look.copy("Água para o Arquivo", 18, Look.IVORY)
	stack.add_child(objective_title)
	objective = Look.title("Encontre a comporta junto às hortas e restaure a irrigação.", 14, Look.MUTED)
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
	bottom.anchor_left = 0.0
	bottom.anchor_right = 1.0
	bottom.anchor_top = 1
	bottom.anchor_bottom = 1
	bottom.offset_left = 16
	bottom.offset_right = -16
	bottom.offset_top = -18
	bottom.offset_bottom = -18
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.add_theme_constant_override("separation", 5)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	register_widget(bottom, Vector2(.5, 1))
	toast_card = field_notice(bottom)
	toast = Look.copy("", 15, Look.GOLD)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_card.add_child(toast)
	prompt_card = field_notice(bottom)
	prompt = Look.copy("", 16, Look.IVORY)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_card.add_child(prompt)
	var profile := PanelContainer.new()
	profile.add_theme_stylebox_override("panel", Look.field_surface(10))
	root.add_child(profile)
	profile.position = Vector2(20, 20)
	profile.custom_minimum_size.x = 284
	register_widget(profile, Vector2.ZERO)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	profile.add_child(line)
	var frame := PanelContainer.new()
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	frame.add_theme_stylebox_override("panel", Look.style(Color("#30283c"), Color("#c29366"), 1.0, 3))
	line.add_child(frame)
	portrait = texture(Look.portrait("explorer"), 61)
	frame.add_child(portrait)
	var vitals := VBoxContainer.new()
	vitals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vitals.add_theme_constant_override("separation", 1)
	line.add_child(vitals)
	portrait_name = Look.title("EXPLORADOR", 14, Look.GOLD)
	vitals.add_child(portrait_name)
	portrait_role = Look.title("", 12, Look.MUTED)
	vitals.add_child(portrait_role)
	health = meter(vitals, "PV", 100, Color("#b95458"))
	health_label = meter_value(health)
	mana_bar = meter(vitals, "PM", 80, Color("#6a91d3"))
	mana_value = meter_value(mana_bar)
	energy_bar = meter(vitals, "EN", 100, Color("#ca993d"))
	energy_value = meter_value(energy_bar)
	xp_bar = meter(vitals, "XP", 100, Color("#68b391"))
	xp_label = meter_value(xp_bar)
	effect_status = Look.copy("", 11, Look.MINT)
	vitals.add_child(effect_status)

	var strip := PanelContainer.new()
	strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	strip.add_theme_stylebox_override("panel", Look.field_surface(5))
	bottom.add_child(strip)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 5)
	strip.add_child(slots)
	attack_label = input_tile(slots, SWORD, "J", "Ataque", &"attack")
	input_tile(slots, SWORD, "G", "Carga", &"charge")
	guard_label = input_tile(slots, SHIELD, "K", "Defesa", &"guard")
	dash_label = input_tile(slots, DASH, "ESPAÇO", "Esquiva", &"dash")
	magic_label = input_tile(slots, MAGIC, "F", "Selo", &"magic")
	input_tile(slots, preload("res://assets/ui/chronicle/herb.png"), "Q", "Folha", &"herb")
	combat_book.make_hotbar(bottom)

	quick_bar = HBoxContainer.new()
	quick_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	quick_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quick_bar.add_theme_constant_override("separation", 6)
	bottom.add_child(quick_bar)
	quick_tool("Bolsa · B", &"bag")
	quick_tool("Equipamento · I", &"gear")
	quick_tool("Combate · P", &"combat")
	make_field_menu()

func make_field_menu() -> void:
	field_menu = MenuButton.new()
	field_menu.text = "Menu · Esc"
	field_menu.flat = false
	field_menu.custom_minimum_size.y = 32
	field_menu.focus_mode = Control.FOCUS_NONE
	field_menu.add_theme_font_size_override("font_size", 13)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		field_menu.add_theme_stylebox_override(state, Look.button_box(state))
	quick_bar.add_child(field_menu)
	var popup := field_menu.get_popup()
	popup.add_theme_stylebox_override("panel", Look.field_surface(7))
	popup.add_theme_constant_override("v_separation", 9)
	for row: Array in [["Diário de missões · L", &"journal"], ["Mapa-múndi · N", &"atlas"],
			["Biblioteca", &"knowledge"], ["Bestiário", &"bestiary"], ["Oficina", &"professions"],
			[], ["Aparência · U", &"appearance"], ["Talentos · T", &"talent"], ["Chat · C", &"chat"],
			["Configurações · V", &"visual"], [], ["Voltar ao menu principal", &"menu"]]:
		if row.is_empty():
			popup.add_separator()
		else:
			popup.add_item(row[0])
			popup.set_item_metadata(popup.item_count - 1, row[1])
	popup.index_pressed.connect(func(index: int) -> void: open_field_tool(popup.get_item_metadata(index)))
	field_menu.about_to_popup.connect(func() -> void: fit_field_menu.call_deferred())

func fit_field_menu() -> void:
	var popup := field_menu.get_popup()
	if not popup.visible:
		return
	var top := roundi(field_menu.get_screen_transform().origin.y) - 6
	popup.max_size.y = maxi(1, top - 8)
	popup.reset_size()
	popup.position.y = maxi(8, top - popup.size.y)

func field_notice(parent: Control) -> PanelContainer:
	var surface := PanelContainer.new()
	surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	surface.custom_minimum_size.x = 340
	surface.add_theme_stylebox_override("panel", Look.field_surface(7))
	parent.add_child(surface)
	surface.hide()
	return surface

func quick_tool(text: String, key: StringName) -> void:
	var action := Look.button(text)
	action.add_theme_font_size_override("font_size", 13)
	action.focus_mode = Control.FOCUS_NONE
	action.pressed.connect(open_field_tool.bind(key))
	quick_bar.add_child(action)

func open_field_tool(key: StringName) -> void:
	match key:
		&"combat": toggle_combat_book()
		&"appearance": toggle_appearance()
		_: overlay_requested.emit(key)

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

func meter_value(bar: ProgressBar) -> Label:
	var label := Look.title("", 11, Look.IVORY, HORIZONTAL_ALIGNMENT_RIGHT)
	label.custom_minimum_size.x = 45
	bar.get_parent().add_child(label)
	return label

func input_tile(parent: Control, icon: Texture2D, key: String, name_text: String, command: StringName) -> Label:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	parent.add_child(column)
	var button := Look.button(key)
	button.custom_minimum_size = Vector2(70, 32)
	button.focus_mode = Control.FOCUS_NONE
	button.icon = icon
	button.expand_icon = true
	button.tooltip_text = "%s · %s" % [name_text, key]
	button.accessibility_name = name_text
	column.add_child(button)
	var action := Look.title(name_text, 12, Look.IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	column.add_child(action)
	match command:
		&"guard":
			button.button_down.connect(func() -> void: guard_held = true)
			button.button_up.connect(func() -> void: guard_held = false)
		&"charge":
			button.button_down.connect(action_requested.emit.bind(&"charge_begin"))
			button.button_up.connect(action_requested.emit.bind(&"charge_release"))
		_:
			button.pressed.connect(action_requested.emit.bind(command))
	return action

func make_target(root: Control) -> void:
	boss_panel = PanelContainer.new()
	boss_panel.add_theme_stylebox_override("panel", Look.field_surface(10))
	root.add_child(boss_panel)
	boss_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	boss_panel.offset_left = -190
	boss_panel.offset_right = 190
	boss_panel.offset_top = 20
	register_widget(boss_panel, Vector2(.5, 0))
	var row := HBoxContainer.new()
	boss_panel.add_child(row)
	target_emblem = texture(CREST, 39)
	row.add_child(target_emblem)
	var lines := VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lines)
	target_title = Look.title("", 15, Look.GOLD)
	lines.add_child(target_title)
	target_meter = meter(lines, "PV", 150, Color("#bd635d"))
	target_warning = Look.copy("", 13, Look.IVORY)
	lines.add_child(target_warning)
	boss_panel.hide()

func show_target(id: String, title: String, hp: int, maximum: int, warning: String) -> void:
	boss_panel.visible = not id.is_empty()
	if id.is_empty():
		return
	bestiary.observe(id)
	target_emblem.texture = Icons.icon(id, CREST)
	target_title.text = "%s  ·  %d/%d PV" % [title, hp, maximum]
	target_meter.max_value = maximum
	target_meter.value = hp
	target_warning.text = warning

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
	connection_button.hide()
	update_status()

func offer_reconnect() -> void:
	connection_button.show()
	boss_panel.hide()
	prompt.text = ""
	connection_button.grab_focus()

func set_player_count(count: int) -> void:
	player_count = count
	update_status()

func update_status() -> void:
	status_label.text = session_status
	if session_status in ["SESSÃO MULTIPLAYER LOCAL", "SESSÃO PRIVADA TLS"]:
		status_label.text += "  ·  %d/%d" % [player_count, 12]

func show_actor(actor: CharacterBody3D, camera: Camera3D) -> void:
	appearance_panel.show_actor(actor, get_physics_process_delta_time())
	var class_id := String(combat_book.state.get("class", actor.progression.definition.id))
	var class_title := String(combat_book.state.get("class_title", actor.progression.definition.title))
	portrait.texture = Look.portrait(class_id)
	portrait_name.text = actor.alias
	portrait_role.text = "%s  ·  Nível %d" % [class_title, 1 + floori(actor.experience / 100.0)]
	health.max_value = actor.max_health()
	mana_bar.max_value = actor.max_mana()
	energy_bar.max_value = actor.max_energy()
	if actor.health < health_goal:
		damage_flash = .28
	health_goal = actor.health
	health_label.text = "%d/%d" % [actor.health, actor.max_health()]
	mana_goal = actor.mana
	energy_goal = actor.energy
	experience_goal = actor.experience % 100
	mana_value.text = "%d/%d" % [actor.mana, actor.max_mana()]
	energy_value.text = "%d/%d" % [actor.energy, actor.max_energy()]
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
	map_view.facing = actor.heading
	map_view.refresh()
	if atlas_panel.visible:
		atlas.sync(map_view)
	actor_locus.position = camera.unproject_position(actor.global_position + Vector3(0, .15, 0))
	actor_locus.queue_redraw()
	if gear_panel.visible:
		equipment_view.update_actor(actor, preferences.motion)
		var legacy := class_id in ["ash_warden", "moss_scout"]
		for kit in kit_actions:
			kit.visible = legacy
		gear_status.text = "Equipado · " + class_title
	if professions_panel.visible:
		craft_button.disabled = not Coast.close_to(actor.position, Appearance.WORKBENCH, 1.55) or actor.bag.count(Bag.HERB) == 0
	if talent_panel.visible:
		talent_button.disabled = actor.quest_stage != Quest.DONE or actor.trail_step
		talent_text.text = "Passo de Trilha reduz o custo da esquiva de 25 para 19 EN."
		if actor.trail_step:
			talent_text.text += "\nTalento ativo."
		elif actor.quest_stage != Quest.DONE:
			talent_text.text += "\nConclua Água para o Arquivo para liberar este talento."

func draw_actor_locus() -> void:
	var amounts := [float(mana_bar.value) / mana_bar.max_value, float(energy_bar.value) / energy_bar.max_value,
		float(health.value) / health.max_value]
	var shades := [Color("#a4b6ef"), Color("#e3bf78"), Color("#d48084")]
	for band in amounts.size():
		var angle := .18 + band * .94
		actor_locus.draw_arc(Vector2.ZERO, 31, angle, angle + .80, 16, Color("#201c2a"), 4.0, true)
		actor_locus.draw_arc(Vector2.ZERO, 31, angle, angle + .80 * amounts[band], 16, shades[band], 2.0, true)

func make_overlays() -> void:
	dialogue_panel = overlay("Iara Vidal · Guardiã da irrigação", Look.portrait("iara"))
	var stack := dialogue_panel.get_node("Conteudo") as VBoxContainer
	dialogue_text = wrapped("", 17)
	stack.add_child(dialogue_text)
	var read := Look.button("Mostrar fala completa")
	read.pressed.connect(func() -> void: dialogue_text.visible_ratio = 1.0)
	stack.add_child(read)
	var history := Look.button("Consultar histórico")
	history.pressed.connect(func() -> void: dialogue_notes.visible = not dialogue_notes.visible)
	stack.add_child(history)
	dialogue_notes = wrapped("", 14)
	dialogue_notes.hide()
	stack.add_child(dialogue_notes)
	dialogue_action = Look.button("Aceitar missão")
	stack.add_child(dialogue_action)
	dialogue_action.pressed.connect(func() -> void:
		quest_requested.emit(dialogue_choice)
		close_overlay())
	journal_panel = overlay("Diário de missões")
	stack = journal_panel.get_node("Conteudo")
	mission_book = MissionBook.new()
	mission_book.tracked.connect(func(_id: String) -> void: mission_book.render())
	stack.add_child(mission_book)
	journal_text = wrapped("", 17)
	stack.add_child(journal_text)
	journal_text.hide()
	vigil_text = wrapped("", 15)
	stack.add_child(vigil_text)
	vigil_text.hide()
	expedition_text = wrapped("", 15)
	stack.add_child(expedition_text)
	expedition_text.hide()
	gear_panel = overlay("Equipamento")
	stack = gear_panel.get_node("Conteudo")
	gear_status = Look.copy("", 15, Look.MINT)
	stack.add_child(gear_status)
	for index in range(2):
		var kit := Look.button(["Vigia da Cinza · Espada e escudo", "Batedor do Musgo · Malho e broquel"][index])
		kit.pressed.connect(equip_requested.emit.bind(index))
		kit_actions.append(kit)
		stack.add_child(kit)
	equipment_view = Equipment.new()
	equipment_view.item_requested.connect(exp_requested.emit.bind(Expedition.USE, Bag.CHARM))
	stack.add_child(equipment_view)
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
	make_codices()
	field_panel = overlay("Vila do Despertar")
	var field := field_panel.get_node("Conteudo") as VBoxContainer
	var speaker := HBoxContainer.new()
	speaker.add_theme_constant_override("separation", 12)
	field.add_child(speaker)
	village_portrait = texture(Look.portrait("miro"), 112)
	speaker.add_child(village_portrait)
	var conversation := VBoxContainer.new()
	conversation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speaker.add_child(conversation)
	village_title = Look.title("", 20, Look.GOLD)
	conversation.add_child(village_title)
	field_text = wrapped("", 17)
	conversation.add_child(field_text)
	field_action = Look.button("Registrar percurso")
	field_action.pressed.connect(func() -> void:
		exp_requested.emit(Expedition.MIRO, 0)
		close_overlay())
	field.add_child(field_action)
	make_fieldwork_overlay()
	make_city_overlays()
	academy_lab_panel = overlay("Estação de aprendizagem")
	academy_lab = AcademyLab.new()
	academy_lab_panel.get_node("Conteudo").add_child(academy_lab)
	academy_lab.command.connect(exp_requested.emit)
	phenomena_panel = overlay("Bancada de fenômenos")
	phenomena_panel.offset_top = -210.0
	phenomena_panel.get_node("Conteudo").add_child(Phenomena.new())
	resident_panel = overlay("Conversas do bairro")
	resident_view = ResidentPanel.new()
	resident_panel.get_node("Conteudo").add_child(resident_view)
	resident_view.choice.connect(exp_requested.emit)
	resident_view.locate.connect(func(code: int) -> void:
		resident_waypoint = code
		close_overlay()
		var person := Residents.Catalog.find(code)
		show_toast("Morador marcado · " + String(person.name)))
	survey_panel = overlay("Caderno de expedição")
	var survey_column := survey_panel.get_node("Conteudo") as VBoxContainer
	survey_heading = Look.copy("", 22, Look.GOLD)
	survey_text = Look.copy("", 17, Look.IVORY)
	survey_column.add_child(survey_heading)
	survey_column.add_child(survey_text)
	chat_panel = overlay("Sessão · Mensagens rápidas")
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
	panel.offset_left = -320
	panel.offset_right = 320
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.offset_top = -230
	panel.add_theme_stylebox_override("panel", Look.pixel_frame(19.0))
	var stack := VBoxContainer.new()
	stack.name = "Conteudo"
	stack.add_theme_constant_override("separation", 11)
	panel.add_child(stack)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	stack.add_child(row)
	if icon != null:
		row.add_child(texture(icon, 94))
	var name_label := Look.title(header, 26, Look.IVORY)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var close := Look.button("Fechar · Esc")
	close.pressed.connect(close_overlay)
	close.name = "Fechar"
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(close)
	panel.hide()
	return panel

func wrapped(text: String, font_size: int) -> Label:
	var copy := Look.title(text, font_size, Look.IVORY)
	copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return copy

func close_overlay() -> void:
	finish_overlay_fade()
	if resident_panel != null and resident_panel.visible and resident_view.code > 0:
		exp_requested.emit(Residents.CLOSE, resident_view.code)
	for panel in [valve_panel, dialogue_panel, journal_panel, gear_panel, talent_panel, chat_panel, bag_panel, field_panel, fieldwork_panel, survey_panel, visual_panel, combat_book, appearance_panel, knowledge_panel, atlas_panel, bestiary_panel, professions_panel, city_panel, city_activity, resident_panel, academy_journal_panel, academy_lab_panel, phenomena_panel, saga_panel, dungeon_panel]:
		if panel != null:
			panel.hide()
	for child in shade.get_children():
		if child.name == &"BancadaDeOficios":
			child.hide()
	shade.hide()
	guard_held = false
	prompt.show()
	get_viewport().gui_release_focus()

func open_overlay(panel: PanelContainer) -> void:
	close_overlay()
	shade.show()
	panel.show()
	prompt.hide()
	if panel == atlas_panel:
		atlas.sync(map_view)
		atlas.focus_region(map_view.region_key())
	elif panel == knowledge_panel:
		library.show_record()
	elif panel == journal_panel:
		mission_book.render()
	var close := panel.find_child("Fechar", true, false) as Button
	if close != null:
		close.grab_focus()
	if preferences.motion:
		fading_panel = panel
		panel.modulate.a = .70
		overlay_fade = create_tween()
		overlay_fade.tween_property(panel, "modulate:a", 1.0, .12)

func finish_overlay_fade() -> void:
	if overlay_fade != null:
		overlay_fade.kill()
		overlay_fade = null
	if is_instance_valid(fading_panel):
		fading_panel.modulate.a = 1.0
	fading_panel = null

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
	var learning: Variant = state.get("learning")
	if learning is Dictionary:
		library.receive(learning)
		academy_journal.receive(learning)
		var field_record: Variant = learning.get(World.OBJECTIVE.id, {})
		if field_record is Dictionary and field_record.get("evidence") is Array:
			map_view.field_notes = field_record.evidence
		else:
			map_view.field_notes = []
	bestiary.receive_victories(state.get("achievements", PackedStringArray()))
	var encounters: Variant = state.get("bestiary")
	if encounters is PackedStringArray:
		for id in encounters:
			bestiary.observe(id)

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
	dialogue_text.visible_ratio = 0.0 if preferences.typing else 1.0
	dialogue_elapsed = 0.0
	if not dialogue_history.has(dialogue_text.text):
		dialogue_history.append(dialogue_text.text)
	dialogue_notes.text = "\n\n".join(dialogue_history.slice(-2))
	dialogue_notes.hide()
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
	if result.has("academy"):
		if not academy_lab_panel.visible:
			open_overlay(academy_lab_panel)
		academy_lab.show_activity(result)
		return
	if result.has("crew"):
		var text := String(result.get("text", ""))
		if academy_lab_panel.visible and academy_lab.crew_role >= 0:
			academy_lab.report.text = text
			academy_lab.launch.disabled = false
		else:
			show_toast(text)
		return
	if result.has("npc"):
		show_resident(result)
		return
	if result.has("city"):
		show_city_activity(result)
		return
	if result.has("survey"):
		var area := Survey.layout_for(String(result.survey))
		if area == null:
			return
		var step := clampi(int(result.get("stage", 0)), 0, Survey.STATIONS)
		survey_heading.text = area.quest + " · " + area.topic
		var next := "Próxima parada · " + area.station_names[step] if step < Survey.STATIONS else "Investigação registrada na Biblioteca."
		survey_text.text = "%s\n\n%s" % [result.get("message", ""), next]
		open_overlay(survey_panel)
		return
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

func show_frontier(actor: CharacterBody3D, layout: Frontier) -> void:
	map_view.frontier = layout
	map_view.frontier_marks = actor.exploration
	if layout == null:
		return
	var step := Survey.stage(actor, layout.id)
	objective_title.text = layout.quest
	objective.text = "Visite " + layout.station_names[step] if step < Survey.STATIONS else "Relatório concluído. Consulte a Biblioteca."
	objective.visible = true
	vigil_objective.hide()
	expedition_objective.text = "%d/%d registros de campo" % [step, Survey.STATIONS]
	map_view.quest_marker = layout.world_at(layout.stations[step]) if step < Survey.STATIONS else null

func show_region_context(title: String, forest: bool, weather: Dictionary) -> void:
	if title != region_heading:
		if not region_heading.is_empty():
			show_toast("Chegada · " + title)
		region_heading = title
		region_title.text = title.get_slice(" · ", 1) if " · " in title else title
	weather_label.visible = not weather.is_empty()
	map_view.forest = forest
	if weather.is_empty():
		return
	var names := {"clear": "Céu aberto", "breeze": "Vento no dossel", "rain": "Chuva", "mist": "Neblina", "storm": "Tempestade", "snow": "Neve", "dust": "Vento e poeira", "frost": "Geada", "cave": "Galerias"}
	var minutes := int(float(weather.get("hour", 0.0)) * 60.0)
	weather_label.text = "%02d:%02d  ·  %s" % [floori(minutes / 60.0), minutes % 60, names.get(weather.get("weather", ""), "")]

func _process(delta: float) -> void:
	if health != null:
		update_meters(delta)
		prompt_card.visible = prompt.visible and not prompt.text.is_empty()
		toast_card.visible = not toast.text.is_empty()
	if dialogue_panel != null and dialogue_panel.visible and dialogue_text.visible_ratio < 1.0:
		dialogue_elapsed += delta
		dialogue_text.visible_characters = mini(dialogue_text.text.length(), floori(dialogue_elapsed * 65.0))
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
	bag_contents.gear_requested.connect(func(index: int) -> void: exp_requested.emit(Dungeons.EQUIP, index))
	bag_contents.item_requested.connect(func(index: int) -> void:
		exp_requested.emit(Expedition.USE, index))

func open_cartographer(stage: int) -> void:
	open_overlay(field_panel)
	village_portrait.texture = Look.portrait("miro")
	village_title.text = "Miro · Cartógrafo"
	var lines: Array[String] = [
		"Sou Miro, cartógrafo do Arquivo. Norte fica no alto da carta. Comece na ponte oeste, atravesse a vila rumo à colina leste e siga para o marco norte. Repare como a rota é uma sequência de pontos reconhecíveis.",
		"Comece pela ponte oeste, perto do rio.",
		"Agora siga para a colina leste, do outro lado da vila.",
		"Procure o marco norte, no caminho do Arquivo.",
		"Você confirmou os três marcos. Aqui está a Carta do Vale. Ela mostra a Cisterna das Marés, junto ao Arquivo.",
		"A carta está na sua bolsa. A entrada da Cisterna fica além do portão da irrigação.",
	]
	field_text.text = lines[stage]
	if academy_allowed and stage >= 1:
		field_text.text += "\n\nNa ponte oeste, use a mesa da Nova Carta para aplicar os eixos que você marcou. A Academia continua em latitude e longitude."
	field_action.visible = stage == 0 or stage == 4
	field_action.text = "Aceitar percurso" if stage == 0 else "Receber a Carta do Vale"

func open_herbalist() -> void:
	open_overlay(field_panel)
	village_portrait.texture = Look.portrait("ayla")
	village_title.text = "Ayla · Hortelã"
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
	expedition_objective.show()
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
	map_view.spent_herbs = state.collected
	update_mission_book(actor, phase, switches, online, underground)
	if bag_panel.visible:
		bag_contents.show_inventory(actor.bag, actor.health >= actor.max_health())

func make_visual_overlay() -> void:
	visual_panel = overlay("Configurações")
	var frame := visual_panel.get_node("Conteudo") as VBoxContainer
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 400
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	frame.add_child(scroll)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(stack)
	stack.add_child(wrapped("Mundo Pixel 3D", 18))
	video_tiers = OptionButton.new()
	for label in ["Econômico", "Equilibrado", "Detalhado"]:
		video_tiers.add_item(label)
	stack.add_child(video_tiers)
	video_dither = CheckBox.new()
	video_dither.text = "Dithering suave nas transições"
	stack.add_child(video_dither)
	video_tiers.item_selected.connect(func(index: int) -> void: visual_requested.emit(index, video_dither.button_pressed))
	video_dither.toggled.connect(func(on: bool) -> void: visual_requested.emit(video_tiers.selected, on))
	var settings := Settings.new()
	settings.changed.connect(apply_preferences)
	stack.add_child(settings)

func set_visual_settings(index: int, dots: bool) -> void:
	video_tiers.select(index)
	video_dither.set_pressed_no_signal(dots)

func apply_preferences(values: Dictionary) -> void:
	preferences = values
	if not preferences.motion:
		finish_overlay_fade()
	bestiary.motion = values.motion
	bestiary.sync_preview()
	map_view.heading_up = values.heading
	map_view.zoom = float(values.map_zoom) / 100.0
	map_view.refresh()
	dialogue_text.add_theme_font_size_override("font_size", values.text_size)
	for widget: Control in hud_widgets:
		update_widget(widget)

func register_widget(widget: Control, pivot: Vector2) -> void:
	hud_widgets[widget] = pivot
	widget.resized.connect(update_widget.bind(widget))

func update_widget(widget: Control) -> void:
	widget.pivot_offset = widget.size * hud_widgets[widget]
	widget.scale = Vector2.ONE * float(preferences.hud_scale) / 100.0
	widget.modulate.a = float(preferences.hud_opacity) / 100.0

func update_meters(delta: float) -> void:
	var response := 1.0 - exp(-16.0 * delta) if preferences.motion else 1.0
	health.value = lerpf(health.value, health_goal, response)
	mana_bar.value = lerpf(mana_bar.value, mana_goal, response)
	energy_bar.value = lerpf(energy_bar.value, energy_goal, response)
	xp_bar.value = experience_goal if xp_bar.value - experience_goal > 50.0 else lerpf(xp_bar.value, experience_goal, response)
	damage_flash = move_toward(damage_flash, 0, delta)
	health.modulate = Color(1.0, 1.0 - damage_flash, 1.0 - damage_flash) if preferences.motion else Color.WHITE

func make_codices() -> void:
	knowledge_panel = overlay("Biblioteca do Conhecimento")
	library = Knowledge.new()
	knowledge_panel.get_node("Conteudo").add_child(library)
	var academy_button := Look.button("Abrir Biblioteca Pessoal da Academia")
	academy_button.pressed.connect(show_academy_journal)
	knowledge_panel.get_node("Conteudo").add_child(academy_button)
	academy_journal_panel = overlay("Biblioteca Pessoal")
	academy_journal = AcademyJournal.new()
	academy_journal_panel.get_node("Conteudo").add_child(academy_journal)
	academy_journal.track.connect(func(code: int) -> void:
		academy_marker = code
		close_overlay()
		show_toast("Bancada marcada · " + AcademyPlan.WINGS[code]))
	bestiary_panel = overlay("Bestiário")
	bestiary = Bestiary.new()
	bestiary_panel.get_node("Conteudo").add_child(bestiary)
	atlas_panel = overlay("Mapa-múndi · Continente do Conhecimento")
	atlas = Atlas.new()
	atlas_panel.get_node("Conteudo").add_child(atlas)
	professions_panel = overlay("Oficina e profissões")
	var workshop := professions_panel.get_node("Conteudo") as VBoxContainer
	workshop.add_child(Look.copy("Tinta de Bruma", 21, Look.GOLD))
	workshop.add_child(Look.copy("Receita da bancada do Vale · 1 Folha de Bruma produz 1 Tinta de Bruma. Use a bancada próxima a Ayla.", 16))
	craft_button = Look.button("Preparar Tinta de Bruma", true)
	craft_button.disabled = true
	craft_button.pressed.connect(craft_requested.emit)
	workshop.add_child(craft_button)
	workshop.add_child(Look.copy("A Casa dos Ofícios fica a sudeste do pátio do Vale. Lá é possível coletar, produzir materiais e equipar armas fabricadas.", 14))

func update_mission_book(actor: CharacterBody3D, phase: int, switches: int, online: bool, underground: bool) -> void:
	var stages: Dictionary = actor.missions.encode()
	stages["archive_water"] = actor.quest_stage
	stages["valley_cartography"] = actor.bag.map_stage
	stages["bell_vigil"] = 2 if actor.bells_completed else (1 if online and actor.quest_stage >= Quest.RETURN else 0)
	stages["tide_cistern"] = int(actor.bag.cleared)
	mission_book.receive(stages, actor, online, saga_allowed)
	var id := mission_book.tracking
	map_view.quest_marker = null
	if id == "archive_water":
		map_view.quest_marker = Vale.VALVE if actor.quest_stage == Quest.ACCEPTED else Vale.GUIDE
		if actor.quest_stage == Quest.DONE:
			map_view.quest_marker = null
	elif id == "valley_cartography":
		var step: int = actor.bag.map_stage
		map_view.quest_marker = Coast.MARKS[step - 1] if step in [1, 2, 3] else (Coast.PORTAL if step == 5 else Coast.MIRO)
	elif id == "bell_vigil" and not actor.bells_completed:
		map_view.quest_marker = Vigil.PADS[0] if actor.quest_stage >= Quest.RETURN else Vale.VALVE
	elif id == "tide_cistern" and not actor.bag.cleared:
		if not underground:
			map_view.quest_marker = Coast.PORTAL
		else:
			var goals := [Coast.GUARDS[0], Coast.SWITCHES[1 if switches & 1 else 0], Coast.BOSS, Coast.CHEST]
			map_view.quest_marker = goals[phase]
	var chapter := MissionCatalog.find(id) as SagaEpisode
	if chapter != null and saga_allowed:
		var step: int = stages.get(id, 0)
		var region := Saga.Regions.find(chapter.region)
		var description: String = chapter.objectives[step]
		if step < chapter.steps.size() and Saga.available(actor, chapter):
			var navigation := Saga.guidance_to(actor, chapter, step)
			map_view.quest_marker = navigation.marker
			description = navigation.text
		objective_title.text = chapter.title
		objective.text = region.title + " · " + description
		objective.visible = true
		return
	if id != "archive_water" and not underground:
		var mission := MissionCatalog.find(id)
		if mission == null:
			return
		objective_title.text = mission.title
		objective.text = mission.objectives[stages.get(id, 0)]
		objective.visible = true

func make_city_overlays() -> void:
	city_panel = overlay("Estação Cívica")
	city_contents = city_panel.get_node("Conteudo") as VBoxContainer
	city_activity = overlay("Atividade do estabelecimento")
	var contents := city_activity.get_node("Conteudo") as VBoxContainer
	city_title = Look.title("", 21, Look.GOLD)
	city_observation = wrapped("", 15)
	city_question = wrapped("", 16)
	city_result = wrapped("", 15)
	city_result.add_theme_color_override("font_color", Look.MINT)
	contents.add_child(city_title)
	contents.add_child(city_observation)
	contents.add_child(city_question)
	for index in City.OPTIONS:
		var button := Look.button("")
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(func() -> void: exp_requested.emit(City.ANSWER, city_lot * City.OPTIONS + index))
		contents.add_child(button)
		city_buttons.append(button)
	contents.add_child(city_result)
	city_service = Look.button("")
	city_service.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	city_service.pressed.connect(func() -> void: exp_requested.emit(City.SERVICE, city_lot))
	contents.add_child(city_service)
	city_service_status = wrapped("", 15)
	city_service_status.add_theme_color_override("font_color", Look.MINT)
	contents.add_child(city_service_status)

func show_city_transit(plan: City.Plan) -> void:
	for child in city_contents.get_children().slice(1):
		city_contents.remove_child(child)
		child.queue_free()
	city_contents.add_child(wrapped(plan.culture, 15))
	var destinations := ItemList.new()
	destinations.custom_minimum_size.y = 173.0
	destinations.accessibility_name = "Destino da viagem"
	var routes := City.list_travel(plan)
	for route in routes:
		destinations.add_item(route.title)
	city_contents.add_child(destinations)
	var travel := Look.button("Viajar")
	travel.disabled = true
	destinations.item_selected.connect(func(_index: int) -> void: travel.disabled = false)
	var embark := func(index: int) -> void:
		exp_requested.emit(City.TRANSIT, index)
		close_overlay()
	destinations.item_activated.connect(embark)
	travel.pressed.connect(func() -> void:
		var selected := destinations.get_selected_items()
		if not selected.is_empty():
			embark.call(selected[0]))
	city_contents.add_child(travel)
	if plan.id == City.Plan.HUB and academy_allowed:
		var entrance := Look.button("Academia do Conhecimento", true)
		entrance.pressed.connect(func() -> void:
			exp_requested.emit(Academy.TRAVEL, AcademyPlan.GATE_ROUTE)
			close_overlay())
		city_contents.add_child(entrance)
	open_overlay(city_panel)
	destinations.grab_focus()

func show_city_activity(result: Dictionary) -> void:
	var id := String(result.get("city", ""))
	var definition := City.Catalog.find(id)
	var lot := int(result.get("lot", -1))
	if definition == null or definition.city == null or lot not in range(definition.city.lots.size()):
		return
	var place: Dictionary = definition.city.lots[lot]
	var exercise: Array = City.Lessons.ACTIVITIES[place.kind]
	var mastered: bool = result.get("mastered", false)
	if result.get("service", false):
		var receipt := String(result.get("message", ""))
		if city_activity.visible and city_id == id and city_lot == lot:
			city_service_status.text = receipt
			city_service_status.show()
		else:
			show_toast(receipt)
		return
	if result.get("open", false):
		city_id = id
		city_lot = lot
		city_title.text = String(place.name)
		city_observation.text = "%s · %s\n%s" % [place.role, exercise[0], exercise[1]]
		city_question.text = exercise[2]
		for index in city_buttons.size():
			city_buttons[index].text = exercise[3][index]
			city_buttons[index].disabled = mastered
		city_result.text = exercise[5] if mastered else ""
		city_service.visible = City.SERVICES.has(place.kind)
		city_service.text = City.SERVICES.get(place.kind, "")
		city_service_status.hide()
		open_overlay(city_activity)
	elif city_activity.visible and city_id == id and city_lot == lot:
		city_result.text = String(result.get("message", ""))
		if mastered:
			city_result.text += "\nEvidência registrada na Biblioteca."
			for button in city_buttons:
				button.disabled = true

func show_city_context(city: City.Plan, actor: CharacterBody3D, population: Node) -> void:
	var room := city.room_at(actor.position)
	if room >= 0:
		region_title.text = String(city.lots[room].name)
	objective_title.text = "Exploração urbana"
	objective.text = "Use a bancada ou a porta para retornar à rua." if room >= 0 else "Procure os moradores. Use R para conversar."
	var selected: Node3D = population.residents.get(resident_waypoint)
	if is_instance_valid(selected) and selected.initialized and selected.city.id == city.id:
		map_view.quest_marker = city.doorstep(selected.indoor_lot) if selected.indoor_lot >= 0 else selected.position
	var tracked := Residents.Catalog.named(mission_book.tracking.trim_prefix("resident_"))
	if not tracked.is_empty() and mission_book.tracking == Residents.Catalog.mission_id(tracked):
		var step: int = actor.missions.stage(mission_book.tracking)
		if step in [Residents.Quest.FIELD, Residents.Quest.REVIEW]:
			var mission := MissionCatalog.find(mission_book.tracking)
			objective_title.text = mission.title
			objective.text = mission.objectives[step]
			if tracked.region == city.id:
				var worker: Node3D = population.residents.get(tracked.code)
				if step == Residents.Quest.FIELD:
					map_view.quest_marker = Residents.station_point(tracked)
				elif is_instance_valid(worker) and worker.initialized:
					map_view.quest_marker = city.doorstep(worker.indoor_lot) if worker.indoor_lot >= 0 else worker.position
	expedition_objective.hide()
	objective.visible = true
	vigil_objective.hide()

func show_resident_picker(candidates: Array) -> void:
	open_overlay(resident_panel)
	resident_view.layout_picker(candidates)

func show_resident_samples(samples: Array[Dictionary]) -> void:
	open_overlay(resident_panel)
	resident_view.layout_picker([])
	resident_view.identity.text = "Fichas da bancada"
	resident_view.line.text = "Que observação você quer registrar?"
	for citizen in samples:
		resident_view.add_option(citizen.title, Residents.OBSERVE, citizen.code)
	resident_view.focus_answer()

func show_resident(page: Dictionary) -> void:
	if not resident_panel.visible:
		open_overlay(resident_panel)
	resident_view.show_page(page, preferences.motion)


func show_resident_directory(city: City.Plan, people: Array) -> void:
	open_overlay(resident_panel)
	resident_view.show_directory(city, people)

func show_forest_ranger(hour: float, wet: bool, known: bool) -> void:
	open_overlay(resident_panel)
	resident_view.show_ranger(hour, wet, known, preferences.motion)


func show_academy_journal() -> void:
	open_overlay(academy_journal_panel)
	academy_journal.render()

func show_academy_crew(role: int) -> void:
	open_overlay(academy_lab_panel)
	academy_lab.show_crew(role)

func show_academy_context() -> void:
	objective_title.text = "Primavera das Águas"
	objective.text = "Visite as estações e registre três aplicações por habilidade."
	expedition_objective.hide()
	vigil_objective.hide()
	if academy_marker >= 0:
		map_view.quest_marker = AcademyPlan.station(academy_marker)

func show_dungeon_menu(options: Dictionary) -> void:
	open_overlay(dungeon_panel)
	dungeon_lobby.display(options)

func show_dungeon(run: Node3D) -> void:
	show_region_context(Dungeons.Plan.TITLES[run.kind], false, {})
	objective_title.text = "Grupo · %d/4" % run.population_count() if run.kind != Dungeons.Plan.TRIAL else "Treino de campo"
	objective.text = run.notice
	objective.visible = true
	expedition_objective.hide()
	map_view.dungeon_slot = run.slot
	map_view.dungeon_stage = run.stage
	map_view.region = ""
	map_view.quest_marker = null
	map_view.refresh()
