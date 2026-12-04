extends Node3D

const FX = preload("res://art/combat_fx.gd")
const Geo = preload("res://world/geometry.gd")
const Presentation = preload("res://combat/creatures/tide_presentation.gd")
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
var body: Presentation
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
	body = Presentation.new()
	add_child(body)
	body.scale = Vector3(1.24, 1.27, 1.24)
	body.pulse_range = PULSE
	body.channel_range = CHANNEL
	body.channel_width = BAND
	body.build()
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
	var engaged := active and health > 0
	body.set_process(true)
	body.synchronize(active, health == 0, windup, cross_attack, health <= 75)
	label.visible = engaged
	label.text = "GUARDIÃO DAS MARÉS  ·  %d PV" % health
	circle.visible = engaged and windup and not cross_attack
	cross.visible = engaged and windup and cross_attack
