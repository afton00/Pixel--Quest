extends PanelContainer

signal command_requested(code: int)
signal close_requested

const Icons = preload("res://ui/components/icon_atlas.gd")
const Look = preload("res://ui/components/hud_theme.gd")
const Classes = preload("res://characters/progression/catalog.tres")
const Missions = preload("res://quests/catalog.tres")
const CLASS_ICONS := [preload("res://assets/textures/interface/guard.png"),
	preload("res://assets/textures/interface/dash.png"), preload("res://assets/textures/interface/seal.png")]
const CLASS_COLORS := [Color("#efbe84"), Color("#91d4b1"), Color("#c6a6f1")]
const Paths = preload("res://ui/components/talent_paths.gd")
const ABILITY_COUNT := 6

var state: Dictionary = {}
var class_ids := Classes.selectable_classes
var preview := 0
var tab := 0
var header_status: Label
var body: VBoxContainer
var scroll: ScrollContainer
var tabs: Array[Button] = []
var class_buttons: Array[Button] = []
var hotbar: VBoxContainer
var hotbar_status: Label
var ability_strip: PanelContainer
var actions: Array[Button] = []
var cooldowns: Array[ProgressBar] = []
var readiness_labels: Array[Label] = []
var confirmation: ConfirmationDialog
var pending_command := -1
var cast_readiness: Label
var page_state: Dictionary = {}

func _ready() -> void:
	confirmation = ConfirmationDialog.new()
	confirmation.title = "Confirmar desbloqueio"
	confirmation.ok_button_text = "Confirmar"
	confirmation.confirmed.connect(func() -> void:
		if pending_command >= 0:
			command_requested.emit(pending_command)
			pending_command = -1)
	add_child(confirmation)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	offset_left = -390
	offset_right = 390
	offset_top = -255
	offset_bottom = 255
	add_theme_stylebox_override("panel", Look.pixel_frame(19))
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	add_child(stack)

	var heading := HBoxContainer.new()
	heading.add_theme_constant_override("separation", 14)
	stack.add_child(heading)
	var title_stack := VBoxContainer.new()
	title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title_stack)
	title_stack.add_child(Look.title("Caderno de combate", 27, Look.IVORY))
	header_status = label("", 13, Look.MINT)
	title_stack.add_child(header_status)
	var close := Look.button("Fechar · Esc")
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(close_requested.emit)
	heading.add_child(close)

	var navigation := HBoxContainer.new()
	navigation.add_theme_constant_override("separation", 7)
	stack.add_child(navigation)
	var titles := ["Classes e habilidades", "Talentos e especializações", "Treino"]
	for index in titles.size():
		var button := Look.button(titles[index])
		button.name = "Tab%d" % index
		button.toggle_mode = true
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(change_tab.bind(index))
		navigation.add_child(button)
		tabs.append(button)

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	stack.add_child(scroll)
	body = VBoxContainer.new()
	body.name = "CombatPage"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	scroll.add_child(body)
	change_tab(0)
	set_header_status()

