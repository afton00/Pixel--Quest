extends Resource

@export var residents: Array[Dictionary] = []
@export var campaign_people: Array[Dictionary] = []

var _by_code: Dictionary[int, Dictionary] = {}
var _by_id: Dictionary[String, Dictionary] = {}
var _by_region: Dictionary[String, Array] = {}

func _index() -> void:
	if not _by_code.is_empty():
		return
	for citizen in residents:
		_by_code[citizen.code] = citizen
		_by_id[citizen.id] = citizen
		var district: Array = _by_region.get_or_add(citizen.region, [])
		district.append(citizen)

func find(code: int) -> Dictionary:
	_index()
	return _by_code.get(code, {})

func named(id: String) -> Dictionary:
	_index()
	return _by_id.get(id, {})

func campaign_member(id: String) -> Dictionary:
	for citizen in campaign_people:
		if citizen.id == id:
			return citizen
	return {}

func in_region(id: String) -> Array:
	_index()
	return _by_region.get(id, [])

static func mission_id(citizen: Dictionary) -> String:
	return "resident_" + String(citizen.id)

static func lot(plan: Resource, slot: int) -> int:
	for index in plan.lots.size():
		if plan.lots[index].slot == slot:
			return index
	return -1
