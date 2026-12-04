extends Node3D
## A textured articulated voxel model assembled from the resident's wardrobe.

const Builder = preload("res://world/cities/mesh_builder.gd")
const Routine = preload("res://characters/npcs/resident_routine.gd")
const Profession = preload("res://characters/npcs/profession_motion.gd")
const LineMotion = preload("res://characters/npcs/resident_performance.gd")
const Props = preload("res://characters/npcs/resident_props.gd")
const BOOT := Color("#43363d")
const EYE := Color("#292631")

var hips: Node3D
var head: Node3D
var body: Node3D
var hands: Array[Node3D] = []
var feet: Array[Node3D] = []
var tool: Node3D
var stride := .72
var leg := .44
var _phase := 0.0
var _clock := 0.0
var _signature := 0
var _work_pose := ""
var work_override := -1
var _eyes: Array[Node3D] = []
var _mouth: Node3D
var _brows: Array[Node3D] = []
var performance: Dictionary = {}
var cue_age := .0
var carrying := false
var visible_characters := -1
var _terrain := ""
var _seated := .0
var _stool: Node3D
var _props: Dictionary[String, Node3D] = {}
var _current_prop: Node3D

func build(citizen: Dictionary) -> void:
	var design: Array = citizen.design
	_signature = int(design[0])
	_work_pose = Profession.for_resident(citizen)
	_terrain = citizen.get("region", "")
	var shape: int = design[1]
	var hair_mode: int = design[2]
	var garment: int = design[3]
	var accent: int = design[4]
	var frame: int = design[5]
	var coat := Color(design[6])
	var piping := Color(design[7])
	var skin := Color(design[8])
	var hair_colors := [Color("#352732"), Color("#563d37"), Color("#ad513a"), Color("#9e806e"), Color("#624231"), Color("#bcb1ad")]
	var hair: Color = hair_colors[hair_mode]
	var width := .36 + frame * .027
	var height := 1.41 + shape * .032
	var torso_height := height - .95
	leg = .41 + shape * .015
	stride = .66 + frame * .058
	hips = pivot(self, Vector3.ZERO)
	body = pivot(hips, Vector3(0, leg + .03, 0))
	head = pivot(body, Vector3(0, torso_height + .02, .01))
	var cut := Builder.new()
	cut.use_world_coordinates = false
	cut.bevel(Vector3(0, torso_height * .48, 0), Vector3(width, torso_height, .24 + frame * .015), coat, "linen")
	cut.box(Vector3(0, .12, .02), Vector3(width + .025, .073, .29), BOOT, "leather")
	cut.box(Vector3(.036, .124, .17), Vector3(.10, .068, .036), piping, "metal")
	var shoulder := torso_height * .86
	match garment:
		0:
			cut.box(Vector3(0, shoulder, .08), Vector3(width + .14, .13, .25), piping, "linen")
			cut.box(Vector3(-.15, shoulder - .19, .15), Vector3(.12, .35, .052), piping, "linen")
		1:
			cut.box(Vector3(0, shoulder - .08, -.12), Vector3(width + .11, .31, .15), coat.darkened(.28), "leather")
			cut.box(Vector3(0, .30, .15), Vector3(.09, .29, .04), piping, "leather")
		2:
			cut.box(Vector3(.058, .185, .151), Vector3(width * .84, .31, .06), piping.darkened(.32), "leather")
			cut.box(Vector3(-.085, .31, .166), Vector3(.08, .25, .031), piping, "linen", Basis(Vector3.BACK, .24))
		3:
			cut.box(Vector3(0, .15, -.04), Vector3(width + .11, torso_height * .54, .33), coat.darkened(.28), "linen")
			cut.box(Vector3(0, shoulder + .015, 0), Vector3(width + .14, .10, .30), piping, "linen")
		4:
			for side: float in [-1.0, 1.0]:
				cut.box(Vector3(side * (width * .5 - .03), .31, .17), Vector3(.074, .35, .041), piping,
					"linen", Basis(Vector3.BACK, side * .15))
			cut.box(Vector3(0, shoulder + .02, .14), Vector3(.134, .09, .072), piping, "metal")
		_:
			cut.box(Vector3(0, shoulder - .11, -.17), Vector3(width * .75, .39, .16), coat.darkened(.38), "linen")
			cut.box(Vector3(.02, shoulder - .06, .16), Vector3(.145, .089, .053), piping, "crystal")
	for i in 3:
		var x := (i - 1) * .05
		cut.box(Vector3(x, .24 + (i % 2) * .07, .169), Vector3(.027, .024, .021), piping, "metal")
	cut.finish(body)
	make_face(shape, hair_mode, accent, frame, skin, hair, coat, piping)
	for n in 2:
		var side := -1.0 if n == 0 else 1.0
		var arm := pivot(body, Vector3(side * (width * .5 + .069), shoulder, 0))
		hands.append(arm)
		var model := Builder.new()
		model.use_world_coordinates = false
		model.bevel(Vector3(0, -.122, 0), Vector3(.139 + frame * .018, .24, .18), coat, "linen")
		model.box(Vector3(0, -.23, .015), Vector3(.155, .064, .176), piping, "linen")
		model.bevel(Vector3(0, -.282, .023), Vector3(.123, .122, .13), skin, "skin")
		model.finish(arm, 0, false)
		var foot := pivot(hips, Vector3(side * width * .29, 0, 0))
		feet.append(foot)
		model.bevel(Vector3(0, leg * .56, .0), Vector3(width * .43, leg * .96, .18), coat.darkened(.30), "linen")
		model.bevel(Vector3(0, .071, .042), Vector3(width * .49, .14, .23), BOOT, "leather")
		model.box(Vector3(0, .108, .12), Vector3(.085, .038, .041), piping.darkened(.26), "metal")
		model.finish(foot, 0, false)
	make_accessory(accent, piping, coat)

