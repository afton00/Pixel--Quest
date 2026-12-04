extends Control

const Recovery = preload("res://persistence/recovery.gd")
const ProgressStore = preload("res://persistence/progress_store.gd")
const Profiles = preload("res://characters/profiles.gd")
const Classes = preload("res://characters/progression/catalog.tres")
const Weapons = preload("res://characters/equipment/weapon_families.gd")
const Look = preload("res://ui/components/hud_theme.gd")
const Stage = preload("res://ui/main_menu/stage.gd")
const ClassEditor = preload("res://ui/main_menu/class_editor.gd")
const Preferences = preload("res://ui/settings/preferences.gd")
const Settings = preload("res://ui/settings/settings_panel.gd")
const Transfer = preload("res://ui/loading/scene_transfer.gd")
const LANDSCAPE_PATH := "res://assets/ui/chronicle/vale-do-despertar.png"
const LEATHER = preload("res://assets/ui/chronicle/leather.png")
const CREST = preload("res://assets/ui/chronicle/crest.png")

var profile_path: String = Profiles.DEFAULT_PATH
var store := Profiles.new()
var selection := -1
var stage: Stage
var roster: ItemList
var roster_empty: Label
var play_button: Button
var character_caption: PanelContainer
var home_art: TextureRect
var menu_frame: PanelContainer
var editor: ClassEditor
var feedback: Label
var selected_title: Label
var selected_kit: Label
var selected_stats: Label
var solo: Button
var join: Button
var departing := false
var profile_file_ok := true
var recovery_file: FileDialog
var recovery_code: LineEdit
var code_request: ConfirmationDialog
var copy_result: AcceptDialog
var recovery_path: String
var generated_code: String
var export_mode := false
var export_button: Button
var delete_button: Button
var remote_address: LineEdit
var delete_prompt: ConfirmationDialog
var delete_credential := ""
var pages: Dictionary[String, VBoxContainer] = {}
var current_page := ""
var motion := true
var view_tools: HBoxContainer
var connection_label: Label
var connection_character: Label
var _fade: Tween

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if get_tree().has_meta("nexoria_returning"):
		get_tree().remove_meta("nexoria_returning")
	elif "--animation-demo" in args and "--server" not in args and "--join" not in args:
		_open_animation_demo()
		return
	elif "--server" in args or "--join" in args:
		get_tree().change_scene_to_file.call_deferred("res://client/main.tscn")
		return
	var settings := Preferences.load_values()
	Preferences.apply(settings)
	Preferences.configure_navigation()
	motion = settings.motion
	profile_file_ok = store.load_profiles(profile_path) == OK
	build_menu()
	update_roster()
	select_profile(0)
	show_page("home")
	if not profile_file_ok:
		feedback.text = "Não foi possível abrir o arquivo de personagens."

