extends Resource

@export var id: String
@export_range(0, 65535) var travel_code: int
@export var prompt: String
@export var blocked_prompt: String
@export var prompt_radius: float
@export var source_region: String
@export var destination_region: String
@export var entrance: Vector3
@export var arrival: Vector3
@export var radius: float = 1.5
@export var requirements: PackedStringArray
@export var frontier: bool = false

func allows(origin: Vector3, facts: PackedStringArray) -> bool:
	if origin.distance_squared_to(entrance) > radius * radius:
		return false
	for fact in requirements:
		if fact not in facts:
			return false
	return true
