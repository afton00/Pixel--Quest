extends Resource

const Species = preload("res://combat/creatures/species.gd")
@export var definitions: Array[Species] = []
var _by_id: Dictionary[String, Species] = {}

func find(id: String) -> Species:
	if _by_id.is_empty():
		for species in definitions:
			_by_id[species.id] = species
	return _by_id.get(id)

func valid() -> bool:
	for species in definitions:
		if species == null or not species.valid():
			return false
		find(species.id)
	return _by_id.size() == definitions.size()
