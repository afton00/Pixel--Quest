extends Node3D

const Geo = preload("res://world/geometry.gd")
const Kit = preload("res://characters/voxel_kit.gd")
const RADIUS: float = 2.15
const MAX_HEALTH: int = 55
const REST: int = 0
const WARN: int = 1
const RECOVER: int = 2
const DORMANT: int = 3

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
	match phase:
		REST:
			for actor: CharacterBody3D in players:
				if actor.health > 0 and global_position.distance_to(actor.global_position) <= RADIUS + 0.34:
					phase = WARN
					timer = 0.92
					break
		WARN:
			if timer <= 0.0:
				for actor: CharacterBody3D in players:
					if global_position.distance_to(actor.global_position) <= RADIUS:
						actor.take_damage(26)
				phase = RECOVER
				timer = 1.65
		RECOVER:
			if timer <= 0.0:
				phase = REST
		DORMANT:
			if timer <= 0.0:
				health = MAX_HEALTH
				phase = REST
	refresh()

func hurt(amount: int) -> bool:
	if health <= 0:
		return false
	health = maxi(0, health - amount)
	if health == 0:
		phase = DORMANT
		timer = 8.0
	refresh()
	return true

func synchronize(new_health: int, new_phase: int) -> void:
	health = new_health
	phase = new_phase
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
	visual_age += delta
	if phase == WARN:
		var charge := clampf(visual_age / .92, 0, 1)
		display.scale = Vector3(1.0 + .16 * charge, 1.0 - .20 * charge, 1.0 + .16 * charge)
		display.rotation.x = sin(visual_age * 23.0) * charge * .10
	elif phase == RECOVER:
		var spring := sin(minf(visual_age, .5) * TAU * 2.0) * exp(-6.0 * visual_age)
		display.scale = Vector3(1.0 - .12 * spring, 1.0 + .28 * spring, 1.0 - .12 * spring)
		display.rotation.x = -.27 * spring
	else:
		display.scale = Vector3(1, 1 + sin(visual_age * 2.40) * .038, 1)
		display.rotation.x = 0.0
