extends Node3D

const Geo = preload("res://world/geometry.gd")
const WOOD := Color("#85593a")
const LEAF := Color("#527e4a")
const MARK := Color("#efd293")

var _legs: Array[Node3D] = []
var _tail: Node3D
var _saddle: Node3D
var _head: Node3D
var _clock := 0.0
var _ground_phase: float = 0.0

func build() -> void:
	var shape := Geo.new()
	shape.scenery = true
	_saddle = Node3D.new()
	add_child(_saddle)
	_head = Node3D.new()
	_head.position = Vector3(0, .85, -.40)
	_saddle.add_child(_head)
	shape.box(_saddle, Vector3(0, .72, .09), Vector3(.60, .51, 1.24), WOOD)
	shape.box(_head, Vector3.ZERO, Vector3(.47, .65, .38), WOOD.lightened(.07))
	shape.box(_head, Vector3(0, .28, -.24), Vector3(.34, .32, .45), WOOD.lightened(.18))
	shape.box(_head, Vector3(0, .18, -.46), Vector3(.36, .18, .24), MARK)
	shape.box(_saddle, Vector3(0, 1.01, .16), Vector3(.63, .14, .44), Color("#87634f"))
	shape.box(_saddle, Vector3(0, .90, .37), Vector3(.65, .10, .26), Color("#c8864d"))
	for side: float in [-1.0, 1.0]:
		shape.box(_head, Vector3(side * .115, .50, -.15), Vector3(.105, .23, .13), WOOD)
		shape.box(_head, Vector3(side * .174, .32, -.32), Vector3(.039, .055, .057), Color("#211b26"))
		shape.box(_saddle, Vector3(side * .285, .77, .46), Vector3(.061, .20, .27), LEAF)
		for end: float in [-1.0, 1.0]:
			var leg := Node3D.new()
			leg.position = Vector3(side * .235, .66, end * .38)
			add_child(leg)
			shape.box(leg, Vector3(0, -.22, 0), Vector3(.16, .45, .16), WOOD.darkened(.15))
			shape.box(leg, Vector3(0, -.56, -.026), Vector3(.19, .20, .23), MARK.darkened(.28))
			_legs.append(leg)
	_tail = Node3D.new()
	_tail.position = Vector3(0, .87, .65)
	_saddle.add_child(_tail)
	shape.box(_tail, Vector3(0, -.12, .13), Vector3(.15, .35, .33), WOOD.darkened(.22))
	shape.box(_tail, Vector3(0, -.26, .25), Vector3(.12, .21, .19), LEAF)

func animate(delta: float, motion: float, wind: float = 0.0) -> float:
	_clock += delta
	var gait := smoothstep(.12, 1.18, motion)
	var gallop := smoothstep(.83, 1.25, motion)
	_ground_phase = fposmod(_ground_phase + delta * lerpf(6.0, 13.5, gait) * gait, TAU)
	for index in _legs.size():
		var walk_phase := float([0.0, .73, .5, .23][index])
		var paired_phase := float([0.0, .46, .58, .11][index])
		var stride := sin(_ground_phase + TAU * lerpf(walk_phase, paired_phase, gallop))
		_legs[index].rotation.x = stride * lerpf(.16, .48, gallop) * gait
		_legs[index].position.y = .66 + maxf(0.0, cos(_ground_phase + walk_phase * TAU)) * .055 * gait
	_saddle.position.y = (sin(_ground_phase * 2.0) * .033 + cos(_ground_phase) * .046 * gallop) * gait
	_head.rotation.x = sin(_ground_phase + .48) * .11 * gait + sin(_clock * 1.6) * .035
	_tail.rotation.y = sin(_clock * (2.0 + gait * 3.0)) * (.09 + gait * .15) + wind * .14
	return _saddle.position.y
