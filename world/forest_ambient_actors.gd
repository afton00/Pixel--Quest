extends Node3D

const Fauna = preload("res://world/fauna/ambient_rig.gd")
const Habitats = preload("res://world/fauna/habitats.gd")
const Art = preload("res://art/surfaces.gd")
const Geo = preload("res://world/geometry.gd")
const DEER_GLADE := Vector3(14.8, 0.0, 69.7)
const DEER_REFUGE := Vector3(15.2, 0.0, 71.1)
const STATION := Vector3(0.0, 0.0, 83.0)
const STATION_SHELTER := Vector3(-3.6, 0.0, 84.0)
const BIRD_GLADE := Vector3(3.0, 0.0, 83.0)
const BIRD_REFUGE := Vector3(3.75, 0.0, 84.7)
const LUME_RUINS := Vector3(11.45, 0.0, 79.55)
const LUME_REFUGE := Vector3(8.90, 0.0, 79.75)
const LOAD_DISTANCE := 19.0
const KEEP_DISTANCE := 23.0

var _habitats: Habitats
var _parts := BoxMesh.new()
var _actors: Dictionary[String, Node3D] = {}
var _lume_core: ShaderMaterial
var _lume_glow := -1.0

func update_nearby(focus: Vector3, epoch: float, shelter: float, hour: float) -> void:
	var ranger_position := STATION.lerp(STATION_SHELTER, shelter)
	var ranger := _nearby("Patrulheira", ranger_position, focus)
	if ranger != null:
		ranger.rotation.y = lerp_angle(0.5, -1.4, sin(PI * shelter))
		var walking := sin(PI * shelter)
		var pace := sin(epoch * 11.0) * walking
		ranger.get_node("PernaE").rotation.x = pace * 0.5
		ranger.get_node("PernaD").rotation.x = -pace * 0.5
		ranger.get_node("BracoE").rotation.x = -pace * 0.32
		ranger.get_node("BracoD").rotation.x = pace * 0.32

	var deer_position := _deer_position(epoch, shelter)
	var deer := _nearby("CervoDoMusgo", deer_position, focus)
	if deer != null:
		var motion := _deer_position(epoch + 0.1, shelter) - deer_position
		if motion.length_squared() > 0.00001:
			deer.rotation.y = atan2(motion.x, motion.z)
		else:
			deer.rotation.y = -0.55
		var gait := sin(epoch * 5.2) * (1.0 - shelter)
		deer.get_node("Perna0").rotation.x = gait * 0.4
		deer.get_node("Perna1").rotation.x = -gait * 0.4
		deer.get_node("Perna2").rotation.x = -gait * 0.4
		deer.get_node("Perna3").rotation.x = gait * 0.4

	for index in range(2):
		var phase := epoch * 0.58 + float(index) * PI
		var flutter := absf(sin(phase * 1.25)) * 0.6
		var flying := BIRD_GLADE + Vector3(cos(phase) * 0.90, 0.28 + flutter, sin(phase) * 1.02)
		var refuge := BIRD_REFUGE + Vector3(float(index) * 0.5, 0.15, 0)
		var bird := _nearby("Ave%d" % index, flying.lerp(refuge, shelter), focus)
		if bird != null:
			bird.rotation.y = lerp_angle(-phase, PI * 0.6, shelter)
			var flap := sin(epoch * 21.0 + float(index)) * (1.0 - shelter)
			bird.get_node("AsaE").rotation.z = flap * 0.7
			bird.get_node("AsaD").rotation.z = -flap * 0.7
	_update_lume(focus, epoch, shelter, hour)
	if _habitats == null:
		_habitats = Habitats.new()
		add_child(_habitats)
	_habitats.update(focus, epoch, shelter)

func preview(id: String) -> Node3D:
	if Fauna.SPECIES.has(id):
		var animal := Fauna.new()
		add_child(animal)
		animal.build(id)
		return animal
	var actor := Node3D.new()
	actor.name = id
	add_child(actor)
	match id:
		"CervoDoMusgo": _build_deer(actor)
		"LumeDeResina": _build_lume(actor)
		_: _build_bird(actor)
	return actor

