extends Resource

@export var choices: Array[Dictionary] = []

func entry(code: int) -> Dictionary:
	return choices[code] if code in range(choices.size()) else {}
