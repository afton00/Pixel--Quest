extends Skeleton3D

const Presence = preload("res://characters/animation/class_presence.gd")
const Kit = preload("res://characters/voxel_kit.gd")
const Motion = preload("res://characters/animation/hero_motion.gd")
const WeaponPoses = preload("res://characters/animation/weapon_poses.gd")
const Spells = preload("res://characters/animation/spell_motion.gd")
const AbilityPoses = preload("res://characters/animation/ability_poses.gd")
const ANKLE_GROUND := .132
const NEUTRAL := {}
const UPPER_LEG: float = .245
const LOWER_LEG: float = .215

var torso: MeshInstance3D
var cloak: MeshInstance3D
var shield_hand: BoneAttachment3D
var sword_hand: BoneAttachment3D
var spine: int
var head: int
var cape: int
var hips: int
var hair: int
var carry: int
var legs: Array[Vector3i] = []
var shoulders: Array[int] = []
var elbows: Array[int] = []
var visual_slots: Dictionary[String, BoneAttachment3D] = {}
var _legacy_parts: Array[MeshInstance3D] = []
var _last_distance: float
var _cycle: float

func build(accent: Color) -> void:
	hips = joint("Quadril", -1, Vector3.ZERO)
	spine = joint("Coluna", hips, Vector3(0, .83, 0))
	torso = slot_part("torso", spine, &"Torso", accent)
	torso.position.y = -.83
	head = joint("Cabeça", spine, Vector3(0, .53, 0))
	var face := slot_part("head", head, &"Head", accent)
	face.position.y = -1.36
	hair = joint("Cabelo", head, Vector3.ZERO)
	visual_slots["hair"] = attachment(hair)
	carry = joint("Acessorio", spine, Vector3.ZERO)
	visual_slots["carry"] = attachment(carry)
	cape = joint("Capa", spine, Vector3(0, .42, .26))
	cloak = slot_part("cape", cape, &"Cape", accent)

	for side in range(2):
		var left := side == 0
		var suffix := "E" if left else "D"
		var side_name := "left" if left else "right"
		var sign_x := -1.0 if left else 1.0
		var thigh := joint("Coxa" + suffix, hips, Vector3(sign_x * .17, .588, 0))
		var knee := joint("Joelho" + suffix, thigh, Vector3.DOWN * UPPER_LEG)
		var ankle := joint("Tornozelo" + suffix, knee, Vector3.DOWN * LOWER_LEG)
		slot_part("thigh_" + side_name, thigh, &"Thigh", accent)
		slot_part("knee_" + side_name, knee, &"Greave", accent)
		slot_part("boot_" + side_name, ankle, &"Boot", accent)
		legs.append(Vector3i(thigh, knee, ankle))

		var shoulder := joint("Ombro" + suffix, spine, Vector3(sign_x * .415, .36, -.005))
		var elbow := joint("Cotovelo" + suffix, shoulder, Vector3(0, -.217, 0))
		slot_part("shoulder_" + side_name, shoulder, &"LeftArm" if left else &"RightArm", accent)
		slot_part("glove_" + side_name, elbow, &"Gauntlet", accent)
		shoulders.append(shoulder)
		elbows.append(elbow)
		var grip := joint("Punho" + suffix, elbow, Vector3(0, -.17, -.105))
		var hand := attachment(grip)
		visual_slots[side_name + "_hand"] = hand
		if left:
			shield_hand = hand
		else:
			sword_hand = hand

func slot_part(slot: String, bone: int, name_id: StringName, accent: Color) -> MeshInstance3D:
	var point := attachment(bone)
	visual_slots[slot] = point
	var part := Kit.part(point, name_id, accent)
	_legacy_parts.append(part)
	return part

func show_legacy_parts(enabled: bool) -> void:
	for part in _legacy_parts:
		part.visible = enabled

func joint(label: String, parent: int, offset: Vector3) -> int:
	var index := add_bone(label)
	set_bone_parent(index, parent)
	set_bone_rest(index, Transform3D(Basis.IDENTITY, offset))
	set_bone_pose_position(index, offset)
	return index

func attachment(index: int) -> BoneAttachment3D:
	var result := BoneAttachment3D.new()
	result.bone_idx = index
	add_child(result)
	return result

