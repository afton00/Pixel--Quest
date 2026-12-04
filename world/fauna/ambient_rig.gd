extends Node3D

const Ground = preload("res://world/ground_contact.gd")

const Shapes = preload("res://world/cities/mesh_builder.gd")
const Art = preload("res://art/surfaces.gd")
const SPECIES := {
	"horse": ["Cavalo de Campo", "horse", "#97613d", "#dbb78d", 1.31],
	"fox": ["Raposa do Amieiro", "fox", "#b86342", "#edc4a0", .72],
	"rabbit": ["Coelho dos Lírios", "rabbit", "#a9958f", "#e2d3bb", .50],
	"goat": ["Cabra dos Degraus", "goat", "#938579", "#ddd2aa", .92],
	"fish": ["Peixe-das-Fitas", "fish", "#548c9e", "#92e0cf", .61],
	"beetle": ["Besouro Âmbar", "bug", "#614049", "#d9a95b", .64],
	"lizard": ["Lagarto Esmeralda", "lizard", "#527a50", "#9eb663", .53],
	"otter": ["Lontra-de-Junco", "water", "#785745", "#d5b88e", .78],
	"glider": ["Planador de Vidro", "glider", "#6b578a", "#9ecebc", .61],
}
const POSES := ["repouso", "caminhada", "corrida", "alimentação", "observação", "fuga",
	"descanso", "natação", "voo", "pouso", "decolagem"]

var trunk: Node3D
var head: Node3D
var tail: Node3D
var ears: Array[Node3D] = []
var legs: Array[Node3D] = []
var wings: Array[Node3D] = []
var kind := ""
var _rest := 0.0
var _leg_length := .0
var _pose := "repouso"
var _clock := .0
var _flight := .0
var _pace := .0
var _gait := .0
var _support_clock := .0
var _supports := PackedFloat32Array()

func build(id: String) -> void:
	var data: Array = SPECIES[id]
	kind = data[1]
	scale = Vector3.ONE * float(data[4])
	var fur := Color(data[2])
	var accent := Color(data[3])
	var swimming := kind in ["water", "fish"]
	var flying := kind in ["bug", "glider"]
	var small := kind in ["rabbit", "bug", "lizard"]
	var length := .84 if kind in ["fox", "horse", "water", "lizard"] else .64
	var wide := .42 if kind in ["goat", "horse"] else .26
	_rest = .21 if swimming or flying or small else (.63 if kind == "horse" else .44)
	_leg_length = _rest - .07
	trunk = _pivot(self, Vector3.UP * _rest)
	_box(trunk, Vector3.ZERO, Vector3(wide, .28 if small else .41, length), fur)
	_box(trunk, Vector3(0,-.085,.035), Vector3(wide * .8,.145,length * .81), accent)
	head = _pivot(trunk, Vector3(0,.17 if kind in ["goat", "horse"] else .065, length * .49))
	_box(head, Vector3(0,.058,.092), Vector3(wide * .74,.26,.30), fur)
	var muzzle_length := .24 if kind in ["fox", "horse"] else .17
	var muzzle := _box(head, Vector3(0, .028, .232), Vector3(wide * .66, .14, muzzle_length), accent)
	if kind == "fox":
		muzzle.rotation.x = -.13
		_box(head, Vector3(0, .057, .351), Vector3(.067, .057, .073), Color("#352b30"))
	for sign_x: float in [-1.0, 1.0]:
		_box(head, Vector3(sign_x * wide * .36,.11,.179), Vector3(.043,.048,.044), Color("#25282c"))
		if kind not in ["fish", "lizard", "water"]:
			var ear := _pivot(head, Vector3(sign_x * wide * .24,.16,.023))
			var ear_length := .37 if kind == "rabbit" else .22 if kind in ["fox","goat"] else .12
			_box(ear, Vector3(0, ear_length * .40, 0), Vector3(.085,ear_length,.075), accent)
			ears.append(ear)
			if kind == "goat":
				var horn := _pivot(head, Vector3(sign_x * .093, .175, .01))
				horn.rotation.x = -.52
				_box(horn, Vector3(0, .113, 0), Vector3(.061, .246, .062), accent.lightened(.20))
				_box(horn, Vector3(0, .215, -.029), Vector3(.037, .119, .048), accent)
		if kind != "fish" and not flying:
			for z: float in [-1.0, 1.0]:
				var joint := _pivot(trunk, Vector3(sign_x * wide * .39,-.02,z * length * .38))
				var width := .093 if small else .119
				_box(joint, Vector3(0,-_leg_length * .49,0), Vector3(width,_leg_length,width), fur)
				_box(joint, Vector3(0,-_leg_length,.042), Vector3(width * 1.12,.081,.155 if kind == "water" else .113), accent)
				legs.append(joint)
		elif kind == "fish" or flying:
			var wing := _pivot(trunk, Vector3(sign_x * wide * .40,.042,-.10))
			var span := .43 if flying else .23
			_box(wing, Vector3(sign_x * span * .45,.0,-.038), Vector3(span,.049,.32 if flying else .117), accent)
			wings.append(wing)
			if kind == "bug":
				for offset: float in [-.18,.0,.16]:
					var leg := _pivot(trunk, Vector3(sign_x * .12,-.03,offset))
					_box(leg, Vector3(sign_x * .069,-.09,0), Vector3(.15,.065,.043), fur)
					legs.append(leg)
	tail = _pivot(trunk, Vector3(0,0,-length * .47))
	var tail_length := .43 if kind in ["lizard","fox","fish","water"] else .18
	var tail_width := .24 if kind == "fox" else .087
	_box(tail, Vector3(0, 0, -tail_length * .44), Vector3(tail_width, .17, tail_length), fur)
	if kind == "fish":
		for direction: float in [-1.0, 1.0]:
			var lobe := _box(tail, Vector3(0, direction * .083, -.43), Vector3(.047, .18, .17), accent)
			lobe.rotation.x = direction * -.42
	elif kind == "fox":
		_box(tail, Vector3(0, .007, -.405), Vector3(.175, .14, .18), accent)
	else:
		_box(tail, Vector3(0, 0, -tail_length * .85), Vector3(.11, .14, .13), accent)
	if kind == "bug":
		for side: float in [-1.0, 1.0]:
			var shell := _box(trunk, Vector3(side * .075, .108, -.072), Vector3(.139, .159, .51), fur.lightened(.17))
			shell.rotation.z = side * -.16
			var antenna := _box(head, Vector3(side * .075, .18, .13), Vector3(.026, .19, .033), accent)
			antenna.rotation.z = side * -.31
	_supports.resize(legs.size())

