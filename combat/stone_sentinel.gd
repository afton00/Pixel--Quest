extends CharacterBody3D

const FX = preload("res://art/combat_fx.gd")
const Geo = preload("res://world/geometry.gd")
const Kit = preload("res://characters/voxel_kit.gd")
const Encounter = preload("res://combat/creatures/encounter_presentation.gd")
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
var display_name: String = "Sentinela de Musgo"
var phase: int = REST
var timer: float = 0.0
var visual_age: float = 0.0
var shown_phase: int = -1
var ring: MeshInstance3D
var display: Node3D
var warning: MeshInstance3D
var tag: Label3D
var strike_actor: Callable
var threat: Dictionary[int, float] = {}
var stagger_left: float = 0.0
var slow_left: float = 0.0
var slow_strength: float = 0.0
var _encounter: Encounter
var _shown_health := MAX_HEALTH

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
	tag = Geo.marker(self, Vector3(0, 1.78, 0), display_name, Color("#dfcdb4"))
	var shape := CylinderMesh.new()
	shape.top_radius = RADIUS
	shape.bottom_radius = RADIUS
	shape.height = 0.018
	shape.radial_segments = 32
	warning = Geo.new().put(self, Vector3(0, 0.084, 0), shape, Color.WHITE)
	warning.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	warning.material_override = FX.warning(Color("#e65d46"), RADIUS)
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
	if display_name == "Sentinela de Musgo":
		_encounter = Encounter.new()
		add_child(_encounter)
		_encounter.build("moss_sentinel", .87)
		_encounter.play("entrada")
	refresh()

func tick(delta: float, players: Array) -> void:
	travel = Vector3.ZERO
	slow_left = maxf(0.0, slow_left - delta)
	for id: int in threat.keys():
		threat[id] -= delta * 3.0
		if threat[id] <= 0.0:
			threat.erase(id)
	if stagger_left > 0.0:
		stagger_left = maxf(0.0, stagger_left - delta)
		return
	timer -= delta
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
							if strike_actor.is_valid():
								strike_actor.call(actor, self, 26)
							else:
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
	var best := -INF
	for actor: CharacterBody3D in players:
		var distance := flat_distance(position, actor.position)
		var priority := float(threat.get(actor.get_instance_id(), 0.0)) - distance
		if actor.health > 0 and distance < DETECTION and priority > best and leash_contains(actor.position):
			best = priority
			winner = actor
	return winner

func add_threat(actor: CharacterBody3D, amount: float) -> void:
	var id := actor.get_instance_id()
	threat[id] = minf(120.0, threat.get(id, 0.0) + amount)

func clear_combat_effects() -> void:
	threat.clear()
	stagger_left = 0.0
	slow_left = 0.0

func move_toward_destination(speed: float) -> void:
	var vector := destination - position
	vector.y = 0
	if vector.length_squared() < .004:
		return
	heading = vector.normalized()
	velocity = heading * speed * (1.0 - slow_strength if slow_left > 0.0 else 1.0)
	move_and_slide()
	travel = get_real_velocity()

func hurt(amount: int) -> bool:
	if health <= 0:
		return false
	health = maxi(0, health - amount)
	if health == 0:
		clear_combat_effects()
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
	if _encounter != null and health <= 0 and _shown_health > 0:
		_encounter.play("derrota")
	elif _encounter != null and health > 0 and _shown_health == 0:
		_encounter.play("entrada")
	_shown_health = health
	display.visible = health > 0 or (_encounter != null and _encounter.age < Encounter.CHAPTERS.derrota)
	warning.visible = phase == WARN
	tag.visible = health > 0
	tag.text = "%s  ·  %d PV" % [display_name, health]
	ring.visible = warning.visible
	if shown_phase != phase:
		shown_phase = phase
		visual_age = 0.0
		if _encounter != null and phase == WARN:
			_encounter.play("rugido")

func _process(delta: float) -> void:
	if display == null:
		return
	if is_replica:
		position = position.lerp(replica_at, 1.0 - exp(-20.0 * delta))
	visual_age += delta
	if _encounter != null:
		_encounter.channel = phase == WARN and health > 0
		_encounter.animate(delta)
		if health <= 0:
			var collapse := smoothstep(.0, 1.19, _encounter.age)
			display.position.y = -.44 * collapse
			display.rotation.z = collapse * .84
			display.scale = Vector3.ONE * lerpf(1.0, .55, collapse)
			display.visible = collapse < 1.0
			return
		display.position.y = -.28 * (1.0 - smoothstep(.0, .78, _encounter.age)) if _encounter.chapter == "entrada" else .0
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
