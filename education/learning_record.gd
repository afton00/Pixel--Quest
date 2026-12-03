extends RefCounted

const Objective = preload("res://education/learning_objective.gd")
const HISTORY_LIMIT := 20

var _objectives: Dictionary[String, Objective] = {}
var _records: Dictionary[String, Dictionary] = {}

func register(objective: Objective) -> void:
	if not objective.id.is_empty() and not objective.required_evidence.is_empty() and not _objectives.has(objective.id):
		_objectives[objective.id] = objective

func status(id: String) -> Dictionary:
	return _records.get(id, _empty()).duplicate(true)

func mastered(id: String) -> bool:
	var objective: Objective = _objectives.get(id)
	if objective == null or not _records.has(id):
		return false
	var observed: Array = _records[id].evidence
	for evidence in objective.required_evidence:
		if evidence not in observed:
			return false
	return true

func attempt(id: String, task: String, passed: bool, feedback: String, qualifies: bool = true) -> void:
	var objective: Objective = _objectives.get(id)
	if objective == null or task not in objective.required_evidence:
		return
	var record := _record(id)
	record.attempt_count += 1
	record.success_count += int(passed)
	record.failure_count += int(not passed)
	record.feedback = feedback.left(240)
	record.recent.append({"task": task, "passed": passed, "feedback": record.feedback, "practice": not qualifies})
	if record.recent.size() > HISTORY_LIMIT:
		record.recent.pop_front()
	if passed and qualifies:
		recognize(id, task)

func recognize(id: String, task: String) -> void:
	var objective: Objective = _objectives.get(id)
	if objective == null or task not in objective.required_evidence:
		return
	var record := _record(id)
	if task not in record.evidence:
		record.evidence.append(task)

func encode() -> Dictionary:
	return _records.duplicate(true)

func restore(raw: Variant) -> void:
	_records.clear()
	if raw is not Dictionary:
		return
	for id: String in _objectives:
		var saved: Variant = raw.get(id)
		if saved is not Dictionary:
			continue
		var evidence: Variant = saved.get("evidence")
		if evidence is Array:
			for task: Variant in evidence:
				if task is String:
					recognize(id, task)
		var record := _record(id)
		var count: Variant = saved.get("attempt_count")
		var recent: Variant = saved.get("recent")
		var feedback: Variant = saved.get("feedback")
		if count is int and count > 0:
			record.attempt_count = count
		if feedback is String:
			record.feedback = feedback.left(240)
		if recent is Array:
			for index in range(maxi(0, recent.size() - HISTORY_LIMIT), recent.size()):
				var entry: Variant = recent[index]
				if entry is Dictionary and entry.get("task") in _objectives[id].required_evidence 					and entry.get("passed") is bool and entry.get("feedback") is String:
					record.recent.append({"task": entry.task, "passed": entry.passed, "feedback": entry.feedback.left(240),
						"practice": entry.get("practice", false) == true})
		var known_success := 0
		var known_failure := 0
		for entry: Dictionary in record.recent:
			known_success += int(entry.passed)
			known_failure += int(not entry.passed)
		var wins: Variant = saved.get("success_count")
		var faults: Variant = saved.get("failure_count")
		if wins is int and faults is int and wins >= known_success and faults >= known_failure and wins + faults <= record.attempt_count:
			record.success_count = wins
			record.failure_count = faults
		else:
			record.success_count = known_success
			record.failure_count = known_failure

func _record(id: String) -> Dictionary:
	if not _records.has(id):
		_records[id] = _empty()
	return _records[id]

static func _empty() -> Dictionary:
	return {"attempt_count": 0, "success_count": 0, "failure_count": 0, "feedback": "", "evidence": [], "recent": []}
