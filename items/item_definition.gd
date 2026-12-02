extends Resource

@export var id: String
@export var title: String
@export_multiline var description: String
@export var category: String
@export var rarity: String = "common"
@export_range(1, 99999) var stack_limit: int = 1
@export var equipment_slot: String
@export var attributes: Dictionary[String, int] = {}