func preview_motion(actor: Node3D, time: float, pose: String, delta: float = .016) -> void:
	if actor is Fauna:
		actor.position.y = actor.animate(time, pose, delta)
		actor.rotation.y = .62
		return
	if actor.name == &"CervoDoMusgo":
		var pace := .73 if pose == "movimento" else .0
		actor.rotation.y = .55
		actor.rotation.x = sin(time * 3.1) * .044 + (.12 if pose == "abrigo" else .0)
		for index in 4:
			var shift := PI if index in [1, 2] else 0.0
			actor.get_node("Perna%d" % index).rotation.x = sin(time * 8.4 + shift) * pace
	elif actor.name == &"LumeDeResina":
		actor.position.y = .18 + sin(time * 2.9) * .11 if pose != "abrigo" else .04
		actor.get_node("PataE").rotation.z = sin(time * 5.0) * .26
		actor.get_node("PataD").rotation.z = -actor.get_node("PataE").rotation.z
	else:
		var flying := pose == "movimento"
		actor.position.y = lerpf(actor.position.y, 1.0 + sin(time * 4.5) * .15 if flying else .05, .13)
		var flap := sin(time * 17.0) * .84 if flying else .0
		actor.get_node("AsaE").rotation.z = flap
		actor.get_node("AsaD").rotation.z = -flap

func _update_lume(focus: Vector3, epoch: float, shelter: float, hour: float) -> void:
	var darkness := 1.0 - smoothstep(-0.15, 0.3, sin((hour - 6.0) * TAU / 24.0))
	var phase := fposmod(epoch * 0.43, TAU)
	var hovering := 0.09 + absf(sin(epoch * 2.3)) * (0.10 + darkness * 0.19)
	var free := LUME_RUINS + Vector3(cos(phase) * 0.62, hovering, sin(phase) * 0.60)
	var at := free.lerp(LUME_REFUGE + Vector3.UP * 0.075, shelter)
	var lume := _nearby("LumeDeResina", at, focus)
	if lume == null:
		return
	lume.rotation.y = lerp_angle(-phase, 1.35, shelter)
	var paddling := sin(epoch * 5.2) * (1.0 - shelter)
	lume.get_node("PataE").rotation.z = paddling * 0.30 + 0.14
	lume.get_node("PataD").rotation.z = -paddling * 0.30 - 0.14
	var glow := snappedf(0.12 + darkness * (0.76 + sin(epoch * 2.3) * 0.19), 0.05)
	if glow != _lume_glow:
		_lume_core.set_shader_parameter("glow", glow)
		_lume_glow = glow

static func _deer_position(epoch: float, shelter: float) -> Vector3:
	var phase := epoch * 0.29
	var grazing := DEER_GLADE + Vector3(cos(phase) * 0.55, 0.0, sin(phase) * 0.45)
	return grazing.lerp(DEER_REFUGE, shelter)

func _nearby(id: String, at: Vector3, focus: Vector3) -> Node3D:
	var node: Node3D = _actors.get(id)
	var distance := Vector2(at.x - focus.x, at.z - focus.z).length_squared()
	if node == null and distance <= LOAD_DISTANCE * LOAD_DISTANCE:
		node = Node3D.new()
		node.name = id
		add_child(node)
		_actors[id] = node
		match id:
			"Patrulheira": _build_ranger(node)
			"CervoDoMusgo": _build_deer(node)
			"LumeDeResina": _build_lume(node)
			_: _build_bird(node)
	elif node != null and distance > KEEP_DISTANCE * KEEP_DISTANCE:
		_actors.erase(id)
		if id == "LumeDeResina":
			_lume_core = null
		remove_child(node)
		node.queue_free()
		return null
	if node != null:
		node.global_position = at
	return node

