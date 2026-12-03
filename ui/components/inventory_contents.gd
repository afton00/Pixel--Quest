extends ScrollContainer

signal item_requested(legacy_id: int)
signal gear_requested(index: int)

const Dungeons = preload("res://world/dungeons/director.gd")
const Bag = preload("res://items/bag.gd")
const Atlas = preload("res://ui/components/icon_atlas.gd")
const Look = preload("res://ui/components/hud_theme.gd")
const ICONS := {
	"mist_leaf": preload("res://assets/ui/chronicle/herb.png"),
	"valley_chart": preload("res://assets/ui/chronicle/cartography.png"),
	"tide_charm": preload("res://assets/ui/chronicle/amulet.png"),
}
const FALLBACK = preload("res://assets/ui/chronicle/crest.png")
const CATEGORIES := {"": "Todas", "consumable": "Consumíveis", "equipment": "Equipamentos",
	"material": "Materiais", "quest": "Missão", "travel": "Viagem", "collectible": "Colecionáveis"}
const RARITIES := {"common": ["Comum", Color("#b7bcbb")], "uncommon": ["Incomum", Color("#95d69c")],
	"rare": ["Raro", Color("#92bdff")], "epic": ["Épico", Color("#e4acf3")], "legendary": ["Lendário", Color("#f1b777")]}

@onready var rows: VBoxContainer = $Rows
var grid: GridContainer
var search: LineEdit
var category: OptionButton
var total: Label
var details: Label
var action: Button
var bag: Bag
var full_health := false
var signature := {}
var selected := ""

func _ready() -> void:
	custom_minimum_size.y = 328
	follow_focus = true
	var filters := HBoxContainer.new()
	rows.add_child(filters)
	search = LineEdit.new()
	search.placeholder_text = "Buscar item"
	search.accessibility_name = "Buscar item na mochila"
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filters.add_child(search)
	category = OptionButton.new()
	category.accessibility_name = "Categoria do item"
	for id: String in CATEGORIES:
		category.add_item(CATEGORIES[id])
	filters.add_child(category)
	search.text_changed.connect(func(_query: String) -> void: rebuild())
	category.item_selected.connect(func(_index: int) -> void: rebuild())
	total = Look.copy("Bolsa vazia", 14)
	rows.add_child(total)
	grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	rows.add_child(grid)
	details = Look.copy("", 15, Look.IVORY)
	rows.add_child(details)
	action = Look.button("Usar", true)
	action.pressed.connect(func() -> void:
		var gear := Dungeons.GEAR.find(selected)
		if gear >= 0:
			gear_requested.emit(gear)
		else:
			item_requested.emit(Bag.LEGACY_IDS.find(selected)))
	action.hide()
	rows.add_child(action)

func show_inventory(next: Bag, at_full_health: bool) -> void:
	var snapshot := next.encode()
	if bag == next and snapshot == signature and full_health == at_full_health:
		return
	bag = next
	signature = snapshot
	full_health = at_full_health
	rebuild()

func rebuild() -> void:
	if bag == null:
		return
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	var ids: Array[String] = []
	var count := 0
	for item in bag.catalog.entries():
		if item != null and bag.count(item.id) > 0:
			count += bag.count(item.id)
			ids.append(item.id)
	ids.sort_custom(func(left: String, right: String) -> bool:
		return bag.item_definition(left).title.naturalnocasecmp_to(bag.item_definition(right).title) < 0)
	total.text = "%d tipos de item · %d unidades" % [ids.size(), count]
	var group := ButtonGroup.new()
	var displayed: Array[String] = []
	var query := search.text.strip_edges().to_lower()
	for id in ids:
		var item := bag.item_definition(id)
		var filter: String = CATEGORIES.keys()[category.selected]
		if (not filter.is_empty() and item.category != filter) or (not query.is_empty() and not item.title.to_lower().contains(query)):
			continue
		displayed.append(id)
		var tile := Look.button("×%d" % bag.count(id))
		tile.custom_minimum_size = Vector2(90, 62)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.icon = Atlas.icon(id, ICONS.get(id, FALLBACK))
		tile.expand_icon = true
		tile.toggle_mode = true
		tile.button_group = group
		tile.tooltip_text = item.title
		tile.accessibility_name = "%s, %d unidades" % [item.title, bag.count(id)]
		tile.add_theme_stylebox_override("normal", Look.style(Color("#202a30"), RARITIES.get(item.rarity, RARITIES.common)[1], 1.0, 6))
		tile.set_pressed_no_signal(id == selected or (displayed.size() == 1 and not ids.has(selected)))
		tile.pressed.connect(show_detail.bind(id))
		grid.add_child(tile)
	var active := displayed.find(selected)
	if active < 0 and not displayed.is_empty():
		active = 0
	if active >= 0:
		var tile := grid.get_child(active) as Button
		tile.set_pressed_no_signal(true)
	show_detail("" if active < 0 else displayed[active])

func show_detail(id: String) -> void:
	selected = id
	var item := bag.item_definition(id)
	action.hide()
	if item == null:
		details.text = "Nenhum item nesta seleção."
		return
	var rarity: Array = RARITIES.get(item.rarity, RARITIES.common)
	details.text = "%s · %s · %d/%d por pilha\n%s" % [item.title, rarity[0], bag.count(id), item.stack_limit, item.description]
	if id in Dungeons.GEAR:
		action.show()
		action.disabled = false
		var equipped := bag.equipped_item(item.equipment_slot) == id
		action.text = "Desequipar" if equipped else "Equipar"
		details.text += "\nEquipado" if equipped else ""
	match id:
		"mist_leaf":
			action.show()
			action.text = "Usar folha" if not full_health else "Vida cheia"
			action.disabled = full_health
		"tide_charm":
			action.show()
			action.text = "Desequipar amuleto" if bag.charm else "Equipar amuleto"
			action.disabled = false
			details.text += "\nEquipado · +%d dano na Cisterna" % item.attributes.get("cistern_damage", 0) if bag.charm else "\nAo equipar · +%d dano na Cisterna" % item.attributes.get("cistern_damage", 0)
