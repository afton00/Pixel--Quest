extends Node3D

const Campaign = preload("res://quests/campaign/runtime.gd")
const Geo = preload("res://world/geometry.gd")
const DISTANCE := 30.0
const GOLD := Color("#f0cc85")
const MINT := Color("#91e1c5")

var _points: Dictionary[int, Node3D] = {}
var _time := 0.0
var _geometry := Geo.new()
var _escort: Node3D
var _archive: Node3D
var _archive_route := ""
const EPILOGUES := {"rede": "Mesas públicas de cópias", "custodia": "Guarda das margens",
	"anistia": "Arquivo de reparação"}

func update_view(actor: CharacterBody3D, online: bool, delta: float) -> void:
	_update_escort(actor, delta)
	_update_archive(actor)
	_time -= delta
	if _time > 0.0:
		return
	_time = .14
	var live: Dictionary[int, bool] = {}
	for entry: Dictionary in Campaign.stations(actor, online):
		if actor.position.distance_squared_to(entry.point) > DISTANCE * DISTANCE:
			continue
		var code: int = entry.code
		live[code] = true
		if not _points.has(code):
			_points[code] = _create(entry)
	for code: int in _points.keys():
		if not live.has(code):
			_points[code].queue_free()
			_points.erase(code)

func clear_view() -> void:
	for station: Node3D in _points.values():
		station.queue_free()
	_points.clear()
	if is_instance_valid(_escort):
		_escort.queue_free()
	_escort = null
	if is_instance_valid(_archive):
		_archive.queue_free()
	_archive = null
	_archive_route = ""

func _update_escort(actor: CharacterBody3D, delta: float) -> void:
	var name_text := Campaign.escort_speaker(actor)
	if name_text.is_empty():
		if is_instance_valid(_escort):
			_escort.queue_free()
		_escort = null
		return
	var target: Vector3 = actor.position - actor.heading * .95
	if not is_instance_valid(_escort):
		_escort = figurine(self, MINT)
		_escort.position = target
		Geo.marker(_escort, Vector3(0, 1.60, 0), name_text, MINT)
	if _escort.position.distance_squared_to(target) > 36.0:
		_escort.position = target
	var old := _escort.position
	_escort.position = old.move_toward(target, delta * 5.0)
	var direction := _escort.position - old
	if direction.length_squared() > .0004:
		_escort.rotation.y = atan2(direction.x, direction.z)

func _create(entry: Dictionary) -> Node3D:
	var plinth := Node3D.new()
	add_child(plinth)
	plinth.position = entry.point
	var tint := MINT if entry.kind == "team" else GOLD
	_geometry.cylinder(plinth, Vector3(0, .11, 0), .28, .18, Color("#253c45"))
	var crystal := _geometry.box(plinth, Vector3(0, .41, 0), Vector3(.19, .19, .19), tint)
	crystal.rotation = Vector3(.36, .72, .62)
	var label := Geo.marker(plinth, Vector3(0, 1.43, 0), entry.label, tint)
	label.visibility_range_end = 17.0
	match entry.kind:
		"build", "experiment", "solve":
			for index in 3:
				var gauge := _geometry.box(plinth, Vector3((index - 1) * .23, .26, .28),
					Vector3(.12, .30 + index * .13, .14), MINT.darkened(.35))
				gauge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"rescue", "escort", "dialogue", "choice":
			var witness := figurine(plinth, tint.darkened(.30))
			witness.position = Vector3(.53, 0, .22)
	return plinth

