extends RefCounted

const Objective = preload("res://education/learning_objective.gd")
const ID := "dungeon_balance"
const STABILIZED := "balance"
const GROUNDED := "grounded"

static func objective() -> Resource:
	var lesson := Objective.new()
	lesson.id = ID
	lesson.title = "Força, momento e dissipação"
	lesson.description = "Equilibre as reações de dois apoios e use os isoladores para abrir uma janela de combate."
	lesson.required_evidence = PackedStringArray([STABILIZED, GROUNDED])
	return lesson

static func measure(left: int, right: int, load: int, span: int, distance: int) -> Dictionary:
	return {"sum": left + right, "moment": span * right,
		"target_sum": load, "target_moment": load * distance,
		"passed": left + right == load and span * right == load * distance}

static func record_attempt(record: RefCounted, left: int, right: int, expected: Vector3i) -> bool:
	var result := measure(left, right, expected.x, expected.y, expected.z)
	record.attempt(ID, STABILIZED, result.passed, "Apoios: %d de %d N. Momento: %d de %d N·m." % [
		result.sum, result.target_sum, result.moment, result.target_moment])
	return result.passed
