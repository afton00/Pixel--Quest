extends VBoxContainer

signal command(action: int, target: int)

const Dungeons = preload("res://world/dungeons/director.gd")
const Plan = preload("res://world/dungeons/layout.gd")
const Look = preload("res://ui/components/hud_theme.gd")

var name_label: Label
var information: Label
var list: ItemList
var start_button: Button
var raid_button: Button
var confirm_button: Button
var filter: LineEdit
var _kind := -1
var _targets := PackedInt32Array()

func _ready() -> void:
	name_label = Look.copy("", 22, Look.GOLD)
	add_child(name_label)
	information = Look.copy("", 15, Look.IVORY)
	add_child(information)
	start_button = Look.button("Abrir expedição", true)
	start_button.pressed.connect(func() -> void: command.emit(Dungeons.CREATE, _kind))
	add_child(start_button)
	raid_button = Look.button("Criar Concerto do Abismo · 2–4 jogadores")
	raid_button.pressed.connect(func() -> void: command.emit(Dungeons.CREATE, Plan.RAID))
	add_child(raid_button)
	filter = LineEdit.new()
	filter.placeholder_text = "Buscar espécie ou habitat"
	filter.text_changed.connect(func(query: String) -> void: _training_list(query))
	add_child(filter)
	list = ItemList.new()
	list.custom_minimum_size = Vector2(0, 180)
	list.item_selected.connect(func(_index: int) -> void: confirm_button.disabled = false)
	list.item_activated.connect(func(_index: int) -> void: _confirm())
	add_child(list)
	confirm_button = Look.button("", true)
	confirm_button.pressed.connect(_confirm)
	add_child(confirm_button)

func display(options: Dictionary) -> void:
	_kind = options.portal
	name_label.text = Plan.TITLES[_kind]
	list.clear()
	_targets.clear()
	var training := _kind == Plan.TRIAL
	start_button.visible = not training
	raid_button.visible = _kind == Plan.GALLERY and options.online
	filter.visible = training
	list.visible = training or options.online
	confirm_button.visible = list.visible
	confirm_button.disabled = true
	confirm_button.text = "Observar e enfrentar" if training else "Juntar-se à expedição"
	if training:
		information.text = "Escolha uma espécie para estudar seus avisos e fraquezas em uma arena individual."
		filter.clear()
		_training_list("")
		return
	information.text = "A expedição usa um espaço próprio. Na sessão em rede, até quatro aventureiros podem compartilhar o percurso."
	for group: Dictionary in options.groups:
		list.add_item("%s · Grupo %d · %d/4 · Sala %d" % [Plan.TITLES[group.kind], group.id, group.size, group.stage + 1])
		_targets.append(group.id)
	if options.online and _targets.is_empty():
		list.add_item("Nenhum grupo aberto nesta entrada.", null, false)

func _training_list(query: String) -> void:
	if _kind != Plan.TRIAL:
		return
	list.clear()
	_targets.clear()
	var term := query.strip_edges().to_lower()
	for index in Dungeons.Catalog.definitions.size():
		var species: Resource = Dungeons.Catalog.definitions[index]
		var entry: String = "%s · %s" % [species.title, species.habitat]
		if term.is_empty() or term in entry.to_lower():
			list.add_item(entry)
			_targets.append(index)
	confirm_button.disabled = true

func _confirm() -> void:
	var selection := list.get_selected_items()
	if not selection.is_empty() and selection[0] < _targets.size():
		command.emit(Dungeons.TRAIN if _kind == Plan.TRIAL else Dungeons.JOIN, _targets[selection[0]])