func show_result(page: Dictionary, motion: bool) -> void:
	var kind: String = page.kind
	if not page.has("readings") and kind not in ["experiment", "build", "solve", "rescue"]:
		return
	var result := Node3D.new()
	add_child(result)
	result.position = page.point + Vector3(0, 0, -.50)
	var passed: bool = page.get("passed", true)
	var tint := MINT if passed else Color("#e4a37f")
	var readings: Array = page.get("readings", [])
	match page.get("model", ""):
		"water", "water_pair":
			var count := 2 if page.model == "water_pair" else 3
			for index in count:
				var x := (index - (count - 1) * .5) * .62
				_geometry.box(result, Vector3(x, .1, 0), Vector3(.46, .16, .40), Color("#32535f"))
				var rise := maxf(.04, float(readings[index]) * .058)
				_rise(result, x, rise, tint, motion)
		"beam":
			_rise(result, -.48, float(readings[0]) * .078, tint, motion)
			_rise(result, .48, float(readings[1]) * .078, tint, motion)
			var beam := _geometry.box(result, Vector3(0, .72, 0), Vector3(1.3, .11, .21), Color("#a97c52"))
			beam.rotation.z = float(readings[2]) * .21
		"shadow":
			_geometry.box(result, Vector3(0, .38, 0), Vector3(.07, .76, .07), Color("#937353"))
			_geometry.box(result, Vector3(.25, .045, .12), Vector3(float(readings[0]) * .010, .036, .16), tint)
		"robot":
			for point: Vector2i in readings:
				var at := Vector3(point.x * .25, .10, -point.y * .25)
				_geometry.box(result, at, Vector3(.17, .11, .17), tint)
		_:
			_rise(result, 0.0, .44, tint, motion)
	var lifetime := result.create_tween()
	lifetime.tween_interval(3.2)
	lifetime.tween_callback(result.queue_free)

func _rise(result: Node3D, x: float, height: float, tint: Color, motion: bool) -> void:
	var bar := _geometry.box(result, Vector3(x, .09 + height * .5, 0), Vector3(.25, height, .26), tint)
	if motion:
		bar.scale.y = .12
		bar.create_tween().tween_property(bar, "scale:y", 1.0, .55).set_trans(Tween.TRANS_CUBIC)

func _update_archive(actor: Node3D) -> void:
	var at := Vector3(1.10, 0, -7.72)
	var route: String = actor.campaign_choices.get("arquivo_final", "")
	if actor.position.distance_squared_to(at) > DISTANCE * DISTANCE:
		route = ""
	if route == _archive_route:
		return
	if is_instance_valid(_archive):
		_archive.queue_free()
	_archive_route = route
	if not EPILOGUES.has(route):
		return
	_archive = Node3D.new()
	add_child(_archive)
	_archive.position = at
	var tint := Color("#d59870") if route == "anistia" else (Color("#8bbadc") if route == "custodia" else MINT)
	_geometry.box(_archive, Vector3(0, .31, 0), Vector3(.62, .62, .42), tint.darkened(.48))
	_geometry.box(_archive, Vector3(0, .67, 0), Vector3(.78, .10, .56), tint.darkened(.17))
	Geo.marker(_archive, Vector3(0, 1.48, 0), EPILOGUES[route], tint)

static func figurine(parent: Node3D, color: Color) -> Node3D:
	var model := Node3D.new()
	parent.add_child(model)
	var geo := Geo.new()
	geo.box(model, Vector3(0, .65, 0), Vector3(.38, .48, .23), color)
	geo.box(model, Vector3(-.12, .25, 0), Vector3(.13, .46, .14), color.darkened(.4))
	geo.box(model, Vector3(.12, .25, 0), Vector3(.13, .46, .14), color.darkened(.4))
	for side: float in [-1.0, 1.0]:
		geo.box(model, Vector3(side * .24, .61, 0), Vector3(.11, .37, .12), color.darkened(.20))
	var head := Node3D.new()
	head.name = "Cabeca"
	head.position = Vector3(0, 1.01, 0)
	model.add_child(head)
	geo.box(head, Vector3.ZERO, Vector3(.25, .26, .23), Color("#ba8e68"))
	geo.box(head, Vector3(0, .12, -.025), Vector3(.27, .07, .24), color.darkened(.58))
	var eyes := Node3D.new()
	eyes.name = "Olhos"
	eyes.position.y = .015
	head.add_child(eyes)
	for index in [-1, 1]:
		geo.box(eyes, Vector3(index * .06, 0, .118), Vector3(.035, .029, .013), Color("#24383e"))
		geo.box(head, Vector3(index * .06, .054, .118), Vector3(.050, .012, .014), color.darkened(.65))
	model.rotation.y = .75
	return model
