extends Resource

const Item = preload("res://items/item_definition.gd")

@export var supplements: Resource
@export var workshop: Resource
@export var definitions: Array[Item] = []

var _items: Dictionary[String, Item] = {}
var _indexed: bool = false

func entries() -> Array[Item]:
	var result := definitions.duplicate()
	if supplements != null:
		result.append_array(supplements.definitions)
	if workshop != null:
		result.append_array(workshop.definitions)
	return result

func find(id: String) -> Item:
	if not _indexed:
		for definition in entries():
			if definition == null or definition.id.is_empty() or _items.has(definition.id) or definition.stack_limit < 1:
				push_error("Definição de item inválida ou duplicada no catálogo.")
				continue
			_items[definition.id] = definition
		_indexed = true
	return _items.get(id)
