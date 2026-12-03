extends Resource

const Definition = preload("res://characters/progression/class_definition.gd")

@export var definitions: Array[Definition] = []
# The protocol's equipment integer remains an adapter for initial class selection.
@export var starter_classes: PackedStringArray
# Append only. List order is the travel-independent class selection code.
@export var selectable_classes: PackedStringArray

var _classes: Dictionary[String, Definition] = {}

func find(id: String) -> Definition:
	if _classes.is_empty():
		for definition in definitions:
			if definition == null or definition.id.is_empty() or _classes.has(definition.id):
				push_error("Classe inválida ou duplicada.")
				continue
			_classes[definition.id] = definition
	return _classes.get(id)

func starter(legacy_kit: int) -> Definition:
	var index := legacy_kit if legacy_kit >= 0 and legacy_kit < starter_classes.size() else 0
	return find(starter_classes[index])
