extends Resource

const Activity = preload("res://education/academy/activity.gd")
const Objective = preload("res://education/learning_objective.gd")
const STAGES := ["aplicar", "transferir", "revisar"]
const STAGE_NAMES := ["Aplicação", "Transferência", "Revisão"]
const CREW := "academy_crew_bridge"
const CREW_EVIDENCE := "coordenacao"

@export var activities: Array[Activity] = []
@export var patron: String

func find(code: int) -> Activity:
	return activities[code] if code in range(activities.size()) else null

func objective_for(activity: Activity) -> Objective:
	var result := Objective.new()
	result.id = "academy_" + activity.id
	result.title = activity.title
	result.description = activity.objective
	result.required_evidence = PackedStringArray(STAGES)
	return result

func register(record: RefCounted) -> void:
	for activity in activities:
		record.register(objective_for(activity))
	var team := Objective.new()
	team.id = CREW
	team.title = "Ponte das Duas Oficinas"
	team.description = "Calibrar os dois apoios com contribuições de pessoas diferentes."
	team.required_evidence = PackedStringArray([CREW_EVIDENCE])
	record.register(team)

static func key(activity: Activity) -> String:
	return "academy_" + activity.id

static func stage(status: Dictionary) -> int:
	for index in STAGES.size():
		if STAGES[index] not in status.evidence:
			return index
	return STAGES.size()


func council_ready(record: RefCounted) -> int:
	var finished := 0
	for id in ["waters", "survey", "bridge", "habitat", "ledger"]:
		finished += int(record.mastered("academy_" + id))
	return finished