func locomotion(distance: float, movement: float, seconds: float, action: StringName,
		weight: float, guard: float, visual_class: String = "", action_phase: float = 0.0,
		combo: int = 1, variant: StringName = &"", travel: Vector3 = Vector3.BACK, turn_error: float = 0.0,
		pace_change: float = 0.0, wind: float = 0.0, detail: float = 1.0, reaction: float = 0.0,
		idle_seed: float = 0.0, ground: Vector2 = Vector2.ZERO, balance: float = .0) -> void:
	var style: Vector4 = Motion.GAIT.get(visual_class, Presence.WALK.get(visual_class, Motion.GAIT[""]))
	var idle := Presence.rest(visual_class, Motion.IDLE.get(visual_class, NEUTRAL))
	var run := smoothstep(.95, 1.29, movement)
	var moving := smoothstep(.03, .39, movement)
	var step_length := lerpf(style.x, style.y, run)
	var traveled := distance - _last_distance
	_last_distance = distance
	if traveled > 0.0 and traveled < .72:
		_cycle = fposmod(_cycle + traveled / step_length, 1.0)

	var key := Motion.key_for(action, visual_class, combo)
	var target: Dictionary = Motion.ACTION.get(key, NEUTRAL)
	var prepare: Dictionary = Motion.PREPARE.get(key, NEUTRAL)
	if Spells.recognizes(variant):
		prepare = Spells.pose(variant, false)
		target = Spells.pose(variant, true)
	elif AbilityPoses.PAIRS.has(variant):
		var poses: Array = AbilityPoses.PAIRS[variant]
		prepare = poses[0]
		target = poses[1]
	elif WeaponPoses.accepts(variant):
		var weapon_prepare := WeaponPoses.pose(variant, combo, false)
		var weapon_target := WeaponPoses.pose(variant, combo, true)
		if action == &"finalizacao" or (action == &"arco" and combo > 1):
			for slot: StringName in [&"hips", &"spine", &"head", &"foot_left", &"foot_right"]:
				if prepare.has(slot):
					weapon_prepare[slot] = prepare[slot]
				if target.has(slot):
					weapon_target[slot] = target[slot]
		prepare = weapon_prepare
		target = weapon_target
	var clip: Vector2 = Motion.CLIPS.get(action, Vector2.ONE)
	var contact := smoothstep(0.0, clip.y / clip.x, action_phase)
	var ward := guard * (1.0 - weight)
	var defense: Dictionary = Motion.ACTION[&"bloqueio"]
	var settle := (1.0 - moving * .74) * (1.0 - maxf(weight, ward) * .78)

	var travel_yaw := atan2(travel.x, travel.z)
	var habit: Vector4 = Presence.HABITS.get(visual_class, Vector4(8.5, .38, 0, .95))
	var cycle := habit.x + idle_seed * .11
	var idle_cycle := fposmod(seconds + idle_seed * 1.71, cycle)
	var fidget := sin(PI * clampf((idle_cycle - cycle * .73) / 1.45, 0.0, 1.0)) * settle * (1.0 - moving) * detail
	var lateral := sin(travel_yaw) * moving
	var reverse := maxf(0.0, -cos(travel_yaw)) * moving
	var sway := clampf(turn_error, -.9, .9) * moving
	var bob := sin(_cycle * TAU * 2.0) * .011 * moving + sin(seconds * 3.2) * .009 * (1.0 - moving)
	var hips_pose := Vector3(lateral * .027 - balance * .034, bob - absf(balance) * .046 + minf(ground.x, ground.y) * .39 - lerpf(.075, .083, run) * moving, 0)
	hips_pose += Motion.offset(target, prepare, &"hips", contact, weight)
	hips_pose += Motion.offset(defense, NEUTRAL, &"hips", 1.0, ward)
	set_bone_pose_position(hips, hips_pose)

	var spine_idle: Vector3 = idle.get(&"spine", Vector3.ZERO)
	var spine_pose := Vector3(style.z * lerpf(.34, 1.0, run) * moving, sin(_cycle * TAU) * .115 * moving, 0)
	spine_pose += spine_idle * settle + Motion.offset(target, prepare, &"spine", contact, weight)
	spine_pose += Motion.offset(defense, NEUTRAL, &"spine", 1.0, ward)
	spine_pose += Vector3(pace_change * .17 - absf(reaction) * .12, fidget * .24, sway * .19 + reaction * .17 + lateral * .12)
	spine_pose.x -= reverse * .20
	spine_pose.z += balance * .31
	turn(spine, Vector3(-spine_pose.x, spine_pose.y, spine_pose.z))
	var head_idle: Vector3 = idle.get(&"head", Vector3.ZERO)
	var head_pose := Vector3(-.065 * run + sin(seconds * 2.0) * .019, sin(seconds * 1.37) * .033 * (1.0 - moving), 0)
	head_pose += head_idle * settle + Motion.offset(target, prepare, &"head", contact, weight)
	head_pose += Motion.offset(defense, NEUTRAL, &"head", 1.0, ward)
	head_pose += Vector3(fidget * (.30 if visual_class == "arcanist" else .18), fidget * -.28, -sway * .11)
	turn(head, Vector3(-head_pose.x, head_pose.y, head_pose.z))
	var flutter := sin(seconds * 5.0 + idle_seed) * (.05 + wind * .08) * detail
	var cape_pose := Vector3(-.10 - movement * .28 + flutter * habit.w - pace_change * .18, wind * .09, sway * .22)
	turn(cape, cape_pose + Motion.offset(target, prepare, &"cape", contact, weight))
	turn(hair, Vector3(flutter * .32, 0, (sway * .13 + wind * .05) * detail))
	turn(carry, Vector3((flutter - pace_change * .12) * .42, 0, sway * .10 * detail))

	var stance := lerpf(.59, .50, run)
	for side in range(2):
		var step := fposmod(_cycle + side * .5, 1.0)
		var span := step_length * stance * .5
		var lift: float = 0.0
		var pitch: float = 0.0
		var reach := -span + step * step_length
		if step >= stance:
			var swing := (step - stance) / (1.0 - stance)
			var tangent := step_length * (1.0 - stance)
			reach = lerpf(span, -span, smoothstep(0.0, 1.0, swing))
			reach += tangent * swing * (1.0 - swing) * (1.0 - 2.0 * swing)
			lift = pow(sin(swing * PI), 2.0) * lerpf(.107, .151, run)
			pitch = sin(swing * TAU) * .10
		var foot_key := &"foot_left" if side == 0 else &"foot_right"
		var foot_delta := Motion.offset(target, prepare, foot_key, contact, weight)
		foot_delta += Motion.offset(defense, NEUTRAL, foot_key, 1.0, ward)
		place_foot(legs[side], reach * moving + foot_delta.z - hips_pose.z,
			ANKLE_GROUND - get_bone_rest(legs[side].x).origin.y - hips_pose.y + lift * moving + foot_delta.y + ground[side] * (1.0 - weight * .7),
			pitch * moving, travel_yaw * (1.0 - maxf(weight, ward) * .75))

		var arm_key := &"left_arm" if side == 0 else &"right_arm"
		var elbow_key := &"left_elbow" if side == 0 else &"right_elbow"
		var arm_idle: Vector3 = idle.get(arm_key, Vector3.ZERO)
		var elbow_idle: Vector3 = idle.get(elbow_key, Vector3.ZERO)
		var side_direction := 1.0 if side == 0 else -1.0
		var swing_arm := sin(step * TAU) * style.w * moving * (1.0 - ward * .84)
		var arm_pose := Vector3(-swing_arm, 0, side_direction * .07) + arm_idle * settle
		arm_pose += Motion.offset(target, prepare, arm_key, contact, weight)
		arm_pose += Motion.offset(defense, NEUTRAL, arm_key, 1.0, ward)
		arm_pose.z += side_direction * absf(balance) * .36
		var elbow_pose := Vector3(-.16 - run * .36, 0, 0) + elbow_idle * settle
		var inspect := side == int(habit.z)
		if inspect:
			arm_pose += Vector3(-habit.y, .34 * side_direction, .18 * side_direction) * fidget
			elbow_pose.x -= .46 * fidget
		elbow_pose += Motion.offset(target, prepare, elbow_key, contact, weight)
		elbow_pose += Motion.offset(defense, NEUTRAL, elbow_key, 1.0, ward)
		turn(shoulders[side], Vector3(-arm_pose.x, arm_pose.y, arm_pose.z))
		turn(elbows[side], Vector3(-elbow_pose.x, elbow_pose.y, elbow_pose.z))

