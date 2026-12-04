extends Node3D

const Species = preload("res://combat/creatures/species.gd")
const Art = preload("res://art/surfaces.gd")
const Shapes = preload("res://world/cities/mesh_builder.gd")
const Kit = preload("res://characters/voxel_kit.gd")
const Motion = preload("res://combat/creatures/motion_library.gd")
const Ground = preload("res://world/ground_contact.gd")
const CLIPS := Motion.CLIPS
var skeleton := Skeleton3D.new()
var animation := AnimationPlayer.new()
var bones: Array[String] = []
var model: Species
var core: BoneAttachment3D
var stone: Material
var mineral: Material
var trim: Material
var active_pose := ""
var _feet_ids: Array[int] = []
var _foot_ends: Array[Vector3] = []
var _foot_offsets := PackedFloat32Array()
var _sample_in := .0

func build(definition: Species) -> void:
	model = definition
	scale = Vector3.ONE * definition.size
	skeleton.name = "Esqueleto"
	add_child(skeleton)
	stone = Art.material(model.pigment, model.texture_family)
	mineral = Art.material(model.mineral, "crystal", false, .72, .78, 1.58)
	trim = Art.material(model.pigment.darkened(.48), "metal")
	core = _joint("tronco", Vector3(0, .64, 0))
	match model.body:
		"crab":
			_crab()
		"mantis":
			_mantis()
		"mole":
			_mole()
		"resonator":
			_resonator()
		"chorus":
			_brine_chorus()
		_:
			_anatomy()
	_accessory()
	_add_adaptation()
	_foot_offsets.resize(_feet_ids.size())
	var rests: Array[Vector3] = []
	for index in bones.size():
		rests.append(skeleton.get_bone_rest(index).origin)
	var bank := Motion.library(model.body, model.rank, bones, rests)
	animation.add_animation_library("", bank)
	add_child(animation)
	pose("repouso")

func pose(name_text: String, duration: float = 0.0, progress: float = 0.0) -> void:
	if active_pose == name_text or not animation.has_animation(name_text):
		return
	active_pose = name_text
	var length := animation.get_animation(name_text).length
	var blend := .0 if name_text in ["preparo", "mira", "ataque", "distancia", "especial", "transformacao"] else .095
	animation.play(name_text, blend, length / duration if duration > .01 else 1.0)
	if progress > 0.0:
		animation.seek(length * clampf(progress, 0.0, .99), true)

func _joint(label: String, at: Vector3, parent := -1) -> BoneAttachment3D:
	var index := skeleton.add_bone(label)
	skeleton.set_bone_parent(index, parent)
	skeleton.set_bone_rest(index, Transform3D(Basis.IDENTITY, at))
	skeleton.set_bone_pose_position(index, at)
	var attachment := BoneAttachment3D.new()
	attachment.name = "Peca" + str(index)
	attachment.bone_idx = index
	skeleton.add_child(attachment)
	bones.append(label)
	return attachment

func _part(parent: Node3D, at: Vector3, dimensions: Vector3, material: Material, form := "box") -> MeshInstance3D:
	var node := MeshInstance3D.new()
	match form:
		"gem", "round", "blade":
			var mesh: PrimitiveMesh = PrismMesh.new() if form == "blade" else CylinderMesh.new()
			if mesh is CylinderMesh:
				mesh.radial_segments = 6 if form == "gem" else 8
				mesh.rings = 1
				mesh.top_radius = .08 if form == "gem" else .50
				mesh.bottom_radius = .50
				mesh.height = 1.0
			else:
				mesh.size = Vector3.ONE
			node.mesh = mesh
		_:
			node.mesh = Shapes.beveled_mesh()
	node.position = at
	node.scale = dimensions
	node.material_override = material
	parent.add_child(node)
	Kit.outline(node)
	return node

