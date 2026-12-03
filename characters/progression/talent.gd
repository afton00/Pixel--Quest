extends Resource

@export var id: String
@export var title: String
@export_multiline var description: String
@export var mission_id: String
@export var mission_stage: int
@export var required_talents: PackedStringArray
@export var required_experience: int
@export var modifiers: Dictionary[String, float] = {}