func build_menu() -> void:
	theme = Look.theme()
	var backing := ColorRect.new()
	backing.color = Color("#12232d")
	add_child(backing)
	backing.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	build_landscape()
	stage = Stage.new()
	add_child(stage)
	stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	stage.anchor_left = .35
	stage.animate = motion

	menu_frame = PanelContainer.new()
	var frame := menu_frame
	frame.add_theme_stylebox_override("panel", Look.field_surface(23))
	add_child(frame)
	frame.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
	frame.offset_left = 28
	frame.offset_right = 488
	frame.offset_top = 28
	frame.offset_bottom = -28
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	frame.add_child(content)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	content.add_child(top)
	top.add_child(Look.image(CREST, 52))
	var brand := VBoxContainer.new()
	top.add_child(brand)
	var wordmark := Look.title("NEXORIA ONLINE", 29, Look.GOLD)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia", "DejaVu Serif", "Noto Serif"])
	serif.font_weight = 700
	wordmark.add_theme_font_override("font", serif)
	brand.add_child(wordmark)
	connection_label = Look.title("O Universo do Conhecimento", 13, Look.MINT)
	brand.add_child(connection_label)
	content.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	content.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	build_home(page(body, "home", ""))
	var animation := page(body, "animation", "Animações de Nexoria")
	action(animation, "Abrir demonstração jogável", _open_animation_demo, true)
	action(animation, "Animation and VFX Laboratory",
		func() -> void: get_tree().change_scene_to_file.call_deferred("res://tools/animation_laboratory/laboratory.tscn"))
	action(animation, "Character and Creature Showcase",
		func() -> void: get_tree().change_scene_to_file.call_deferred("res://tools/character_showcase/showcase.tscn"))
	build_roster(page(body, "roster", "Meus personagens"))
	build_creation(page(body, "creation", "Seleção de classe"))
	build_servers(page(body, "servers", "Selecionar servidor"))
	build_access(page(body, "access", "Entrar"))
	build_account(page(body, "account", "Criar conta"))
	build_settings(page(body, "settings", "Configurações"))
	build_info(body)
	feedback = Look.copy("", 14, Look.GOLD)
	content.add_child(feedback)

	character_caption = PanelContainer.new()
	var caption := character_caption
	caption.add_theme_stylebox_override("panel", Look.field_surface(15))
	add_child(caption)
	caption.anchor_left = .5
	caption.anchor_right = 1.0
	caption.anchor_top = 1.0
	caption.anchor_bottom = 1.0
	caption.offset_left = 14
	caption.offset_right = -22
	caption.offset_top = -22
	caption.offset_bottom = -22
	caption.grow_vertical = GROW_DIRECTION_BEGIN
	var labels := VBoxContainer.new()
	caption.add_child(labels)
	selected_title = Look.title("Vale do Despertar", 26, Look.IVORY)
	selected_kit = Look.copy("Terraço do Arquivo", 14, Look.MINT)
	selected_stats = Look.copy("", 14)
	labels.add_child(selected_title)
	labels.add_child(selected_kit)
	labels.add_child(selected_stats)
	view_tools = HBoxContainer.new()
	labels.add_child(view_tools)
	action(view_tools, "Girar", stage.rotate_hero)
	action(view_tools, "Zoom −", stage.zoom.bind(.4))
	action(view_tools, "Zoom +", stage.zoom.bind(-.4))

func page(parent: Container, id: String, heading: String) -> VBoxContainer:
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 9)
	parent.add_child(panel)
	pages[id] = panel
	if not heading.is_empty():
		panel.add_child(Look.title(heading, 27, Look.IVORY))
	if id != "home":
		action(panel, "‹ Voltar ao início", show_page.bind("home")).size_flags_horizontal = SIZE_SHRINK_BEGIN
	return panel

func action(parent: Container, label: String, command: Callable, primary: bool = false) -> Button:
	var button := Look.button(label, primary)
	button.pressed.connect(command)
	parent.add_child(button)
	return button

func build_landscape() -> void:
	home_art = TextureRect.new()
	if DisplayServer.get_name() != "headless":
		home_art.texture = load(LANDSCAPE_PATH)
	home_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	home_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	home_art.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(home_art)
	home_art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0.0, .42, .73, 1.0])
	falloff.colors = PackedColorArray([Color("#09141ae8"), Color("#0c181e7a"), Color("#0c181e00"), Color("#0c181e0a")])
	var shading := GradientTexture2D.new()
	shading.width = 512
	shading.height = 1
	shading.gradient = falloff
	var veil := TextureRect.new()
	veil.texture = shading
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	home_art.add_child(veil)
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func build_home(panel: VBoxContainer) -> void:
	panel.add_theme_constant_override("separation", 11)
	panel.add_child(Look.title("Vale do Despertar", 31, Look.IVORY))
	panel.add_child(Look.copy("Explore o Vale e ajude a reabrir o Arquivo do Conhecimento.", 17))
	play_button = action(panel, "Criar personagem", open_play, true)
	play_button.custom_minimum_size.y = 52
	action(panel, "Meus personagens", show_page.bind("roster")).custom_minimum_size.y = 42
	action(panel, "Jogar em sessão privada", show_page.bind("servers")).custom_minimum_size.y = 42
	panel.add_child(HSeparator.new())
	var support := GridContainer.new()
	support.columns = 2
	support.add_theme_constant_override("h_separation", 8)
	support.add_theme_constant_override("v_separation", 8)
	panel.add_child(support)
	for button in [action(support, "Configurações", show_page.bind("settings")),
			action(support, "Animações", show_page.bind("animation")),
			action(support, "Sobre Nexoria", show_page.bind("news")),
			action(support, "Sair", get_tree().quit)]:
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 38

