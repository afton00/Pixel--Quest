extends RefCounted

const Repository = preload("res://persistence/character_repository.gd")
const Explorer = preload("res://characters/explorer.gd")
const Irrigation = preload("res://education/irrigation.gd")

var repository: Repository
var _dirty: Dictionary[int, bool] = {}
var _pending: Dictionary[String, Dictionary] = {}

func restore(slot: String, actor: Explorer, lesson: Irrigation) -> bool:
	if slot.is_empty() or repository == null:
		return false
	var data: Dictionary = _pending.get(slot, {})
	if data.is_empty():
		data = repository.load_progress(slot)
	if data.is_empty():
		return false
	actor.imprint(data.kit)
	actor.missions.restore(data.get("missions"))
	actor.restore_exploration(data.get("exploration"))
	actor.campaign_choices = data.get("campaign_choices", {}).duplicate()
	actor.quest_stage = data.quest
	actor.bells_completed = data.bells
	var expansion: Variant = data.get("expansion", {})
	actor.restore_bag(expansion if expansion is Dictionary else {})
	actor.restore_appearance(data.get("appearance", PackedInt32Array()))
	var saved_experience: Variant = data.get("experience")
	actor.experience = saved_experience if saved_experience is int and saved_experience >= 0 else actor.missions.completed_experience()
	actor.progression.restore(data.get("progression"), actor.missions, data.talent, actor.experience)
	actor.reset_vitals()
	actor.set_class_appearance(actor.progression.definition.id)
	if lesson != null:
		lesson.restore_learning(data.get("learning"), data.irrigation_stage, data.repaired)
		lesson.receive_state(data.irrigation_stage, data.flow, data.repaired,
			"Calibração restaurada." if data.repaired else "")
		return lesson.completed or actor.bells_completed
	return false

func mark(id: int) -> void:
	_dirty[id] = true

func capture(id: int, slot: String, actor: Explorer, lesson: Irrigation) -> void:
	if repository == null or not _dirty.has(id) or actor == null or lesson == null or slot.is_empty():
		return
	_dirty.erase(id)
	_pending[slot] = {"kit": actor.kit, "quest": actor.quest_stage, "talent": actor.trail_step, "progression": actor.progression.encode(),
		"bells": actor.bells_completed, "experience": actor.experience, "missions": actor.missions.encode(), "expansion": actor.bag.encode(),
		"exploration": actor.exploration.duplicate(), "campaign_choices": actor.campaign_choices.duplicate(),
		"appearance": actor.appearance.duplicate(),
		"learning": lesson.learning.encode(), "irrigation_stage": lesson.stage, "flow": lesson.flow, "repaired": lesson.completed}

func flush() -> Error:
	var outcome := OK
	for slot: String in _pending.keys():
		var result := repository.save_progress(slot, _pending[slot])
		if result == OK:
			_pending.erase(slot)
		else:
			outcome = result
	return outcome

func dirty_peers() -> Array[int]:
	return _dirty.keys()
