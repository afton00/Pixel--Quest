extends RefCounted

const Simulator = preload("res://education/academy/simulator.gd")
const Activity = preload("res://education/academy/activity.gd")
const Objective = preload("res://education/learning_objective.gd")
const TASKS := {"aplicar": "Aplicação", "transferir": "Transferência", "revisar": "Revisão"}

static func key(id: String) -> String:
	return "campaign_" + id.trim_prefix("field_")

static func objective_for(mission: Resource) -> Resource:
	var objective := Objective.new()
	objective.id = key(mission.id)
	objective.title = mission.title
	objective.description = mission.note
	for step: Dictionary in mission.steps:
		var task: String = step.get("evidence", "")
		if not task.is_empty() and task not in objective.required_evidence:
			objective.required_evidence.append(task)
	return objective

static func evaluate(mission: Resource, step: Dictionary, answer: int, record: RefCounted) -> Dictionary:
	var passed := answer == int(step.answer)
	var model: Dictionary = {}
	var model_feedback := ""
	if step.has("model"):
		model = simulate(step, answer)
		passed = model.passed
		model_feedback = String(model.text) + "\n"
	var feedback: String = model_feedback + (step.success if passed else step.retry)
	var evidence: String = step.get("evidence", "")
	if not evidence.is_empty():
		record.attempt(key(mission.id), evidence, passed, feedback)
		if passed:
			feedback += " · " + TASKS[evidence]
	return {"passed": passed, "text": feedback, "model": model}

static func guidance(mission: Resource, step: Dictionary, record: RefCounted) -> String:
	var status: Dictionary = record.status(key(mission.id))
	var failures := 0
	var evidence: String = step.get("evidence", "")
	for item: Dictionary in status.recent:
		failures += int(item.task == evidence and not item.passed)
	var hint: String = step.get("hint", "")
	if not hint.is_empty() and (failures >= 1 or (not mission.academy.is_empty() and record.mastered("academy_" + mission.academy))):
		return hint
	return ""


static func simulate(step: Dictionary, option: int) -> Dictionary:
	var values := PackedInt32Array(step.inputs[option])
	if step.model == "water_pair":
		var volume := values[0] + values[1]
		var first := float(values[0]) / int(step.params[1])
		var second := float(values[1]) / int(step.params[2])
		return {"passed": volume == step.params[0] and is_equal_approx(first, second),
			"text": "Vazão observada por canteiro · %.1f e %.1f L/min." % [first, second],
			"readings": Array(values)}
	var activity := Activity.new()
	activity.id = "waters" if step.model == "water" else "campaign"
	activity.mechanic = step.model
	var scenario := {"params": step.params}
	activity.cases = [scenario]
	if step.model == "robot":
		var route := Simulator.trajectory(scenario, values)
		return {"passed": route.success, "text": route.message, "readings": route.path}
	var grade := Simulator.evaluate(activity, 0, values)
	match step.model:
		"shadow":
			grade.readings = [step.params[values[0]]]
		"beam":
			var difference: int = values[1] * step.params[1] - step.params[0] * step.params[2]
			grade.readings = [values[0], values[1], signi(difference)]
		_:
			grade.readings = Array(values)
	return grade
