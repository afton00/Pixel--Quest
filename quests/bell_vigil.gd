extends RefCounted

const TITLE := "A Vigília dos Dois Sinos"
const DEFINITION = preload("res://quests/catalog/bell_vigil.tres")
const HOLD_SECONDS: float = 3.0
const PAD_RADIUS: float = 0.86
const PADS: Array[Vector3] = [Vector3(-2.75, 0, -7.30), Vector3(2.45, 0, -7.30)]

var first: int = 0
var second: int = 0
var held: float = 0.0
var finished: bool = false

func update(players: Dictionary, delta: float) -> Array[int]:
	var west: int = 0
	var east: int = 0
	for id: int in players:
		var actor: CharacterBody3D = players[id]
		if actor.health <= 0:
			continue
		if on_pad(actor.position, PADS[0]) and west == 0:
			west = id
		elif on_pad(actor.position, PADS[1]) and east == 0:
			east = id
	if first != west or second != east:
		first = west
		second = east
		held = 0.0
		finished = false
	if first == 0 or second == 0 or finished:
		return []
	held = minf(HOLD_SECONDS, held + delta)
	if held < HOLD_SECONDS:
		return []
	finished = true
	return [first, second]

static func on_pad(position: Vector3, pad: Vector3) -> bool:
	return Vector2(position.x, position.z).distance_squared_to(Vector2(pad.x, pad.z)) <= PAD_RADIUS * PAD_RADIUS
