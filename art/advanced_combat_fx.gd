extends RefCounted

const PixelFX = preload("res://art/combat_fx.gd")
const ELEMENTS := {
	"physical": [&"terra", Color("#e4bc87")],
	"fire": [&"fogo", Color("#fb835c")],
	"ice": [&"gelo", Color("#9fe0f5")],
	"lightning": [&"eletricidade", Color("#fff1a8")],
	"arcane": [&"arcano", Color("#d7adf9")],
}
const STATUS := {
	"burn": "QUEIMADURA", "freeze": "CONGELAMENTO", "stun": "ATORDOAMENTO", "slow": "LENTIDÃO",
}
const MAX_ACTIVE := 36
static var active := 0
static var cube: BoxMesh

static func show(parent: Node3D, event: Dictionary) -> void:
	if DisplayServer.get_name() == "headless" or active >= MAX_ACTIVE or not parent.is_inside_tree():
		return
	var kind := str(event.get("kind", ""))
	var at: Vector3 = event.get("at", Vector3.ZERO)
	var destination: Vector3 = event.get("to", at)
	var element: Array = ELEMENTS.get(str(event.get("element", "physical")), ELEMENTS["physical"])
	var glyph: StringName = element[0]
	var color: Color = element[1]
	var duration := clampf(float(event.get("duration", 0.45)), 0.10, 15.0)
	var radius := clampf(float(event.get("radius", 1.25)), 0.36, 8.0)
	var amount := int(event.get("amount", 0))
	var heading := atan2(destination.x - at.x, destination.z - at.z)
	var effect := Node3D.new()
	effect.name = "CombatEffect"
	parent.add_child(effect, true)
	effect.global_position = at
	active += 1
	effect.tree_exited.connect(func() -> void: active -= 1, CONNECT_ONE_SHOT)
	var lifetime := 0.66
	match kind:
		"launch":
			lifetime = launch(effect, effect.to_local(destination), color, float(event.get("speed", 8.0)))
		"telegraph":
			lifetime = duration
			ground_mark(effect, radius, Color("#f57c70"), lifetime)
		"zone":
			lifetime = maxf(0.65, duration)
			ground_mark(effect, radius, color, lifetime)
			PixelFX.emit_at(effect, Vector3.UP * 0.07, glyph, radius * 2.3, 0.62)
		"dash":
			dash_pixels(effect, effect.to_local(destination), color)
			PixelFX.emit_at(effect, Vector3.UP * 0.08, &"rastro", 2.4, 0.42, heading)
		"swing", "riposte":
			PixelFX.emit_at(effect, Vector3.UP * 0.14, &"espada", radius * 2.3, 0.37, heading)
			if kind == "riposte":
				burst(effect, Color("#ffebac"), 10, radius, 0.37)
				caption(effect, "CONTRA-ATAQUE", Color("#ffebac"))
		"charge":
			lifetime = clampf(duration, 0.5, 2.0)
			PixelFX.emit_at(effect, Vector3.UP * 0.09, &"energia", radius * 2.1, lifetime)
			burst(effect, color, 7, radius * 0.64, minf(lifetime, 0.6), true)
		"impact", "critical":
			var critical := kind == "critical"
			lifetime = 0.86
			PixelFX.emit_at(effect, Vector3.UP * 0.12, &"explosao" if critical else glyph,
				radius * (2.35 if critical else 1.65), 0.49)
			burst(effect, color, 13 if critical else 7, radius, 0.42)
			if amount > 0:
				caption(effect, "%d!" % amount if critical else str(amount), Color("#ffe38f") if critical else Color("#fff2d8"), critical)
		"parry", "block":
			var parry := kind == "parry"
			var guard_color := Color("#a2eaf1") if parry else Color("#a0c7f5")
			PixelFX.emit_at(effect, Vector3.UP * 0.10, &"escudo", radius * 1.8, 0.46)
			burst(effect, guard_color, 10 if parry else 5, radius * 0.7, 0.37)
			caption(effect, "APARO" if parry else "BLOQUEIO", guard_color)
		"heal", "buff", "summon":
			var remedy := Color("#a1e5ac")
			PixelFX.emit_at(effect, Vector3.UP * 0.10, &"cura" if kind == "heal" else glyph, radius * 2.0, 0.48)
			burst(effect, remedy if kind == "heal" else color, 9, radius * 0.54, 0.55)
			if kind == "heal" and amount > 0:
				caption(effect, "+%d" % amount, remedy)
		"status":
			PixelFX.emit_at(effect, Vector3.UP * 0.20, glyph, radius * 1.30, 0.46)
			var label := str(STATUS.get(str(event.get("status", "")), ""))
			if not label.is_empty():
				caption(effect, label, color)
		_:
			effect.queue_free()
			return
	effect.create_tween().tween_callback(effect.queue_free).set_delay(lifetime)

