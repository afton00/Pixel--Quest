extends RefCounted

const Journal = preload("res://quests/mission_journal.gd")
const Catalog = preload("res://characters/progression/class_catalog.gd")
const Definition = preload("res://characters/progression/class_definition.gd")
const Ability = preload("res://characters/progression/ability.gd")
const Talent = preload("res://characters/progression/talent.gd")
const Specialization = preload("res://characters/progression/specialization.gd")
const DEFAULT_CATALOG = preload("res://characters/progression/catalog.tres")
const ABILITY_VALUES := ["cooldown", "cost", "damage", "healing", "reach", "duration", "radius", "speed", "strength", "count"]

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

func select_class(id: String) -> bool:
	var selected := catalog.find(id)
	if selected == null:
		return false
	if selected != definition:
		_select_class(selected)
	return true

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
	for skill in definition.active_abilities:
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

func active_ability(slot: int) -> Ability:
	if slot < 0 or slot >= definition.active_abilities.size():
		return null
	return ability(definition.active_abilities[slot].id)

func ability_value(id: String, property: String) -> float:
	var skill := ability(id)
	if skill == null or property not in ABILITY_VALUES:
		return 0.0
	var amount := float(skill.get(property))
	var modifier := "%s_%s" % [id, property]
	for learned in _learned:
		amount += _talents[learned].modifiers.get(modifier, 0.0)
	return maxf(0.0, amount)

func attribute(id: String, fallback: float = 0.0) -> float:
	var amount: float = definition.attributes.get(id, fallback)
	if specialization != null:
		amount += specialization.attributes.get(id, 0.0)
	for talent: String in _learned:
		amount += _talents[talent].modifiers.get(id, 0.0)
	return amount

func talent(id: String) -> Talent:
	return _talents.get(id)

func talent_options() -> Array[String]:
	return _talents.keys()

func can_learn(id: String, missions: Journal, experience: int = 0) -> bool:
	var option := talent(id)
	if option == null or has_talent(id) or experience < option.required_experience:
		return false
	if missions.stage(option.mission_id) < option.mission_stage:
		return false
	for required in option.required_talents:
		if not has_talent(required):
			return false
	return true

func learn(id: String, missions: Journal, experience: int = 0) -> bool:
	if not can_learn(id, missions, experience):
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

func restore(raw: Variant, missions: Journal, legacy_trail: bool, experience: int = 0) -> void:
	var saved: Dictionary = raw if raw is Dictionary else {}
	var class_id: Variant = saved.get("class")
	var selected := catalog.find(class_id) if class_id is String else null
	_select_class(selected if selected != null else definition)
	var talents: Variant = saved.get("talents")
	var candidates: PackedStringArray = talents if talents is PackedStringArray else PackedStringArray()
	if legacy_trail and not candidates.has("trail_step"):
		candidates.append("trail_step")
	_restore_talents(candidates, missions, experience)
	var spec: Variant = saved.get("specialization")
	if spec is String and specialize(spec):
		_restore_talents(candidates, missions, experience)

func _restore_talents(candidates: PackedStringArray, missions: Journal, experience: int) -> void:
	# Multiple passes tolerate old saves whose IDs precede their prerequisites.
	var learned_count := -1
	while learned_count != _learned.size():
		learned_count = _learned.size()
		for id in candidates:
			learn(id, missions, experience)
