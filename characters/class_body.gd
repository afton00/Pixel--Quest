extends RefCounted
## Class silhouette pieces live on the same bones as the customizable body.

const Shapes = preload("res://world/cities/mesh_builder.gd")
const Art = preload("res://art/surfaces.gd")
const NAME := "TrajeDaClasse"
# Accent, material, shoulder bulk, boot cuff, strap length, chest profile.
const DESIGN := {
	"guardian": ["#c3a36f", "metal", .21, .14, .17, .33],
	"explorer": ["#76a78a", "wood", .10, .10, .39, .21],
	"arcanist": ["#a47bd1", "cloth", .14, .23, .34, .25],
	"alchemist": ["#d6a65c", "leather", .095, .13, .29, .30],
	"duelist": ["#d96878", "cloth", .13, .19, .16, .18],
	"artificer": ["#c99256", "metal", .20, .12, .30, .37],
	"druid": ["#91b776", "bark", .17, .23, .38, .28],
	"chronomancer": ["#7db5bd", "metal", .145, .22, .21, .22],
	"sentinel": ["#668fb6", "metal", .24, .18, .22, .39],
	"astral_weaver": ["#a49ae0", "crystal", .155, .25, .33, .24],
}

const BODY := {
	"alchemist": [Vector3(.52,.49,.30), .145, .13, "#605250"],
	"duelist": [Vector3(.43,.48,.23), .121, .115, "#552e44"],
	"artificer": [Vector3(.58,.50,.32), .177, .145, "#665242"],
	"druid": [Vector3(.49,.55,.26), .147, .13, "#44593b"],
	"chronomancer": [Vector3(.46,.54,.25), .125, .12, "#3e5264"],
	"sentinel": [Vector3(.62,.47,.34), .182, .17, "#384861"],
	"astral_weaver": [Vector3(.46,.58,.26), .145, .115, "#413560"],
}

static func install(slots: Dictionary, identity: String, form: int) -> void:
	if not DESIGN.has(identity):
		return
	var data: Array = DESIGN[identity]
	var pigment := Color(data[0])
	var material := str(data[1])
	var bulk := float(data[2])
	var width: float = [1.0, .88, 1.13][form]
	var chest := mount(slots.torso)
	chest.scale.x = width
	if BODY.has(identity):
		_assemble_body(slots, chest, BODY[identity], material, form)
	plate(chest, Vector3(0, .24, -.17), Vector3(data[5], .23, .083), pigment.darkened(.18), material)
	match identity:
		"guardian":
			for side: float in [-1.0, 1.0]:
				var lame := plate(chest, Vector3(side * .134, .21, -.162),
					Vector3(.139, .26, .087), pigment.darkened(.28), "metal")
				lame.rotation.z = side * .22
			plate(chest, Vector3(0, .26, -.227), Vector3(.11, .16, .06),
				pigment.lightened(.30), "metal")
		"arcanist":
			for side: float in [-1.0, 1.0]:
				var stole := plate(chest, Vector3(side * .134, .16, -.184),
					Vector3(.064, .37, .066), pigment, "cloth")
				stole.rotation.z = -side * .20
				var collar := plate(chest, Vector3(side * .098, .367, -.18),
					Vector3(.071, .214, .075), pigment.darkened(.18), "cloth")
				collar.rotation.z = -side * .99
			plate(chest, Vector3(0, .27, -.226), Vector3(.094, .094, .046),
				pigment.lightened(.34), "crystal").rotation.z = PI * .25
		"duelist", "explorer":
			var belt := plate(chest, Vector3(0, .19, -.224), Vector3(.09, .41, .031), pigment, material)
			belt.rotation.z = .60
			if identity == "explorer":
				plate(chest, Vector3(.025, .215, -.245), Vector3(.106, .097, .034),
					Color("#bc9862"), "metal").rotation.z = belt.rotation.z
		"chronomancer", "astral_weaver":
			for corner in 4:
				var angle := float(corner) * TAU / 4
				plate(chest, Vector3(cos(angle) * .10, .26 + sin(angle) * .10, -.229), Vector3(.046,.061,.036), pigment.lightened(.25), "crystal").rotation.z = angle + PI * .25
		"alchemist", "artificer":
			for x: float in [-.12, .0, .12]:
				plate(chest, Vector3(x,.075,-.228), Vector3(.067,.17,.070), pigment.lightened(.31), "crystal")
		"druid":
			for leaf in 3:
				plate(chest, Vector3((leaf - 1) * .093, .32 - leaf * .04, -.235), Vector3(.065,.18,.041), pigment.lightened(leaf * .1), "leaves").rotation.z = .42 * (leaf - 1)
		_:
			plate(chest, Vector3(0,.29,-.228), Vector3(.14,.14,.04), pigment.lightened(.28), material).rotation.z = PI * .25
	var side := 0
	for name_text in ["left", "right"]:
		var sign_x := -1.0 if side == 0 else 1.0
		var shoulder := mount(slots["shoulder_" + name_text])
		var guard := plate(shoulder, Vector3(sign_x * bulk * .37, -.055, -.025), Vector3(bulk, .145, .27), pigment, material)
		guard.rotation.z = sign_x * (.26 if identity != "sentinel" else .41)
		if identity == "guardian" and name_text == "right":
			plate(shoulder, Vector3(sign_x * .092, -.109, 0),
				Vector3(.19, .102, .24), pigment.darkened(.16), "metal").rotation.z = sign_x * .38
			plate(shoulder, Vector3(.13, -.153, 0),
				Vector3(.14, .087, .19), pigment.darkened(.31), "metal").rotation.z = .41
		elif identity == "explorer" and name_text == "left":
			plate(shoulder, Vector3(-.04, -.086, -.01),
				Vector3(.146, .22, .221), pigment.darkened(.28), "leather").rotation.z = -.31
		var glove := mount(slots["glove_" + name_text])
		plate(glove, Vector3(0, -.074, -.065), Vector3(.14, .09 + bulk * .18, .052), pigment.darkened(.25), material)
		var boot := mount(slots["boot_" + name_text])
		plate(boot, Vector3(0, .05, -.05), Vector3(.144, data[3], .055), pigment.darkened(.39), material)
		side += 1
	var attachment := mount(slots.carry)
	var pendulum := Node3D.new()
	pendulum.name = "Pendente"
	attachment.add_child(pendulum)
	pendulum.position = Vector3(.24, .20, .19)
	var length := float(data[4])
	for index in 3:
		var link := plate(pendulum, Vector3(0,-length * index / 3.0,.0), Vector3(.038,.077,.035), pigment.darkened(.31), material)
		link.rotation.y = index * PI * .5
	var end := plate(pendulum, Vector3(0,-length,.0), Vector3(.099,.13,.066), pigment, material)
	end.rotation.z = .29
	if identity == "explorer":
		var quiver := Node3D.new()
		attachment.add_child(quiver)
		quiver.position = Vector3(-.20, .24, .27)
		quiver.rotation.z = .24
		plate(quiver, Vector3.ZERO, Vector3(.14, .46, .15), pigment.darkened(.46), "wood")
		plate(quiver, Vector3(0, .197, 0), Vector3(.157, .070, .16), pigment.darkened(.21), "leather")
		for index in 3:
			plate(quiver, Vector3(-.048 + index * .045, .27, .019),
				Vector3(.022, .15, .022), pigment.lightened(.40), "wood")

