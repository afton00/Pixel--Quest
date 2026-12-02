extends CharacterBody3D

const Geo = preload("res://world/geometry.gd")
const SPEED: float = 5.4
const DASH_SPEED: float = 11.5
const DASH_LENGTH: float = 0.18
const DASH_COOLDOWN: float = 0.9
const ATTACK_COOLDOWN: float = 0.42

var heading := Vector3.FORWARD
var health: int = 100
var dash_left: float = 0.0
var dash_cooldown: float = 0.0
var attack_cooldown: float = 0.0
var dash_direction := Vector3.FORWARD
var motion: float = 0.0
var replica_position := Vector3.ZERO
var replica_heading := Vector3.FORWARD
var visuals: Node3D
var left_leg: Node3D
var right_leg: Node3D
var sword_arm: Node3D
var left_arm: Node3D
var cape: Node3D
var attack_time: float = 0.0
var stride: float = 0.0
var label: Label3D
var ring: MeshInstance3D

func setup(draw: bool, color: Color) -> void:
	collision_layer = 2
	collision_mask = 1
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.33
	capsule.height = 1.65
	var collider := CollisionShape3D.new()
	collider.shape = capsule
	collider.position.y = 0.825
	add_child(collider)
	if draw:
		build_model(color)

func simulate(input: Vector2, delta: float) -> void:
	dash_cooldown = maxf(0, dash_cooldown - delta)
	attack_cooldown = maxf(0, attack_cooldown - delta)
	var direction := Vector3(input.x, 0, input.y)
	if direction.length_squared() > 0.01 and dash_left <= 0:
		heading = direction.normalized()
	var speed := SPEED
	if dash_left > 0:
		dash_left -= delta
		direction = dash_direction
		speed = DASH_SPEED
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = -0.5 if is_on_floor() else velocity.y - 24.0 * delta
	move_and_slide()
	motion = minf(1.0, Vector2(get_real_velocity().x, get_real_velocity().z).length() / SPEED)

func dash() -> bool:
	if dash_cooldown > 0.0:
		return false
	dash_direction = heading
	dash_left = DASH_LENGTH
	dash_cooldown = DASH_COOLDOWN
	return true

func _process(delta: float) -> void:
	if visuals == null:
		return
	visuals.rotation.y = lerp_angle(visuals.rotation.y, atan2(-heading.x, -heading.z), 1.0 - exp(-22.0 * delta))
	stride += delta * 11.0 * motion
	var step := sin(stride) * 0.57 * motion
	left_leg.rotation.x = step
	right_leg.rotation.x = -step
	left_arm.rotation.x = -step * 0.55
	cape.rotation.x = 0.14 + motion * 0.24 + sin(stride * 1.4) * 0.035
	visuals.position.y = absf(step) * 0.055
	attack_time = maxf(0.0, attack_time - delta)
	var strike := sin(PI * attack_time / 0.28)
	sword_arm.rotation.x = step * 0.48 - strike * 1.43
	sword_arm.rotation.y = strike * 1.7
	sword_arm.rotation.z = -strike * 0.65
	if ring != null:
		ring.scale.x = 1.0 + strike * 0.16
		ring.scale.z = ring.scale.x

func pose_attack() -> void:
	attack_time = 0.28

func set_tag(title: String, own: bool) -> void:
	if visuals == null:
		return
	if label == null:
		label = Geo.marker(self, Vector3(0, 2.01, 0), title, Color("#fff1bc"))
	label.text = title
	label.visible = not own
	if own and ring == null:
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.36
		mesh.outer_radius = 0.46
		mesh.rings = 24
		mesh.ring_segments = 6
		var g := Geo.new()
		ring = g.put(self, Vector3(0, 0.062, 0), mesh, Color("#e3d6a0"))
		ring.scale.y = 0.18
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func joint(at: Vector3) -> Node3D:
	var part := Node3D.new()
	part.position = at
	visuals.add_child(part)
	return part

