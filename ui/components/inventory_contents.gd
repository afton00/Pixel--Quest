extends ScrollContainer

signal item_requested(legacy_id: int)

const Bag = preload("res://items/bag.gd")
const Look = preload("res://ui/components/hud_theme.gd")

@onready var rows: VBoxContainer = $Rows

var _visible_ids := PackedStringArray()
var _details: Dictionary[String, Label] = {}
var _actions: Dictionary[String, Button] = {}

func show_inventory(bag: Bag, full_health: bool) -> void:
	var ids := PackedStringArray()
	for id: String in Bag.LEGACY_IDS:
		if bag.item_definition(id) != null:
			ids.append(id)
	for item in bag.catalog.definitions:
		if item != null and item.id not in ids and bag.count(item.id) > 0:
			ids.append(item.id)
	if ids != _visible_ids:
		_rebuild(ids)
	for id in ids:
		var item := bag.item_definition(id)
		_details[id].text = "%s  ×%d\n%s" % [item.title, bag.count(id), item.description]
		if _actions.has(id):
			var action := _actions[id]
			action.disabled = bag.count(id) == 0 or (id == Bag.LEGACY_IDS[Bag.HERB] and full_health)
			if id == Bag.LEGACY_IDS[Bag.CHARM]:
				action.text = "Guardar" if bag.charm else "Equipar"
	custom_minimum_size.y = minf(340.0, rows.get_combined_minimum_size().y)

func _rebuild(ids: PackedStringArray) -> void:
	for entry in rows.get_children():
		rows.remove_child(entry)
		entry.queue_free()
	_visible_ids = ids
	_details.clear()
	_actions.clear()
	for id in ids:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		rows.add_child(row)
		var detail := Look.title("", 15, Look.IVORY)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(detail)
		_details[id] = detail
		var legacy_id := Bag.LEGACY_IDS.find(id)
		if legacy_id in [Bag.HERB, Bag.CHARM]:
			var action := Look.button("Usar")
			action.pressed.connect(func() -> void: item_requested.emit(legacy_id))
			row.add_child(action)
			_actions[id] = action