func _open_animation_demo() -> void:
	get_tree().set_meta("nexoria_animation_demo", true)
	get_tree().change_scene_to_file.call_deferred("res://client/main.tscn")

func build_roster(panel: VBoxContainer) -> void:
	roster = ItemList.new()
	roster.custom_minimum_size.y = 175
	roster.fixed_icon_size = Vector2i(34, 34)
	roster.item_selected.connect(select_profile)
	roster.item_activated.connect(func(index: int) -> void:
		if select_profile(index):
			enter_world(false))
	panel.add_child(roster)
	roster_empty = Look.copy("Crie um personagem ou recupere uma cópia para continuar.")
	panel.add_child(roster_empty)
	solo = action(panel, "Entrar no mundo · Solo", enter_world.bind(false), true)
	action(panel, "Novo personagem", show_page.bind("creation"))
	delete_button = action(panel, "Remover perfil deste dispositivo", confirm_deletion)
	build_recovery(panel)
	delete_prompt = ConfirmationDialog.new()
	delete_prompt.title = "Remover personagem da lista"
	delete_prompt.ok_button_text = "Remover perfil"
	delete_prompt.confirmed.connect(delete_profile)
	add_child(delete_prompt)

func build_creation(panel: VBoxContainer) -> void:
	editor = ClassEditor.new()
	editor.preview_changed.connect(preview_creation)
	editor.demo_requested.connect(func() -> void:
		var pose := &"selo" if editor.selected == "arcanist" else &"golpe"
		if editor.selected == "explorer":
			pose = &"arco"
		if Weapons.COSTUMES.has(editor.selected):
			var family := Weapons.default_for(editor.selected)
			pose = &"selo" if float(Weapons.ROWS[family][6]) > 0.0 else &"golpe"
			stage.hero.play_pose(pose, 0.0, 1, false, StringName(Weapons.pattern(family)))
		else:
			stage.hero.play_pose(pose))
	editor.create_requested.connect(create_character)
	editor.step_changed.connect(func(customizing: bool) -> void:
		var heading := panel.get_child(0) as Label
		heading.text = "Personalização" if customizing else "Seleção de classe"
		var scroll := panel.get_parent().get_parent() as ScrollContainer
		scroll.set_deferred("scroll_vertical", 0))
	panel.add_child(editor)

func build_servers(panel: VBoxContainer) -> void:
	connection_character = Look.copy("", 15, Look.MINT)
	panel.add_child(connection_character)
	panel.add_child(Look.title("Servidor local", 20, Look.GOLD))
	panel.add_child(Look.copy("ENet · 127.0.0.1 por padrão. Abra o servidor local para receber conexões.", 15))
	var remote := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--remote="):
			remote = arg.trim_prefix("--remote=")
	join = action(panel, "Conectar ao servidor local" if remote.is_empty() else "Conectar ao servidor configurado", enter_world.bind(true))
	panel.add_child(Look.title("Sessão privada", 20, Look.GOLD))
	panel.add_child(Look.copy("WebSocket seguro · Use o endereço informado pelo anfitrião.", 15))
	remote_address = LineEdit.new()
	remote_address.placeholder_text = "wss://servidor.exemplo:7450"
	remote_address.accessibility_name = "Endereço do servidor privado"
	remote_address.max_length = 240
	remote_address.text = remote
	remote_address.text_submitted.connect(func(value: String) -> void: connect_address(value))
	panel.add_child(remote_address)
	action(panel, "Conectar por endereço", func() -> void: connect_address(remote_address.text), true)
	panel.add_child(Look.copy("A disponibilidade é confirmada ao conectar. Região, latência e lotação não são anunciadas por este cliente.", 14))
	action(panel, "Escolher personagem", show_page.bind("roster"))
	action(panel, "Acesso e recuperação", show_page.bind("access"))