func _feet(count: int, span: float, length: float, depth: float, towering := false) -> void:
	for side: int in [-1, 1]:
		for index in count:
			var z := (index - (count - 1) * .5) * depth
			var joint := _joint("pata_%s_%d" % ["e" if side == -1 else "d", index], Vector3(side * span * .43, .20 if towering else -.10, z), 0)
			var thigh := _part(joint, Vector3(side * length * .34, -.06, 0), Vector3(length * .78, .27, .27), stone)
			thigh.rotation.z = -.34 * side
			var shin := _part(joint, Vector3(side * length * .65, -.35, -.03), Vector3(.18, .61 if towering else .47, .20), trim, "blade")
			shin.rotation.z = .18 * side
			_feet_ids.append(joint.bone_idx)
			_foot_ends.append(Vector3(side * length * .65, -.57 if not towering else -.66, -.03))

func ground_pose(space: PhysicsDirectSpaceState3D, reference_y: float, delta: float, near := true) -> void:
	if _feet_ids.is_empty():
		return
	var applies := near and active_pose in ["repouso", "observacao", "patrulha", "caminhada", "corrida", "fuga", "defesa", "respiracao"]
	_sample_in -= delta
	if applies and _sample_in <= .0:
		_sample_in = .10
		for index in _feet_ids.size():
			var bone := _feet_ids[index]
			var point := skeleton.to_global(skeleton.get_bone_global_pose(bone) * _foot_ends[index])
			point.y = reference_y
			_foot_offsets[index] = clampf(Ground.offset(space, point, .32, .39) / scale.y, -.19, .20)
	for index in _feet_ids.size():
		var bone := _feet_ids[index]
		var rest := skeleton.get_bone_rest(bone).origin
		var foot_pose := skeleton.get_bone_pose_position(bone)
		var target := rest.y + (_foot_offsets[index] if applies else .0)
		foot_pose.y = lerpf(foot_pose.y, target, 1.0 - exp(-17.0 * delta))
		skeleton.set_bone_pose_position(bone, foot_pose)

func _eyes(parent: Node3D, y: float, z: float, span: float) -> void:
	for side: int in [-1, 1]:
		_part(parent, Vector3(side * span, y, z), Vector3(.11, .08, .08), mineral)

func _crab() -> void:
	_part(core, Vector3.ZERO, Vector3(1.06, .48, .87), stone, "round")
	_part(core, Vector3(0, .30, -.10), Vector3(.79, .53, .70), mineral, "gem")
	_feet(2, .91, .66, .51)
	_eyes(core, -.04, .43, .17)
	var shovel := _joint("garra", Vector3(.47, -.12, .33), 0)
	_part(shovel, Vector3(.14, .01, .26), Vector3(.23, .25, .66), trim)
	_part(shovel, Vector3(.32, -.12, .58), Vector3(.44, .15, .53), stone, "blade")
	_part(shovel, Vector3(.32, .04, .50), Vector3(.20, .28, .21), mineral, "gem")

func _mantis() -> void:
	_part(core, Vector3(0, .14, -.29), Vector3(.46, .43, 1.19), stone, "blade")
	_part(core, Vector3(0, .36, .21), Vector3(.43, .74, .51), stone, "gem")
	_part(core, Vector3(0, .66, .38), Vector3(.44, .22, .42), trim)
	_eyes(core, .68, .58, .15)
	_feet(3, .47, .57, .43, true)
	for side: int in [-1, 1]:
		var arm := _joint("lamina_%d" % side, Vector3(.29 * side, .40, .40), 0)
		_part(arm, Vector3(side * .19, -.23, .31), Vector3(.21, .77, .28), mineral, "blade").rotation.x = -.38
		_part(arm, Vector3(.03 * side, .50, .25), Vector3(.055, .50, .06), mineral).rotation.z = -.30 * side