func make_hotbar(parent: Control) -> void:
	hotbar = VBoxContainer.new()
	hotbar.add_theme_constant_override("separation", 2)
	hotbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hotbar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	parent.add_child(hotbar)
	hotbar_status = Look.title("", 12, Look.MINT, HORIZONTAL_ALIGNMENT_CENTER)
	hotbar_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hotbar.add_child(hotbar_status)
	ability_strip = PanelContainer.new()
	ability_strip.add_theme_stylebox_override("panel", Look.field_surface(5))
	hotbar.add_child(ability_strip)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 5)
	ability_strip.add_child(slots)
	for index in ABILITY_COUNT:
		var slot := Look.button("")
		slot.name = "Ability%d" % index
		slot.custom_minimum_size = Vector2(120, 39)
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.focus_mode = Control.FOCUS_NONE
		slot.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		slot.add_theme_font_size_override("font_size", 12)
		slot.add_theme_color_override("font_disabled_color", Look.MUTED)
		slot.pressed.connect(command_requested.emit.bind(100 + index))
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 1)
		slots.add_child(column)
		column.add_child(slot)
		var recharge := ProgressBar.new()
		recharge.show_percentage = false
		recharge.custom_minimum_size.y = 3
		recharge.add_theme_stylebox_override("background", Look.style(Color("#17242c"), Color("#364344"), 1.0, 0))
		recharge.add_theme_stylebox_override("fill", Look.style(Look.GOLD, Look.GOLD, 1.0, 0))
		recharge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(recharge)
		var readiness := Look.title("", 11, Look.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
		readiness.custom_minimum_size.y = 15
		column.add_child(readiness)
		readiness_labels.append(readiness)
		cooldowns.append(recharge)
		actions.append(slot)
	hotbar.hide()

func receive(next_state: Dictionary) -> void:
	if state == next_state:
		return
	var previous_class := str(state.get("class", ""))
	state = next_state.duplicate(true)
	var active := class_ids.find(str(state.get("class", "")))
	if active >= 0 and previous_class != class_ids[active]:
		preview = active
	set_header_status()
	update_hotbar()
	var structure := {}
	for key in ["available", "class", "class_selection_available", "class_selection_feedback", "specialization",
			"talents", "learned", "talent_names", "talent_details", "talent_locked", "specs", "spec_names",
			"spec_locked", "experience", "training", "training_active", "training_completed"]:
		if state.has(key):
			structure[key] = state[key]
	var abilities: Array = state.get("abilities", [])
	var identifiers: Array[String] = []
	for ability: Dictionary in abilities:
		identifiers.append(str(ability.get("id", "")))
	structure["ability_ids"] = identifiers
	if structure != page_state:
		page_state = structure
		render_page()
	elif tab == 2:
		update_training_status()

func focus_entry() -> void:
	if tab == 0 and not class_buttons.is_empty():
		class_buttons[preview].grab_focus()
	else:
		tabs[tab].grab_focus()

func change_tab(index: int) -> void:
	tab = index
	for i in tabs.size():
		tabs[i].set_pressed_no_signal(i == tab)
	render_page()
	scroll.scroll_vertical = 0

func render_page() -> void:
	var restore_focus: StringName = &""
	var focused := get_viewport().gui_get_focus_owner()
	if focused != null and body.is_ancestor_of(focused):
		restore_focus = focused.name
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	match tab:
		0: render_classes()
		1: render_talents()
		2: render_training()
	if restore_focus != &"" and is_visible_in_tree():
		var replacement := body.find_child(String(restore_focus), true, false) as Button
		if replacement != null and not replacement.disabled:
			replacement.grab_focus()
		else:
			focus_entry()

func render_classes() -> void:
	var row := GridContainer.new()
	row.columns = 3
	row.add_theme_constant_override("h_separation", 7)
	row.add_theme_constant_override("v_separation", 7)
	body.add_child(row)
	class_buttons.clear()
	for index in class_ids.size():
		var button := Look.button(Classes.find(class_ids[index]).title)
		button.name = "Class%d" % index
		button.icon = CLASS_ICONS[index % CLASS_ICONS.size()]
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 27)
		button.add_theme_color_override("font_color", CLASS_COLORS[index % CLASS_COLORS.size()])
		button.add_theme_stylebox_override("pressed", Look.style(Color("#342b43"), CLASS_COLORS[index % CLASS_COLORS.size()], 1.0, 7))
		button.custom_minimum_size.y = 43
		button.toggle_mode = true
		button.set_pressed_no_signal(preview == index)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(preview_class.bind(index))
		row.add_child(button)
		class_buttons.append(button)

	var definition: Resource = Classes.find(class_ids[preview])
	var chosen := str(state.get("class", ""))
	var active := class_ids.find(chosen)
	var role := property_text(definition, &"role")
	var weapon := property_text(definition, &"weapon_style")
	var detail := label("  ·  ".join(PackedStringArray([role, weapon])) if not role.is_empty() and not weapon.is_empty() else role + weapon, 15, CLASS_COLORS[preview % CLASS_COLORS.size()])
	detail.visible = not detail.text.is_empty()
	body.add_child(detail)
	var select_button := Look.button("Confirmar classe · %s" % Classes.find(class_ids[preview]).title)
	select_button.name = "ChooseClass"
	select_button.disabled = not bool(state.get("class_selection_available", state.get("available", false) and active < 0))
	var note := str(state.get("class_selection_feedback", ""))
	if active >= 0:
		select_button.disabled = true
		select_button.text = "%s · classe ativa" % Classes.find(class_ids[active]).title
	elif note.is_empty():
		note = "A escolha é permanente. Confirme no pátio de treino do Vale."
	select_button.tooltip_text = note
	select_button.pressed.connect(command_requested.emit.bind(120 + preview))
	body.add_child(select_button)
	if not note.is_empty():
		body.add_child(label(note, 12, Look.MUTED))

	var active_abilities: Array = state.get("abilities", []).duplicate() if chosen == class_ids[preview] else []
	if active_abilities.is_empty() and definition != null:
		var options: Variant = definition.get("active_abilities")
		if options is Array:
			for ability: Resource in options:
				active_abilities.append({"title": ability.get("title"), "hint": ability.get("description"),
					"cost": ability.get("cost"), "resource": ability.get("resource"), "cooldown": ability.get("cooldown")})
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	body.add_child(grid)
	for index in active_abilities.size():
		var ability: Dictionary = active_abilities[index]
		var heading := "%d   %s" % [index + 1, ability.get("title", ability.get("id", ""))]
		var card := information_card(grid, heading, CLASS_COLORS[preview % CLASS_COLORS.size()])
		var description := str(ability.get("hint", ability.get("description", "")))
		if not description.is_empty():
			card.add_child(label(description, 13, Look.IVORY))
		var cost := "%s %s" % [str(float(ability.get("cost", 0))), resource_label(str(ability.get("resource", "")))]
		var recharge := "%.1f s de recarga" % float(ability.get("cooldown", 0))
		card.add_child(label("%s  ·  %s" % [cost.strip_edges(), recharge], 12, Look.MUTED))