func build_access(panel: VBoxContainer) -> void:
	panel.add_child(Look.copy("Use um personagem deste dispositivo para explorar em solo ou entrar em uma sessão privada. O acesso por conta central está indisponível."))
	action(panel, "Escolher perfil local", show_page.bind("roster"), true)
	action(panel, "Sobre contas", show_page.bind("account"))
	action(panel, "Recuperar acesso com cópia", func() -> void:
		show_page("roster")
		select_recovery_file(false))

func build_account(panel: VBoxContainer) -> void:
	panel.add_child(Look.copy("O cadastro central está indisponível. Você pode criar um personagem local e usar sua cópia criptografada para recuperá-lo."))
	action(panel, "Criar personagem local", show_page.bind("creation"), true)

func build_settings(panel: VBoxContainer) -> void:
	panel.add_child(Look.title("Mundo Pixel 3D", 20, Look.GOLD))
	var current := Preferences.video()
	var tiers := OptionButton.new()
	for name_text in ["Econômico", "Equilibrado", "Detalhado"]:
		tiers.add_item(name_text)
	tiers.select(current.x)
	panel.add_child(tiers)
	var dither := CheckBox.new()
	dither.text = "Pontilhado nas transições de cor"
	dither.set_pressed_no_signal(bool(current.y))
	panel.add_child(dither)
	tiers.item_selected.connect(func(index: int) -> void: save_video(index, dither.button_pressed))
	dither.toggled.connect(func(on: bool) -> void: save_video(tiers.selected, on))
	var settings := Settings.new()
	settings.changed.connect(func(values: Dictionary) -> void:
		motion = values.motion
		stage.animate = motion)
	panel.add_child(settings)
	panel.add_child(Look.copy("WASD ou setas para mover · E para interagir · J para atacar · 1–6 para habilidades · Esc para fechar painéis.", 14))

func save_video(index: int, dots: bool) -> void:
	if Preferences.save_video(index, dots) == OK:
		stage.set_quality(index)
		feedback.text = "Perfil gráfico salvo."
	else:
		feedback.text = "Falha ao salvar o perfil gráfico."

func build_info(body: Container) -> void:
	var news := page(body, "news", "Sobre Nexoria")
	news.add_child(Look.copy("Nexoria é um RPG 3D em que a exploração leva a missões de conhecimento. Registre suas descobertas na Biblioteca enquanto avança pelo Vale."))
	action(news, "Créditos", show_page.bind("credits"))
	var credits := page(body, "credits", "Créditos")
	credits.add_child(Look.copy("NEXORIA ONLINE · Desenvolvimento de afton00 e colaboradores do projeto.", 17))
	credits.add_child(Look.image(LEATHER, 84))
	credits.add_child(Look.copy("Motor Godot. Artes originais da interface produzidas com GPT Image Generator e recursos do projeto. As licenças estão em docs/ASSET_LICENSES.md."))

func open_play() -> void:
	if store.entries.is_empty():
		show_page("creation")
	elif selection >= 0:
		enter_world(false)
	else:
		show_page("roster")