func make_face(shape: int, hair_mode: int, accent: int, frame: int, skin: Color, hair: Color, coat: Color, piping: Color) -> void:
	var face := Builder.new()
	face.use_world_coordinates = false
	var width := .263 + frame * .022
	face.bevel(Vector3(0, .143, 0), Vector3(width, .288 + shape * .003, .257), skin, "skin")
	face.bevel(Vector3(0, .134, .147), Vector3(.076, .081, .072), skin.lightened(.12), "skin")
	_mouth = pivot(head, Vector3(0, .062, .151))
	var mouth_mesh := Builder.new()
	mouth_mesh.use_world_coordinates = false
	mouth_mesh.box(Vector3.ZERO, Vector3(.084, .023, .026), skin.darkened(.41), "skin")
	mouth_mesh.finish(_mouth, 0, false)
	for side: float in [-1.0, 1.0]:
		face.box(Vector3(side * width * .55, .136, .02), Vector3(.051, .088, .100), skin, "skin")
		face.box(Vector3(side * .072, .176, .139), Vector3(.061, .031, .025), Color("#d0b9a0"), "skin")
		var eye := pivot(head, Vector3(side * .081, .177, .164))
		var pupil := Builder.new()
		pupil.use_world_coordinates = false
		pupil.box(Vector3.ZERO, Vector3(.028, .032, .030), EYE, "skin")
		pupil.finish(eye, 0, false)
		_eyes.append(eye)
		var brow := pivot(head, Vector3(side * .071, .212, .159))
		var expression := Builder.new()
		expression.use_world_coordinates = false
		expression.box(Vector3.ZERO, Vector3(.071, .021, .026), hair.darkened(.19), "hair")
		expression.finish(brow, 0, false)
		_brows.append(brow)
		if accent % 3 == 0:
			face.box(Vector3(side * width * .61, .099, .035), Vector3(.028, .061, .035), piping, "metal")
	face.box(Vector3(0, .257, -.055), Vector3(width + .041, .149, .226), hair, "hair")
	match hair_mode:
		0:
			face.box(Vector3(.075, .250, .083), Vector3(.20, .121, .149), hair, "hair", Basis(Vector3.BACK, -.18))
		1:
			for lock in 4:
				face.box(Vector3((lock - 1.5) * .068, .282 + (lock % 2) * .032, .055), Vector3(.090, .143, .158), hair.lightened(lock * .038), "hair")
		2:
			face.box(Vector3(0, .19, -.139), Vector3(width + .049, .197, .10), hair, "hair")
			face.box(Vector3(.14, .075, -.088), Vector3(.081, .25, .10), hair, "hair")
		3:
			face.box(Vector3(-.12, .122, -.086), Vector3(.10, .22, .134), hair, "hair")
			face.box(Vector3(-.13, .008, -.12), Vector3(.094, .126, .088), piping, "linen")
		4:
			face.box(Vector3(0, .24, .077), Vector3(width + .03, .096, .164), hair, "hair")
			face.box(Vector3(0, .296, -.16), Vector3(.17, .12, .13), hair, "hair")
		_:
			face.box(Vector3(0, .060, .07), Vector3(width * .95, .132, .181), hair, "hair")
			face.box(Vector3(0, -.012, .109), Vector3(.124, .059, .10), hair, "hair")
	match accent % 7:
		0:
			face.box(Vector3(0, .296, .03), Vector3(width + .14, .076, .35), coat, "linen")
			face.box(Vector3(0, .351, -.031), Vector3(width + .09, .076, .260), coat.lightened(.14), "linen")
		1:
			face.box(Vector3(0, .266, .03), Vector3(width + .079, .073, .29), piping, "linen")
		2:
			for side: float in [-1.0, 1.0]:
				face.drum(Vector3(side * .079, .219, .149), Vector3(.118, .055, .119), piping, "metal", 8, Basis(Vector3.RIGHT, PI * .5))
				face.box(Vector3(side * .079, .216, .179), Vector3(.064, .061, .021), Color("#89adb0"), "crystal")
		3:
			for side: float in [-1.0, 1.0]:
				face.box(Vector3(side * .079, .178, .174), Vector3(.112, .082, .019), piping.darkened(.31), "metal")
				face.box(Vector3(side * .079, .178, .187), Vector3(.075, .049, .012), Color("#8eb9b4"), "crystal")
		4:
			face.drum(Vector3(0, .298, 0), Vector3(width + .28, .049, .39), piping, "linen", 8)
			face.box(Vector3(0, .36, 0), Vector3(width - .015, .136, .21), piping.darkened(.11), "linen")
		5:
			face.box(Vector3(0, .299, 0), Vector3(width + .14, .073, .39), coat, "linen")
			face.box(Vector3(0, .362, -.051), Vector3(width, .107, .23), coat, "linen")
			face.box(Vector3(0, .451, -.068), Vector3(.125, .104, .137), coat, "linen")
		_:
			face.box(Vector3(0, .307, 0), Vector3(width + .10, .11, .31), coat, "metal")
			face.box(Vector3(0, .302, .172), Vector3(.071, .077, .050), piping, "crystal", Basis.IDENTITY, .24)
	face.finish(head, 0, false)

