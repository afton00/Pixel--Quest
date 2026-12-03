extends RefCounted

signal progress_changed(actor: CharacterBody3D)

const Explorer = preload("res://characters/explorer.gd")
const Irrigation = preload("res://education/irrigation.gd")
const Training = preload("res://education/combat_training.gd")
const Catalog = preload("res://characters/progression/catalog.tres")
const HELLO := 190
const CAST_FIRST := 100
const CHARGE_BEGIN := 106
const CHARGE_RELEASE := 107
const PARRY := 108
const CLASS_FIRST := 120
const TALENT_FIRST := 140
const SPECIALIZATION_FIRST := 150
const TRAINING_FIRST := 170
const PRACTICE := 173
const TRAINING_RADIUS := 12.0

var runtime: Node3D
var practice_at: Vector3
var _training: Dictionary[int, Training] = {}
var _feedback: Dictionary[int, String] = {}
var _active_training: Dictionary[int, int] = {}

func detach(peer: int) -> void:
	_training.erase(peer)
	_feedback.erase(peer)
	_active_training.erase(peer)

func run(peer: int, actor: Explorer, code: int, lesson: Irrigation) -> bool:
	if actor == null or actor.health <= 0:
		return false
	match code:
		CHARGE_BEGIN:
			return runtime.begin_charge(actor, peer)
		CHARGE_RELEASE:
			return runtime.release_charge(actor, peer)
		PARRY:
			return runtime.parry(actor, peer)
		PRACTICE:
			return runtime.practice_projectile(actor, peer)
	if code >= CAST_FIRST and code < CHARGE_BEGIN:
		return runtime.cast(actor, peer, code - CAST_FIRST)
	if code >= CLASS_FIRST and code < TALENT_FIRST and code < CLASS_FIRST + Catalog.selectable_classes.size():
		return _choose_class(actor, code - CLASS_FIRST)
	if code >= TALENT_FIRST and code < SPECIALIZATION_FIRST:
		return _learn(actor, code - TALENT_FIRST)
	if code >= SPECIALIZATION_FIRST and code < SPECIALIZATION_FIRST + 2:
		return _specialize(actor, code - SPECIALIZATION_FIRST)
	if code >= TRAINING_FIRST and code < PRACTICE:
		if lesson == null or not in_yard(actor):
			_feedback[peer] = "Aproxime-se do alvo de treino para iniciar a atividade."
			return false
		if not _training.has(peer):
			_training[peer] = Training.new()
		_active_training[peer] = code - TRAINING_FIRST
		runtime.set_training(actor, code != TRAINING_FIRST)
		_feedback[peer] = _training[peer].begin(code - TRAINING_FIRST, lesson.learning)
		progress_changed.emit(actor)
		return true
	return false

func observe(peer: int, actor: Explorer, event: String, first: float, second: float, lesson: Irrigation) -> void:
	if actor == null or lesson == null or not _active_training.has(peer) or not in_yard(actor):
		return
	var feedback := _training[peer].observe(event, first, lesson.learning, second)
	if not feedback.is_empty():
		_feedback[peer] = feedback
		if _training[peer].active_drill() < 0:
			_active_training.erase(peer)
			runtime.set_training(actor, false)
		progress_changed.emit(actor)

func in_yard(actor: Explorer) -> bool:
	return actor.position.distance_squared_to(practice_at) <= TRAINING_RADIUS * TRAINING_RADIUS

func can_choose_class(actor: Explorer) -> bool:
	return actor.health > 0 and actor.progression.definition.id not in Catalog.selectable_classes and in_yard(actor)