func _build_ranger(body: Node3D) -> void:
	var linen := Color("#96986d")
	var coat := Color("#6c7651")
	var leather := Color("#483831")
	var skin := Color("#b87750")
	var trim := Color("#e1a753")
	_box(body, Vector3(0, 0.76, 0), Vector3(0.47, 0.51, 0.32), coat, "linen")
	_box(body, Vector3(0, 0.63, 0.015), Vector3(0.49, 0.13, 0.36), leather, "leather")
	_box(body, Vector3(0.04, 0.64, 0.197), Vector3(0.10, 0.11, 0.042), trim, "metal")
	_box(body, Vector3(0, 1.13, 0.018), Vector3(0.35, 0.37, 0.32), skin, "skin")
	_box(body, Vector3(0, 1.05, 0.153), Vector3(0.30, 0.09, 0.087), leather, "hair")
	_box(body, Vector3(0, 1.31, 0.0), Vector3(0.43, 0.16, 0.39), leather, "linen")
	_box(body, Vector3(0, 1.25, 0.13), Vector3(0.53, 0.055, 0.50), coat, "linen")
	_box(body, Vector3(0, 0.84, -0.24), Vector3(0.40, 0.42, 0.23), leather, "leather")
	_box(body, Vector3(0, 1.00, -0.245), Vector3(0.41, 0.095, 0.25), trim, "linen")
	var label := Geo.marker(body, Vector3(0, 1.58, 0), "RITA · PATRULHEIRA", Color("#e9c887"))
	label.font_size = 28
	label.pixel_size = 0.0045
	for side in [-1, 1]:
		var suffix := "E" if side < 0 else "D"
		_box(body, Vector3(side * 0.091, 1.17, 0.184), Vector3(0.05, 0.05, 0.022), leather, "hair")
		var arm := _pivot(body, "Braco" + suffix, Vector3(side * 0.31, 0.93, 0.0))
		_box(arm, Vector3(0, -0.13, 0), Vector3(0.17, 0.33, 0.20), linen, "linen")
		_box(arm, Vector3(0, -0.32, 0.02), Vector3(0.15, 0.13, 0.16), skin, "skin")
		var leg := _pivot(body, "Perna" + suffix, Vector3(side * 0.115, 0.56, 0.0))
		_box(leg, Vector3(0, -0.20, 0), Vector3(0.19, 0.40, 0.21), coat.darkened(0.25), "linen")
		_box(leg, Vector3(0, -0.44, 0.062), Vector3(0.205, 0.22, 0.33), leather, "leather")

func _build_deer(body: Node3D) -> void:
	var fur := Color("#aa6d45")
	var muzzle := Color("#593b34")
	var pale := Color("#eac594")
	_box(body, Vector3(0, 0.63, -0.09), Vector3(0.45, 0.40, 0.83), fur, "petals")
	_box(body, Vector3(0, 0.54, 0.08), Vector3(0.37, 0.16, 0.49), pale, "petals")
	_box(body, Vector3(0, 0.79, 0.24), Vector3(0.25, 0.42, 0.29), fur, "petals").rotation.x = 0.24
	_box(body, Vector3(0, 1.0, 0.36), Vector3(0.29, 0.26, 0.38), fur, "petals")
	_box(body, Vector3(0, 0.943, 0.56), Vector3(0.20, 0.13, 0.16), pale, "petals")
	_box(body, Vector3(0, 0.971, 0.65), Vector3(0.17, 0.08, 0.06), muzzle, "leather")
	_box(body, Vector3(0, 0.69, -0.54), Vector3(0.17, 0.095, 0.19), pale, "petals").rotation.x = 0.4
	for side in [-1, 1]:
		_box(body, Vector3(side * 0.172, 1.13, 0.28), Vector3(0.21, 0.083, 0.12), pale, "petals").rotation.z = side * 0.38
		_box(body, Vector3(side * 0.145, 1.016, 0.44), Vector3(0.031, 0.049, 0.05), muzzle, "leather")
		for index in range(3):
			var height := 0.69 + float(index % 2) * 0.065
			_box(body, Vector3(side * 0.222, height, -0.36 + float(index) * 0.13), Vector3(0.021, 0.048, 0.073), pale, "petals")
	for index in range(4):
		var side := -0.16 if index % 2 == 0 else 0.16
		var longitudinal := 0.18 if index < 2 else -0.35
		var leg := _pivot(body, "Perna%d" % index, Vector3(side, 0.55, longitudinal))
		_box(leg, Vector3(0, -0.24, 0), Vector3(0.108, 0.45, 0.125), fur.darkened(0.18), "petals")
		_box(leg, Vector3(0, -0.495, 0.035), Vector3(0.14, 0.10, 0.17), muzzle, "leather")