func build_model(cloak: Color) -> void:
	var g := Geo.new()
	var dark := Color("#172c32")
	var leather := Color("#503735")
	var steel := Color("#65868d")
	var silver := Color("#95b1a9")
	var gold := Color("#eac076")
	var skin := Color("#d6a47b")
	visuals = Node3D.new()
	add_child(visuals)
	left_leg = joint(Vector3(-0.155, 0.62, 0))
	right_leg = joint(Vector3(0.155, 0.62, 0))
	for leg: Node3D in [left_leg, right_leg]:
		g.box(leg, Vector3(0, -0.20, 0), Vector3(0.24, 0.47, 0.28), dark)
		g.box(leg, Vector3(0, -0.23, -0.09), Vector3(0.19, 0.20, 0.14), steel)
		g.box(leg, Vector3(0, -0.49, -0.07), Vector3(0.25, 0.21, 0.37), leather)
		g.box(leg, Vector3(0, -0.55, -0.10), Vector3(0.26, 0.09, 0.39), dark)
	g.box(visuals, Vector3(0, 0.93, 0), Vector3(0.64, 0.63, 0.42), dark)
	g.box(visuals, Vector3(0, 0.98, -0.04), Vector3(0.55, 0.49, 0.42), steel)
	g.box(visuals, Vector3(0, 1.09, -0.24), Vector3(0.46, 0.14, 0.065), silver)
	g.box(visuals, Vector3(0, 0.75, -0.015), Vector3(0.61, 0.14, 0.43), leather)
	g.box(visuals, Vector3(0, 0.75, -0.25), Vector3(0.17, 0.15, 0.05), gold)
	var sash := g.box(visuals, Vector3(0.015, 0.99, -0.268), Vector3(0.13, 0.53, 0.04), cloak)
	sash.rotation.z = -0.52
	cape = joint(Vector3(0, 1.19, 0.21))
	g.box(cape, Vector3(0, -0.31, 0.04), Vector3(0.49, 0.65, 0.09), cloak.darkened(0.22))
	g.box(cape, Vector3(0, -0.58, 0.09), Vector3(0.57, 0.12, 0.09), cloak)
	g.box(cape, Vector3(0, -0.29, 0.095), Vector3(0.08, 0.43, 0.02), gold)
	g.box(visuals, Vector3(0, 1.29, 0), Vector3(0.39, 0.14, 0.36), cloak)
	g.box(visuals, Vector3(0, 1.53, 0), Vector3(0.51, 0.44, 0.44), dark)
	g.box(visuals, Vector3(0, 1.52, -0.087), Vector3(0.37, 0.30, 0.31), skin)
	g.box(visuals, Vector3(0, 1.69, -0.023), Vector3(0.49, 0.17, 0.45), steel)
	g.box(visuals, Vector3(0, 1.78, 0.01), Vector3(0.33, 0.095, 0.32), silver)
	g.box(visuals, Vector3(0, 1.61, -0.247), Vector3(0.5, 0.075, 0.05), gold)
	g.box(visuals, Vector3(-0.10, 1.53, -0.25), Vector3(0.053, 0.066, 0.025), dark)
	g.box(visuals, Vector3(0.10, 1.53, -0.25), Vector3(0.053, 0.066, 0.025), dark)
	left_arm = joint(Vector3(-0.38, 1.15, 0))
	sword_arm = joint(Vector3(0.38, 1.15, 0))
	for arm: Node3D in [left_arm, sword_arm]:
		g.box(arm, Vector3(0, -0.21, 0), Vector3(0.25, 0.49, 0.30), dark)
		g.box(arm, Vector3(0, -0.045, 0), Vector3(0.29, 0.19, 0.35), steel)
		g.box(arm, Vector3(0, 0.055, 0), Vector3(0.21, 0.07, 0.30), silver)
		g.box(arm, Vector3(0, -0.35, -0.075), Vector3(0.18, 0.18, 0.22), leather)
	var shield := g.box(left_arm, Vector3(-0.13, -0.27, -0.12), Vector3(0.37, 0.53, 0.12), gold)
	shield.rotation.z = 0.12
	g.box(shield, Vector3(0, 0, -0.07), Vector3(0.30, 0.44, 0.055), cloak.darkened(0.26))
	var crest := g.box(shield, Vector3(0, 0, -0.105), Vector3(0.12, 0.12, 0.03), gold)
	crest.rotation.z = PI * 0.25
	var sword := joint(Vector3.ZERO)
	sword.reparent(sword_arm, false)
	sword.position = Vector3(0.04, -0.41, -0.16)
	sword.rotation.x = -0.92
	g.box(sword, Vector3(0, 0.17, 0), Vector3(0.08, 0.34, 0.095), leather)
	g.box(sword, Vector3(0, 0.32, 0), Vector3(0.29, 0.08, 0.13), gold)
	g.box(sword, Vector3(0, 0.62, 0), Vector3(0.15, 0.53, 0.065), Color("#b8e5d2"))
	g.box(sword, Vector3(0, 0.63, -0.04), Vector3(0.064, 0.49, 0.025), Color("#e7f6dd"))
	var tip := g.box(sword, Vector3(0, 0.88, 0), Vector3(0.105, 0.105, 0.06), Color("#b8e5d2"))
	tip.rotation.z = PI * 0.25
