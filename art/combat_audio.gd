extends RefCounted
## Procedural, short game sounds authored locally and cached on first use.

const RATE := 22050
const CUES := {
	"swing": Vector3(200, .14, .71), "launch": Vector3(520, .13, .36),
	"impact": Vector3(145, .16, .40), "critical": Vector3(92, .23, .38),
	"block": Vector3(390, .16, .25), "parry": Vector3(850, .22, .13),
	"summon": Vector3(430, .30, .09), "riposte": Vector3(245, .19, .54),
	"recipe": Vector3(740, .25, .07), "refinement": Vector3(480, .26, .24),
	"equip_armor": Vector3(260, .16, .39),
}
const ENCOUNTER := {
	"roar_drill": Vector3(64, .64, .27), "roar_brine": Vector3(123, .56, .32),
	"roar_prism": Vector3(195, .72, .12), "roar_chorus": Vector3(84, .83, .36),
}
static var clips: Dictionary[String, AudioStreamWAV] = {}

static func play(parent: Node3D, cue: String, at: Vector3) -> void:
	if DisplayServer.get_name() == "headless" or (not CUES.has(cue) and not ENCOUNTER.has(cue)):
		return
	if not clips.has(cue):
		clips[cue] = _synthesize(cue, CUES.get(cue, ENCOUNTER.get(cue)))
	var voice := AudioStreamPlayer3D.new()
	voice.stream = clips[cue]
	voice.volume_db = -11.0
	voice.unit_size = 5.0
	voice.max_distance = 21.0
	parent.add_child(voice)
	voice.global_position = at
	voice.finished.connect(voice.queue_free)
	voice.play()

static func _synthesize(cue: String, data: Vector3) -> AudioStreamWAV:
	var samples := roundi(data.y * RATE)
	var bytes := PackedByteArray()
	bytes.resize(samples * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = cue.hash()
	for index in samples:
		var t := float(index) / RATE
		var unit := t / data.y
		var envelope := smoothstep(0.0, .045, unit) * pow(1.0 - unit, 2.0)
		var phase := TAU * data.x * t * (1.0 - unit * .35)
		var tone := .65 * sin(phase) + .19 * sin(phase * 2.38)
		var sample := lerpf(tone, rng.randf_range(-1.0, 1.0), data.z) * envelope
		bytes.encode_s16(index * 2, roundi(sample * 21500.0))
	var result := AudioStreamWAV.new()
	result.format = AudioStreamWAV.FORMAT_16_BITS
	result.mix_rate = RATE
	result.data = bytes
	return result