func _build_bird(body: Node3D) -> void:
	var plume := Color("#cb763d")
	var feather := Color("#70486a")
	_box(body, Vector3.ZERO, Vector3(0.23, 0.20, 0.29), plume, "petals")
	_box(body, Vector3(0, 0.12, 0.11), Vector3(0.16, 0.16, 0.18), plume, "petals")
	_box(body, Vector3(0, 0.08, 0.21), Vector3(0.097, 0.062, 0.088), Color("#f7d085"), "sand")
	_box(body, Vector3(0, 0.02, -0.21), Vector3(0.12, 0.046, 0.18), feather, "petals").rotation.x = 0.34
	for side in [-1, 1]:
		var wing := _pivot(body, "AsaE" if side < 0 else "AsaD", Vector3(side * 0.12, 0, -0.020))
		_box(wing, Vector3(side * 0.093, 0, 0), Vector3(0.24, 0.055, 0.19), feather, "petals")
		_box(body, Vector3(side * 0.082, 0.143, 0.16), Vector3(0.024, 0.028, 0.024), Color("#41323c"), "leather")

func _build_lume(body: Node3D) -> void:
	var rind := Color("#8d5c3e")
	var amber := Color("#f2ac48")
	var leaf := Color("#a5aa58")
	var eye := Color("#463139")
	_box(body, Vector3(0, 0.24, -0.04), Vector3(0.55, 0.28, 0.52), rind, "bark")
	_box(body, Vector3(0, 0.17, 0.0), Vector3(0.42, 0.20, 0.45), leaf.darkened(0.28), "moss")
	_box(body, Vector3(0, 0.42, -0.06), Vector3(0.44, 0.13, 0.41), rind.lightened(0.19), "bark")
	var core := _box(body, Vector3(0, 0.50, -0.02), Vector3(0.28, 0.22, 0.31), amber, "crystal")
	core.name = "Nucleo"
	_lume_core = core.material_override.duplicate() as ShaderMaterial
	core.material_override = _lume_core
	_lume_glow = -1.0
	_box(body, Vector3(0, 0.31, 0.245), Vector3(0.34, 0.23, 0.21), amber, "petals")
	_box(body, Vector3(0, 0.48, -0.275), Vector3(0.13, 0.33, 0.065), leaf, "leaves").rotation.x = -0.73
	for side in [-1, 1]:
		_box(body, Vector3(side * 0.093, 0.34, 0.354), Vector3(0.066, 0.066, 0.025), eye, "leather")
		_box(body, Vector3(side * 0.112, 0.325, 0.369), Vector3(0.022, 0.023, 0.021), amber.lightened(0.28), "crystal")
		var frond := _box(body, Vector3(side * 0.23, 0.47, -0.14), Vector3(0.33, 0.085, 0.16), leaf, "leaves")
		frond.rotation.z = side * 0.41
		frond.rotation.y = -side * 0.23
		var foot := _pivot(body, "PataE" if side < 0 else "PataD", Vector3(side * 0.20, 0.14, 0.045))
		_box(foot, Vector3(side * 0.062, -0.048, 0.045), Vector3(0.15, 0.13, 0.19), rind.darkened(0.10), "wood")

func _pivot(parent: Node3D, id: String, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = id
	pivot.position = at
	parent.add_child(pivot)
	return pivot

func _box(parent: Node3D, at: Vector3, dimensions: Vector3, pigment: Color, texture_family: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = _parts
	part.position = at
	part.scale = dimensions
	part.material_override = Art.material(pigment, texture_family, false, 0.0, 0.78, 1.35)
	parent.add_child(part)
	return part
