extends Node3D
## Presentation for the original Cisterna encounter. The encounter owns all timers and hits.

const Shapes = preload("res://world/cities/mesh_builder.gd")
const Art = preload("res://art/surfaces.gd")
const Effect = preload("res://combat/creatures/effect.gd")
const Encounter = preload("res://combat/creatures/encounter_presentation.gd")
const STONE := Color("#52778a")
const EDGE := Color("#acd6c7")
const WATER := Color("#72e8df")
const DARK := Color("#2b4350")

var _body: Node3D
var _head: Node3D
var _core: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _bands: Array[MeshInstance3D] = []
var _clock := 0.0
var _age := 0.0
var _mode := "dormant"
var _flood := false
var pulse_range := 3.05
var channel_range := 5.45
var channel_width := .83
var _rising := false
var _chains: Array[Array] = []
var _gauntlets: Array[MeshInstance3D] = []
var _encounter: Encounter

func build() -> void:
	_body = _pivot(self, Vector3(0, 1.09, 0))
	_piece(_body, Vector3(0, .29, 0), Vector3(.98, .82, .68), STONE)
	_piece(_body, Vector3(0, -.09, 0), Vector3(.56, .27, .46), DARK)
	_piece(_body, Vector3(0, .62, -.13), Vector3(.76, .15, .54), EDGE)
	for side: float in [-1.0, 1.0]:
		for rib in 3:
			var flange := _piece(_body, Vector3(side * (.33 + rib * .031), .14 + rib * .15, .27),
				Vector3(.23, .13, .24), EDGE.darkened(.21))
			flange.rotation.z = side * -.32
	_core = _pivot(_body, Vector3(0, .28, .36))
	var gem := _piece(_core, Vector3.ZERO, Vector3(.37, .37, .24), WATER, true)
	gem.rotation.z = PI * .25
	_head = _pivot(_body, Vector3(0, .68, 0))
	_piece(_head, Vector3(0, .17, .027), Vector3(.58, .38, .50), STONE)
	_piece(_head, Vector3(0, .42, .027), Vector3(.67, .14, .55), EDGE)
	for side: float in [-1.0, 1.0]:
		_piece(_head, Vector3(side * .13, .19, .281), Vector3(.145, .061, .043), WATER, true)
		var arm := _pivot(_body, Vector3(side * .57, .47, 0))
		_arms.append(arm)
		_piece(arm, Vector3(side * .08, -.035, 0), Vector3(.37, .32, .58), EDGE)
		_piece(arm, Vector3(side * .11, -.33, .02), Vector3(.30, .42, .35), STONE)
		_piece(arm, Vector3(side * .15, -.67, .08), Vector3(.38, .31, .42), DARK)
		_piece(arm, Vector3(side * .15, -.66, .30), Vector3(.20, .19, .054), WATER, true)
		_gauntlets.append(_piece(arm, Vector3(side * .14, -.43, .24), Vector3(.31,.45,.13), EDGE))
		var links: Array[MeshInstance3D] = []
		var loop := TorusMesh.new()
		loop.inner_radius = .069
		loop.outer_radius = .113
		loop.rings = 7
		loop.ring_segments = 16
		for index in 8:
			var link := MeshInstance3D.new()
			link.mesh = loop
			link.material_override = Art.material(EDGE.darkened(.31), "ore")
			link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(link)
			links.append(link)
		_chains.append(links)
		var leg := _pivot(self, Vector3(side * .29, .87, 0))
		_legs.append(leg)
		_piece(leg, Vector3(0, -.31, .015), Vector3(.35, .56, .39), STONE)
		_piece(leg, Vector3(0, -.70, .105), Vector3(.47, .28, .63), DARK)
	for index in 2:
		var band := TorusMesh.new()
		band.inner_radius = .62 - index * .10
		band.outer_radius = .68 - index * .10
		band.ring_segments = 18
		band.rings = 5
		var node := MeshInstance3D.new()
		node.mesh = band
		node.material_override = Art.material(WATER, "water", false, .75)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		_bands.append(node)
	_encounter = Encounter.new()
	add_child(_encounter)
	_encounter.build("tide_warden", .93)
	visible = false

