extends Node3D

const Species = preload("res://combat/creatures/species.gd")
const Art = preload("res://art/surfaces.gd")
const Kit = preload("res://characters/voxel_kit.gd")
const CLIPS := {
	"repouso": [1.8, .03, true], "caminhada": [.78, .24, true], "corrida": [.48, .43, true],
	"patrulha": [1.0, .19, true], "ataque": [.38, .62, false], "especial": [.60, .85, false],
	"preparo": [.84, .48, false], "defesa": [.56, .34, false], "dano": [.30, .30, false],
	"atordoamento": [.56, .31, true], "fuga": [.45, .53, true], "derrota": [.75, 1.22, false],
}
var skeleton := Skeleton3D.new()
var animation := AnimationPlayer.new()
var bones: Array[String] = []
var model: Species
var core: BoneAttachment3D
var stone: Material
var mineral: Material
var trim: Material
var active_pose := ""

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
	var bank := AnimationLibrary.new()
	for label: String in CLIPS:
		bank.add_animation(label, _clip(label))
	animation.add_animation_library("", bank)
	add_child(animation)
	pose("repouso")

func pose(name_text: String, duration: float = 0.0) -> void:
	if active_pose == name_text:
		return
	active_pose = name_text
	var length := animation.get_animation(name_text).length
	animation.play(name_text, .085, length / duration if duration > .01 else 1.0)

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
			node.mesh = BoxMesh.new()
			node.mesh.size = Vector3.ONE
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
	_part(core, Vector3(0, .72, 0), Vector3(.48, 1.78, .48), mineral, "gem")
	_part(core, Vector3(0, .64, 0), Vector3(.57, .70, .57), mineral, "gem").rotation.x = PI
	_part(core, Vector3(0, -.42, 0), Vector3(1.61, .44, 1.61), trim, "round")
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
	for index in 3:
		var angle := index * TAU / 3.0
		var branch := Vector3(sin(angle), 0, cos(angle))
		var tube := _joint("coluna_%d" % index, branch * .48 + Vector3.UP * .47, 0)
		var height := .98 + .22 * index
		var column := _part(tube, Vector3.UP * .23, Vector3(.36, height, .36), stone, "round")
		column.rotation.z = sin(angle) * .18
		_part(tube, Vector3(0, height * .57, 0), Vector3(.34, .54, .34), mineral, "gem")
		_part(tube, branch * .18 - Vector3.UP * .28, Vector3(.46, .20, .40), trim)
		var claw := _joint("ancora_%d" % index, branch * .77 - Vector3.UP * .16, 0)
		var arm := _part(claw, branch * .25 - Vector3.UP * .22, Vector3(.34, .54, .80), stone, "blade")
		arm.rotation.y = angle
		arm.rotation.x = -.31
		_part(claw, branch * .45 - Vector3.UP * .26, Vector3(.31, .30, .31), mineral, "gem")

func _anatomy() -> void:
	match model.body:
		"beast", "dragon", "corrupted":
			_part(core, Vector3(0, 0, -.12), Vector3(.67, .62, 1.21), stone, "round")
			_feet(2, .68, .54, .84)
			var skull := _joint("focinho", Vector3(0, .16, .57), 0)
			_part(skull, Vector3.ZERO, Vector3(.47, .46, .59), stone, "blade")
			_eyes(skull, .10, .28, .16)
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
	for index in 3:
		var joint := _joint("cauda_%d" % index, Vector3(0, .08 + index * .05, -.61 - index * .25), 0)
		_part(joint, Vector3.ZERO, Vector3(.32 - index * .06, .24, .50), trim)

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

func _clip(label: String) -> Animation:
	var settings: Array = CLIPS[label]
	var clip := Animation.new()
	clip.length = float(settings[0]) * (1.16 if model.body in ["mole", "golem", "resonator"] else 1.0)
	clip.loop_mode = Animation.LOOP_LINEAR if settings[2] else Animation.LOOP_NONE
	var amplitude := float(settings[1])
	var trunk_track := clip.add_track(Animation.TYPE_POSITION_3D)
	clip.track_set_path(trunk_track, NodePath("Esqueleto:tronco"))
	var float_body := model.body in ["astral", "elemental", "arcane", "resonator", "chorus", "fish"]
	var bob := .13 if float_body else (amplitude * .23)
	var stance := Vector3(0, .64, 0)
	var contraction := -.20 if label in ["defesa", "preparo", "fuga"] else bob
	clip.position_track_insert_key(trunk_track, 0.0, stance)
	clip.position_track_insert_key(trunk_track, clip.length * .40, stance + Vector3.UP * contraction)
	clip.position_track_insert_key(trunk_track, clip.length, stance - (Vector3.UP * .38 if label == "derrota" else Vector3.ZERO))
	for index in bones.size():
		var bone := bones[index]
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, NodePath("Esqueleto:" + bone))
		var sign_axis := 1.0 if index % 2 == 0 else -1.0
		var axis := Vector3.FORWARD if bone.begins_with("asa") or bone.begins_with("orbita") else Vector3.RIGHT
		var arc := amplitude * (1.0 if index > 0 else .31)
		if bone.begins_with("ornamento"):
			arc *= .21
		if bone.begins_with("asa") and label in ["corrida", "fuga", "especial"]:
			arc *= 1.62
		if (bone.begins_with("lamina") or bone == "garra" or bone.begins_with("braco")) and label in ["ataque", "especial"]:
			arc *= 1.25
		if bone == "broca" and label in ["preparo", "ataque", "especial"]:
			axis = Vector3.FORWARD
			arc *= 2.0
		if label == "derrota":
			clip.rotation_track_insert_key(track, 0, Quaternion.IDENTITY)
			clip.rotation_track_insert_key(track, clip.length, Quaternion(Vector3.FORWARD, amplitude if index == 0 else arc * sign_axis))
		else:
			clip.rotation_track_insert_key(track, 0, Quaternion.IDENTITY)
			clip.rotation_track_insert_key(track, clip.length * .25, Quaternion(axis, arc * sign_axis))
			clip.rotation_track_insert_key(track, clip.length * .68, Quaternion(axis, -arc * sign_axis * (.58 if settings[2] else .24)))
			clip.rotation_track_insert_key(track, clip.length, Quaternion.IDENTITY)
	return clip
