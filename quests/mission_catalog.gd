extends Resource

const Mission = preload("res://quests/mission_definition.gd")
@export var definitions: Array[Mission] = []

var _indexed: bool = false
var _missions: Dictionary[String, Mission] = {}

func find(id: String) -> Mission:
	if not _indexed:
		for mission in definitions:
			if mission == null or not mission.valid() or _missions.has(mission.id):
				push_error("Definição de missão inválida ou duplicada.")
				continue
			_missions[mission.id] = mission
		_indexed = true
	return _missions.get(id)