func preview_class(index: int) -> void:
	preview = index
	render_page()
	class_buttons[index].grab_focus()

func render_talents() -> void:
	var active := class_ids.find(str(state.get("class", "")))
	if active < 0:
		body.add_child(label("Escolha sua classe no pátio do Vale para abrir os talentos e especializações.", 15, Look.IVORY))
		return
	var definition: Resource = Classes.find(class_ids[active])
	var talents: Array = state.get("talents", [])
	var names: Dictionary = state.get("talent_names", {})
	var details: Dictionary = state.get("talent_details", {})
	var locked: Dictionary = state.get("talent_locked", {})
	var learned: Array = state.get("learned", [])
	var tint: Color = CLASS_COLORS[active % CLASS_COLORS.size()]
	body.add_child(Look.title("Trilhas de talentos", 18, tint))
	body.add_child(label("Pré-requisitos e XP determinam o acesso. A seleção de um nó abre seus detalhes.", 13, Look.MUTED))
	var graph := Paths.new()
	var resources: Array[Resource] = []
	for id: String in talents:
		resources.append(find_talent(definition, id))
	body.add_child(graph)
	graph.configure(resources, learned, locked)
	graph.talent_selected.connect(func(index: int) -> void:
		var detail := body.find_child("TalentDetails%d" % index, true, false) as Control
		if detail != null:
			scroll.ensure_control_visible(detail))
	for index in talents.size():
		var id := str(talents[index])
		var resource := find_talent(definition, id)
		var title := str(names.get(id, property_text(resource, &"title")))
		var description := str(details.get(id, property_text(resource, &"description")))
		var requirements := talent_requirements(resource, names)
		var reason: Variant = locked.get(id, false)
		if reason is String and not reason.is_empty() and not requirements.contains(reason):
			requirements = join_detail(requirements, reason)
		var blocked := true if reason else false
		var already_learned := learned.has(id)
		var status := "Aprendido" if already_learned else "Aprender"
		if not already_learned and blocked:
			status = "Bloqueado"
		progress_card("Talent%d" % index, title if not title.is_empty() else id, description, requirements,
			status, already_learned or blocked, 140 + index, tint)

	body.add_child(Look.title("Especializações", 18, tint))
	var active_spec := str(state.get("specialization", ""))
	var specs: Array = state.get("specs", [])
	var spec_names: Dictionary = state.get("spec_names", {})
	var spec_locked: Dictionary = state.get("spec_locked", {})
	for index in specs.size():
		var id := str(specs[index])
		var spec := find_specialization(definition, id)
		var title := str(spec_names.get(id, property_text(spec, &"title")))
		var talent := property_text(spec, &"required_talent")
		var requirement := ""
		if not talent.is_empty():
			var required_name := property_text(find_talent(definition, talent), &"title")
			requirement = "Requer %s" % str(names.get(talent, required_name if not required_name.is_empty() else talent))
		var lock: Variant = spec_locked.get(id, not talent.is_empty() and not learned.has(talent))
		if lock is String and not lock.is_empty() and not requirement.contains(lock):
			requirement = join_detail(requirement, lock)
		var blocked := true if lock else false
		var status := "Ativa" if active_spec == id else ("Bloqueada" if blocked else "Ativar")
		progress_card("Spec%d" % index, title if not title.is_empty() else id, property_text(spec, &"description"),
			requirement, status, active_spec == id or blocked, 150 + index, tint)