func show_page(id: String) -> void:
	if departing or not pages.has(id):
		return
	current_page = id
	var home := id == "home"
	menu_frame.anchor_top = .5 if home else 0.0
	menu_frame.anchor_bottom = .5 if home else 1.0
	menu_frame.offset_top = -291 if home else 28
	menu_frame.offset_bottom = 291 if home else -28
	for key: String in pages:
		pages[key].visible = key == id
	var active := pages[id]
	feedback.text = ""
	var preview := id in ["roster", "creation"] and (id == "creation" or selection >= 0)
	home_art.visible = not preview
	stage.visible = preview
	character_caption.visible = preview
	view_tools.visible = preview
	if id == "creation":
		editor.set_step(false)
	elif id == "roster":
		if not update_character_preview():
			selected_title.text = "Nenhum personagem selecionado"
			selected_kit.text = "Crie um personagem para explorar."
			selected_stats.text = ""
	else:
		selected_title.text = "Vale do Despertar"
		selected_kit.text = "Terraço do Arquivo"
		selected_stats.text = ""
	var scroller := active.get_parent().get_parent() as ScrollContainer
	scroller.set_deferred("scroll_vertical", 0)
	if _fade != null:
		_fade.kill()
	active.modulate.a = .45 if motion else 1.0
	if motion:
		_fade = create_tween()
		_fade.tween_property(active, "modulate:a", 1.0, .16)
	if id == "home" and not play_button.disabled:
		play_button.grab_focus()
		return
	if id == "creation":
		return
	if id == "roster" and roster.visible:
		roster.grab_focus()
		return
	for child in active.get_children():
		if child is Button:
			child.grab_focus()
			break

func update_roster() -> void:
	roster.clear()
	for profile in store.entries:
		var id := String(profile.get("class_id", Classes.starter(profile.kit).id))
		roster.add_item(String(profile.alias), Look.portrait(id))
	set_character_actions()

func set_character_actions() -> void:
	var has_profiles := not store.entries.is_empty()
	roster.visible = has_profiles
	roster_empty.visible = not has_profiles
	play_button.text = "Continuar aventura" if has_profiles else "Criar personagem"
	play_button.disabled = not profile_file_ok
	var unavailable := not profile_file_ok or selection < 0
	connection_character.text = "Escolha um personagem para entrar em uma sessão." if unavailable else (
		"Personagem · %s" % store.entries[selection].alias)
	for button in [solo, join, export_button, delete_button]:
		button.disabled = unavailable

func select_profile(index: int) -> bool:
	if not profile_file_ok or index < 0 or index >= store.entries.size():
		return false
	selection = index
	roster.select(index)
	set_character_actions()
	update_character_preview()
	feedback.text = ""
	return true

func update_character_preview() -> bool:
	if selection < 0 or selection >= store.entries.size():
		return false
	var profile := store.entries[selection]
	var disk := ProgressStore.new(ProgressStore.LOCAL_DIRECTORY)
	var saved := disk.load_progress(String(profile.credential).sha256_text())
	var progression: Dictionary = saved.get("progression", {})
	var expansion: Dictionary = saved.get("expansion", {})
	var kit: int = saved.get("kit", profile.kit)
	var id := String(progression.get("class", profile.get("class_id", "")))
	var definition := Classes.find(id)
	if definition == null:
		definition = Classes.starter(kit)
	var look: PackedInt32Array = saved.get("appearance", profile.get("appearance", PackedInt32Array()))
	stage.present(kit, definition.id, look, expansion.get("equipped_charm", false))
	selected_title.text = profile.alias
	var xp := int(saved.get("experience", 0))
	selected_kit.text = "%s  ·  Nível %d  ·  %d XP locais" % [definition.title, 1 + xp / 100, xp]
	var specialization := "Sem especialização"
	for option in definition.specializations:
		if option.id == progression.get("specialization", ""):
			specialization = option.title
	selected_stats.text = "%d PV  ·  %d PM  ·  %d EN  ·  %s
