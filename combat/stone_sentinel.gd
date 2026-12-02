extends CharacterBody3D

const Geo = preload("res://world/geometry.gd")
const Kit = preload("res://characters/voxel_kit.gd")
const RADIUS: float = 2.15
const MAX_HEALTH: int = 55
const REST: int = 0
const WARN: int = 1
const RECOVER: int = 2
const DORMANT: int = 3
const DETECTION: float = 3.95
const LEASH: float = 5.0
const ROUTE: Array[Vector3] = [Vector3(.7, 0, -.64), Vector3(1.2, 0, .72), Vector3(-.23, 0, .54), Vector3.ZERO]

var home: Vector3
var destination: Vector3
var travel: Vector3
var heading := Vector3.BACK
var replica_at: Vector3
var is_replica: bool = false
var route_index: int = 0
var behavior: StringName = &"patrol"

var health: int = MAX_HEALTH
var phase: int = REST
var timer: float = 0.0
var visual_age: float = 0.0
var shown_phase: int = -1
var ring: MeshInstance3D
var display: Node3D
var warning: MeshInstance3D
var tag: Label3D

func build(draw: bool) -> void:
	home = position
	replica_at = position
	collision_layer = 0
	collision_mask = 1
	var body := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .35
	capsule.height = 1.1
	body.shape = capsule
	body.position.y = .55
	add_child(body)
	if not draw:
		return
	display = Node3D.new()
	add_child(display)
	Kit.part(display, &"Sentinel")
	display.rotation.y = PI
	tag = Geo.marker(self, Vector3(0, 1.78, 0), "Sentinela de Musgo", Color("#dfcdb4"))
	var shape := CylinderMesh.new()
	shape.top_radius = RADIUS
	shape.bottom_radius = RADIUS
	shape.height = 0.018
	shape.radial_segments = 32
	warning = Geo.new().put(self, Vector3(0, 0.084, 0), shape, Color.WHITE)
	warning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var signal_surface := StandardMaterial3D.new()
	signal_surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	signal_surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	signal_surface.albedo_color = Color(0.91, 0.24, 0.18, 0.41)
	warning.material_override = signal_surface
	var border := TorusMesh.new()
	border.inner_radius = RADIUS - .065
	border.outer_radius = RADIUS
	border.rings = 40
	border.ring_segments = 5
	ring = Geo.new().put(self, Vector3(0, 0.092, 0), border, Color("#e96e57"))
	ring.scale.y = .26
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var edge := StandardMaterial3D.new()
	edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	edge.albedo_color = Color("#ec775e")
	ring.material_override = edge
	refresh()

func tick(delta: float, players: Array) -> void:
	timer -= delta
	travel = Vector3.ZERO
	match phase:
		REST:
			var target := closest(players)
			if target != null:
				behavior = &"chase"
				destination = target.position
				if flat_distance(position, destination) < RADIUS + .10:
					var line := PhysicsRayQueryParameters3D.create(
						position + Vector3.UP * .7, target.position + Vector3.UP * .7, 1)
					if get_world_3d().direct_space_state.intersect_ray(line).is_empty():
						phase = WARN
						timer = 0.92
				if phase == REST:
					move_toward_destination(2.4)
			else:
				behavior = &"patrol"
				if not leash_contains(position):
					destination = home
				else:
					destination = home + ROUTE[route_index]
					if flat_distance(position, destination) < .12:
						route_index = (route_index + 1) % ROUTE.size()
				move_toward_destination(1.05)
		WARN:
			behavior = &"windup"
			if timer <= 0.0:
				for actor: CharacterBody3D in players:
					if flat_distance(position, actor.position) <= RADIUS:
						var line := PhysicsRayQueryParameters3D.create(
							position + Vector3.UP * .7, actor.position + Vector3.UP * .7, 1)
						if get_world_3d().direct_space_state.intersect_ray(line).is_empty():
							actor.take_damage(26)
				phase = RECOVER
				timer = 1.65
		RECOVER:
			behavior = &"recover"
			if timer <= 0.0:
				phase = REST
		DORMANT:
			behavior = &"dormant"
			if timer <= 0.0:
				position = home
				health = MAX_HEALTH
				phase = REST
	refresh()

static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))

func leash_contains(at: Vector3) -> bool:
	return flat_distance(home, at) <= LEASH

func closest(players: Array) -> CharacterBody3D:
	var winner: CharacterBody3D
	var best := DETECTION
	for actor: CharacterBody3D in players:
		var distance := flat_distance(position, actor.position)
		if actor.health > 0 and distance < best and leash_contains(actor.position):
			best = distance
			winner = actor
	return winner

func move_toward_destination(speed: float) -> void:
	var vector := destination - position
	vector.y = 0
	if vector.length_squared() < .004:
		return
	heading = vector.normalized()
	velocity = heading * speed
	move_and_slide()
	travel = get_real_velocity()

func hurt(amount: int) -> bool:
	if health <= 0:
		return false
	health = maxi(0, health - amount)
	if health == 0:
		phase = DORMANT
		timer = 8.0
	refresh()
	return true

func synchronize(new_health: int, new_phase: int, at: Vector3, motion: Vector3) -> void:
	health = new_health
	phase = new_phase
	replica_at = at
	travel = motion
	if motion.length_squared() > 0.08:
		heading = motion.normalized()
	refresh()

func refresh() -> void:
	if display == null:
		return
	display.visible = health > 0
	warning.visible = phase == WARN
	tag.visible = health > 0
	tag.text = "Sentinela de Musgo  ·  %d PV" % health
	ring.visible = warning.visible
	if shown_phase != phase:
		shown_phase = phase
		visual_age = 0.0

func _process(delta: float) -> void:
	if display == null:
		return
	if is_replica:
		position = position.lerp(replica_at, 1.0 - exp(-20.0 * delta))
	visual_age += delta
	display.rotation.y = lerp_angle(display.rotation.y, atan2(-heading.x, -heading.z), 1.0 - exp(-10.0 * delta))
	if phase == WARN:
		var charge := clampf(visual_age / .92, 0, 1)
		display.scale = Vector3(1.0 + .16 * charge, 1.0 - .20 * charge, 1.0 + .16 * charge)
		display.rotation.x = sin(visual_age * 23.0) * charge * .10
	elif phase == RECOVER:
		var spring := sin(minf(visual_age, .5) * TAU * 2.0) * exp(-6.0 * visual_age)
		display.scale = Vector3(1.0 - .12 * spring, 1.0 + .28 * spring, 1.0 - .12 * spring)
		display.rotation.x = -.27 * spring
	else:
		var stride := clampf(travel.length() / 2.4, 0, 1)
		display.scale = Vector3(1, 1 + sin(visual_age * 12.0) * (.025 + stride * .075), 1)
		display.rotation.x = -.16 * stride
		display.rotation.z = sin(visual_age * 12.0) * stride * .08
