extends RefCounted

const Journal = preload("res://quests/mission_journal.gd")
const Catalog = preload("res://characters/progression/class_catalog.gd")
const Definition = preload("res://characters/progression/class_definition.gd")
const Ability = preload("res://characters/progression/ability.gd")
const Talent = preload("res://characters/progression/talent.gd")
const Specialization = preload("res://characters/progression/specialization.gd")
const DEFAULT_CATALOG = preload("res://characters/progression/catalog.tres")

var catalog: Catalog
var definition: Definition
var specialization: Specialization
var _abilities: Dictionary[String, Ability] = {}
var _talents: Dictionary[String, Talent] = {}
var _learned: Dictionary[String, bool] = {}

func _init(classes: Catalog = DEFAULT_CATALOG) -> void:
	catalog = classes
	initialize(0)

func initialize(legacy_kit: int) -> void:
	_select_class(catalog.starter(legacy_kit))

func _select_class(selected: Definition) -> void:
	definition = selected
	specialization = null
	_learned.clear()
	_index()

func _index() -> void:
	_abilities.clear()
	_talents.clear()
	for skill in definition.abilities:
		_abilities[skill.id] = skill
	for talent in definition.talents:
		_talents[talent.id] = talent
	if specialization != null:
		for skill in specialization.abilities:
			_abilities[skill.id] = skill
		for talent in specialization.talents:
			_talents[talent.id] = talent

func ability(id: String) -> Ability:
	return _abilities.get(id)

func attribute(id: String, fallback: float = 0.0) -> float:
	var amount: float = definition.attributes.get(id, fallback)
	if specialization != null:
		amount += specialization.attributes.get(id, 0.0)
	for talent: String in _learned:
		amount += _talents[talent].modifiers.get(id, 0.0)
	return amount

func learn(id: String, missions: Journal) -> bool:
	var talent: Talent = _talents.get(id)
	if talent == null or has_talent(id) or missions.stage(talent.mission_id) < talent.mission_stage:
		return false
	_learned[id] = true
	return true

func has_talent(id: String) -> bool:
	return _learned.has(id)

func sync_talent(id: String, active: bool) -> void:
	if active and _talents.has(id):
		_learned[id] = true
	else:
		_learned.erase(id)

func specialize(id: String) -> bool:
	for option in definition.specializations:
		if option.id == id and (option.required_talent.is_empty() or has_talent(option.required_talent)):
			specialization = option
			_index()
			for talent: String in _learned.keys():
				if not _talents.has(talent):
					_learned.erase(talent)
			return true
	return false

func encode() -> Dictionary:
	return {"class": definition.id, "specialization": specialization.id if specialization != null else "",
		"talents": PackedStringArray(_learned.keys())}

func restore(raw: Variant, missions: Journal, legacy_trail: bool) -> void:
	if raw is Dictionary:
		var class_id: Variant = raw.get("class")
		if class_id is String:
			var known := catalog.find(class_id)
			if known != null:
				_select_class(known)
		var talents: Variant = raw.get("talents")
		if talents is PackedStringArray:
			for id in talents:
				learn(id, missions)
		# The prerequisite can itself be the talent from an older save.
		if legacy_trail:
			learn("trail_step", missions)
		var spec: Variant = raw.get("specialization")
		if spec is String and specialize(spec) and talents is PackedStringArray:
			for id in talents:
				learn(id, missions)
	elif legacy_trail:
		learn("trail_step", missions)
