extends Node3D

const Fauna = preload("res://world/fauna/ambient_rig.gd")
const Forest = preload("res://world/forest/primordial_layout.gd")
const Places := {
	"horse": Vector2(7.6, 80.6), "fox": Vector2(7.6, 67.7), "rabbit": Vector2(12.9, 74.6),
	"goat": Vector2(7.2, 88.3), "fish": Vector2(-27.0, 51.2), "beetle": Vector2(12.2, 81.2),
	"lizard": Vector2(15.1, 77.2), "otter": Vector2(-24.6, 53.2), "glider": Vector2(3.7, 82.2),
}

var _active: Dictionary[String, Fauna] = {}
var _last: Dictionary[String, Vector3] = {}

func update(focus: Vector3, epoch: float, shelter: float) -> void:
	var index := -1
	for id: String in Places:
		index += 1
		var anchor: Vector2 = Places[id]
		var distance := anchor.distance_to(Vector2(focus.x, focus.z))
		var animal: Fauna = _active.get(id)
		if distance > 24.0:
			if animal != null:
				animal.queue_free()
				_active.erase(id)
				_last.erase(id)
			continue
		if animal == null and distance > 20.0:
			continue
		_step(id, anchor, focus, epoch + index * 6.82, shelter)

func _step(id: String, anchor: Vector2, focus: Vector3, time: float, shelter: float) -> void:
	var unit: Fauna = _active.get(id)
	if unit == null:
		unit = Fauna.new()
		unit.name = id
		add_child(unit)
		unit.build(id)
		_active[id] = unit
	var aquatic := id in ["fish", "otter"]
	var winged := id in ["beetle", "glider"]
	var phase := fposmod(time, 13.0)
	var motion := "caminhada" if phase < 5.5 else "alimentação" if phase < 9.0 else "observação"
	var orbit := Vector2(cos(time * .31), sin(time * .31)) * (1.28 if aquatic else .82)
	var delta := anchor + orbit - Vector2(focus.x, focus.z)
	var threatened := delta.length_squared() < 5.0 and absf(focus.y) <= 4.0
	var offset := orbit
	if threatened:
		var away := delta.normalized() if not delta.is_zero_approx() else Vector2.RIGHT
		offset += away * (2.4 - delta.length()) * .82
		motion = "fuga"
	elif shelter > .64 and not aquatic:
		motion = "descanso"
		offset *= .30
	if aquatic:
		motion = "natação"
	elif winged and (phase < 8.5 or threatened) and shelter < .75:
		motion = "decolagem" if phase < .9 else "voo"
	elif winged and phase < 9.2:
		motion = "pouso"
	var location := anchor + offset
	var floor_height := Forest.WATER_HEIGHT + (.07 if id == "otter" else -.04) if aquatic else Forest.ground_height(location)
	var aim := Vector3(location.x, floor_height + unit.animate(time, motion), location.y)
	if _last.has(id):
		unit.position = unit.position.lerp(aim, .15)
		var movement: Vector3 = unit.position - _last[id]
		if movement.slide(Vector3.UP).length_squared() > .000007:
			unit.rotation.y = lerp_angle(unit.rotation.y, atan2(movement.x, movement.z), .21)
	else:
		unit.position = aim
	_last[id] = unit.position