static func launch(effect: Node3D, destination: Vector3, color: Color, speed: float) -> float:
	var travel := clampf(destination.length() / maxf(0.1, speed), 0.12, 2.0)
	var direction := destination.normalized()
	var bolt := Node3D.new()
	effect.add_child(bolt)
	if direction.length_squared() > 0.01:
		var up := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
		bolt.basis = Basis.looking_at(direction, up)
	var core := pixel(bolt, color.lightened(0.6), Vector3(0.11, 0.11, 0.26))
	core.rotation.z = PI * 0.25
	for index in range(1, 5):
		var taper := 1.0 - index * 0.17
		var offset := (0.05 if index % 2 == 0 else -0.05) * taper
		var tail := pixel(bolt, color.darkened(index * 0.12), Vector3.ONE * 0.13 * taper)
		tail.position = Vector3(offset, offset, index * 0.11)
	var animation := bolt.create_tween()
	animation.tween_property(bolt, "position", destination, travel)
	return travel + 0.03

static func ground_mark(effect: Node3D, radius: float, color: Color, duration: float) -> void:
	var ring := MeshInstance3D.new()
	var disk := CylinderMesh.new()
	disk.top_radius = radius
	disk.bottom_radius = radius
	disk.height = 0.014
	disk.radial_segments = 24
	disk.rings = 0
	ring.mesh = disk
	ring.material_override = PixelFX.warning(color, radius)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effect.add_child(ring)
	ring.position.y = 0.045
	var count := clampi(ceili(radius * 12.0), 10, 30)
	var edge_color := color.lightened(0.32)
	for index in count:
		var angle := TAU * float(index) / count
		var position := Vector3(cos(angle) * radius, 0.07, sin(angle) * radius)
		if index % 3 == 0:
			position.y += 0.05
		var edge := pixel(effect, edge_color, Vector3(0.11, 0.06, 0.11))
		edge.position = position.snapped(Vector3(0.075, 0.01, 0.075))
		edge.create_tween().tween_property(edge, "scale", Vector3.ZERO, minf(duration, 0.22)).set_delay(maxf(0.0, duration - 0.22))

static func dash_pixels(effect: Node3D, destination: Vector3, color: Color) -> void:
	for index in range(1, 8):
		var cell := pixel(effect, color.darkened(index * 0.035), Vector3(0.18, 0.06, 0.18))
		var progress := index / 8.0
		cell.position = destination * progress + Vector3.UP * 0.075
		cell.create_tween().tween_property(cell, "scale", Vector3.ZERO, 0.28).set_delay(progress * 0.18)

static func burst(effect: Node3D, color: Color, count: int, radius: float, duration: float, inward: bool = false) -> void:
	for index in count:
		var angle := index * TAU / count
		var travel := radius * (0.47 + (index % 3) * 0.18)
		var target := Vector3(cos(angle) * travel, 0.30 + (index % 4) * 0.20, sin(angle) * travel)
		var start := Vector3(0, 0.44, 0)
		var size := 0.082 + (index % 4) * 0.022
		var mote := pixel(effect, color.lightened(0.31) if index % 3 == 0 else color, Vector3.ONE * size)
		mote.position = target if inward else start
		mote.rotation = Vector3(0.41, angle, 0.65)
		var motion := mote.create_tween().set_parallel(true)
		motion.tween_property(mote, "position", start if inward else target, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		motion.tween_property(mote, "scale", Vector3.ZERO, duration * 0.68).set_delay(duration * 0.32)

static func caption(effect: Node3D, content: String, color: Color, emphasized: bool = false) -> void:
	var text := Label3D.new()
	text.text = content
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.font_size = 45 if emphasized else 32
	text.outline_size = 8
	text.outline_modulate = Color("#231b2a")
	text.modulate = color
	text.pixel_size = 0.010 if emphasized else 0.008
	text.no_depth_test = false
	text.position = Vector3.UP * (1.86 if emphasized else 1.59)
	effect.add_child(text)
	var animation := text.create_tween().set_parallel(true)
	animation.tween_property(text, "position:y", text.position.y + 0.72, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	animation.tween_property(text, "modulate:a", 0.0, 0.24).set_delay(0.36)
	animation.tween_property(text, "outline_modulate:a", 0.0, 0.24).set_delay(0.36)

static func pixel(effect: Node3D, color: Color, dimensions: Vector3) -> MeshInstance3D:
	if cube == null:
		cube = BoxMesh.new()
		cube.size = Vector3.ONE
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	var shape := MeshInstance3D.new()
	shape.mesh = cube
	shape.material_override = material
	shape.scale = dimensions
	shape.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effect.add_child(shape)
	return shape
