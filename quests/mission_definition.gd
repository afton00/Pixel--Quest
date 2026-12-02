extends Resource

@export var id: String
@export var title: String
@export_enum("narrative", "educational", "cooperative") var category: String = "narrative"
@export var objectives: PackedStringArray
@export var reward_xp: int = 0
@export var transitions: Array[Dictionary] = []

func next_stage(stage: int, event: String, facts: PackedStringArray = [], participants: int = 1) -> int:
	for rule in transitions:
		if rule.from != stage or rule.event != event or participants < int(rule.get("min_participants", 1)):
			continue
		var matches := true
		for fact: String in rule.get("requires", []):
			if fact not in facts:
				matches = false
				break
		if matches:
			return rule.to
	return stage

func valid() -> bool:
	if id.is_empty() or objectives.is_empty() or reward_xp < 0:
		return false
	for rule in transitions:
		var source: Variant = rule.get("from")
		var destination: Variant = rule.get("to")
		var event: Variant = rule.get("event")
		var minimum: Variant = rule.get("min_participants", 1)
		var required: Variant = rule.get("requires", PackedStringArray())
		if source is not int or destination is not int or source < 0 or destination <= source or destination >= objectives.size():
			return false
		if event is not String or event.is_empty() or minimum is not int or minimum < 1 or required is not PackedStringArray:
			return false
	return true
