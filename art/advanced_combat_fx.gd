extends RefCounted

const Accent = preload("res://art/spell_accents.gd")
const Ultimate = preload("res://art/hero_ultimate.gd")
const Spells = preload("res://characters/animation/spell_motion.gd")
const PixelFX = preload("res://art/combat_fx.gd")
const CRAFT_ATLAS = preload("res://assets/effects/oficios_atlas.png")
const ELEMENTS := {
	"physical": [&"terra", Color("#e4bc87")],
	"fire": [&"fogo", Color("#fb835c")],
	"ice": [&"gelo", Color("#9fe0f5")],
	"lightning": [&"eletricidade", Color("#fff1a8")],
	"arcane": [&"arcano", Color("#d7adf9")],
	"nature": [&"vento", Color("#a2d57e")], "life": [&"cura", Color("#8fe6b5")],
	"time": [&"energia", Color("#f5cf88")], "astral": [&"arcano", Color("#b7a6ff")],
	"wind": [&"vento", Color("#c1eee7")], "earth": [&"terra", Color("#e0b090")],
	"water": [&"gelo", Color("#79d9ed")],
}
const STATUS := {
	"burn": "QUEIMADURA", "freeze": "CONGELAMENTO", "stun": "ATORDOAMENTO", "slow": "LENTIDÃO",
}
const SURFACE_COLORS := {"wood": Color("#d7a475"), "stone": Color("#c2b7a9"),
	"metal": Color("#ffe6a5"), "crystal": Color("#9aeee7")}
const RARITIES := {
	"common": Color("#b8d9ad"), "uncommon": Color("#7ad6d0"),
	"rare": Color("#a8a4f6"), "epic": Color("#e1a4ed"), "legendary": Color("#ffd886"),
}
const MAX_ACTIVE := 36
static var active := 0
static var cube: BoxMesh

