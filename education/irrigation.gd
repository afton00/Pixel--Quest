extends Node

signal changed

const Cities = preload("res://education/civics/establishments.gd")
const ResidentLessons = preload("res://education/residents/resident_lessons.gd")
const Survey = preload("res://education/field/regional_survey.gd")
const LearningRecord = preload("res://education/learning_record.gd")
const CombatTraining = preload("res://education/combat_training.gd")
const FOREST_FIELDWORK = preload("res://education/objectives/forest_fieldwork.tres")
const OBJECTIVE = preload("res://education/objectives/direct_proportion.tres")
const DEMAND := Vector2i(1, 2)

var stage: int = 0
var flow := Vector2i.ZERO
var completed: bool = false
var feedback: String = ""
var learning := LearningRecord.new()

func _init() -> void:
	learning.register(OBJECTIVE)
	CombatTraining.register(learning)
	learning.register(FOREST_FIELDWORK)
	Survey.register(learning)
	Cities.register(learning)
	ResidentLessons.register(learning)

func budget() -> int:
	return 12 if stage == 0 else 18

func adjust(channel: int, change: int) -> bool:
	if completed or channel < 0 or channel > 1:
		return false
	var updated := clampi(flow[channel] + clampi(change, -18, 18), 0, budget() - flow[1 - channel])
	if flow[channel] == updated:
		return false
	flow[channel] = updated
	feedback = ""
	changed.emit()
	return true

func try_flow() -> bool:
	if completed:
		return false
	var task := "flow_12" if stage == 0 else "flow_18"
	var passed := false
	var total := flow.x + flow.y
	if total < budget():
		feedback = "Ainda restam %d L/min no reservatório. Use toda a vazão disponível antes de testar." % (budget() - total)
	elif flow.y * DEMAND.x != flow.x * DEMAND.y:
		feedback = "Na Horta da Trilha há o dobro de canteiros. Para dar a mesma água a cada canteiro, envie o dobro da vazão para lá."
	elif stage == 0:
		stage = 1
		flow = Vector2i.ZERO
		feedback = "Funcionou! Agora chegam 18 L/min. Mantenha a mesma proporção com a nova vazão."
		passed = true
	else:
		completed = true
		feedback = "Irrigação restaurada. Cada canteiro recebe 6 L/min. A trilha do arquivo está aberta!"
		passed = true
	learning.attempt(OBJECTIVE.id, task, passed, feedback)
	changed.emit()
	return passed

func restore_learning(raw: Variant, completed_stage: int, repaired: bool) -> void:
	learning.restore(raw)
	# 0.5.0 gravava calibrações concluídas, sem guardar o histórico das tentativas.
	if completed_stage > 0:
		learning.recognize(OBJECTIVE.id, "flow_12")
	if repaired:
		learning.recognize(OBJECTIVE.id, "flow_18")

func receive_state(stage_index: int, channel_flow: Vector2i, repaired: bool, explanation: String) -> void:
	stage = stage_index
	flow = channel_flow
	completed = repaired
	feedback = explanation
	changed.emit()
