extends Resource

const Ability = preload("res://characters/progression/ability.gd")
const Talent = preload("res://characters/progression/talent.gd")
const Specialization = preload("res://characters/progression/specialization.gd")

@export var id: String
@export var title: String
@export var attributes: Dictionary[String, float] = {}
@export var abilities: Array[Ability] = []
@export var talents: Array[Talent] = []
@export var specializations: Array[Specialization] = []