func make_accessory(accent: int, piping: Color, coat: Color) -> void:
	tool = pivot(hands[1], Vector3(0, -.318, .06))
	var outfit := Builder.new()
	outfit.use_world_coordinates = false
	match _work_pose:
		"read", "write", "teach":
			outfit.box(Vector3(0, .02, .076), Vector3(.233, .043, .25), coat.darkened(.21), "leather")
			outfit.box(Vector3(0, .049, .071), Vector3(.211, .035, .22), piping.lightened(.27), "linen")
			outfit.box(Vector3(.017, .071, .07), Vector3(.033, .012, .217), coat, "leather")
		"craft", "forge", "guard", "engineer", "patrol":
			outfit.box(Vector3(0, .017, .14), Vector3(.076, .078, .34), BOOT, "wood")
			outfit.box(Vector3(0, .026, .28), Vector3(.225, .113, .134), piping, "metal")
		"experiment", "research":
			outfit.drum(Vector3(0, .062, .081), Vector3(.112, .18, .11), Color("#6eaba2"), "crystal", 6)
			outfit.box(Vector3(0, .164, .081), Vector3(.063, .035, .063), piping, "wood")
		"gather", "eat", "market":
			outfit.drum(Vector3(0, .105, .095), Vector3(.223, .174, .214), piping, "wood", 6)
			for n in 3:
				outfit.box(Vector3((n - 1) * .051, .218, .081), Vector3(.045, .098, .047), Color("#819755").lightened(n * .05), "leaves")
		"farm", "fish":
			outfit.box(Vector3(0, .025, .15), Vector3(.048, .058, .59), BOOT, "wood")
			if _work_pose == "farm":
				outfit.box(Vector3(0, .03, .43), Vector3(.22, .077, .10), piping, "metal")
		_:
			outfit.box(Vector3(0, .03, .13), Vector3(.093, .091, .215 + .014 * (accent % 4)), piping, "linen")
	outfit.finish(tool, 0, false)