func _mole() -> void:
	_part(core, Vector3(0, -.02, -.12), Vector3(1.20, .77, 1.25), stone, "round")
	_feet(2, .95, .55, .54)
	for index in 4:
		_part(core, Vector3((index % 2 - .5) * .54, .38, (index / 2 - .5) * .52), Vector3(.51, .45, .47), trim, "gem")
	var drill := _joint("broca", Vector3(0, -.11, .49), 0)
	for index in 3:
		var diameter := .48 - index * .12
		_part(drill, Vector3(0, 0, .12 + index * .15), Vector3(diameter, .26, diameter), stone, "gem").rotation.x = PI * .5
	_eyes(drill, .06, .05, .28)
	if model.rank == "mini":
		for side: int in [-1, 1]:
			var wedge := _joint("escora_%d" % side, Vector3(side * .65, .37, -.28), 0)
			_part(wedge, Vector3(side * .11, .10, -.13), Vector3(.38, .75, .56), stone, "blade").rotation.z = side * -.31
		_part(core, Vector3(0, .68, -.23), Vector3(.59, .33, .46), mineral, "round")

func _resonator() -> void:
	var prism := _joint("prisma", Vector3(0, .67, 0), 0)
	_part(prism, Vector3(0, .05, 0), Vector3(.48, 1.78, .48), mineral, "gem")
	_part(prism, Vector3(0, -.03, 0), Vector3(.57, .70, .57), mineral, "gem").rotation.x = PI
	_part(core, Vector3(0, -.42, 0), Vector3(1.61, .44, 1.61), trim, "round")
	_part(core, Vector3(0, -.225, 0), Vector3(1.27, .12, 1.27), mineral, "round")
	_part(core, Vector3(0, -.145, 0), Vector3(1.13, .18, 1.13), stone, "round")
	for index in 4:
		var angle := index * TAU / 4.0
		var arm := _joint("braco_%d" % index, Vector3(sin(angle) * .70, .29, cos(angle) * .70), 0)
		var mount := _part(arm, Vector3(sin(angle) * .18, -.19, cos(angle) * .18), Vector3(.48, .84, .43), stone, "blade")
		mount.rotation.y = angle
		for segment in 2:
			var offset := angle + segment * .33
			var ring := _part(arm, Vector3(sin(offset) * .26, .54 + segment * .26, cos(offset) * .26), Vector3(.51, .23, .35), stone)
			ring.rotation.y = offset
			_part(arm, ring.position + Vector3.UP * .12, Vector3(.40, .07, .33), mineral)

func _brine_chorus() -> void:
	_part(core, Vector3(0, -.37, 0), Vector3(1.72, .31, 1.49), trim, "round")
	_part(core, Vector3(0, -.13, 0), Vector3(1.41, .22, 1.22), stone, "round")
	var collector := _joint("coletor", Vector3(0, .31, 0), 0)
	_part(collector, Vector3.ZERO, Vector3(.55, .56, .55), trim, "round")
	_part(collector, Vector3.UP * .21, Vector3(.36, .51, .36), mineral, "gem")
	for index in 3:
		var angle := index * TAU / 3.0
		var branch := Vector3(sin(angle), 0, cos(angle))
		var tube := _joint("coluna_%d" % index, branch * .48 + Vector3.UP * .47, 0)
		var height := .98 + .22 * index
		var column := _part(tube, Vector3.UP * .23, Vector3(.36, height, .36), stone, "round")
		column.rotation.z = sin(angle) * .18
		for rib in 3:
			var band := _part(tube, column.position + column.basis.y * (rib - 1) * height * .24,
				Vector3(.45, .083, .45), trim, "round")
			band.rotation.z = column.rotation.z
		_part(tube, Vector3(0, height * .57, 0), Vector3(.34, .54, .34), mineral, "gem")
		_part(tube, branch * .18 - Vector3.UP * .28, Vector3(.46, .20, .40), trim)
		var claw := _joint("ancora_%d" % index, branch * .77 - Vector3.UP * .16, 0)
		var arm := _part(claw, branch * .25 - Vector3.UP * .22, Vector3(.34, .54, .80), stone, "blade")
		arm.rotation.y = angle
		arm.rotation.x = -.31
		_part(claw, branch * .45 - Vector3.UP * .26, Vector3(.31, .30, .31), mineral, "gem")
		var parent := claw.bone_idx
		for segment in 2:
			var tentacle := _joint("tentaculo_%d" % (index * 2 + segment), branch * .32 - Vector3.UP * .085, parent)
			_part(tentacle, branch * .14, Vector3(.20, .18, .31), stone, "round").rotation.y = angle
			parent = tentacle.bone_idx

