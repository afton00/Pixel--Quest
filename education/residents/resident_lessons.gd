extends RefCounted

const Catalog = preload("res://characters/npcs/residents.tres")
const Objective = preload("res://education/learning_objective.gd")
const FIELD := "observacao_local"
const REVIEW := "interpretacao_dos_dados"

static func objective_for(citizen: Dictionary) -> Objective:
	var objective := Objective.new()
	objective.id = Catalog.mission_id(citizen)
	objective.title = "%s · %s" % [citizen.subject, citizen.name]
	objective.description = citizen.measurement
	objective.required_evidence = PackedStringArray([FIELD, REVIEW])
	return objective

static func register(record: RefCounted) -> void:
	for citizen in Catalog.residents:
		record.register(objective_for(citizen))

static func verify(record: RefCounted, citizen: Dictionary, choice: int) -> bool:
	var passed: bool = choice == citizen.correct
	record.attempt(Catalog.mission_id(citizen), REVIEW, passed,
		citizen.feedback if passed else "Compare suas conclusões com os valores que registrou na bancada.")
	return passed
