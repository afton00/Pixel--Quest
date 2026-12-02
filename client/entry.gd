extends Control

const Recovery = preload("res://persistence/recovery.gd")
const ProgressStore = preload("res://persistence/progress_store.gd")
const Profiles = preload("res://characters/profiles.gd")
const Kit = preload("res://characters/voxel_kit.gd")
const Explorer = preload("res://characters/explorer.gd")
const Geo = preload("res://world/geometry.gd")
const Look = preload("res://ui/hud.gd")
const BACKDROP = preload("res://shaders/entry_backdrop.gdshader")

var profile_path: String = Profiles.DEFAULT_PATH
var store := Profiles.new()
var selection: int = -1
var preview: Explorer
var preview_stage: Node3D
var roster: ItemList
var alias_input: LineEdit
var kit_picker: OptionButton
var feedback: Label
var selected_title: Label
var selected_kit: Label
var solo: Button
var join: Button
var utils := Look.new()
var elapsed: float = 0
var departing: bool = false
var profile_file_ok: bool = true
var recovery_file: FileDialog
var recovery_code: LineEdit
var code_request: ConfirmationDialog
var copy_result: AcceptDialog
var recovery_path: String
var generated_code: String
var export_mode: bool = false
var export_button: Button
var remote_button: Button
var remote_address: LineEdit
var address_prompt: ConfirmationDialog

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var returning: bool = get_tree().get_meta("nexoria_returning", false)
	if returning:
		get_tree().remove_meta("nexoria_returning")
	elif "--server" in args or "--join" in args:
		get_tree().change_scene_to_file.call_deferred("res://client/main.tscn")
		return
	var loaded := store.load_profiles(profile_path)
	build_menu()
	update_roster()
	if not store.entries.is_empty():
		select_profile(0)
	if loaded != OK:
		feedback.text = "Não foi possível abrir ou atualizar o arquivo de personagens."
		solo.disabled = true
		join.disabled = true
		profile_file_ok = false

func _exit_tree() -> void:
	utils.free()