func work_actions() -> Array:
	return Profession.ROUTINES.get(_work_pose, [])

func _show_prop(kind: String) -> void:
	if _current_prop != null:
		_current_prop.hide()
	if kind.is_empty():
		return
	if not _props.has(kind):
		var handle := pivot(hands[1], tool.position)
		Props.build(handle, kind, _terrain)
		_props[kind] = handle
	_current_prop = _props[kind]
	_current_prop.show()

func move_pose(delta: float, moved: float, state: int, walking_speed: float) -> void:
	_clock += delta
	var t := _clock + _signature * .23
	var moving := walking_speed > .13
	var running := walking_speed > 2.22
	var action := "idle"
	if moving:
		action = "run" if running else "walk"
	else:
		match state:
			Routine.State.WORK, Routine.State.GUARD: action = _work_pose
			Routine.State.TALK, Routine.State.MEET: action = "talk"
			Routine.State.GREET: action = "gesture"
			Routine.State.STUDY: action = "read"
			Routine.State.MARKET: action = "market" if _work_pose == "market" else "eat"
			Routine.State.SLEEP, Routine.State.REST: action = "rest"
			Routine.State.WAKE, Routine.State.SHELTER, Routine.State.RUN: action = "react"
	var stage_count: int = Profession.ROUTINES.get(action, []).size()
	var interval := 3.2 if _terrain in ["mountain_kingdom", "giants_canyon"] else 4.4 if _terrain == "ancestral_marsh" else 4.0
	var phase := work_override if work_override in range(stage_count) else posmod(floori(t / interval), maxi(1, stage_count))
	var occupation := Profession.work_cycle(action, t, phase)
	var prop := Props.for_action(_work_pose, "carry" if carrying and moving else action, phase, _terrain) if stage_count > 0 or action in ["read", "eat"] or (carrying and moving) else ""
	_show_prop(prop)
	tool.visible = prop.is_empty() and action in ["write", "craft", "guard", "experiment", "gather", "work"]
	if moving:
		_phase = fposmod(_phase + moved / (stride * (1.24 if running else 1.0)), 1.0)
	var arm := Vector3.ZERO
	var other := Vector3.ZERO
	var nod := Vector3(sin(t * 1.7) * .045, sin(t * .65) * .14, 0)
	var lift := sin(t * 2.0) * .016
	var lean := 0.0
	match action:
		"walk", "run":
			arm.x = sin(_phase * TAU) * (.68 if running else .38)
			other.x = -arm.x
			lift = absf(sin(_phase * TAU)) * (.078 if running else .039)
			lean = -.16 if running else -.035
		"talk", "gesture":
			arm = Vector3(-.75 + sin(t * 4.3) * .23, .11, -.33 + sin(t * 2.4) * .23)
			other.x = -.26 + sin(t * 3.7) * .18
			nod.x += sin(t * 4.2) * .10
		"read":
			arm.x = -.97
			other.x = -.85
			nod.x = .30
		"write":
			arm.x = -.87 + sin(t * 10.8) * .075
			other.x = -1.03
			nod.x = .23
		"craft", "guard":
			var swing := pow(.5 + .5 * sin(t * (6.6 if action == "craft" else 2.6)), 2)
			arm.x = -1.45 * swing
			other.x = -.34
			lean = swing * .17
		"gather":
			lean = .24 + sin(t * 3.4) * .22
			arm.x = -.57 - sin(t * 3.4) * .56
			lift = -.07
		"eat":
			arm.x = -.87 - (.5 + .5 * sin(t * 2.8)) * .55
			nod.x = .14
		"experiment", "work":
			arm.x = -.77 + sin(t * 3.1) * .35
			other.x = -.65 + cos(t * 3.1) * .19
			nod.x = .16
		"react":
			arm.z = -.35 + sin(t * 6.0) * .18
			other.z = .33
			nod.y *= 2
		"rest":
			lift = .17 if state == Routine.State.SLEEP else -.072
			lean = .26
			nod.x = .27 + sin(t * .96) * .035
	if not occupation.is_empty():
		arm = occupation[0]
		other = occupation[1]
		nod = occupation[2]
		lean = occupation[3]
		lift = occupation[4]
	if carrying and moving:
		arm = Vector3(-.92, .20, -.18)
		other = Vector3(-.92, -.20, .18)
		lean = .10
	var gesture: String = performance.get("gesture", "")
	var mood := ""
	if not moving and LineMotion.EXPRESSIONS.has(gesture):
		var beat := LineMotion.pulse(gesture, cue_age)
		mood = performance.mood
		match gesture:
			"greet", "farewell":
				arm = arm.lerp(Vector3(-1.85, .17, -.65 + sin(cue_age * 18.0) * .28), beat)
				nod.x -= beat * .14
			"ponder":
				arm = arm.lerp(Vector3(-1.58, -.24, -.16), beat)
				nod.x += .25 * beat
			"surprise":
				arm.x -= 1.14 * beat
				other.x -= 1.04 * beat
				nod.x -= .24 * beat
			"affirm":
				nod.x += sin(cue_age * 13.0) * beat * .39
				other.x -= 1.08 * beat
			_:
				arm.x -= .56 * beat
				nod.y += .23 * beat
	var sitting := state == Routine.State.REST and not moving and gesture.is_empty()
	_seated = move_toward(_seated, 1.0 if sitting else 0.0, delta * (2.35 if sitting else 2.85))
	var chair := smoothstep(.0, 1.0, _seated)
	if chair > .03 and _stool == null:
		_stool = pivot(self, Vector3(0, 0, -.13))
		var model := Builder.new()
		model.use_world_coordinates = false
		model.box(Vector3(0,.224,0), Vector3(.46,.059,.34), BOOT, "wood")
		for side in [-1, 1]:
			model.box(Vector3(side * .15,.111,0), Vector3(.07,.22,.19), BOOT, "wood")
		model.finish(_stool, 0, false)
	if _stool != null:
		_stool.visible = _seated > .03
	lift -= chair * .19
	lean += sin(_seated * PI) * .24
	var blend := 1.0 - exp(-13.0 * delta)
	var blink := fposmod(t, 3.28 + (_signature % 5) * .27) > 3.16 + (_signature % 5) * .27
	for index in _eyes.size():
		var side := -1.0 if index == 0 else 1.0
		_eyes[index].scale.y = .14 if blink or state == Routine.State.SLEEP else (1.46 if mood == "surpreso" or action == "react" else .83 if mood == "preocupado" else 1.0)
		_brows[index].rotation.z = side * (.36 if mood == "preocupado" else -.24 if mood == "alegre" else 0.0)
		_brows[index].position.y = .227 if mood == "surpreso" else .212
	var talking := (not gesture.is_empty() and gesture != "farewell") or action in ["talk", "teach", "gesture"]
	var syllable := sin(t * 18.0) if visible_characters < 0 else sin(float(visible_characters) * .61)
	_mouth.scale.x = 1.30 if mood == "alegre" else .69 if mood == "surpreso" else 1.0
	_mouth.scale.y = 1.0 + absf(syllable) * .72 if talking else 1.32 if mood == "surpreso" else 1.0
	hands[1].rotation = hands[1].rotation.lerp(arm, blend)
	other.z = -other.z
	hands[0].rotation = hands[0].rotation.lerp(other, blend)
	head.rotation = head.rotation.lerp(nod, blend)
	body.rotation.x = lerpf(body.rotation.x, lean, blend)
	hips.position.y = lerpf(hips.position.y, lift, blend)
	hips.rotation.x = lerpf(hips.rotation.x, -PI * .46 if state == Routine.State.SLEEP and not moving else 0.0, blend)
	for index in feet.size():
		var foot := feet[index]
		if moving:
			var step := fposmod(_phase + index * .5, 1.0)
			var travel := stride * (1.24 if running else 1.0) * .53
			var lifted := maxf(0, (step - .53) / .47)
			foot.position.z = lerpf(travel * .5, -travel * .5, step / .53) if step <= .53 else lerpf(-travel * .5, travel * .5, lifted)
			foot.position.y = sin(lifted * PI) * (.15 if running else .093) - hips.position.y
		else:
			foot.position.z = lerpf(foot.position.z, chair * .255, blend)
			foot.position.y = lerpf(foot.position.y, maxf(0.0, -hips.position.y), blend)
		foot.rotation.x = lerpf(foot.rotation.x, chair * -.60, blend)

static func pivot(parent: Node3D, at: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.position = at
	parent.add_child(joint)
	return joint
