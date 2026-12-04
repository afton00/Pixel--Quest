extends Node3D
## Delivery cart driven by the shared world clock along the outer paved road.

const Meshwork = preload("res://world/cities/mesh_builder.gd")
const SPEED := .86
const WHEEL_RADIUS := .23
const CURB := 23.66

var _route := Curve3D.new()
var _length := 0.0
var _wheels: Array[Node3D] = []
var _deck: Node3D
var _phase: float

func build(trim: Color, salt: int) -> void:
	name = "CarrocaDeEntrega"
	_phase = float(posmod(salt, 400)) * .19
	_route.bake_interval = .07
	_route.add_point(Vector3(CURB - .49, .055, -16.9), Vector3.BACK * .32, Vector3.FORWARD * .32)
	_route.add_point(Vector3(CURB, .055, -17.4), Vector3.LEFT * .32, Vector3.RIGHT * .32)
	_route.add_point(Vector3(CURB + .49, .055, -16.9), Vector3.FORWARD * .32, Vector3.BACK * .32)
	_route.add_point(Vector3(CURB + .49, .055, 16.9), Vector3.FORWARD * .32, Vector3.BACK * .32)
	_route.add_point(Vector3(CURB, .055, 17.4), Vector3.RIGHT * .32, Vector3.LEFT * .32)
	_route.add_point(Vector3(CURB - .49, .055, 16.9), Vector3.BACK * .32, Vector3.FORWARD * .32)
	_route.add_point(Vector3(CURB - .49, .055, -16.9), Vector3.BACK * .32)
	_length = _route.get_baked_length()

	_deck = Node3D.new()
	add_child(_deck)
	var body := Meshwork.new()
	body.use_world_coordinates = false
	var wood := Color("#775440")
	body.box(Vector3(0, .37, 0), Vector3(.70, .15, .93), wood, "wood")
	for side: float in [-1.0, 1.0]:
		body.box(Vector3(side * .32, .52, 0), Vector3(.07, .29, .90), wood, "wood")
		body.box(Vector3(side * .23, .28, -.54), Vector3(.061, .08, .42), trim.darkened(.32), "metal")
	body.box(Vector3(.0, .48, .38), Vector3(.66, .21, .07), trim, "wood")
	body.box(Vector3(-.14, .59, .09), Vector3(.28, .30, .43), trim.darkened(.10), "linen")
	body.box(Vector3(.15, .54, -.11), Vector3(.24, .20, .32), wood.lightened(.26), "wood")
	body.box(Vector3(0, .31, -.39), Vector3(.36, .18, .20), trim.darkened(.32), "metal")
	for side: float in [-1.0, 1.0]:
		body.box(Vector3(side * .28, .62, .36), Vector3(.08, .14, .08), trim.lightened(.30),
			"crystal", Basis.IDENTITY, .50)
	body.finish(_deck, 32.0)
	for side: float in [-1.0, 1.0]:
		var wheel := Node3D.new()
		wheel.position = Vector3(side * .37, WHEEL_RADIUS, .11)
		add_child(wheel)
		_wheels.append(wheel)
		var builder := Meshwork.new()
		builder.use_world_coordinates = false
		var axis := Basis(Vector3.FORWARD, PI * .5)
		builder.drum(Vector3.ZERO, Vector3(.46, .091, .46), Color("#3b3738"), "wood", 10, axis)
		for spoke in 3:
			builder.box(Vector3(side * .052, 0, 0), Vector3(.018, .38, .035), trim, "wood",
				Basis(Vector3.RIGHT, spoke * PI / 3.0))
		builder.finish(wheel, 32.0)
	place(0.0, false)

func place(epoch: float, motion: bool) -> void:
	var travelled := epoch * SPEED + _phase if motion else _phase
	var offset := fposmod(travelled, _length)
	position = _route.sample_baked(offset, true)
	var forward := _route.sample_baked(fposmod(offset + .11, _length), true) - position
	rotation.y = atan2(-forward.x, -forward.z)
	for wheel in _wheels:
		wheel.rotation.x = fposmod(-travelled / WHEEL_RADIUS, TAU)
	_deck.rotation.x = .020 * sin(travelled * 8.0) if motion else 0.0