func view(peer: int, actor: Explorer, lesson: Irrigation) -> Dictionary:
	var build := actor.progression
	var abilities: Array[Dictionary] = []
	for slot in range(build.definition.active_abilities.size()):
		var ability := build.active_ability(slot)
		if ability == null:
			continue
		var cost := build.ability_value(ability.id, "cost")
		var meter := actor.mana if ability.resource == "mana" else actor.energy
		abilities.append({"id": ability.id, "title": ability.title,
			"cooldown": build.ability_value(ability.id, "cooldown"), "remaining": runtime.cooldown_left(actor, ability.id),
			"cost": cost, "ready": meter >= cost, "unavailable": "Mana baixa" if ability.resource == "mana" else "Energia baixa", "resource": ability.resource,
			"reach": build.ability_value(ability.id, "reach"), "hint": ability.description})
	var talent_names: Dictionary[String, String] = {}
	var talent_details: Dictionary[String, String] = {}
	var talent_locked: Dictionary[String, bool] = {}
	var talents := build.talent_options()
	for id in talents:
		var talent := build.talent(id)
		talent_names[id] = talent.title
		talent_details[id] = talent.description
		talent_locked[id] = not _talent_available(actor, id)
	var names: Dictionary[String, String] = {}
	var spec_locked: Dictionary[String, bool] = {}
	var specs: Array[String] = []
	for choice in build.definition.specializations:
		specs.append(choice.id)
		names[choice.id] = choice.title
		spec_locked[choice.id] = build.specialization != null or (not choice.required_talent.is_empty() and not build.has_talent(choice.required_talent))
	var completed: Array[bool] = []
	for id: String in Training.OBJECTIVE_IDS:
		completed.append(lesson != null and lesson.learning.mastered(id))
	var bestiary := PackedStringArray()
	var achievements := PackedStringArray()
	for marker: String in actor.exploration:
		if marker.begins_with("bestiary_"):
			bestiary.append(marker.trim_prefix("bestiary_"))
		elif marker.begins_with("achievement_"):
			achievements.append(marker.trim_prefix("achievement_"))
	return {"available": true, "bestiary": bestiary, "achievements": achievements, "class": build.definition.id, "class_title": build.definition.title,
		"class_selection_available": can_choose_class(actor),
		"class_selection_feedback": "Escolha uma classe por personagem no pátio do alvo.",
		"abilities": abilities, "talents": talents, "talent_names": talent_names, "talent_details": talent_details,
		"talent_locked": talent_locked, "learned": Array(build.encode().talents), "specs": specs,
		"spec_names": names, "spec_locked": spec_locked, "specialization": build.encode().specialization,
		"experience": actor.experience, "effects": runtime.active_effects(actor), "training": Array(Training.TITLES), "training_completed": completed,
		"learning": lesson.learning.encode() if lesson != null else {},
		"training_active": _active_training.get(peer, -1), "training_feedback": _feedback.get(peer, ""),
		"vitals": Vector3(actor.max_health(), actor.max_mana(), actor.max_energy())}

func _choose_class(actor: Explorer, slot: int) -> bool:
	if not can_choose_class(actor):
		return false
	var trail := actor.trail_step
	if not actor.progression.select_class(Catalog.selectable_classes[slot]):
		return false
	actor.trail_step = trail
	actor.reset_vitals()
	_changed_build(actor)
	return true

func _learn(actor: Explorer, slot: int) -> bool:
	if actor.progression.definition.id not in Catalog.selectable_classes:
		return false
	var options := actor.progression.talent_options()
	if slot >= options.size() or not actor.progression.learn(options[slot], actor.missions, actor.experience):
		return false
	_changed_build(actor)
	return true

func _specialize(actor: Explorer, slot: int) -> bool:
	var build := actor.progression
	if build.specialization != null or slot >= build.definition.specializations.size():
		return false
	if not build.specialize(build.definition.specializations[slot].id):
		return false
	_changed_build(actor)
	return true

func _talent_available(actor: Explorer, id: String) -> bool:
	return actor.progression.can_learn(id, actor.missions, actor.experience)

func _changed_build(actor: Explorer) -> void:
	actor.health = mini(actor.health, actor.max_health())
	actor.energy = minf(actor.energy, actor.max_energy())
	actor.mana = minf(actor.mana, actor.max_mana())
	actor.set_class_appearance(actor.progression.definition.id)
	progress_changed.emit(actor)
