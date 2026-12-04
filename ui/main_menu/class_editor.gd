extends VBoxContainer

signal preview_changed(id: String, options: PackedInt32Array)
signal step_changed(customizing: bool)
signal demo_requested
signal create_requested(alias: String, id: String, options: PackedInt32Array)

const Appearance = preload("res://characters/appearance.gd")
const AppearancePanel = preload("res://ui/components/appearance_panel.gd")
const Classes = preload("res://characters/progression/catalog.tres")
const Look = preload("res://ui/components/hud_theme.gd")
const LORE := {
	"guardian": ["Os Guardiões da estrada aprenderam a sustentar a linha durante as cheias do Vale.",
		"Inicial · Defesa, interrupção e proteção", "Alcance curto e dependência de posicionamento."],
	"explorer": ["Os Exploradores cruzam as trilhas antigas em busca de passagens seguras.",
		"Intermediária · Mobilidade e alcance", "Exige espaço para manter distância."],
	"arcanist": ["Os Arcanistas do Arquivo estudam como os selos alteram o curso das forças naturais.",
		"Avançada · Controle de área e suporte", "As conjurações usam mana e exigem tempo."],
}


var selected := "explorer"
var choices := Appearance.defaults()
var details_page: VBoxContainer
var customization_page: VBoxContainer
var advance: Button
var class_buttons: Dictionary[String, Button] = {}
var detail: VBoxContainer
var alias_input: LineEdit
var option_inputs: Array[OptionButton] = []

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	details_page = VBoxContainer.new()
	details_page.add_theme_constant_override("separation", 8)
	add_child(details_page)
	customization_page = VBoxContainer.new()
	customization_page.add_theme_constant_override("separation", 8)
	add_child(customization_page)
	var tabs := GridContainer.new()
	tabs.columns = 3
	details_page.add_child(tabs)
	var group := ButtonGroup.new()
	for id in Classes.selectable_classes:
		var definition := Classes.find(id)
		var button := Look.button(definition.title)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 39
		button.icon = Look.portrait(id)
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 19)
		button.add_theme_font_size_override("font_size", 14)
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.tooltip_text = definition.title
		button.toggle_mode = true
		button.button_group = group
		button.set_pressed_no_signal(id == selected)
		button.pressed.connect(select_class.bind(id))
		tabs.add_child(button)
		class_buttons[id] = button
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	details_page.add_child(actions)
	advance = Look.button("Personalizar", true)
	advance.custom_minimum_size.y = 42
	advance.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	advance.pressed.connect(set_step.bind(true))
	actions.add_child(advance)
	var demo := Look.button("Demonstrar ataque")
	demo.custom_minimum_size.y = 42
	demo.pressed.connect(demo_requested.emit)
	actions.add_child(demo)
	detail = VBoxContainer.new()
	details_page.add_child(detail)
	var back := Look.button("‹ Voltar às classes")
	back.pressed.connect(set_step.bind(false))
	customization_page.add_child(back)
	alias_input = LineEdit.new()
	alias_input.placeholder_text = "Apelido de fantasia"
	alias_input.accessibility_name = "Apelido do personagem"
	alias_input.max_length = 18
	customization_page.add_child(alias_input)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	customization_page.add_child(grid)
	for slot in Appearance.SLOT_COUNT:
		grid.add_child(Look.title(AppearancePanel.FIELD_LABELS[slot], 15, Look.MUTED))
		var option := OptionButton.new()
		option.accessibility_name = AppearancePanel.FIELD_LABELS[slot]
		option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		option.item_selected.connect(change_option.bind(slot))
		option_inputs.append(option)
		grid.add_child(option)
	customization_page.add_child(Look.copy("Na exploração local, a classe e a aparência começam com estas escolhas. As sessões privadas guardam a própria progressão.", 14))
	var create := Look.button("Confirmar e criar personagem", true)
	create.pressed.connect(confirm)
	alias_input.text_submitted.connect(func(_value: String) -> void: confirm())
	customization_page.add_child(create)
	customization_page.hide()
	select_class(selected)

func set_step(customizing: bool) -> void:
	details_page.visible = not customizing
	customization_page.visible = customizing
	step_changed.emit(customizing)
	if customizing:
		alias_input.grab_focus()
	else:
		focus_class()

func focus_class() -> void:
	class_buttons[selected].grab_focus()

func select_class(id: String) -> void:
	var definition := Classes.find(id)
	if id not in Classes.selectable_classes or definition == null:
		return
	class_buttons[selected].set_pressed_no_signal(false)
	selected = id
	class_buttons[id].set_pressed_no_signal(true)
	for child in detail.get_children():
		detail.remove_child(child)
		child.queue_free()
	var heading := HBoxContainer.new()
	detail.add_child(heading)
	heading.add_child(Look.image(Look.portrait(id), 84))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(words)
	words.add_child(Look.title(definition.title, 24, Look.IVORY))
	words.add_child(Look.copy(definition.role, 15, Look.MINT))
	if LORE.has(id):
		words.add_child(Look.copy(LORE[id][0], 14))
	var stats := "%d PV · %d PM · %d EN" % [definition.attributes.get("max_health", 100),
		definition.attributes.get("max_mana", 80), definition.attributes.get("max_energy", 100)]
	detail.add_child(Look.copy(stats + " · " + definition.weapon_style, 15, Look.GOLD))
	if LORE.has(id):
		detail.add_child(Look.copy("Dificuldade e forças · %s\nLimitações · %s" % [LORE[id][1], LORE[id][2]], 14))
	var specs := PackedStringArray()
	for option in definition.specializations:
		specs.append(option.title)
	detail.add_child(Look.copy("Especializações · " + " / ".join(specs), 14))
	for slot in option_inputs.size():
		var options: Array = AppearancePanel.OPTIONS[slot]
		if slot == 1:
			options = AppearancePanel.HAIR_BY_CLASS.get(id, options)
		option_inputs[slot].clear()
		for choice: String in options:
			option_inputs[slot].add_item(choice)
		option_inputs[slot].select(choices[slot])
	preview_changed.emit(selected, choices)

func change_option(value: int, slot: int) -> void:
	choices[slot] = value
	preview_changed.emit(selected, choices)

func confirm() -> void:
	create_requested.emit(alias_input.text, selected, choices)
