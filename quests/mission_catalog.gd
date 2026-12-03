extends Resource

const ResidentCatalog = preload("res://characters/npcs/resident_catalog.gd")
const Mission = preload("res://quests/mission_definition.gd")
@export var community: ResidentCatalog
@export var definitions: Array[Mission] = []

var _community_entries: Array[Mission] = []
var _indexed: bool = false
var _missions: Dictionary[String, Mission] = {}

func find(id: String) -> Mission:
	if not _indexed:
		for mission in entries():
			if mission == null or not mission.valid() or _missions.has(mission.id):
				push_error("Definição de missão inválida ou duplicada.")
				continue
			_missions[mission.id] = mission
		_indexed = true
	return _missions.get(id)

func entries() -> Array[Mission]:
	if community == null:
		return definitions
	if _community_entries.is_empty():
		for citizen in community.residents:
			var mission := Mission.new()
			mission.id = ResidentCatalog.mission_id(citizen)
			mission.title = citizen.title
			mission.category = "educational"
			mission.objectives = PackedStringArray(["Converse com " + String(citizen.name) + ".",
				"Registre os dados na bancada apresentada pelo morador.", "Volte a " + String(citizen.name) + " para interpretar os dados.",
				"Evidência registrada na Biblioteca."])
			mission.transitions = [{"from": 0, "to": 1, "event": "accept"},
				{"from": 1, "to": 2, "event": "observe"},
				{"from": 2, "to": 3, "event": "conclude", "requires": PackedStringArray(["recorded"])}]
			_community_entries.append(mission)
	return definitions + _community_entries