static func _assemble_body(slots: Dictionary, chest: Node3D, data: Array, material: String, form: int) -> void:
	# Keep the independently customized head, hairstyle and accessory slots.
	var cloth := Color(data[3]).lightened(form * .038)
	var armored := cloth.lightened(.17)
	var trunk: Vector3 = data[0]
	var limb := float(data[1])
	var shin := float(data[2])
	_hide_piece(slots.torso)
	plate(chest, Vector3(0, .18, 0), trunk, cloth, "cloth")
	plate(chest, Vector3(0, .36, -.07), Vector3(trunk.x * .82, .15, trunk.z * .64), armored, material)
	plate(chest, Vector3(0, -.068, 0), Vector3(trunk.x * .80,.13,trunk.z * 1.04), armored.darkened(.18), material)
	for side: String in ["left", "right"]:
		for key in ["shoulder_", "glove_", "thigh_", "knee_", "boot_"]:
			_hide_piece(slots[key + side])
		plate(mount(slots["thigh_" + side]), Vector3(0,-.12,0), Vector3(limb,.247,.175), cloth, "cloth")
		plate(mount(slots["knee_" + side]), Vector3(0,-.09,-.014), Vector3(shin,.193,.156), armored, material)
		plate(mount(slots["boot_" + side]), Vector3(0,-.048,-.048), Vector3(shin * 1.12,.128,.25), cloth.darkened(.34), "leather")
		plate(mount(slots["shoulder_" + side]), Vector3(0,-.109,0), Vector3(limb * .92,.22,.155), cloth, "cloth")
		plate(mount(slots["glove_" + side]), Vector3(0,-.104,-.03), Vector3(shin,.198,.15), armored, material)

static func _hide_piece(slot: Node3D) -> void:
	var original := slot.get_node_or_null("HeroPiece") as MeshInstance3D
	if is_instance_valid(original):
		original.hide()

static func mount(slot: Node3D) -> Node3D:
	var existing := slot.get_node_or_null(NAME) as Node3D
	if is_instance_valid(existing):
		return existing
	var piece := Node3D.new()
	piece.name = NAME
	slot.add_child(piece)
	return piece

static func plate(parent: Node3D, at: Vector3, size: Vector3, color: Color, family: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = Shapes.beveled_mesh()
	part.position = at
	part.scale = size
	parent.add_child(part)
	part.material_override = Art.material(color, family)
	return part