func render_training() -> void:
	body.add_child(label("Pratique no pátio do Vale, perto do alvo de treino.", 15, Look.IVORY))
	body.add_child(label("G · carregar e soltar  /  H · aparar  /  1–6 · usar habilidades", 13, Look.MUTED))
	cast_readiness = label("", 14, Look.MINT)
	body.add_child(cast_readiness)
	update_training_status()
	var modules: Array = state.get("training", [])
	var completed: Array = state.get("training_completed", [])
	var active: int = state.get("training_active", -1)
	for index in mini(3, modules.size()):
		var item: Variant = modules[index]
		var title := str(item.get("title", "Treino %d" % (index + 1))) if item is Dictionary else str(item)
		var instruction := str(item.get("description", "")) if item is Dictionary else ""
		var disabled := not bool(state.get("available", false))
		var done := index < completed.size() and bool(completed[index])
		var status := "Em andamento" if active == index else ("Domínio registrado" if done else "")
		var action := "Repetir" if done else "Iniciar"
		progress_card("Training%d" % index, title, instruction, status, action, disabled or active == index, 170 + index, Look.GOLD)
	if modules.is_empty():
		body.add_child(label("Os exercícios aparecem quando a sessão de combate estiver disponível.", 14, Look.MUTED))
	progress_card("PracticeShot", "Projétil de treino · X", "Dispare na direção em que seu personagem está olhando.",
		"", "Disparar", not bool(state.get("available", false)), 173, Look.GOLD)

func progress_card(control_name: String, title: String, description: String, requirement: String,
		button_text: String, blocked: bool, command: int, tint: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	if control_name.begins_with("Talent"):
		row.name = "TalentDetails" + control_name.trim_prefix("Talent")
	body.add_child(row)
	var card := information_card(row, title, tint)
	if not description.is_empty():
		card.add_child(label(description, 13, Look.IVORY))
	if not requirement.is_empty():
		card.add_child(label(requirement, 12, Look.GOLD))
	var button := Look.button(button_text)
	button.name = control_name
	button.custom_minimum_size.x = 110
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.tooltip_text = requirement
	button.disabled = blocked
	button.pressed.connect(func() -> void:
		if command >= 170:
			command_requested.emit(command)
			close_requested.emit()
		else:
			pending_command = command
			confirmation.dialog_text = "%s\n%s" % [title, description]
			confirmation.popup_centered(Vector2i(415, 156)))
	row.add_child(button)

func information_card(parent: Container, title: String, tint: Color) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", Look.style(Color("#272335"), Look.LINE, 1.0, 8))
	parent.add_child(panel)
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 3)
	panel.add_child(card)
	card.add_child(label(title, 16, tint))
	return card

func update_hotbar() -> void:
	if hotbar == null:
		return
	var abilities: Array = state.get("abilities", [])
	ability_strip.visible = not abilities.is_empty()
	for index in actions.size():
		var slot := actions[index]
		slot.get_parent().visible = index < abilities.size()
		if index >= abilities.size():
			continue
		var ability: Dictionary = abilities[index]
		var remaining := float(ability.get("remaining", 0))
		var title := str(ability.get("title", ability.get("id", "")))
		var total_cooldown := maxf(.01, float(ability.get("cooldown", 0)))
		cooldowns[index].value = clampf(remaining / total_cooldown * 100.0, 0.0, 100.0)
		var class_index := class_ids.find(str(state.get("class", "")))
		if class_index >= 0:
			slot.icon = Icons.icon(str(ability.get("id", "")), CLASS_ICONS[class_index % CLASS_ICONS.size()])
			slot.expand_icon = true
			slot.add_theme_constant_override("icon_max_width", 21)
		var readiness := "%.1f s" % remaining if remaining > 0.02 else ""
		if readiness.is_empty() and not bool(ability.get("ready", true)):
			readiness = str(ability.get("unavailable", "Indisponível"))
		slot.disabled = not readiness.is_empty()
		slot.text = "%d   %s" % [index + 1, wrap_ability(title)]
		readiness_labels[index].text = readiness
		var description := str(ability.get("hint", ability.get("description", "")))
		var cost := "%d %s · %.1f s de recarga" % [int(ability.get("cost", 0)),
			resource_label(str(ability.get("resource", ""))), total_cooldown]
		slot.tooltip_text = join_detail(title, join_detail(description, cost))
	var effect_text := effect_summary()
	var feedback := str(state.get("training_feedback", ""))
	hotbar_status.text = join_detail(effect_text, feedback) if not feedback.is_empty() else effect_text
	hotbar_status.visible = not hotbar_status.text.is_empty()
	hotbar.visible = ability_strip.visible or hotbar_status.visible

