extends Node3D

const Build = preload("res://world/cities/mesh_builder.gd")
const FX = preload("res://art/combat_fx.gd")
const Geo = preload("res://world/geometry.gd")
const Kit = preload("res://characters/voxel_kit.gd")
const MAX_HEALTH: int = 150
const PULSE: float = 3.05
const CHANNEL: float = 5.45
const BAND: float = .83

var active: bool = false
var health: int = MAX_HEALTH
var windup: bool = false
var cross_attack: bool = false
var wait: float = .45
var strike: int = 0
var floating_phase: float = 0.0
var body: Node3D
var circle: MeshInstance3D
var cross: Node3D
var label: Label3D
var strike_actor: Callable
var stagger_left: float = 0.0
var slow_left: float = 0.0
var slow_strength: float = 0.0

func build(draw: bool) -> void:
	if not draw:
		return
	var shape := Geo.new()
	body = Node3D.new()
	add_child(body)
	body.scale = Vector3(1.25, 1.34, 1.25)
	body.rotation.y = PI
	Kit.part(body, &"Guardian")
	var tidal := Build.new()
	tidal.use_world_coordinates = false
	for sign: float in [-1, 1]:
		for segment in range(3):
			var at := Vector3(sign * (.44 + segment * .071), 1.14 + segment * .17, -.26 + segment * .022)
			tidal.bevel(at, Vector3(.33, .18, .38), Color("#477375").lightened(segment * .069), "cliff",
				Basis(Vector3.BACK, sign * (.22 + segment * .19)))
		tidal.bevel(Vector3(sign * .29, 1.70, -.08), Vector3(.16, .38, .19), Color("#719ea6"), "crystal",
			Basis(Vector3.BACK, -.17 * sign))
		for line in range(3):
			tidal.box(Vector3(sign * (.11 + line * .128), .92 + line * .039, -.591),
				Vector3(.083, .032, .021), Color("#71c6ba"), "crystal", Basis(Vector3.BACK, sign * .39), .40)
	tidal.finish(body, 0, false)
	label = Geo.marker(self, Vector3(0, 3.18, 0), "", Color("#ffe3bc"))
	label.outline_size = 14

	var alert := FX.warning(Color("#ff7755"), PULSE)
	circle = shape.cylinder(self, Vector3(0, .074, 0), PULSE, .016, Color.WHITE, 36)
	circle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	circle.material_override = alert
	cross = Node3D.new()
	add_child(cross)
	var flood := FX.warning(Color("#ed6ba8"), CHANNEL, true, BAND)
	for size: Vector3 in [Vector3(CHANNEL * 2, .02, BAND * 2), Vector3(BAND * 2, .02, CHANNEL * 2)]:
		var line := shape.box(cross, Vector3(0, .071, 0), size, Color.WHITE)
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		line.material_override = flood
	refresh()

func activate() -> void:
	active = true
	refresh()

func reset() -> void:
	active = false
	health = MAX_HEALTH
	strike = 0
	windup = false
	wait = .45
	stagger_left = 0.0
	slow_left = 0.0
	refresh()

func hurt(damage: int) -> bool:
	if not active or health <= 0:
		return false
	health = maxi(0, health - damage)
	if health == 0:
		windup = false
	refresh()
	return true

func tick(delta: float, targets: Array) -> void:
	if not active or health <= 0 or targets.is_empty():
		return
	slow_left = maxf(0.0, slow_left - delta)
	if stagger_left > 0.0:
		stagger_left = maxf(0.0, stagger_left - delta)
		return
	wait -= delta * (1.0 - slow_strength if slow_left > 0.0 else 1.0)
	if wait > 0:
		return
	if not windup:
		windup = true
		strike += 1
		cross_attack = strike % 2 == 0
		wait = .94 if health > 75 else .67
	else:
		for actor: CharacterBody3D in targets:
			var away := actor.position - position
			var spans := Vector2(absf(away.x), absf(away.z))
			var inside := maxf(spans.x, spans.y) <= CHANNEL and minf(spans.x, spans.y) <= BAND
			if inside if cross_attack else spans.length() <= PULSE:
				var amount := 25 if health > 75 else 32
				if strike_actor.is_valid():
					strike_actor.call(actor, self, amount)
				else:
					actor.take_damage(amount)
		windup = false
		wait = 1.40 if health > 75 else .95
	refresh()

func synchronize(fighting: bool, hp: int, notice: int) -> void:
	active = fighting
	health = hp
	windup = notice > 0
	cross_attack = notice == 2
	refresh()

func refresh() -> void:
	if body == null:
		return
	body.visible = active and health > 0
	body.scale.y = 1.12 if windup else 1.34
	label.visible = body.visible
	label.text = "GUARDIÃO DAS MARÉS  ·  %d PV" % health
	circle.visible = body.visible and windup and not cross_attack
	cross.visible = body.visible and windup and cross_attack

func _process(delta: float) -> void:
	if body == null or not body.visible:
		return
	floating_phase += delta
	body.position.y = sin(floating_phase * 2.1) * .051 + .04
	body.rotation.z = sin(floating_phase * (11.0 if windup else 2.3)) * (.028 if windup else .013)
