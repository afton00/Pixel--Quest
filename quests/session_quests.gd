extends RefCounted

const Explorer = preload("res://characters/explorer.gd")
const Irrigation = preload("res://education/irrigation.gd")
const Valley = preload("res://world/awakening_valley.gd")
const Quest = preload("res://quests/valley_quest.gd")
const Vigil = preload("res://quests/bell_vigil.gd")
const VALVE_STEP_MS := 50

var lessons: Dictionary[int, Irrigation] = {}
var vigil := Vigil.new()
var _valve_action_times: Dictionary[int, int] = {}

func detach(id: int) -> void:
	_valve_action_times.erase(id)
	if lessons.has(id):
		lessons[id].queue_free()
		lessons.erase(id)

func offer_or_report(actor: Explorer, action: int, repaired: bool) -> bool:
	if actor.position.distance_to(Valley.GUIDE) > Valley.INTERACTION_DISTANCE:
		return false
	var stage := Quest.command(actor.quest_stage, action, repaired)
	if stage == actor.quest_stage:
		return false
	actor.quest_stage = stage
	if stage == Quest.DONE:
		actor.experience += Quest.DEFINITION.reward_xp
	return true

func inform_repair(actor: Explorer) -> bool:
	return actor.missions.advance(Quest.DEFINITION.id, "repair")

func can_use_valve(id: int, actor: Explorer, channel: int, step: int) -> bool:
	if actor == null or actor.global_position.distance_to(Valley.VALVE) > Valley.INTERACTION_DISTANCE or not lessons.has(id):
		return false
	if not is_test(channel, step) and (channel < 0 or channel > 1 or absi(step) != 1):
		return false
	var now := Time.get_ticks_msec()
	if now - _valve_action_times.get(id, -VALVE_STEP_MS) < VALVE_STEP_MS:
		return false
	_valve_action_times[id] = now
	return true

static func is_test(channel: int, step: int) -> bool:
	return channel == -1 and step == 0

func operate_valve(id: int, channel: int, step: int) -> bool:
	var lesson := lessons[id]
	if is_test(channel, step):
		if lesson.completed:
			return false
		lesson.try_flow()
		return true
	return lesson.adjust(channel, step)

func update_vigil(active: Dictionary[int, bool], players: Dictionary[int, Explorer], delta: float) -> Array[Explorer]:
	var participants: Dictionary = {}
	for id: int in active:
		participants[id] = players[id]
	var completed := vigil.update(participants, delta)
	var updated: Array[Explorer] = []
	for id in completed:
		var actor := players[id]
		if actor.missions.advance(Vigil.DEFINITION.id, "hold_both", ["archive_open"], completed.size()):
			actor.experience += Vigil.DEFINITION.reward_xp
			updated.append(actor)
	return updated

func vigil_mask() -> int:
	return (1 if vigil.first != 0 else 0) | (2 if vigil.second != 0 else 0)

func vigil_progress() -> float:
	return vigil.held / Vigil.HOLD_SECONDS
