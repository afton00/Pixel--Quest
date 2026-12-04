extends Node3D

const Look = preload("res://ui/components/hud_theme.gd")
const Stage = preload("res://tools/animation_laboratory/stage.gd")
const Specimen = preload("res://tools/animation_laboratory/subject.gd")
const Effect = preload("res://combat/creatures/effect.gd")
const AdvancedFX = preload("res://art/advanced_combat_fx.gd")
const PixelRender = preload("res://art/pixel_render.gd")
const LABELS := {"repouso": "Repouso", "observacao": "Observação", "preparo": "Preparação",
	"transformacao": "Transformação", "recuperacao": "Recuperação", "sismico": "Golpe sísmico",
	"escudada": "Impacto de escudo", "selo": "Selo arcano", "carga": "Preparar ataque carregado",
	"tiro": "Disparo preciso", "orbe": "Orbe arcano", "elemental": "Flecha elemental",
	"chuva": "Chuva de flechas", "corrente": "Corrente elétrica", "atordoamento": "Atordoamento"}

var stage: Stage
var specimen: Specimen
var category: OptionButton
var subject_menu: OptionButton
var clip_menu: OptionButton
var weather_menu: OptionButton
var clock: HSlider
var variants: OptionButton
var narrative: OptionButton
var abilities: OptionButton
var skill_note: Label
var target_controls: VBoxContainer
var target_distance: HSlider
var time_display: Label
var progress: ProgressBar
var pause: CheckButton
var speed: HSlider
var collisions: CheckButton
var skeleton_visible: CheckButton
var effects: CheckButton
var outline: MeshInstance3D
var names: Dictionary
var _track_info: Label

func _ready() -> void:
	stage = Stage.new()
	add_child(stage)
	stage.build()
	outline = MeshInstance3D.new()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Look.GOLD
	paint.no_depth_test = true
	outline.material_override = paint
	outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	outline.mesh = ImmediateMesh.new()
	add_child(outline)
	_build_ui()
	_select_category(0)