%s  ·  %s" % [definition.attributes.get("max_health", 100),
		definition.attributes.get("max_mana", 80), definition.attributes.get("max_energy", 100), definition.weapon_style, specialization,
		"Amuleto das Marés equipado" if expansion.get("equipped_charm", false) else "Equipamento de classe"]
	return true

func preview_creation(id: String, options: PackedInt32Array) -> void:
	if current_page != "creation":
		return
	if stage.hero.visual_class == id:
		stage.hero.restore_appearance(options)
	else:
		stage.present(int(id == "explorer"), id, options)
	selected_title.text = Classes.find(id).title
	selected_kit.text = "Prévia tridimensional"
	selected_stats.text = Classes.find(id).role

func create_character(alias: String, id: String, options: PackedInt32Array) -> void:
	if create_profile(alias, int(id == "explorer"), id, options):
		editor.alias_input.clear()
		show_page("roster")

func create_profile(alias: String, kit: int, id: String = "", options: PackedInt32Array = PackedInt32Array()) -> bool:
	if not profile_file_ok:
		return false
	if not store.create(alias.strip_edges(), kit, id, options):
		feedback.text = "Use 2 a 18 letras ou números e um apelido novo. Há seis vagas."
		return false
	update_roster()
	select_profile(store.entries.size() - 1)
	return true

func confirm_deletion() -> void:
	if selection < 0:
		return
	var profile := store.entries[selection]
	delete_credential = profile.credential
	delete_prompt.dialog_text = "Remover %s da lista local? Uma cópia criptografada pode restaurar o acesso ao progresso." % profile.alias
	delete_prompt.popup_centered(Vector2i(480, 180))

func delete_profile() -> void:
	if not store.remove_profile(delete_credential):
		feedback.text = "Falha ao remover o perfil local."
		return
	selection = -1
	update_roster()
	if not select_profile(0):
		show_page("roster")
	feedback.text = "Perfil removido da lista local."

func enter_world(online: bool) -> void:
	if not profile_file_ok or selection < 0 or departing:
		if selection < 0:
			feedback.text = "Escolha ou crie um personagem antes de entrar."
		return
	departing = true
	connection_label.text = "Preparando conexão…" if online else "Abrindo a exploração local…"
	get_tree().set_meta("nexoria_profile", store.entries[selection].duplicate())
	get_tree().set_meta("nexoria_join", online)
	var transfer := Transfer.new()
	transfer.failed.connect(func() -> void:
		departing = false
		for key in ["nexoria_profile", "nexoria_join", "nexoria_remote"]:
			if get_tree().has_meta(key):
				get_tree().remove_meta(key)
		connection_label.text = "O Universo do Conhecimento"
		feedback.text = "Não foi possível abrir o mundo.")
	transfer.travel(get_tree(), "res://client/main.tscn", "Preparando a jornada")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and current_page != "home":
		if current_page == "creation" and editor.customization_page.visible:
			editor.set_step(false)
		else:
			show_page("home")
		get_viewport().set_input_as_handled()