func wrap_ability(title: String) -> String:
	if title.length() <= 12:
		return title
	var space := title.rfind(" ", 12)
	if space < 0:
		return title
	return title.substr(0, space) + "\n" + title.substr(space + 1)

func effect_summary() -> String:
	var effects: Variant = state.get("effects", state.get("statuses", []))
	var entries: PackedStringArray = []
	if effects is Dictionary:
		for effect: String in effects:
			var duration: Variant = effects[effect]
			if duration is float or duration is int:
				if float(duration) > 0.05:
					entries.append("%s %.1f s" % [effect_label(effect), float(duration)])
			elif duration is String:
				entries.append(duration)
	elif effects is Array:
		for effect: Variant in effects:
			if effect is Dictionary:
				var title := str(effect.get("title", effect_label(str(effect.get("id", "")))))
				var remaining := float(effect.get("remaining", 0))
				entries.append("%s %.1f s" % [title, remaining] if remaining > 0.05 else title)
			else:
				entries.append(effect_label(str(effect)))
	else:
		return str(effects)
	return "  ·  ".join(entries)

func update_training_status() -> void:
	if is_instance_valid(cast_readiness):
		cast_readiness.text = str(state.get("training_feedback", ""))
		cast_readiness.visible = not cast_readiness.text.is_empty()

func set_header_status() -> void:
	var active := class_ids.find(str(state.get("class", "")))
	if active < 0:
		header_status.text = "Escolha uma classe"
		return
	var title := str(state.get("class_title", Classes.find(class_ids[active]).title))
	var names: Dictionary = state.get("spec_names", {})
	var specialization := str(state.get("specialization", ""))
	header_status.text = join_detail(title, str(names.get(specialization, "")))

func talent_requirements(talent: Resource, names: Dictionary) -> String:
	if talent == null:
		return ""
	var requirements: PackedStringArray = []
	var experience: Variant = talent.get("required_experience")
	if experience != null and int(experience) > 0:
		requirements.append("%d XP" % int(experience))
	var mission_id := property_text(talent, &"mission_id")
	if not mission_id.is_empty():
		var mission: Resource = Missions.find(mission_id)
		if mission != null:
			requirements.append("etapa %d de %s" % [int(talent.get("mission_stage")), mission.get("title")])
	var prerequisites: Variant = talent.get("required_talents")
	if prerequisites is Array or prerequisites is PackedStringArray:
		for id: String in prerequisites:
			requirements.append(str(names.get(id, id)))
	return "Requer " + "  ·  ".join(requirements) if not requirements.is_empty() else ""

func find_specialization(definition: Resource, id: String) -> Resource:
	if definition != null:
		for spec: Resource in definition.get("specializations"):
			if spec.get("id") == id:
				return spec
	return null

func find_talent(definition: Resource, id: String) -> Resource:
	if definition == null:
		return null
	for talent: Resource in definition.get("talents"):
		if talent.get("id") == id:
			return talent
	for spec: Resource in definition.get("specializations"):
		for talent: Resource in spec.get("talents"):
			if talent.get("id") == id:
				return talent
	return null

func property_text(resource: Resource, key: StringName) -> String:
	var value: Variant = resource.get(key) if resource != null else null
	return str(value) if value != null else ""

func resource_label(key: String) -> String:
	return {"mana": "PM", "energy": "EN", "health": "PV"}.get(key, key)

func effect_label(key: String) -> String:
	return {"burn": "Queimadura", "freeze": "Congelamento", "stun": "Atordoamento", "slow": "Lentidão",
		"guard": "Defesa", "parry": "Aparo", "riposte": "Contra-ataque", "buff": "Bônus"}.get(key, key)

func label(value: String, size: int, tint: Color) -> Label:
	var control := Look.title(value, size, tint)
	control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return control

func join_detail(first: String, second: String) -> String:
	if first.is_empty() or second.is_empty():
		return first + second
	return "%s  ·  %s" % [first, second]
