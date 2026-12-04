extends SceneTree

const Rig = preload("res://characters/explorer_rig.gd")
const Motion = preload("res://characters/animation/hero_motion.gd")
const CLASS_IDS := ["guardian", "explorer", "arcanist"]

var checks: int
var failures: int

func _initialize() -> void:
	run.call_deferred()

func verify(valid: bool, description: String) -> void:
	checks += 1
	if not valid:
		failures += 1
		printerr("FAIL: " + description)

func run() -> void:
	var rig = Rig.new()
	root.add_child(rig)
	rig.build(Color.GOLDENROD)
	var slots: Variant = rig.get("visual_slots")
	if slots is not Dictionary:
		verify(false, "rig expõe slots para os módulos de personagem")
		finish()
		return
	verify(slots.size() == 17 and slots.has("hair") and slots.has("carry"), "encaixes originais e pivôs independentes de cabelo e acessórios")
	for slot in slots.values():
		verify(slot is BoneAttachment3D and slot.get_parent() == rig, "cada encaixe segue os ossos")
	rig.show_legacy_parts(false)
	verify(not rig.torso.visible and not rig.cloak.visible and rig.sword_hand.visible,
		"esconde as malhas legadas sem esconder os encaixes")
	rig.show_legacy_parts(true)
	verify(rig.torso.visible and rig.cloak.visible, "restaura as malhas legadas")
	for class_id in CLASS_IDS:
		test_contact(class_id, 1.0)
		test_contact(class_id, 1.3)
	var idle: Array[Quaternion] = []
	for class_id in CLASS_IDS:
		rig.locomotion(0, 0, 0.8, &"", 0, 0, class_id)
		idle.append(rig.get_bone_pose_rotation(rig.spine))
	verify(idle[0].angle_to(idle[1]) > 0.025 and idle[1].angle_to(idle[2]) > 0.025, "posturas de repouso próprias")
	for action: StringName in [&"golpe", &"carga", &"carregado", &"bloqueio", &"aparo", &"contra", &"esquiva", &"dash",
			&"selo", &"arco", &"dano", &"atordoado", &"derrota", &"interagir", &"coletar", &"fabricar", &"gesto"]:
		rig.locomotion(0, 0, 0.8, &"", 0, 0, "guardian")
		var neutral := signature(rig)
		rig.locomotion(0, 0, 0.8, action, 1, 0, "guardian", 0.64)
		verify(signature(rig).distance_to(neutral) > 0.1, "pose distinta do repouso em %s" % action)
		var clip: Vector2 = Motion.CLIPS[action]
		verify(clip.y > 0.0 and clip.y < clip.x, "acento está dentro do clipe %s" % action)
	rig.locomotion(0, 0, 0.8, &"golpe", 1, 0, "guardian", .65, 1)
	var first := signature(rig)
	rig.locomotion(0, 0, 0.8, &"golpe", 1, 0, "guardian", .65, 2)
	var second := signature(rig)
	rig.locomotion(0, 0, 0.8, &"golpe", 1, 0, "guardian", .65, 3)
	verify(first.distance_to(second) > .12 and signature(rig).distance_to(second) > .12, "três golpes do combo possuem arcos distintos")
	rig.locomotion(0, 0, 0.8, &"golpe", 1, 0, "guardian", .05, 1)
	verify(signature(rig).distance_to(first) > .1, "preparação é distinguível do contato")
	var loaded: Array[Vector3] = []
	for class_id in CLASS_IDS:
		rig.locomotion(0, 0, 0.8, &"carregado", 1, 0, class_id, .6)
		loaded.append(signature(rig))
	verify(loaded[0].distance_to(loaded[1]) > .25 and loaded[1].distance_to(loaded[2]) > .25, "ataques carregados próprios")
	await test_weapon_contacts(rig)
	rig.riding_pose(0.4, 0.55)
	verify(rig.get_bone_pose_rotation(rig.legs[1].x).get_euler().z > .2, "montaria mantém postura sentada")
	finish()

func test_contact(class_id: String, movement: float) -> void:
	var rig := Rig.new()
	root.add_child(rig)
	rig.build(Color.GOLDENROD)
	var previous := Vector3.ZERO
	var checks_in_support := 0
	var drift := 0.0
	var has_previous := false
	for frame in range(260):
		var distance := frame * .009
		rig.locomotion(distance, movement, frame / 60.0, &"", 0, 0, class_id)
		rig.force_update_all_bone_transforms()
		var point := rig.get_bone_global_pose(rig.legs[0].z).origin - Vector3.BACK * distance
		if absf(point.y - .132) <= .002:
			if has_previous:
				drift = maxf(drift, point.distance_to(previous))
				checks_in_support += 1
			has_previous = true
		else:
			has_previous = false
		previous = point
	verify(checks_in_support >= 65 and drift <= .004, "%s %.1f, apoio sem deslizamento significativo (%d amostras, %.4f m)" % [
		class_id, movement, checks_in_support, drift])
	rig.queue_free()

func test_weapon_contacts(rig: Skeleton3D) -> void:
	rig.locomotion(0, 0, 0, &"", 0, 0, "guardian")
	await process_frame
	var rest := rig.get_bone_global_pose(rig.sword_hand.bone_idx).origin
	rig.locomotion(0, 0, 0, &"golpe", 1, 0, "guardian", .7)
	await process_frame
	var blade := rig.get_bone_global_pose(rig.sword_hand.bone_idx).origin
	verify(blade.z < rest.z - .12 and blade.y > rest.y, "o punho da lâmina avança no contato")
	rig.locomotion(0, 0, 0, &"arco", 1, 0, "explorer", .7)
	await process_frame
	var bow := rig.get_bone_global_pose(rig.shield_hand.bone_idx).origin
	var draw := rig.get_bone_global_pose(rig.sword_hand.bone_idx).origin
	verify(bow.z < draw.z - .25, "o arco usa apoio dianteiro e mão de tração recuada")
	rig.locomotion(0, 0, 0, &"selo", 1, 0, "arcanist", .7)
	await process_frame
	var focus := rig.get_bone_global_pose(rig.sword_hand.bone_idx).origin
	verify(focus.z < -.27 and focus.y > 1.05, "o cajado aponta para frente na conjuração")

func signature(rig: Skeleton3D) -> Vector3:
	return rig.get_bone_pose_rotation(rig.spine).get_euler() + rig.get_bone_pose_rotation(rig.shoulders[1]).get_euler()

func finish() -> void:
	print("Rig Etapa 03: %d/%d verificações" % [checks - failures, checks])
	quit(int(failures > 0))