func _anatomy() -> void:
	match model.body:
		"beast", "dragon", "corrupted":
			_part(core, Vector3(0, 0, -.12), Vector3(.67, .62, 1.21), stone, "round")
			_feet(2, .68, .54, .84)
			var skull := _joint("focinho", Vector3(0, .16, .57), 0)
			_part(skull, Vector3.ZERO, Vector3(.47, .46, .59), stone, "blade")
			_eyes(skull, .10, .28, .16)
			var jaw := _joint("mandibula", Vector3(0, -.17, .02), skull.bone_idx)
			_part(jaw, Vector3(0, -.03, .10), Vector3(.37, .12, .37), trim, "blade")
			_tail()
			if model.body == "dragon":
				_wings(.72, true)
			if model.body == "corrupted":
				for side: int in [-1, 1]:
					_part(core, Vector3(side * .31, .33, -.28), Vector3(.28, .67, .32), mineral, "gem").rotation.z = side * -.38
		"sprout", "golem", "automaton", "guardian":
			var torso := 1.02 if model.body == "golem" else .71
			_part(core, Vector3(0, .33, 0), Vector3(torso, .78, .54), stone, "round" if model.body == "sprout" else "box")
			_part(core, Vector3(0, .92, .07), Vector3(.50, .43, .46), trim, "gem" if model.body == "sprout" else "box")
			_eyes(core, .93, .29, .16)
			for side: int in [-1, 1]:
				var shoulder := _joint("braco_%d" % side, Vector3(side * torso * .53, .57, 0), 0)
				var hand := .49 if model.body == "golem" else .28
				_part(shoulder, Vector3(side * .14, -.22, 0), Vector3(hand, .63, .33), stone)
				var leg := _joint("pata_%d" % side, Vector3(side * .23, -.06, 0), 0)
				_part(leg, Vector3(0, -.31, 0), Vector3(.27, .64, .28), trim)
			if model.body == "guardian":
				_part(core, Vector3(.47, .15, .23), Vector3(.49, .82, .27), mineral, "round")
			if model.body == "automaton":
				_part(core, Vector3(0, .38, .31), Vector3(.34, .30, .18), mineral, "round")
		"fish", "burrower", "frost":
			for index in (5 if model.body == "burrower" else 3):
				var width := .61 - index * .06
				var segment := _joint("cauda_%d" % index, Vector3(0, -.08, .32 - index * .27), 0)
				_part(segment, Vector3.ZERO, Vector3(width, .43, .56), stone, "round")
				if model.body == "frost":
					_part(segment, Vector3(0, .19, 0), Vector3(.26, .54, .27), mineral, "gem")
			_eyes(core, .01, .62, .20)
			if model.body == "fish":
				_wings(.30, false)
			else:
				_feet(2, .52, .50, .48)
		"elemental", "volcanic", "arcane", "astral":
			_part(core, Vector3(0, .26, 0), Vector3(.66, .98, .66), mineral, "gem")
			for index in (5 if model.body == "astral" else 3):
				var angle := float(index) * TAU / (5.0 if model.body == "astral" else 3.0)
				var orbit := _joint("orbita_%d" % index, Vector3(.63 * sin(angle), .09 + index * .13, .63 * cos(angle)), 0)
				_part(orbit, Vector3(0, .07, 0), Vector3(.33, .58, .32), stone, "gem").rotation.z = angle * .26
			if model.body == "volcanic":
				_part(core, Vector3(0, -.35, 0), Vector3(.94, .30, .94), trim, "round")
			if model.body == "arcane":
				_wings(.47, true)
			_eyes(core, .34, .28, .15)