func _build_ui() -> void:
	var hud := CanvasLayer.new()
	hud.layer = 2
	add_child(hud)
	var dock := PanelContainer.new()
	dock.theme = Look.theme()
	dock.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	dock.offset_left = 18
	dock.offset_top = 16
	dock.offset_bottom = -16
	dock.offset_right = 341
	dock.add_theme_stylebox_override("panel", Look.style(Color("#141e26"), Color("#667570"), .97, 16.0))
	hud.add_child(dock)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dock.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 6)
	scroll.add_child(body)
	body.add_child(Look.title("Animation and VFX", 24, Look.GOLD))
	body.add_child(Look.title("Laboratory", 24, Look.GOLD))
	body.add_child(HSeparator.new())
	category = _options(body, ["Classes", "Moradores", "Fauna e montaria", "Criaturas", "Minibosses", "Bosses"])
	category.item_selected.connect(_select_category)
	subject_menu = _options(body, [])
	subject_menu.fit_to_longest_item = false
	subject_menu.item_selected.connect(_select_subject)
	clip_menu = _options(body, [])
	clip_menu.item_selected.connect(func(_index: int) -> void: _play(true))
	var transport := HBoxContainer.new()
	body.add_child(transport)
	_button(transport, "Repetir", _play.bind(false), true)
	pause = _check(transport, "Pausa", false)
	_button(transport, "+ quadro", func() -> void:
		pause.button_pressed = true
		_advance(1.0 / 60.0))
	progress = ProgressBar.new()
	progress.show_percentage = false
	progress.custom_minimum_size.y = 6
	body.add_child(progress)
	var controls := HBoxContainer.new()
	body.add_child(controls)
	var speed_title := Look.copy("Velocidade", 14)
	speed_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	controls.add_child(speed_title)
	speed = _slider(controls, .15, 2.0, 1.0, .05)
	_track_info = Look.copy("1,00×", 14, Look.IVORY)
	_track_info.autowrap_mode = TextServer.AUTOWRAP_OFF
	_track_info.custom_minimum_size.x = 43
	controls.add_child(_track_info)
	var checks := HBoxContainer.new()
	body.add_child(checks)
	collisions = _check(checks, "Hitbox", false)
	collisions.toggled.connect(func(enabled: bool) -> void: specimen.show_hitbox(enabled))
	skeleton_visible = _check(checks, "Esqueleto", false)
	effects = _check(body, "Efeitos durante ataques", true)
	var attacks := HBoxContainer.new()
	body.add_child(attacks)
	_button(attacks, "Próximo ataque", _next_attack)
	_button(attacks, "Emitir efeito", func() -> void: Effect.strike(specimen, specimen.attack()))
	var atlas := _options(body, ["Faíscas", "Espuma", "Gelo", "Anel arcano", "Relâmpago", "Chama", "Vapor", "Folhas"])
	_button(body, "Testar efeito do atlas", func() -> void:
		AdvancedFX.show(specimen, {"kind": "atlas_preview", "at": specimen.global_position, "tile": atlas.selected}))
	body.add_child(HSeparator.new())
	variants = _options(body, ["Modelo padrão", "Modelo estreito", "Modelo largo"])
	variants.item_selected.connect(func(index: int) -> void: specimen.variant(index))
	narrative = _options(body, ["Expressão neutra", "Preocupação", "Alegria", "Surpresa"])
	narrative.item_selected.connect(func(index: int) -> void: specimen.narrative(index))
	abilities = _options(body, [])
	abilities.fit_to_longest_item = false
	abilities.item_selected.connect(_select_ability)
	skill_note = Look.copy("", 13, Look.MINT)
	body.add_child(skill_note)
	target_controls = VBoxContainer.new()
	body.add_child(target_controls)
	target_controls.add_child(Look.copy("Distância do alvo de teste", 14, Look.MINT))
	target_distance = _slider(target_controls, .25, 1.25, .55, .05)
	target_distance.value_changed.connect(func(value: float) -> void:
		if is_instance_valid(specimen):
			specimen.target_fraction = value
			specimen.show_hitbox(collisions.button_pressed))
	target_controls.hide()
	body.add_child(Look.title("Ambiente", 17, Look.MINT))
	weather_menu = _options(body, ["Céu limpo", "Vento", "Chuva", "Neblina"])
	time_display = Look.copy("Hora", 14)
	body.add_child(time_display)
	clock = _slider(body, 0.0, 23.9, 10.5, .1)
	var quality := _options(body, PixelRender.LABELS)
	quality.select(stage.renderer.profile)
	quality.item_selected.connect(func(index: int) -> void: stage.renderer.apply_profile(index, false))
	body.add_child(HSeparator.new())
	_button(body, "Voltar ao menu", _leave)

func _select_category(index: int) -> void:
	names = Specimen.catalog(index)
	_fill(subject_menu, names.keys())
	_select_subject(0)

func _select_subject(index: int) -> void:
	if specimen != null:
		remove_child(specimen)
		specimen.queue_free()
	specimen = Specimen.new()
	add_child(specimen)
	specimen.position = Vector3(1.13, 0.0, -.80)
	var labels := specimen.build(category.selected, names[names.keys()[index]])
	clip_menu.clear()
	for label in labels:
		clip_menu.add_item(LABELS.get(label, label.capitalize()))
		clip_menu.set_item_metadata(clip_menu.item_count - 1, label)
	clip_menu.select(0)
	variants.visible = specimen.hero != null
	narrative.visible = specimen.resident != null
	abilities.visible = specimen.hero != null
	skill_note.visible = abilities.visible
	target_controls.hide()
	target_distance.set_value_no_signal(.55)
	variants.select(0)
	narrative.select(0)
	_fill(abilities, ["Aviso padrão"])
	if specimen.hero != null:
		var definition := specimen.hero.progression.definition
		for ability in definition.abilities + definition.active_abilities:
			abilities.add_item(ability.title)
			abilities.set_item_metadata(abilities.item_count - 1, ability.id)
		_select_ability(0)
	_play(false)

