extends Node3D

const Fauna = preload("res://world/fauna/ambient_rig.gd")
const Forest = preload("res://world/forest/primordial_layout.gd")
const Regions = preload("res://world/regions/catalog.tres")
const Ground = preload("res://world/ground_contact.gd")
const Places := {
	"horse": Vector2(7.6, 80.6), "fox": Vector2(7.6, 67.7), "rabbit": Vector2(12.9, 74.6),
	"goat": Vector2(7.2, 88.3), "fish": Vector2(-27.0, 51.2), "beetle": Vector2(12.2, 81.2),
	"lizard": Vector2(15.1, 77.2), "otter": Vector2(-24.6, 53.2), "glider": Vector2(3.7, 82.2),
}
const FRONTIERS := {
	"vale_mill_basin": {"horse": Vector2(-92, 42), "rabbit": Vector2(-88, 44), "fox": Vector2(-45, -13)},
	"forest_deep_wood": {"fox": Vector2(15, 140), "rabbit": Vector2(9, 144), "beetle": Vector2(12, 145), "glider": Vector2(16, 153)},
	"mountain_kingdom": {"goat": Vector2(264, 94), "glider": Vector2(269, 101), "horse": Vector2(280, 99)},
	"ancestral_marsh": {"otter": Vector2(-253, 185), "fish": Vector2(-254, 186), "lizard": Vector2(-247, 191), "beetle": Vector2(-242, 194)},
	"giants_canyon": {"lizard": Vector2(518, 252), "goat": Vector2(515, 246), "glider": Vector2(523, 253)},
}
const CYCLES := {
	"horse": ["caminhada", "caminhada", "alimentação", "observação", "descanso"],
	"fox": ["caminhada", "observação", "corrida", "alimentação", "repouso"],
	"rabbit": ["alimentação", "observação", "caminhada", "descanso", "observação"],
	"goat": ["observação", "caminhada", "alimentação", "caminhada", "repouso"],
	"fish": ["natação", "natação", "alimentação", "natação", "repouso"],
	"otter": ["natação", "natação", "alimentação", "observação", "descanso"],
	"beetle": ["decolagem", "voo", "voo", "pouso", "alimentação"],
	"lizard": ["repouso", "observação", "caminhada", "corrida", "descanso"],
	"glider": ["decolagem", "voo", "voo", "pouso", "descanso"],
}
var _active: Dictionary[String, Fauna] = {}
var _region := ""

func update(focus: Vector3, epoch: float, shelter: float, region_id := "primordial_forest", delta := .016) -> void:
	if region_id != _region:
		for unit: Fauna in _active.values():
			unit.queue_free()
		_active.clear()
		_region = region_id
	var habitat: Dictionary = Places if region_id == "primordial_forest" else FRONTIERS.get(region_id, {})
	var region := Regions.find(region_id)
	if region == null:
		return
	var index := 0
	for id: String in habitat:
		var anchor: Vector2 = habitat[id]
		var distance := anchor.distance_to(Vector2(focus.x, focus.z))
		var animal: Fauna = _active.get(id)
		if distance > 24.0:
			if animal != null:
				animal.queue_free()
				_active.erase(id)
		elif animal != null or distance < 20.0:
			_step(id, anchor, focus, epoch + index * 6.82, shelter, region, delta)
		index += 1

func _step(id: String, anchor: Vector2, focus: Vector3, time: float, shelter: float, region: Resource, dt: float) -> void:
	var unit: Fauna = _active.get(id)
	var spawned := unit == null
	if spawned:
		unit = Fauna.new()
		unit.name = id
		add_child(unit)
		unit.build(id)
		_active[id] = unit
	var aquatic := id in ["fish", "otter"]
	var winged := id in ["beetle", "glider"]
	var slot := posmod(floori(time / (1.48 if winged else 2.7)), 5)
	var motion: String = CYCLES[id][slot]
	var pace := .33 if aquatic else .27 + float(id == "rabbit") * .20
	var orbit := Vector2(cos(time * pace), sin(time * pace)) * (1.24 if aquatic or winged else .80)
	if motion in ["alimentação", "observação", "repouso", "descanso"]:
		orbit *= .26
	var separation := anchor + orbit - Vector2(focus.x, focus.z)
	var water := Forest.WATER_HEIGHT if region.landscape == null else float(region.landscape.waterline)
	var height := _land(region, anchor)
	var close := separation.length_squared() < (8.0 if id in ["fox", "glider", "rabbit"] else 4.1) and absf(focus.y - height) < 2.9
	if close:
		var away := separation.normalized() if not separation.is_zero_approx() else Vector2.RIGHT
		orbit += away * (2.9 - separation.length())
		motion = "voo" if winged else "fuga"
	elif shelter > .65 and not aquatic:
		motion = "pouso" if winged and unit._flight > .18 else "descanso"
		orbit *= .32
	if winged and motion == "voo" and unit._flight < .28:
		motion = "decolagem"
	var sample := anchor + orbit
	var ground := _land(region, sample)
	if aquatic and ground > water + .07:
		sample = anchor.lerp(sample, .22)
		ground = _land(region, sample)
	var floor_height := water + (.035 if id == "otter" else -.14) if aquatic else ground
	if id == "otter" and motion in ["observação", "descanso"] and ground >= water - .18:
		floor_height = maxf(ground, water - .025)
	var aim := Vector3(sample.x, floor_height + unit.animate(time, motion, dt), sample.y)
	var travel := aim - unit.position
	if spawned:
		unit.position = aim
	else:
		unit.position = unit.position.lerp(aim, 1.0 - exp((-5.8 if close else -3.9) * dt))
		if travel.slide(Vector3.UP).length_squared() > .001:
			unit.rotation.y = lerp_angle(unit.rotation.y, atan2(travel.x, travel.z), 1.0 - exp(-5.6 * dt))
	if not aquatic and not winged and unit.support_due(dt):
		unit.follow_ground(get_world_3d().direct_space_state)

static func _land(region: Resource, at: Vector2) -> float:
	if region.landscape == null:
		return Forest.ground_height(at)
	return region.landscape.elevation(region.landscape.local_at(Vector3(at.x, 0, at.y)))