func animate(time: float, motion: String, dt: float = .016) -> float:
	if motion != _pose:
		_pose = motion
		_clock = 0.0
	_clock += maxf(dt, 0.0)
	var desired := float({"caminhada": .43, "corrida": .82, "fuga": 1.0, "natação": .62}.get(motion, 0.0))
	_pace = lerpf(_pace, desired, 1.0 - exp(-7.0 * dt))
	var pace := _pace
	var air := motion in ["voo", "decolagem"]
	var afloat := kind in ["water", "fish"] and (motion in ["natação", "fuga"] or kind == "fish")
	var target_height := smoothstep(.0, .52, _clock) if motion == "decolagem" else 1.0 if air else 0.0
	var speed := 9.2 if kind == "bug" else 3.9
	_flight = lerpf(_flight, target_height, 1.0 - exp(-speed * dt))
	var step_rate := 1.38 if kind in ["rabbit", "lizard"] else .84 if kind == "horse" else 1.0
	_gait = fposmod(_gait + dt * lerpf(4.8, 11.0, pace) * step_rate, TAU)
	var angle := _gait
	var bounce := absf(sin(angle)) * pace * (.14 if kind == "rabbit" else .044)
	var rest := -.10 if motion == "descanso" else .0
	trunk.position.y = _rest + sin(time * 2.35) * .018 + bounce + rest + sin(time * 4.5) * .05 * float(afloat)
	var bend := .38 + .16 * sin(time * 6.2) if motion == "alimentação" else -.20 if motion == "observação" else .04
	head.rotation.x = lerpf(head.rotation.x, bend + sin(angle * .49) * pace * .09, 1.0 - exp(-11.0 * dt))
	head.rotation.y = sin(time * 1.32) * (.28 if motion == "observação" else .08)
	for i in ears.size():
		ears[i].rotation.x = sin(time * 4.0 + i) * (.33 if motion in ["fuga", "observação"] else .12)
	for i in legs.size():
		var shift := float(i % 2) * .42 if kind == "rabbit" else float(i) * 1.82 if kind == "lizard" else PI if i % 3 != 0 else 0.0
		legs[i].rotation.x = sin(angle + shift) * pace * (.71 if afloat else 1.15)
		legs[i].rotation.z = (.31 if i < legs.size() * .5 else -.31) * float(afloat)
		legs[i].position.y = -.02 + float(_supports[i]) * (1.0 - maxf(.0, sin(angle + shift)) * pace)
	for i in wings.size():
		var flap := sin(time * (18.0 if kind == "bug" else 10.5)) * maxf(_flight, pace * .45)
		wings[i].rotation.z = flap * (1.0 if i == 0 else -1.0)
	tail.rotation.y = sin(time * (3.0 + pace * 8.0)) * (.89 if afloat else .33 + pace * .18)
	return _flight * ((.58 if kind == "bug" else 1.1) + sin(time * 2.5) * .14)

func support_due(delta: float) -> bool:
	_support_clock -= delta
	if _support_clock > .0 or legs.is_empty():
		return false
	_support_clock = .12
	return true

func follow_ground(space: PhysicsDirectSpaceState3D) -> void:
	for index in legs.size():
		var at := legs[index].to_global(Vector3(0, -_leg_length, .04))
		at.y = global_position.y
		_supports[index] = clampf(Ground.offset(space, at, .27, .38) / scale.y, -.18, .20)

static func _pivot(parent: Node3D, at: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.position = at
	parent.add_child(joint)
	return joint

static func _box(parent: Node3D, at: Vector3, dimensions: Vector3, hue: Color) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = Shapes.beveled_mesh()
	part.position = at
	part.scale = dimensions
	parent.add_child(part)
	part.material_override = Art.material(hue, "leather")
	return part
