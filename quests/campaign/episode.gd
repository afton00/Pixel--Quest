extends "res://quests/mission_definition.gd"

const KINDS := {"dialogue": "Conversa", "investigate": "Investigação", "explore": "Exploração",
	"collect": "Coleta de evidência", "build": "Construção", "experiment": "Experimento",
	"rescue": "Resgate", "solve": "Resolução", "combat": "Encontro", "escort": "Escolta",
	"secret": "Segredo", "choice": "Decisão", "team": "Cooperação"}

@export var region: String
@export var chapter: int
@export var prerequisite: String
@export var condition: String
@export var note: String
@export var topic: String
@export var academy: String
@export var reward_item: String
@export var steps: Array[Dictionary] = []

func valid() -> bool:
	if not super.valid() or region.is_empty() or steps.size() + 1 != objectives.size() or steps.size() >= 16:
		return false
	var evidence := PackedStringArray()
	for index in steps.size():
		var step := steps[index]
		if not _valid_step(step):
			return false
		var participants := 2 if step.kind == "team" else 1
		if next_stage(index, "campaign_step", [], participants) != index + 1:
			return false
		if participants == 2 and next_stage(index, "campaign_step") != index:
			return false
		var task: String = step.get("evidence", "")
		if not task.is_empty():
			evidence.append(task)
	return chapter == 0 or evidence == PackedStringArray(["aplicar", "transferir", "revisar"])

func _valid_step(step: Dictionary) -> bool:
	if step.get("point") is not Vector3 or not step.point.is_finite() or not KINDS.has(step.get("kind")):
		return false
	for key in ["label", "speaker", "line"]:
		if String(step.get(key, "")).is_empty():
			return false
	var options: Array = step.get("options", [])
	if options.is_empty() or options.size() > 6:
		return false
	if step.has("answer") and not int(step.answer) in range(options.size()):
		return false
	if step.has("model") and step.get("inputs", []).size() != options.size():
		return false
	if step.kind == "choice" and (String(step.get("key", "")).is_empty() or step.get("branches", []).size() != options.size()):
		return false
	if step.kind == "team":
		var partner: Variant = step.get("partner")
		var other_options: Array = step.get("alt_options", [])
		return partner is Vector3 and partner.is_finite() and not other_options.is_empty() and other_options.size() <= 6 \
			and int(step.get("alt_answer", -1)) in range(other_options.size()) and step.has("answer")
	return true
