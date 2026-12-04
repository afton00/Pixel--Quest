extends RefCounted

const Art = preload("res://art/surfaces.gd")
const COLORS := {"fire": "#ff943c", "ice": "#a1edff", "lightning": "#fff8a3", "arcane": "#cb8cff", "physical": "#ffc074", "nature": "#80e6ac", "water": "#6de9e9"}

static func burst(parent: Node3D, at: Vector3, element: String) -> void:
	var emitter := GPUParticles3D.new()
	emitter.emitting = false
	emitter.one_shot = true
	emitter.amount = 15
	emitter.explosiveness = .91
	emitter.lifetime = .48
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 67.0
	process.initial_velocity_min = 1.8
	process.initial_velocity_max = 4.5 if element == "lightning" else 3.2
	process.gravity = Vector3(0, -6, 0)
	process.scale_min = .42
	process.scale_max = 1.15
	emitter.process_material = process
	var bits := BoxMesh.new()
	bits.size = Vector3(.13, .13, .13) if element != "lightning" else Vector3(.08, .27, .08)
	bits.material = Art.material(Color(COLORS.get(element, COLORS.physical)), "crystal", false, .8)
	emitter.draw_pass_1 = bits
	parent.add_child(emitter)
	emitter.global_position = at + Vector3.UP * .25
	emitter.finished.connect(emitter.queue_free)
	emitter.emitting = true

static func shield(parent: Node3D, size: float) -> MeshInstance3D:
	var shield_mesh := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = .79 * size
	ring.outer_radius = .88 * size
	ring.rings = 12
	ring.ring_segments = 8
	shield_mesh.mesh = ring
	shield_mesh.material_override = Art.material(Color("#7ee6ec"), "crystal", false, .92)
	shield_mesh.position.y = .22
	parent.add_child(shield_mesh)
	return shield_mesh

static func strike(parent: Node3D, pattern: Dictionary) -> void:
	burst(parent, pattern.at, pattern.element)
	var trail := MeshInstance3D.new()
	var tint := Color(COLORS.get(pattern.element, COLORS.physical))
	var from: Vector3 = pattern.at
	var radius: float = pattern.reach
	var direction: Vector3 = pattern.heading
	var wave: bool = pattern.shape in ["ring", "circle", "cross"]
	if wave:
		var ring := TorusMesh.new()
		ring.inner_radius = radius * .91
		ring.outer_radius = radius
		ring.rings = 6
		ring.ring_segments = 22
		trail.mesh = ring
		trail.scale = Vector3(.20, .15, .20)
	else:
		var beam := BoxMesh.new()
		beam.size = Vector3(.21, .11, radius)
		trail.mesh = beam
		trail.rotate_y(atan2(direction.x, direction.z))
	var finish := StandardMaterial3D.new()
	finish.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	finish.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	finish.albedo_color = tint
	trail.material_override = finish
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(trail)
	trail.global_position = from + Vector3.UP * .24 + (Vector3.ZERO if wave else direction * radius * .5)
	var flight := trail.create_tween().set_parallel(true)
	if wave:
		flight.tween_property(trail, "scale", Vector3(1, .16, 1), .34).set_trans(Tween.TRANS_CUBIC)
	flight.tween_property(finish, "albedo_color:a", 0.0, .36)
	flight.chain().tween_callback(trail.queue_free)