func synchronize(active: bool, dead: bool, warning: bool, channel: bool, enraged: bool) -> void:
	var next := "dormant"
	if active:
		next = "defeat" if dead else ("channel" if channel else "pulse") if warning else "guard"
	if _mode == next and _flood == enraged:
		return
	var previous := _mode
	_mode = next
	_flood = enraged
	_age = 0.0
	_rising = previous == "dormant" and next == "guard"
	if _rising:
		_encounter.play("entrada")
	elif next == "defeat":
		_encounter.play("derrota")
	elif enraged and _encounter.phase == 0:
		_encounter.play("ruptura")
	elif next == "channel":
		_encounter.play("rugido")
	show()
	if previous in ["channel", "pulse"] and next == "guard":
		Effect.strike(get_parent_node_3d(), {"at": global_position, "heading": Vector3.BACK,
			"reach": channel_range if previous == "channel" else pulse_range,
			"width": channel_width, "shape": "cross" if previous == "channel" else "circle", "element": "water"})
	elif next == "defeat":
		Effect.burst(get_parent_node_3d(), global_position, "water")

func _process(delta: float) -> void:
	if _mode == "dormant":
		hide()
		return
	_age += delta
	_clock += delta
	var powered := _mode in ["pulse", "channel"]
	var windup := smoothstep(0.0, .59 if _flood else .84, _age) if powered else 0.0
	var falling := smoothstep(0.0, .90, _age) if _mode == "defeat" else 0.0
	var wake := 1.0 - smoothstep(0.0, .80, _age) if _rising else 0.0
	var breath := sin(_clock * (3.05 if _flood else 1.85))
	var pulse := sin(_clock * 9.0)
	_body.position.y = lerpf(_body.position.y, 1.09 + breath * .041 - .14 * windup - falling * .72 - wake * .42, .22)
	_body.rotation = Vector3(.12 * breath * windup + falling * .38, .12 * breath, falling * .82)
	_head.rotation.x = windup * .31 - wake * .34
	_core.rotation.y = sin(_clock * 3.4) * windup * .64 + breath * .21
	_core.scale = Vector3.ONE * (1.0 + windup * (.35 + pulse * .12) + (.26 if _flood else 0.0))
	for index in _arms.size():
		var side := 1.0 if index == 0 else -1.0
		var opened := 1.38 if _mode == "channel" else .74
		var angle := Vector3(-windup * opened - .16 * breath * side, .27 * windup * side, side * (windup * .61 + falling * .82))
		_arms[index].rotation = _arms[index].rotation.lerp(angle, 1.0 - exp(-16.0 * delta))
		_legs[index].rotation.z = side * (-.10 * windup + .29 * falling)
		var wrist := to_local(_arms[index].to_global(Vector3(side * .15, -.63, .04)))
		var start := to_local(_body.to_global(Vector3(side * .29, .35, -.13)))
		var line: Array = _chains[index]
		for number in line.size():
			var link: MeshInstance3D = line[number]
			var progress := (number + .5) / line.size()
			link.position = start.lerp(wrist, progress)
			link.position.y -= sin(progress * PI) * (.40 - windup * .24)
			link.position.z += sin(_clock * 4.5 + progress * 4.0) * .11 * progress - falling * progress * .54
			link.rotation = Vector3(PI * .5 + (wrist - start).y * .35, number * PI * .5 + windup * .45, side * .35)
			link.scale = Vector3(1.0, 1.0, 1.47 - .25 * windup)
		var plate := _gauntlets[index]
		plate.rotation.y = side * (.56 * float(_flood) + .32 * windup)
		plate.position.x = side * (.14 + .19 * float(_flood))
	for index in _bands.size():
		var band := _bands[index]
		band.visible = (powered or _flood) and falling < .1
		band.position.y = .62 + index * .49 + sin(_clock * 4.0 + index) * .16
		band.rotation.x = breath * .22 + index * .18
		band.scale = Vector3.ONE * (1.0 + windup * (.72 + index * .21))
	_encounter.phase = 1 if _flood else 0
	_encounter.channel = _mode == "channel"
	_encounter.animate(delta)
	if _mode == "defeat" and _age >= 1.52:
		hide()
		set_process(false)

static func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	return node

static func _piece(parent: Node3D, at: Vector3, bounds: Vector3, color: Color, lit: bool = false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Shapes.beveled_mesh()
	node.position = at
	node.scale = bounds
	parent.add_child(node)
	node.material_override = Art.material(color, "crystal" if lit else "stone", false, .9 if lit else 0.0)
	return node