func _tail() -> void:
	var parent := 0
	var segments := 5 if model.body == "dragon" else 3
	for index in segments:
		var rest := Vector3(0, .08, -.61) if index == 0 else Vector3(0, .045, -.26)
		var joint := _joint("cauda_%d" % index, rest, parent)
		_part(joint, Vector3(0, 0, -.095), Vector3(.32 - index * .048, .24 - .027 * index, .37), trim)
		parent = joint.bone_idx

func _wings(span: float, broad: bool) -> void:
	for side: int in [-1, 1]:
		var wing := _joint("asa_%d" % side, Vector3(side * .35, .27, -.13), 0)
		var ray := _part(wing, Vector3(side * span * .50, 0, -.17), Vector3(span, .14 if broad else .10, .77 if broad else .49), mineral, "blade")
		ray.rotation.y = side * -.31
		_part(wing, Vector3(side * span * .52, .07, -.13), Vector3(span, .16, .16), stone)

func _accessory() -> void:
	match model.feature:
		"chifres":
			for side: int in [-1, 1]:
				_part(core, Vector3(side * .23, .63, .36), Vector3(.16, .58, .18), mineral, "gem").rotation.z = side * -.26
		"espinhos":
			for index in 5:
				_part(core, Vector3(0, .47 - index * .045, .43 - index * .22), Vector3(.22, .49, .24), mineral, "gem")
		"leque":
			for index in range(-2, 3):
				_part(core, Vector3(index * .16, .33, -.62), Vector3(.16, .61, .20), mineral, "blade").rotation.z = index * .31
		"armadura":
			for side: int in [-1, 1]:
				_part(core, Vector3(side * .41, .31, .17), Vector3(.52, .38, .43), trim, "round").rotation.z = side * -.29
		"antenas":
			for side: int in [-1, 1]:
				_part(core, Vector3(side * .15, .55, .37), Vector3(.07, .71, .08), mineral).rotation.z = side * -.27
		"luz":
			for index in range(-1, 2):
				_part(core, Vector3(index * .23, .02, .52), Vector3(.16, .22 + absf(index) * .08, .14), mineral, "gem")
		"crista":
			_part(core, Vector3(0, .59, -.06), Vector3(.22, .54, .82), mineral, "blade")

func _add_adaptation() -> void:
	if model.structure == 0:
		return
	var index := model.structure - 1
	var group := index / 7
	var form := index % 7
	var plate_count := 2 + (form % 3)
	var width := .14 + float(form % 2) * .055
	var rows := 1 + (group % 3)
	for row in rows:
		for plate in plate_count:
			var center := plate - (plate_count - 1) * .5
			var at := Vector3(center * (.23 + float(group / 3) * .045), .45 + row * .105 + float(group) * .009, -.18 - row * (.13 + float(form) * .014))
			var joint := _joint("ornamento_%d_%d" % [row, plate], at, 0)
			match group:
				0, 1, 9:
					var tuft := _part(joint, Vector3.UP * .08, Vector3(width, .32, .24 + row * .09), stone, "blade")
					tuft.rotation.x = -.36 - float(form) * .075
				2, 8, 11:
					var clasp := _part(joint, Vector3(0, .045, -.035), Vector3(.29, .14 + float(form) * .021, width), trim)
					clasp.rotation.z = center * .23
				3, 4, 10:
					_part(joint, Vector3(center * .10, .07, -.07), Vector3(width * 1.22, .25, .36), mineral, "blade").rotation.z = -.41 * center
				_:
					var prism := _part(joint, Vector3(0, .13, 0), Vector3(width, .35 + .03 * form, width), mineral, "gem")
					prism.rotation.x = .34 + .09 * row
					prism.rotation.z = -.31 * center