func riding_pose(distance: float, movement: float, mix: float = 1.0) -> void:
	var seat := Vector3(0, sin(distance * 7.0) * movement * .023, .12)
	set_bone_pose_position(hips, get_bone_pose_position(hips).lerp(seat, mix))
	_mix_joint(spine, Vector3(.11, 0, 0), mix)
	for side in range(2):
		var direction := -1.0 if side == 0 else 1.0
		var leg := legs[side]
		_mix_joint(leg.x, Vector3(.61, 0, direction * .53), mix)
		_mix_joint(leg.y, Vector3(-.89, 0, -direction * .26), mix)
		_mix_joint(leg.z, Vector3(.23, 0, 0), mix)
		_mix_joint(shoulders[side], Vector3(.52, 0, 0), mix)
		_mix_joint(elbows[side], Vector3(.48, 0, 0), mix)

func _mix_joint(index: int, angles: Vector3, weight: float) -> void:
	set_bone_pose_rotation(index, get_bone_pose_rotation(index).slerp(Quaternion.from_euler(angles), weight))

func place_foot(chain: Vector3i, z: float, y: float, pitch: float, yaw: float = 0.0) -> void:
	var span := clampf(Vector2(z, y).length(), .06, UPPER_LEG + LOWER_LEG - .004)
	var hip_angle := atan2(-z, -y) + acos(clampf((UPPER_LEG * UPPER_LEG + span * span - LOWER_LEG * LOWER_LEG) / (2 * UPPER_LEG * span), -1, 1))
	var knee_angle := acos(clampf((UPPER_LEG * UPPER_LEG + LOWER_LEG * LOWER_LEG - span * span) / (2 * UPPER_LEG * LOWER_LEG), -1, 1)) - PI
	set_bone_pose_rotation(chain.x, Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, hip_angle))
	turn(chain.y, Vector3(knee_angle, 0, 0))
	set_bone_pose_rotation(chain.z, Quaternion(Vector3.RIGHT, -hip_angle - knee_angle + pitch) * Quaternion(Vector3.UP, -yaw))

func turn(index: int, angles: Vector3) -> void:
	set_bone_pose_rotation(index, Quaternion.from_euler(angles))
