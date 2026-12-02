extends CharacterBody3D

const Kit = preload("res://characters/voxel_kit.gd")
const Profiles = preload("res://characters/profiles.gd")
const Geo = preload("res://world/geometry.gd")
const SPEED: float = 5.4
const DASH_SPEED: float = 11.5
const DASH_LENGTH: float = 0.18
const DASH_COOLDOWN: float = 0.9
const ATTACK_COOLDOWN: float = 0.42

var heading := Vector3.FORWARD
var health: int = 100
var alias: String = Profiles.FALLBACK
var kit: int = 0
var experience: int = 0
var quest_stage: int = 0
var trail_step: bool = false
var energy: float = 100.0
var mana: float = 80.0
var magic_cooldown: float = 0.0
var guarding: bool = false
var sprinting: bool = false
var torso_mesh: MeshInstance3D
var cape_mesh: MeshInstance3D
var weapon_socket: Node3D
var shield_socket: Node3D
var weapon: MeshInstance3D
var shield: MeshInstance3D
var actions: AnimationPlayer
var pose_weight: float = 0.0
var smoothed_motion: float = 0.0
var idle_time: float = 0.0
var guard_weight: float = 0.0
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
var stride: float = 0.0
var label: Label3D
var ring: MeshInstance3D

func setup(draw: bool) -> void:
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
		build_model()

func simulate(input: Vector2, delta: float) -> void:
	dash_cooldown = maxf(0, dash_cooldown - delta)
	magic_cooldown = maxf(0, magic_cooldown - delta)
	mana = minf(80.0, mana + 7.0 * delta)
	energy = minf(100.0, energy + 24.0 * delta)
	attack_cooldown = maxf(0, attack_cooldown - delta)
	var direction := Vector3(input.x, 0, input.y)
	if direction.length_squared() > 0.01 and dash_left <= 0:
		heading = direction.normalized()
	var speed := SPEED
	if guarding:
		speed *= 0.48
	elif sprinting:
		speed *= 1.32
	if dash_left > 0:
		dash_left -= delta
		direction = dash_direction
		speed = DASH_SPEED
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = -0.5 if is_on_floor() else velocity.y - 24.0 * delta
	move_and_slide()
	motion = clampf(Vector2(get_real_velocity().x, get_real_velocity().z).length() / SPEED, 0.0, 1.30)

func dash() -> bool:
	var cost := 19.0 if trail_step else 25.0
	if dash_cooldown > 0.0 or energy < cost:
		return false
	energy -= cost
	dash_direction = heading
	dash_left = DASH_LENGTH
	dash_cooldown = DASH_COOLDOWN
	return true

func _process(delta: float) -> void:
	if visuals == null:
		return
	visuals.rotation.y = lerp_angle(visuals.rotation.y, atan2(-heading.x, -heading.z), 1.0 - exp(-19.0 * delta))
	smoothed_motion = lerpf(smoothed_motion, motion, 1.0 - exp(-13.0 * delta))
	idle_time += delta
	stride += delta * 11.8 * smoothed_motion
	var step := sin(stride) * 0.54 * smoothed_motion
	var pose := String(actions.current_animation)
	var strike := pose_weight if pose in ["golpe", "selo"] else 0.0
	var dodge := pose_weight if pose == "esquiva" else 0.0
	var hurt := pose_weight if pose == "dano" else 0.0
	var talk := pose_weight if pose == "gesto" else 0.0
	guard_weight = lerpf(guard_weight, 1.0 if guarding else 0.0, 1.0 - exp(-16.0 * delta))
	left_leg.rotation.x = step + dodge * 0.59
	right_leg.rotation.x = -step - dodge * 0.49
	left_arm.rotation.x = -step * 0.66 - guard_weight * 1.05 - talk * 0.85
	left_arm.rotation.y = guard_weight * 0.53
	cape.rotation.x = -0.12 - smoothed_motion * 0.33 - dodge * 0.25 + sin(idle_time * 4.2) * 0.045
	visuals.rotation.x = dodge * -0.32 + hurt * 0.21
	visuals.position.y = absf(step) * 0.055 - dodge * 0.13 + sin(idle_time * 3.1) * 0.016
	sword_arm.rotation.x = step * 0.56 - strike * 1.45 + dodge * 0.43
	sword_arm.rotation.y = strike * 1.96
	sword_arm.rotation.z = -strike * 0.75
	if ring != null:
		ring.scale.x = 1.0 + strike * 0.18 + guard_weight * 0.13
		ring.scale.z = ring.scale.x

