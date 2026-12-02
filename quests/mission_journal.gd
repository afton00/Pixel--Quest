extends RefCounted

const Catalog = preload("res://quests/mission_catalog.gd")
const DEFAULT_CATALOG = preload("res://quests/catalog.tres")

var catalog: Catalog
var _stages: Dictionary[String, int] = {}

func _init(missions: Catalog = DEFAULT_CATALOG) -> void:
	catalog = missions

func stage(id: String) -> int:
	return _stages.get(id, 0)

func set_stage(id: String, value: int) -> void:
	var mission := catalog.find(id)
	if mission == null or value < 0 or value >= mission.objectives.size():
		return
	if value == 0:
		_stages.erase(id)
	else:
		_stages[id] = value

func advance(id: String, event: String, facts: PackedStringArray = [], participants: int = 1) -> bool:
	var mission := catalog.find(id)
	if mission == null:
		return false
	var previous := stage(id)
	var next := mission.next_stage(previous, event, facts, participants)
	if previous == next:
		return false
	set_stage(id, next)
	return true

func completed_experience() -> int:
	var experience := 0
	for id: String in _stages:
		var mission := catalog.find(id)
		if _stages[id] == mission.objectives.size() - 1:
			experience += mission.reward_xp
	return experience

func encode() -> Dictionary:
	return _stages.duplicate()

func restore(raw: Variant) -> void:
	_stages.clear()
	if raw is Dictionary:
		for id: Variant in raw:
			if id is String and raw[id] is int:
				set_stage(id, raw[id])