func build_recovery(panel: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	export_button = Look.button("Salvar cópia do personagem")
	export_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	export_button.pressed.connect(select_recovery_file.bind(true))
	row.add_child(export_button)
	var restore := Look.button("Recuperar personagem")
	restore.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	restore.pressed.connect(select_recovery_file.bind(false))
	row.add_child(restore)

	recovery_file = FileDialog.new()
	recovery_file.access = FileDialog.ACCESS_FILESYSTEM
	recovery_file.filters = PackedStringArray(["*.nexoria ; Cópia criptografada de Nexoria"])
	recovery_file.file_selected.connect(on_recovery_file)
	add_child(recovery_file)

	code_request = ConfirmationDialog.new()
	code_request.title = "Recuperar personagem"
	code_request.ok_button_text = "Recuperar"
	add_child(code_request)
	var content := VBoxContainer.new()
	content.custom_minimum_size.x = 485
	code_request.add_child(content)
	content.add_child(Look.title("Cole o código gerado ao salvar a cópia.", 16, Look.IVORY))
	recovery_code = LineEdit.new()
	recovery_code.secret = true
	recovery_code.max_length = 72
	content.add_child(recovery_code)
	code_request.confirmed.connect(restore_profile)

	copy_result = AcceptDialog.new()
	copy_result.title = "Código da sua cópia"
	copy_result.add_button("Copiar código", true, &"copy")
	copy_result.custom_action.connect(func(_action: StringName) -> void:
		if not generated_code.is_empty():
			DisplayServer.clipboard_set(generated_code))
	copy_result.visibility_changed.connect(func() -> void:
		if not copy_result.visible:
			generated_code = "")
	add_child(copy_result)

func select_recovery_file(export: bool) -> void:
	if not profile_file_ok or (export and selection < 0):
		return
	export_mode = export
	recovery_file.file_mode = FileDialog.FILE_MODE_SAVE_FILE if export else FileDialog.FILE_MODE_OPEN_FILE
	recovery_file.title = "Salvar cópia do personagem" if export else "Abrir cópia do personagem"
	if export:
		recovery_file.current_file = "personagem.nexoria"
	recovery_file.popup_centered(Vector2i(750, 490))

func on_recovery_file(path: String) -> void:
	recovery_path = path
	if not export_mode:
		recovery_code.clear()
		code_request.popup_centered(Vector2i(520, 154))
		recovery_code.grab_focus()
		return
	var profile: Dictionary = store.entries[selection]
	var data := ProgressStore.new(ProgressStore.LOCAL_DIRECTORY)
	var saved := data.load_progress(String(profile.credential).sha256_text())
	generated_code = Recovery.export_profile(path, profile, saved)
	if generated_code.is_empty():
		feedback.text = "Falha ao gravar a cópia do personagem."
		return
	copy_result.dialog_text = "Guarde este código separado do arquivo. Você precisará dos dois para recuperar o personagem.\n\n" + generated_code
	copy_result.popup_centered(Vector2i(620, 166))

func restore_profile() -> void:
	var record := Recovery.open_profile(recovery_path, recovery_code.text)
	recovery_code.clear()
	if record.is_empty():
		feedback.text = "Cópia inválida ou código incorreto."
		return
	var data := ProgressStore.new(ProgressStore.LOCAL_DIRECTORY)
	var slot := String(record.profile.credential).sha256_text()
	var restored := data.validate(record.solo)
	if not restored.is_empty() and not FileAccess.file_exists(data.path_for(slot)):
		if data.save_progress(slot, restored) != OK:
			feedback.text = "Não foi possível restaurar o progresso local."
			return
	var index := store.recover(record.profile)
	if index < 0:
		feedback.text = "Libere uma vaga e confira se o apelido já está em uso."
		return
	update_roster()
	select_profile(index)
	show_page("roster")
	feedback.text = "Personagem recuperado."

static func valid_address(address: String) -> bool:
	var format := RegEx.new()
	format.compile("^wss://(?:[A-Za-z0-9](?:[A-Za-z0-9.-]*[A-Za-z0-9])?|\\[[A-Fa-f0-9:]+\\])(?::([0-9]{1,5}))?(?:/[A-Za-z0-9._~/-]*)?$")
	var match_result := format.search(address)
	if match_result == null:
		return false
	var port_value := match_result.get_string(1)
	return port_value.is_empty() or (port_value.to_int() > 0 and port_value.to_int() <= 65535)

func connect_address(input: String) -> bool:
	var address := input.strip_edges()
	if not profile_file_ok or departing:
		return false
	if selection < 0:
		feedback.text = "Escolha um personagem para entrar na sessão."
		return false
	if not valid_address(address):
		feedback.text = "Informe um endereço wss:// válido."
		return false
	get_tree().set_meta("nexoria_remote", address)
	enter_world(true)
	return true