func pose_attack() -> void:
	play_pose("golpe")

func play_pose(action: StringName) -> void:
	if actions != null:
		actions.play(action)
		actions.seek(0.0, true)

func take_damage(amount: int) -> void:
	if guarding and energy >= 12:
		energy -= 12.0
		amount = maxi(1, int(amount * 0.25))
	health = maxi(0, health - amount)
	play_pose("dano")

func set_tag(title: String, own: bool) -> void:
	if visuals == null:
		return
	if label == null:
		label = Geo.marker(self, Vector3(0, 2.19, 0), title, Color("#fff1bc"))
	label.text = title
	label.visible = not own
	if own and ring == null:
		var mesh := TorusMesh.new()
		mesh.inner_radius = 0.43
		mesh.outer_radius = 0.49
		mesh.rings = 24
		mesh.ring_segments = 6
		var g := Geo.new()
		ring = g.put(self, Vector3(0, 0.062, 0), mesh, Color("#c38e66"))
		ring.scale.y = 0.18
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func joint(at: Vector3) -> Node3D:
	var part := Node3D.new()
	part.position = at
	visuals.add_child(part)
	return part

func build_model() -> void:
	visuals = Node3D.new()
	visuals.rotation.y = atan2(-heading.x, -heading.z)
	add_child(visuals)
	torso_mesh = Kit.part(visuals, &"Torso", accent())
	Kit.part(visuals, &"Head")
	left_leg = joint(Vector3(-0.17, 0.57, 0))
	right_leg = joint(Vector3(0.17, 0.57, 0))
	Kit.part(left_leg, &"Boot")
	Kit.part(right_leg, &"Boot")
	left_arm = joint(Vector3(-0.415, 1.19, -0.005))
	sword_arm = joint(Vector3(0.415, 1.19, -0.005))
	Kit.part(left_arm, &"LeftArm")
	Kit.part(sword_arm, &"RightArm")
	cape = joint(Vector3(0, 1.25, 0.26))
	cape_mesh = Kit.part(cape, &"Cape", accent())
	weapon_socket = Node3D.new()
	weapon_socket.position = Vector3(0.065, -0.39, -0.12)
	weapon_socket.rotation = Vector3(-0.81, 0.05, -0.37)
	sword_arm.add_child(weapon_socket)
	shield_socket = Node3D.new()
	shield_socket.position = Vector3(-0.11, -0.23, -0.25)
	shield_socket.rotation = Vector3(0.10, -0.21, -0.14)
	left_arm.add_child(shield_socket)
	mount_equipment()
	actions = AnimationPlayer.new()
	add_child(actions)
	var clips := AnimationLibrary.new()
	add_clip(clips, &"golpe", 0.29, 0.11)
	add_clip(clips, &"esquiva", 0.22, 0.07)
	add_clip(clips, &"selo", 0.47, 0.22)
	add_clip(clips, &"gesto", 0.52, 0.21)
	add_clip(clips, &"dano", 0.26, 0.055)
	actions.add_animation_library(&"", clips)

func add_clip(clips: AnimationLibrary, title: StringName, duration: float, accent: float) -> void:
	var clip := Animation.new()
	clip.length = duration
	var track := clip.add_track(Animation.TYPE_VALUE)
	clip.track_set_path(track, NodePath(".:pose_weight"))
	clip.track_set_interpolation_type(track, Animation.INTERPOLATION_CUBIC)
	clip.track_insert_key(track, 0.0, 0.0)
	clip.track_insert_key(track, accent, 1.0)
	clip.track_insert_key(track, duration, 0.0)
	clips.add_animation(title, clip)

func imprint(new_kit: int) -> bool:
	if not Profiles.valid_kit(new_kit):
		return false
	if new_kit != kit:
		kit = new_kit
		if visuals != null:
			mount_equipment()
			Kit.paint(torso_mesh, accent())
			Kit.paint(cape_mesh, accent())
	return true

func accent() -> Color:
	return Kit.SAGE if kit == 1 else Kit.AMBER

func mount_equipment() -> void:
	if is_instance_valid(weapon):
		weapon_socket.remove_child(weapon)
		weapon.queue_free()
		shield_socket.remove_child(shield)
		shield.queue_free()
	weapon = Kit.part(weapon_socket, &"Mallet" if kit == 1 else &"Blade")
	shield = Kit.part(shield_socket, &"Ward" if kit == 1 else &"Kite")