func build_menu() -> void:
	var backdrop := ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = BACKDROP
	backdrop.material = material
	add_child(backdrop)

	var preview_view := SubViewportContainer.new()
	add_child(preview_view)
	preview_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_view.anchor_left = 0.405
	preview_view.anchor_top = 0.10
	preview_view.anchor_right = 0.982
	preview_view.anchor_bottom = 0.92
	preview_view.stretch = true
	preview_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var viewport := SubViewport.new()
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_2X
	preview_view.add_child(viewport)
	preview_stage = Node3D.new()
	viewport.add_child(preview_stage)
	build_preview()

	var box := PanelContainer.new()
	add_child(box)
	box.anchor_left = 0.035
	box.anchor_right = 0.405
	box.anchor_top = 0.075
	box.anchor_bottom = 0.925
	box.add_theme_stylebox_override("panel", utils.style(Look.INK, Look.LINE, 0.98, 20))
	var panel := VBoxContainer.new()
	panel.add_theme_constant_override("separation", 10)
	box.add_child(panel)

	panel.add_child(utils.title("N E X O R I A   O N L I N E", 15, Look.GOLD))
	panel.add_child(utils.title("Entrada do Vale", 39, Look.IVORY))
	panel.add_child(utils.title("Escolha seu personagem", 17, Look.MUTED))
	roster = ItemList.new()
	roster.custom_minimum_size.y = 130
	roster.size_flags_vertical = Control.SIZE_EXPAND_FILL
	roster.add_theme_font_size_override("font_size", 17)
	roster.add_theme_color_override("font_color", Look.IVORY)
	roster.add_theme_stylebox_override("panel", utils.style(Color("#10131e"), Look.LINE, 1.0, 8))
	panel.add_child(roster)
	roster.item_selected.connect(select_profile)

	panel.add_child(utils.title("Criar personagem", 20, Look.IVORY))
	alias_input = LineEdit.new()
	alias_input.placeholder_text = "Apelido de fantasia"
	alias_input.max_length = 18
	alias_input.add_theme_stylebox_override("normal", utils.style(Color("#252233"), Look.LINE, 1.0, 9))
	panel.add_child(alias_input)
	kit_picker = OptionButton.new()
	kit_picker.add_item(Kit.PROFILE_NAMES[0])
	kit_picker.add_item(Kit.PROFILE_NAMES[1])
	kit_picker.add_theme_stylebox_override("normal", utils.style(Color("#252233"), Look.LINE, 1.0, 8))
	panel.add_child(kit_picker)
	kit_picker.item_selected.connect(preview_creation_kit)
	var create := utils.button("Criar personagem")
	create.pressed.connect(func() -> void: create_profile(alias_input.text, kit_picker.selected))
	alias_input.text_submitted.connect(func(_text: String) -> void: create.pressed.emit())
	panel.add_child(create)
	feedback = utils.title("", 13, Look.MUTED)
	feedback.custom_minimum_size.y = 27
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(feedback)
	var launch := HBoxContainer.new()
	launch.add_theme_constant_override("separation", 8)
	panel.add_child(launch)
	solo = utils.button("Explorar o Vale")
	var connect_text := "Entrar no servidor local"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--remote="):
			connect_text = "Entrar na sessão privada"
	join = utils.button(connect_text)
	solo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	solo.pressed.connect(enter_world.bind(false))
	join.pressed.connect(enter_world.bind(true))
	launch.add_child(solo)
	launch.add_child(join)
	build_recovery(panel)
	build_join_prompt(panel)

	var caption := VBoxContainer.new()
	add_child(caption)
	caption.anchor_left = 0.44
	caption.anchor_right = 0.95
	caption.anchor_top = 1.0
	caption.anchor_bottom = 1.0
	caption.offset_top = -127
	selected_title = utils.title("Explorador", 32, Look.IVORY, HORIZONTAL_ALIGNMENT_CENTER)
	selected_kit = utils.title(Kit.PROFILE_NAMES[0], 16, Look.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	caption.add_child(selected_title)
	caption.add_child(selected_kit)

func build_preview() -> void:
	var lighting := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c8caea")
	env.ambient_light_energy = 0.66
	lighting.environment = env
	preview_stage.add_child(lighting)
	var key := DirectionalLight3D.new()
	key.light_energy = 0.76
	key.light_color = Color("#ffd0ac")
	key.rotation_degrees = Vector3(-34, -30, 0)
	key.shadow_enabled = true
	preview_stage.add_child(key)
	var rim := OmniLight3D.new()
	rim.light_color = Color("#b391ed")
	rim.light_energy = 1.25
	rim.omni_range = 5.0
	rim.position = Vector3(-1.6, 1.95, -1.3)
	preview_stage.add_child(rim)
	var camera := Camera3D.new()
	camera.position = Vector3(3, 2.25, 5.4)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.50
	preview_stage.add_child(camera)
	camera.look_at(Vector3(0, .98, 0))
	var g := Geo.new()
	g.cylinder(preview_stage, Vector3(0, -.135, 0), .92, .26, Color("#5a4958"), 10)
	g.cylinder(preview_stage, Vector3(0, -.05, 0), .94, .045, Color("#bd906b"), 10)
	g.cylinder(preview_stage, Vector3(0, -.024, 0), .84, .05, Color("#71657b"), 10)
	preview_kit(0)

func preview_kit(new_kit: int) -> void:
	if is_instance_valid(preview):
		preview_stage.remove_child(preview)
		preview.queue_free()
	preview = Explorer.new()
	preview.kit = new_kit
	preview.heading = Vector3(0.45, 0, 0.89).normalized()
	preview.build_model()
	preview_stage.add_child(preview)
	if selected_kit != null:
		selected_kit.text = Kit.PROFILE_NAMES[new_kit]

func preview_creation_kit(new_kit: int) -> void:
	selection = -1
	roster.deselect_all()
	solo.disabled = true
	join.disabled = true
	export_button.disabled = true
	remote_button.disabled = true
	selected_title.text = "Novo personagem"
	preview_kit(new_kit)

func _process(delta: float) -> void:
	if is_instance_valid(preview):
		elapsed += delta
		preview.heading = Vector3(0.49 + sin(elapsed * 0.78) * 0.39, 0, 0.85).normalized()

func update_roster() -> void:
	roster.clear()
	for profile in store.entries:
		roster.add_item(String(profile.alias))
	solo.disabled = selection < 0
	join.disabled = selection < 0
	export_button.disabled = selection < 0
	remote_button.disabled = selection < 0
	if store.entries.is_empty():
		feedback.text = "Crie um personagem para entrar no Vale."

func select_profile(index: int) -> bool:
	if not profile_file_ok or index < 0 or index >= store.entries.size():
		return false
	selection = index
	roster.select(index)
	var profile := store.entries[index]
	selected_title.text = profile.alias
	preview_kit(profile.kit)
	solo.disabled = false
	join.disabled = false
	export_button.disabled = false
	remote_button.disabled = false
	feedback.text = ""
	return true

func create_profile(alias: String, kit: int) -> bool:
	if not profile_file_ok:
		return false
	if not store.create(alias.strip_edges(), kit):
		feedback.text = "Use 2 a 18 letras ou números e um apelido novo. Há seis vagas."
		return false
	alias_input.clear()
	update_roster()
	select_profile(store.entries.size() - 1)
	return true

func enter_world(online: bool) -> void:
	if not profile_file_ok or selection < 0 or departing:
		return
	departing = true
	get_tree().set_meta("nexoria_profile", store.entries[selection].duplicate())
	get_tree().set_meta("nexoria_join", online)
	get_tree().change_scene_to_file("res://client/main.tscn")

func build_recovery(panel: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	export_button = utils.button("Salvar cópia do personagem")
	export_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	export_button.pressed.connect(select_recovery_file.bind(true))
	row.add_child(export_button)
	var restore := utils.button("Recuperar personagem")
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
	content.add_child(utils.title("Cole o código gerado ao salvar a cópia.", 16, Look.IVORY))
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
	feedback.text = "Personagem recuperado."

func build_join_prompt(panel: VBoxContainer) -> void:
	remote_button = utils.button("Conectar por endereço")
	remote_button.pressed.connect(func() -> void:
		if selection >= 0 and profile_file_ok:
			address_prompt.popup_centered(Vector2i(545, 150))
			remote_address.grab_focus())
	panel.add_child(remote_button)
	address_prompt = ConfirmationDialog.new()
	address_prompt.title = "Entrar em um servidor"
	address_prompt.ok_button_text = "Conectar"
	add_child(address_prompt)
	var row := VBoxContainer.new()
	address_prompt.add_child(row)
	row.add_child(utils.title("Endereço seguro do servidor", 15, Look.IVORY))
	remote_address = LineEdit.new()
	remote_address.placeholder_text = "wss://jogo.exemplo:7450"
	remote_address.max_length = 240
	row.add_child(remote_address)
	address_prompt.confirmed.connect(func() -> void: connect_address(remote_address.text))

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
	if not profile_file_ok or selection < 0 or departing or not valid_address(address):
		feedback.text = "Informe um endereço wss:// válido."
		return false
	get_tree().set_meta("nexoria_remote", address)
	enter_world(true)
	return true
