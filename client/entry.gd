extends Control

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
