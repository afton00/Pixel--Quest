extends Node3D
## The encounter sends chapters. This node changes silhouettes and plays their brief audiovisual cues.

const Geo = preload("res://world/geometry.gd")
const Art = preload("res://art/surfaces.gd")
const Sound = preload("res://art/combat_audio.gd")
const PROFILES := {
	"mestre_dente": ["#dcaf7d", "ore", "roar_drill", 4, .93],
	"vigia_salmoural": ["#8bdcf0", "crystal", "roar_brine", 6, .91],
	"arconte_ressonancia": ["#f0c399", "crystal", "roar_prism", 4, 1.24],
	"coro_das_cisternas": ["#a5b2fa", "ore", "roar_chorus", 6, 1.31],
	"moss_sentinel": ["#b2c888", "stone", "roar_drill", 5, .67],
	"tide_warden": ["#80cfda", "crystal", "roar_brine", 4, 1.03],
}
const CHAPTERS := {"entrada": 1.0, "rugido": .72, "invocacao": .86, "ruptura": 1.06, "derrota": 1.55}

var profile: Array
var identity := ""
var chapter := ""
var age := 0.0
var phase := 0
var warded := false
var channel := false
var _clock := .0
var _shells: Array[MeshInstance3D] = []
var _cores: Array[MeshInstance3D] = []
var _wake: Array[MeshInstance3D] = []

func build(id: String, size: float) -> void:
	identity = id
	profile = PROFILES[id]
	scale = Vector3.ONE * size
	var color := Color(profile[0])
	var casing := Art.material(color.darkened(.48), profile[1])
	var core := Art.material(color, "crystal", false, .68, .56, .91)
	var amount: int = profile[3]
	for index in amount:
		var shape := Vector3(.26,.37,.20) if id == "arconte_ressonancia" else Vector3(.22,.45,.29) if id == "coro_das_cisternas" else Vector3(.36,.22,.31)
		_shells.append(_piece(shape, casing))
		_cores.append(_piece(Vector3(.12,.31,.12) if id == "arconte_ressonancia" else Vector3(.17,.20,.13), core))
		_wake.append(_piece(Vector3(.061,.15,.085), core))
	animate(.0)

func play(event: String, elapsed: float = 0.0) -> void:
	if not CHAPTERS.has(event):
		return
	chapter = event
	age = elapsed
	if elapsed < .30 and event in ["entrada", "rugido", "ruptura", "invocacao"]:
		Sound.play(self, "summon" if event == "invocacao" else String(profile[2]), global_position)

func animate(delta: float) -> void:
	_clock += delta
	age += delta
	var span: float = CHAPTERS.get(chapter, .01)
	var progress := clampf(age / span, 0.0, 1.0)
	var reveal := smoothstep(.0, .50, progress)
	var envelope := sin(progress * PI)
	var dead := chapter == "derrota"
	var wet := identity in ["coro_das_cisternas", "vigia_salmoural", "tide_warden"]
	for index in _shells.size():
		var angle := float(index) * TAU / _shells.size()
		var outward := Vector3(sin(angle), 0, cos(angle))
		var launch := 1.0 + phase * .28 if phase > 0 else .88
		var fall := progress * 1.2 if dead else 0.0
		var y := float(profile[4])
		var shell := _shells[index]
		var core := _cores[index]
		var particle := _wake[index]
		shell.position = outward * (launch + fall + envelope * float(chapter == "ruptura") * .56)
		shell.position.y = maxf(.08, y - (reveal * .90 if dead else .0) + sin(_clock * 2.2 + index) * .09)
		shell.rotation = Vector3(fall * 2.1, angle + progress * float(dead), envelope * .40 + fall)
		shell.visible = (phase < 2 or warded or (chapter == "ruptura" and progress < .86)) and (not dead or progress < .92)
		var orbit := angle + _clock * (2.45 if channel else .58 + phase * .31)
		core.position = Vector3(sin(orbit), 0, cos(orbit)) * (.61 + phase * .21)
		core.position.y = maxf(.06, y + (index % 2) * .16 - (fall * .65 if dead else 0.0))
		core.rotation = Vector3(.23 + envelope * .38, orbit, .25 * sin(orbit))
		core.visible = (phase > 0 or channel or chapter in ["entrada", "invocacao"]) and (not dead or progress < .83)
		particle.position = outward * (.50 + progress * (2.0 if wet else 1.45))
		particle.position.y = maxf(.07, sin(progress * PI) * (.83 if wet else 1.15) + .12 * (index % 2))
		particle.scale.y = 1.0 + (2.1 if wet else .91) * envelope
		particle.rotation.y = angle + progress * 1.68
		particle.visible = envelope > .08 and chapter in ["entrada", "rugido", "ruptura", "invocacao", "derrota"]

func _piece(dimensions: Vector3, material: Material) -> MeshInstance3D:
	var part := Geo.new().box(self, Vector3.ZERO, dimensions, Color.WHITE)
	part.material_override = material
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part
