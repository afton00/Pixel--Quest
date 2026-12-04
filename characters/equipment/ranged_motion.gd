extends Node3D
## Visual moving parts. The server remains the source of projectile position, damage and lifetime.

const Parts = preload("res://world/geometry.gd")
const ART = preload("res://art/surfaces.gd")
const STRING := Color("#d4dac7")
const WOOD := Color("#6a4738")

var muzzle: Marker3D
var _family: String
var _strings: Array[MeshInstance3D] = []
var _limbs: Array[Node3D] = []
var _payload: Node3D
var _lever: Node3D
var _battery: Node3D
var _tint: Color

func build(family: String, tint: Color) -> void:
	_family = family
	_tint = tint
	muzzle = Marker3D.new()
	add_child(muzzle)
	match family:
		"bow", "crossbow":
			_build_bow(family == "crossbow")
		"device":
			muzzle.position = Vector3(0, .044, -.51)
			_lever = _part(self, Vector3(0, .105, -.24), Vector3(.12, .055, .29), tint)
			_battery = _part(self, Vector3(0, -.08, -.14), Vector3(.089, .12, .12), Color("#91d8d5"))
			_payload = _part(self, muzzle.position, Vector3(.052, .052, .12), tint.lightened(.27))
		"focus", "staff":
			muzzle.position = Vector3(0, .12 + 1.29 * .72, 0) if family == "staff" else Vector3(0, .06, -.27)
			_payload = Node3D.new()
			_payload.position = muzzle.position
			add_child(_payload)
			for index in 3:
				var angle := index * TAU / 3.0
				var offset := Vector3(cos(angle) * .1, sin(index * 2.1) * .075, sin(angle) * .1)
				_part(_payload, offset,
					Vector3.ONE * .047, tint.lightened(.26)).rotation.z = PI * .25
		"vial", "throwing":
			muzzle.position = Vector3(0, .08, -.26)
	animate(&"", .0, 0.0, .0)

func _build_bow(horizontal: bool) -> void:
	if horizontal:
		rotation.z = PI / 2.0
		muzzle.position = Vector3(0, 0, -.51)
		_lever = _part(self, Vector3(0, .025, -.13), Vector3(.09, .09, .31), WOOD)
	else:
		muzzle.position = Vector3(0, 0, -.21)
	for side: float in [-1.0, 1.0]:
		var limb := Node3D.new()
		limb.position.z = -.38 if horizontal else 0.0
		add_child(limb)
		_limbs.append(limb)
		var scale_factor := .66 if horizontal else 1.0
		for index in 3:
			var point := Vector3(0, side * (.14 + index * .14) * scale_factor, index * .076)
			_part(limb, point, Vector3(.074, .19 * scale_factor, .087), _tint).rotation.x = -side * index * .29
		_strings.append(_part(self, Vector3.ZERO, Vector3(.016, 1, .016), STRING))
	_payload = Node3D.new()
	_payload.position = muzzle.position
	add_child(_payload)
	_part(_payload, Vector3(0, 0, .22), Vector3(.029, .029, .40), WOOD)
	_part(_payload, Vector3.ZERO, Vector3(.062, .059, .13), STRING)
	_part(_payload, Vector3(0, 0, .40), Vector3(.067, .072, .095), _tint.lightened(.31))

func animate(pose: StringName, phase: float, weight: float, elapsed: float) -> void:
	var aiming := pose == &"carga"
	var firing := pose in [&"arco", &"selo", &"golpe", &"carregado", &"suprema"]
	var preparation := smoothstep(.0, .34, phase) if aiming or firing else 0.0
	var release := (1.0 - smoothstep(.38, .55, phase)) if firing else 1.0
	var recoil := smoothstep(.38, .48, phase) * (1.0 - smoothstep(.49, .79, phase)) if firing else 0.0
	var reload := smoothstep(.62, .82, phase) * (1.0 - smoothstep(.88, 1.0, phase)) if firing else 0.0
	var draw := preparation * release * weight
	match _family:
		"bow", "crossbow":
			var horizontal := _family == "crossbow"
			var height := .30 if horizontal else .46
			var fore := -.38 if horizontal else .0
			var middle := Vector3(0, 0, fore + .12 + draw * (.19 if horizontal else .34))
			for index in 2:
				var side := -1.0 if index == 0 else 1.0
				_limbs[index].rotation.x = side * draw * .39
				var end := _limbs[index].position + _limbs[index].basis * Vector3(0, height * side, .166)
				_bar(_strings[index], end, middle)
			_payload.visible = aiming or (firing and (phase < .43 or reload > .20))
			_payload.position = muzzle.position + Vector3.BACK * (draw * .32 + reload * .14)
			if is_instance_valid(_lever):
				_lever.rotation.x = .63 * reload
		"device":
			_lever.position.z = -.24 + recoil * .16
			_battery.position.y = -.08 - reload * .085
			_payload.visible = aiming or (firing and phase < .45)
			_payload.scale = Vector3.ONE * (.65 + .65 * draw)
		"focus", "staff":
			_payload.visible = aiming or (firing and weight > .08)
			_payload.rotation.y = elapsed * (2.4 + draw * 3.0)
			_payload.scale = Vector3.ONE * (.42 + draw * .93 + recoil * .27)
		"vial", "throwing":
			# The holder still carries its authored meshes. Hide all pieces during the handoff.
			for child in get_parent().get_children():
				if child is MeshInstance3D:
					child.visible = not firing or phase < .43 or reload > .23 or phase > .93

static func _bar(mesh: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var delta := to - from
	mesh.position = (to + from) * .5
	mesh.quaternion = Quaternion(Vector3.UP, delta.normalized())
	mesh.scale.y = delta.length()

static func _part(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := Parts.new().box(parent, at, size, color)
	mesh.material_override = ART.material(color, "metal" if color != WOOD else "wood")
	return mesh