func _select_ability(index: int) -> void:
	specimen.skill = specimen.hero.progression.ability(abilities.get_item_metadata(index)) if index > 0 else null
	var pattern := specimen.skill_pattern() if specimen.skill != null else {}
	var uses_target := specimen.skill != null and specimen.skill.mechanic in ["chain", "burst", "volley"]
	target_controls.visible = uses_target
	if uses_target:
		skill_note.text = "Ative Hitbox para testar o alcance e as áreas de contato."
	else:
		skill_note.text = "Forma inicial em terreno livre." if not pattern.is_empty() else (
			"Sem área fixa para exibir." if index > 0 else "Escolha uma habilidade para inspecionar.")
	specimen.show_hitbox(collisions.button_pressed)

func _play(transition: bool) -> void:
	if specimen == null:
		return
	specimen.play(clip_menu.get_item_metadata(clip_menu.selected), transition)
	specimen.show_hitbox(collisions.button_pressed)
	_advance(0.0)

func _next_attack() -> void:
	specimen.attack_index += 1
	var preferred := "golpe" if specimen.hero != null else "ataque" if specimen.creature != null else "canalização"
	for index in clip_menu.item_count:
		if clip_menu.get_item_metadata(index) == preferred:
			clip_menu.select(index)
			_play(true)
			return
	specimen.show_hitbox(collisions.button_pressed)

func _process(delta: float) -> void:
	if stage == null or clock == null:
		return
	stage.tick(delta, weather_menu.selected, clock.value)
	if not pause.button_pressed:
		_advance(delta * speed.value)
	_track_info.text = "%0.2f×" % speed.value
	time_display.text = "Hora simulada  %02d:%02d" % [floori(clock.value), floori(fposmod(clock.value, 1.0) * 60)]

func _advance(delta: float) -> void:
	specimen.tick(delta, stage.weather.wind_strength, effects.button_pressed)
	progress.value = (fposmod(specimen.age, specimen.duration) if specimen.duration > 0.0 and
		specimen.chosen in ["repouso", "observacao", "caminhada", "corrida", "fuga", "patrulha", "atordoamento"]
		else specimen.age) / maxf(.001, specimen.duration) * 100 if specimen.duration > 0.0 else 0.0
	_draw_bones()

func _draw_bones() -> void:
	var bones := specimen.skeleton
	outline.visible = bones != null and skeleton_visible.button_pressed
	if not outline.visible:
		return
	var model := outline.mesh as ImmediateMesh
	model.clear_surfaces()
	model.surface_begin(Mesh.PRIMITIVE_LINES)
	for index in bones.get_bone_count():
		var parent := bones.get_bone_parent(index)
		if parent >= 0:
			model.surface_add_vertex(bones.to_global(bones.get_bone_global_pose(parent).origin))
			model.surface_add_vertex(bones.to_global(bones.get_bone_global_pose(index).origin))
	model.surface_end()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_leave()

func _leave() -> void:
	get_tree().change_scene_to_file.call_deferred("res://client/entry.tscn")

static func _options(parent: Container, labels: Array) -> OptionButton:
	var menu := OptionButton.new()
	parent.add_child(menu)
	_fill(menu, labels)
	return menu

static func _fill(menu: OptionButton, labels: Array) -> void:
	menu.clear()
	for label: String in labels:
		menu.add_item(label)
	if not labels.is_empty():
		menu.select(0)

static func _slider(parent: Container, low: float, high: float, initial: float, increment: float) -> HSlider:
	var slider := HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.min_value = low
	slider.max_value = high
	slider.step = increment
	slider.value = initial
	parent.add_child(slider)
	return slider

static func _check(parent: Container, title: String, default: bool) -> CheckButton:
	var button := CheckButton.new()
	button.text = title
	button.button_pressed = default
	parent.add_child(button)
	return button

static func _button(parent: Container, title: String, action: Callable, primary: bool = false) -> void:
	var button := Look.button(title, primary)
	button.pressed.connect(action)
	parent.add_child(button)
