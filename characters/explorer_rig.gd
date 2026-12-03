extends Skeleton3D

const Kit = preload("res://characters/voxel_kit.gd")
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
var legs: Array[Vector3i] = []
var shoulders: Array[int] = []
var elbows: Array[int] = []

func build(accent: Color) -> void:
	hips = joint("Quadril", -1, Vector3.ZERO)
	spine = joint("Coluna", hips, Vector3(0, .83, 0))
	var chest := attachment(spine)
	torso = Kit.part(chest, &"Torso", accent)
	torso.position.y = -.83
	head = joint("Cabeça", spine, Vector3(0, .53, 0))
	var face := Kit.part(attachment(head), &"Head")
	face.position.y = -1.36
	cape = joint("Capa", spine, Vector3(0, .42, .26))
	cloak = Kit.part(attachment(cape), &"Cape", accent)

	for side in range(2):
		var left := side == 0
		var suffix := "E" if left else "D"
		var sign_x := -1.0 if left else 1.0
		var thigh := joint("Coxa" + suffix, hips, Vector3(sign_x * .17, .588, 0))
		var knee := joint("Joelho" + suffix, thigh, Vector3.DOWN * UPPER_LEG)
		var ankle := joint("Tornozelo" + suffix, knee, Vector3.DOWN * LOWER_LEG)
		Kit.part(attachment(thigh), &"Thigh")
		Kit.part(attachment(knee), &"Greave")
		Kit.part(attachment(ankle), &"Boot")
		legs.append(Vector3i(thigh, knee, ankle))

		var shoulder := joint("Ombro" + suffix, spine, Vector3(sign_x * .415, .36, -.005))
		var elbow := joint("Cotovelo" + suffix, shoulder, Vector3(0, -.217, 0))
		Kit.part(attachment(shoulder), &"LeftArm" if left else &"RightArm")
		Kit.part(attachment(elbow), &"Gauntlet")
		shoulders.append(shoulder)
		elbows.append(elbow)
		var grip := joint("Punho" + suffix, elbow, Vector3(0, -.17, -.105))
		if left:
			shield_hand = attachment(grip)
		else:
			sword_hand = attachment(grip)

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
	weight: float, guard: float) -> void:
	var run := clampf((movement - .65) / .65, 0, 1)
	var blend := clampf(movement * 1.85, 0, 1)
	var cycle := distance / lerpf(.76, .96, run)
	var dodge := weight if action == &"esquiva" else 0.0
	var hurt := weight if action == &"dano" else 0.0
	var strike := weight if action == &"golpe" else 0.0
	var spell := weight if action == &"selo" else 0.0
	var greeting := weight if action == &"gesto" else 0.0
	var bob := sin(cycle * TAU * 2) * .017 * blend + sin(seconds * 3.2) * .013 * (1 - blend)
	set_bone_pose_position(hips, Vector3(sin(cycle * TAU) * .021 * blend, bob - dodge * .10, 0))
	turn(spine, Vector3(-run * .13 - dodge * .24 + hurt * .23,
		sin(cycle * TAU) * .15 * blend + strike * .49 - guard * .25, hurt * -.13))
	turn(head, Vector3(.085 * run - spell * .11, -strike * .17 + sin(seconds * 1.37) * .033 * (1.0 - blend), 0))
	turn(cape, Vector3(-.10 - movement * .28 - dodge * .21 + sin(seconds * 5.0) * .05, 0, sin(cycle * TAU) * .055 * blend))

	for side in range(2):
		var step := fposmod(cycle + side * .5, 1.0)
		var swing := sin(step * TAU) * blend
		var phase := (step - .58) / .42
		var lift := sin(maxf(0, phase) * PI) * lerpf(.11, .16, run) * blend
		var sweep := .21 * blend
		var reach := lerpf(-sweep, sweep, step / .58) if step < .58 else lerpf(sweep, -sweep, smoothstep(0, 1, phase))
		place_foot(legs[side], reach + (.06 if side == 0 else -.12) * dodge,
			-.439 + lift + dodge * .075, swing * .17)
		if side == 0:
			turn(shoulders[side], Vector3(-swing * .25 - guard * .86 - spell * .94 - greeting * .75, guard * .37, .07))
			turn(elbows[side], Vector3(-.15 - guard * .53 - spell * .41 - greeting * .71, 0, 0))
		else:
			turn(shoulders[side], Vector3(-swing * .36 - strike * 1.40 - spell * .78 + dodge * .47, strike * 1.42, -.09 - strike * .57))
			turn(elbows[side], Vector3(-.19 - strike * .54 - spell * .52, strike * .20, 0))

func riding_pose(distance: float, movement: float) -> void:
	set_bone_pose_position(hips, Vector3(0, sin(distance * 7.0) * movement * .023, .12))
	turn(spine, Vector3(.11, 0, 0))
	for side in range(2):
		var direction := -1.0 if side == 0 else 1.0
		var leg := legs[side]
		turn(leg.x, Vector3(.61, 0, direction * .53))
		turn(leg.y, Vector3(-.89, 0, -direction * .26))
		turn(leg.z, Vector3(.23, 0, 0))
		turn(shoulders[side], Vector3(.52, 0, 0))
		turn(elbows[side], Vector3(.48, 0, 0))

func place_foot(chain: Vector3i, z: float, y: float, pitch: float) -> void:
	var span := clampf(Vector2(z, y).length(), .06, UPPER_LEG + LOWER_LEG - .004)
	var hip_angle := atan2(-z, -y) + acos(clampf((UPPER_LEG * UPPER_LEG + span * span - LOWER_LEG * LOWER_LEG) / (2 * UPPER_LEG * span), -1, 1))
	var knee_angle := acos(clampf((UPPER_LEG * UPPER_LEG + LOWER_LEG * LOWER_LEG - span * span) / (2 * UPPER_LEG * LOWER_LEG), -1, 1)) - PI
	turn(chain.x, Vector3(hip_angle, 0, 0))
	turn(chain.y, Vector3(knee_angle, 0, 0))
	turn(chain.z, Vector3(-hip_angle - knee_angle + pitch, 0, 0))

func turn(index: int, angles: Vector3) -> void:
	set_bone_pose_rotation(index, Quaternion.from_euler(angles))
