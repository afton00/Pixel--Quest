extends Resource

const Ability = preload("res://characters/progression/ability.gd")
const Talent = preload("res://characters/progression/talent.gd")

@export var id: String
@export var title: String
@export_multiline var description: String
@export var required_talent: String
@export var attributes: Dictionary[String, float] = {}
@export var abilities: Array[Ability] = []
@export var talents: Array[Talent] = []