static func show(parent: Node3D, event: Dictionary, density: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless" or not parent.is_inside_tree():
		return
	var kind := String(event.get("kind", ""))
	var at: Vector3 = event.get("at", Vector3.ZERO)
	var identity := int(event.get("flight", 0))
	if kind == "projectile_end":
		var flights: Dictionary = parent.get_meta(&"visible_flights", {})
		var carrier: Node3D = flights.get(identity)
		if is_instance_valid(carrier):
			carrier.queue_free()
		return
	if active >= MAX_ACTIVE:
		return
	var destination: Vector3 = event.get("to", at)
	var element: Array = ELEMENTS.get(str(event.get("element", "physical")), ELEMENTS["physical"])
	var glyph: StringName = element[0]
	var color: Color = element[1]
	if event.get("element", "physical") == "physical":
		color = SURFACE_COLORS.get(event.get("surface", ""), color)
	var duration := clampf(float(event.get("duration", 0.45)), 0.10, 15.0)
	var radius := clampf(float(event.get("radius", 1.25)), 0.36, 8.0)
	var amount := int(event.get("amount", 0))
	var heading := atan2(destination.x - at.x, destination.z - at.z)
	var school := str(event.get("element", ""))
	var mechanic := str(event.get("mechanic", ""))
	var effect := Node3D.new()
	effect.name = "CombatEffect"
	parent.add_child(effect, true)
	effect.global_position = at
	active += 1
	effect.tree_exited.connect(func() -> void: active -= 1, CONNECT_ONE_SHOT)
	var lifetime := 0.66
	match kind:
		"launch":
			var combo := int(event.get("combo", 1))
			var flight_color := color.lightened(.33) if combo == 2 else color.lerp(Color("#f7e2a7"), .47) if combo == 3 else color
			lifetime = launch(effect, effect.to_local(destination), flight_color, float(event.get("speed", 8.0)))
			if identity > 0:
				var flights: Dictionary = parent.get_meta(&"visible_flights", {})
				flights[identity] = effect
				parent.set_meta(&"visible_flights", flights)
				effect.tree_exited.connect(func() -> void: flights.erase(identity), CONNECT_ONE_SHOT)
		"telegraph":
			lifetime = duration
			ground_mark(effect, radius, Color("#f57c70"), lifetime)
		"zone":
			lifetime = maxf(0.65, duration)
			ground_mark(effect, radius, color, lifetime)
			PixelFX.emit_at(effect, Vector3.UP * 0.07, glyph, radius * 2.3, 0.62)
			Accent.create(effect, school, mechanic, color, radius, density)
			if density > .35:
				Accent.glyph(effect, school if Accent.CELLS.has(school) else "area", color, minf(radius * 1.25, 4.8), .63)
		"dash":
			dash_pixels(effect, effect.to_local(destination), color)
			PixelFX.emit_at(effect, Vector3.UP * 0.08, &"rastro", 2.4, 0.42, heading)
		"swing", "riposte":
			PixelFX.emit_at(effect, Vector3.UP * 0.14, &"espada", radius * 2.3, 0.37, heading)
			if density > .60:
				Accent.glyph(effect, "slash", color, minf(2.1, radius * .94), .36, heading)
			if kind == "riposte":
				burst(effect, Color("#ffebac"), 10, radius, 0.37)
				caption(effect, "CONTRA-ATAQUE", Color("#ffebac"))
		"preparo_supremo":
			var spec: Array = Spells.ULTIMATES.get(event.get("ultimate", ""), [])
			if not spec.is_empty() and density > .42:
				burst(effect, Color(spec[1]), ceili(9 * density), 1.35, float(spec[3]), true)
			lifetime = .49
		"suprema":
			var id := String(event.get("ultimate", ""))
			if Spells.ULTIMATES.has(id):
				var disruption := Ultimate.new()
				effect.add_child(disruption)
				disruption.build(id, .68, density, false)
				var tint := Color(Spells.ULTIMATES[id][1])
				burst(effect, tint, ceili(8 * density), clampf(radius * .63, 1, 2.6), .62)
				Accent.glyph(effect, school if Accent.CELLS.has(school) else "area", Color(tint, .52),
					clampf(radius * .67, 1.4, 3.3), .72, heading)
			lifetime = .76
		"charge":
			lifetime = clampf(duration, 0.5, 2.0)
			PixelFX.emit_at(effect, Vector3.UP * 0.09, &"energia", radius * 2.1, lifetime)
			burst(effect, color, 7, radius * 0.64, minf(lifetime, 0.6), true)
		"impact", "critical":
			var critical := kind == "critical"
			lifetime = 0.86
			if density > .44:
				PixelFX.emit_at(effect, Vector3.UP * 0.12, &"explosao" if critical else glyph,
					radius * (2.35 if critical else 1.65), 0.49)
			burst(effect, color, ceili((13.0 if critical else 7.0) * density), radius, 0.42)
			if amount > 0:
				caption(effect, "%d!" % amount if critical else str(amount), Color("#ffe38f") if critical else Color("#fff2d8"), critical)
		"guard_break":
			burst(effect, Color("#e2a173"), ceili(11.0 * density), radius, .42)
			caption(effect, "GUARDA QUEBRADA", Color("#ffcc99"))
		"atlas_preview":
			atlas_accent(effect, clampi(int(event.get("tile", 0)), 0, 7))
		"recipe", "refinement":
			color = RARITIES.get(event.get("rarity", "common"), RARITIES.common)
			atlas_accent(effect, 2 if kind == "refinement" else 0)
			if kind == "refinement":
				burst(effect, color, ceili(12 * density), .82, .49, true)
			caption(effect, String(event.get("label", "")), color, true)
		"equip_armor":
			color = RARITIES.get(event.get("rarity", "common"), RARITIES.common)
			PixelFX.emit_at(effect, Vector3.UP * .82, &"escudo", 1.48, .44)
			burst(effect, color, ceili(8.0 * density), .64, .43, true)
			caption(effect, String(event.get("label", "")), color)
		"reward", "equip", "consume", "level", "achievement", "arrive":
			color = RARITIES.get(event.get("rarity", "common"), RARITIES.common)
			var milestone := kind in ["level", "achievement"]
			var symbol := &"cura" if kind == "consume" else &"vento" if kind == "arrive" else &"energia"
			PixelFX.emit_at(effect, Vector3.UP * .08, symbol, 2.70 if milestone else 1.75, .49)
			burst(effect, color, ceili((13.0 if milestone else 7.0) * density), 1.3 if milestone else .82, .44, kind == "equip")
			if milestone:
				caption(effect, str(event.get("label", "")), color, true)
		"parry", "block":
			var parry := kind == "parry"
			var guard_color := Color("#a2eaf1") if parry else Color("#a0c7f5")
			PixelFX.emit_at(effect, Vector3.UP * 0.10, &"escudo", radius * 1.8, 0.46)
			burst(effect, guard_color, ceili((10.0 if parry else 5.0) * density), radius * 0.7, 0.37)
			caption(effect, "APARO" if parry else "BLOQUEIO", guard_color)
		"heal", "buff", "summon":
			if kind == "summon" and event.get("mechanic") == "turret":
				lifetime = duration
				deploy_sentry(effect, color, duration, event.get("element") == "nature")
			var remedy := Color("#a1e5ac")
			PixelFX.emit_at(effect, Vector3.UP * 0.10, &"cura" if kind == "heal" else glyph, radius * 2.0, 0.48)
			burst(effect, remedy if kind == "heal" else color, ceili(9.0 * density), radius * 0.54, 0.55)
			Accent.create(effect, school, mechanic, color, radius, density)
			if density > .35:
				var seal := "summon" if kind == "summon" else "life" if kind == "heal" else "protection"
				Accent.glyph(effect, seal, remedy if kind == "heal" else color, clampf(radius, 1.2, 3.2), .63)
			if kind == "heal" and amount > 0:
				caption(effect, "+%d" % amount, remedy)
		"status":
			PixelFX.emit_at(effect, Vector3.UP * 0.20, glyph, radius * 1.30, 0.46)
			var label := str(STATUS.get(str(event.get("status", "")), ""))
			if not label.is_empty():
				caption(effect, label, color)
		"dissolve":
			Accent.glyph(effect, "dissolve", color, clampf(radius, 1, 2.8), .62)
			burst(effect, color, ceili(7 * density), radius * .60, .48)
		_:
			effect.queue_free()
			return
	effect.create_tween().tween_callback(effect.queue_free).set_delay(lifetime)

static func atlas_accent(effect: Node3D, index: int) -> void:
	var sheet := AtlasTexture.new()
	sheet.atlas = CRAFT_ATLAS
	var tile := Vector2(CRAFT_ATLAS.get_size()) / Vector2(4, 2)
	sheet.region = Rect2(Vector2(index % 4, floori(index / 4.0)) * tile, tile)
	sheet.filter_clip = true
	var sprite := Sprite3D.new()
	sprite.texture = sheet
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.pixel_size = .0035
	sprite.position.y = 1.70
	sprite.scale = Vector3.ONE * .64
	effect.add_child(sprite)
	var tween := sprite.create_tween().set_parallel()
	tween.tween_property(sprite, "scale", Vector3.ONE * 1.25, .44).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "position:y", 2.30, .44)
	tween.tween_property(sprite, "modulate:a", 0.0, .22).set_delay(.22)

static func deploy_sentry(effect: Node3D, color: Color, duration: float, organic: bool) -> void:
	var mound := pixel(effect, Color("#73534f") if organic else Color("#68696f"), Vector3(.46,.21,.42))
	mound.position.y = .11
	var head := Node3D.new()
	head.position.y = .22
	effect.add_child(head)
	var stand := pixel(head, color.darkened(.33), Vector3(.16,.31,.16))
	stand.position.y = .15
	var orb := pixel(head, color, Vector3(.32,.24,.31))
	orb.position.y = .36
	if organic:
		for side: float in [-1, 1]:
			var leaf := pixel(head, color.darkened(.09), Vector3(.29,.07,.16))
			leaf.position = Vector3(side * .19,.22,.02)
			leaf.rotation.z = side * .46
	else:
		pixel(head, color.lightened(.18), Vector3(.10,.086,.34)).position = Vector3(0,.34,-.24)
	head.rotation.y = -.42
	var motion := head.create_tween().set_parallel(true)
	motion.tween_property(head, "rotation:y", TAU, duration * .96)
	motion.tween_property(head, "position:y", -.22, .24).set_delay(maxf(0.0, duration - .24))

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
