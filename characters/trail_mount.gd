extends Node3D

const Geo = preload("res://world/geometry.gd")
const WOOD := Color("#85593a")
const LEAF := Color("#527e4a")
const MARK := Color("#efd293")

var _legs: Array[Node3D] = []
var _tail: Node3D
var _ground_phase: float = 0.0

func build() -> void:
	var shape := Geo.new()
	shape.scenery = true
	shape.box(self, Vector3(0, .72, .09), Vector3(.60, .51, 1.24), WOOD)
	shape.box(self, Vector3(0, .85, -.40), Vector3(.47, .65, .38), WOOD.lightened(.07))
	shape.box(self, Vector3(0, 1.13, -.64), Vector3(.34, .32, .45), WOOD.lightened(.18))
	shape.box(self, Vector3(0, 1.03, -.86), Vector3(.36, .18, .24), MARK)
	shape.box(self, Vector3(0, 1.01, .16), Vector3(.63, .14, .44), Color("#87634f"))
	shape.box(self, Vector3(0, .90, .37), Vector3(.65, .10, .26), Color("#c8864d"))
	for side: float in [-1.0, 1.0]:
		shape.box(self, Vector3(side * .115, 1.35, -.55), Vector3(.105, .23, .13), WOOD)
		shape.box(self, Vector3(side * .174, 1.17, -.72), Vector3(.039, .055, .057), Color("#211b26"))
		shape.box(self, Vector3(side * .285, .77, .46), Vector3(.061, .20, .27), LEAF)
		for end: float in [-1.0, 1.0]:
			var leg := Node3D.new()
			leg.position = Vector3(side * .235, .66, end * .38)
			add_child(leg)
			shape.box(leg, Vector3(0, -.22, 0), Vector3(.16, .45, .16), WOOD.darkened(.15))
			shape.box(leg, Vector3(0, -.56, -.026), Vector3(.19, .20, .23), MARK.darkened(.28))
			_legs.append(leg)
	_tail = Node3D.new()
	_tail.position = Vector3(0, .87, .65)
	add_child(_tail)
	shape.box(_tail, Vector3(0, -.12, .13), Vector3(.15, .35, .33), WOOD.darkened(.22))
	shape.box(_tail, Vector3(0, -.26, .25), Vector3(.12, .21, .19), LEAF)

func animate(delta: float, motion: float) -> void:
	_ground_phase += delta * 9.5 * motion
	for index in _legs.size():
		var stride := sin(_ground_phase + (PI if index in [0, 3] else 0.0))
		_legs[index].rotation.x = stride * .38 * motion
	_tail.rotation.y = sin(_ground_phase * .6) * .22
