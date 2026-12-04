extends RefCounted
## Authored time profiles for rigid voxel anatomy; animations are shared by compatible rigs.

const CLIPS := {
	"repouso": [2.05, .06, true], "observacao": [1.68, .14, true],
	"caminhada": [.90, .32, true], "corrida": [.51, .62, true], "patrulha": [1.18, .32, true],
	"preparo": [.82, .66, false], "ataque": [.43, .85, false], "especial": [.61, 1.15, false],
	"defesa": [.63, .36, false], "dano": [.24, .40, false], "atordoamento": [.58, .29, true],
	"fuga": [.47, .72, true], "recuperacao": [.54, .24, false],
	"respiracao": [2.6, .48, true], "rugido": [.69, 1.0, false],
	"mira": [.93, .92, false], "distancia": [.49, 1.0, false],
	"despertar": [.88, 1.10, false], "transformacao": [.80, 1.20, false], "derrota": [1.05, 1.30, false],
}
const FLOATING := ["astral", "elemental", "arcane", "resonator", "chorus", "fish", "volcanic"]
const HEAVY := ["mole", "golem", "resonator", "chorus", "guardian"]
const TRAVEL := ["patrulha", "caminhada", "corrida", "fuga"]
# Lunge, hip roll, secondary swing and impact cadence are separate by body plan.
const ANATOMIES := {
	"arcane": Vector4(.40, .11, 1.42, .29),
	"astral": Vector4(.28, .19, 1.18, .44),
	"automaton": Vector4(.74, .16, .52, .53),
	"beast": Vector4(1.17, .21, 1.08, .36),
	"burrower": Vector4(.81, .44, 1.31, .34),
	"chorus": Vector4(.41, .15, 1.21, .50),
	"corrupted": Vector4(1.18, .37, 1.01, .27),
	"crab": Vector4(.47, .37, .48, .28),
	"dragon": Vector4(1.21, .20, 1.55, .43),
	"elemental": Vector4(.64, .09, 1.29, .32),
	"fish": Vector4(.85, .38, 1.62, .25),
	"frost": Vector4(.84, .25, .74, .49),
	"golem": Vector4(1.24, .14, .57, .48),
	"guardian": Vector4(.88, .20, .82, .46),
	"mantis": Vector4(.93, .27, 1.11, .23),
	"mole": Vector4(1.22, .24, .75, .42),
	"resonator": Vector4(.46, .07, 1.01, .55),
	"sprout": Vector4(.56, .48, 1.21, .35),
	"volcanic": Vector4(.78, .12, .92, .47),
}
static var banks: Dictionary[String, AnimationLibrary] = {}

static func library(body: String, rank: String, bones: Array[String], rests: Array[Vector3]) -> AnimationLibrary:
	var key := "%s:%s:%s" % [body, rank, ",".join(bones)]
	if banks.has(key):
		return banks[key]
	var bank := AnimationLibrary.new()
	for label: String in CLIPS:
		bank.add_animation(label, _clip(body, rank, bones, rests, label))
	banks[key] = bank
	return bank

static func _clip(body: String, rank: String, bones: Array[String], rests: Array[Vector3], label: String) -> Animation:
	var config: Array = CLIPS[label]
	var amplitude: float = config[1]
	var clip := Animation.new()
	clip.length = float(config[0]) * (1.13 if body in HEAVY else 1.0)
	clip.loop_mode = Animation.LOOP_LINEAR if config[2] else Animation.LOOP_NONE
	var cadence: Vector4 = ANATOMIES[body]
	var times := [0.0, .15, cadence.w, .60, .78, 1.0]
	for index in bones.size():
		var bone := bones[index]
		var path := NodePath("Esqueleto:" + bone)
		var rotation := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(rotation, path)
		var positions := -1
		if index == 0 or (rank == "boss" and (bone.begins_with("braco") or bone.begins_with("coluna") or bone.begins_with("ancora") or bone in ["prisma", "coletor"])):
			positions = clip.add_track(Animation.TYPE_POSITION_3D)
			clip.track_set_path(positions, path)
		for u: float in times:
			var angles := _angles(body, bone, index, label, u) * amplitude
			if bone in ["tronco", "focinho"]:
				angles *= Vector3(cadence.x, .63 + cadence.z * .29, .46 + cadence.y * 2.0)
			elif bone.begins_with("asa") or bone.begins_with("cauda") or bone.begins_with("tentaculo"):
				angles *= cadence.z
			clip.rotation_track_insert_key(rotation, clip.length * u, Quaternion.from_euler(angles))
			if positions != -1:
				var offset := _offset(body, bone, rests[index], label, u)
				clip.position_track_insert_key(positions, clip.length * u, rests[index] + offset)
	return clip

static func _angles(body: String, bone: String, index: int, label: String, u: float) -> Vector3:
	var phase := TAU * u
	var sine := sin(phase)
	var at := bone.get_slice("_", bone.get_slice_count("_") - 1).to_int()
	var side := -1.0 if "_e_" in bone or "_-1" in bone else 1.0
	var stagger := sin(phase - at * .71)
	if label in TRAVEL:
		if bone.begins_with("pata"):
			var order := (PI if side < 0.0 else 0.0) + at * (1.65 if body in ["crab", "mantis"] else PI)
			return Vector3(sin(phase + order) * (.72 if body == "crab" else 1.0), 0, cos(phase + order) * .22 * side)
		if bone.begins_with("asa"):
			return Vector3(.18 * sine, .22 * side, sin(phase * 2.0) * side * 1.47)
		if bone.begins_with("cauda") or bone.begins_with("tentaculo"):
			return Vector3(0, stagger * (.9 if body in ["fish", "burrower"] else .46), stagger * .07)
		if bone.begins_with("braco"):
			return Vector3(sine * side * .51, .12 * side, 0)
		return Vector3(sine * .12, 0, sine * .15)
	if label == "respiracao":
		return Vector3(sine * .062, .0, stagger * .037)
	if label == "rugido":
		var accent := sin(PI * smoothstep(.0, .94, u))
		if bone == "mandibula":
			return Vector3(-.56 * accent, .0, .0)
		if bone in ["tronco", "focinho"]:
			return Vector3(-.40 * accent, .09 * stagger, .06 * accent)
		if bone.begins_with("asa") or bone.begins_with("tentaculo"):
			return Vector3(.36 * accent, side * .23 * accent, side * .7 * accent)
		return Vector3(.12 * stagger * accent, .15 * side * accent, .18 * side * accent)
	if label in ["repouso", "observacao", "atordoamento"]:
		if bone in ["prisma", "coletor"]:
			return Vector3(.21 * sine, sin(phase) * 2.5, .18 * sine)
		if bone.begins_with("orbita") or bone.begins_with("coluna"):
			return Vector3(.38 * stagger, sin(phase + at) * .49, .60 * stagger)
		if bone.begins_with("cauda") or bone.begins_with("tentaculo"):
			return Vector3(0, stagger * .78, 0)
		if bone.begins_with("asa"):
			return Vector3(0, 0, sin(phase * 2.0) * 1.2 * side)
		if bone in ["tronco", "focinho"]:
			return Vector3(.15 * sine, .54 * sine, .10 * sine)
		return Vector3(stagger * .13, 0, 0)
	var beat := sin(PI * u)
	var lead := smoothstep(0.0, .38, u)
	var release := 1.0 - smoothstep(.28, 1.0, u)
	var drive := lead * release
	var hold := smoothstep(0.0, 1.0, u)
	var ceremonial := label in ["despertar", "transformacao"]
	var collapse := label == "derrota"
	if label in ["preparo", "defesa", "mira"]:
		drive = -smoothstep(0.0, .9, u)
	elif label in ["dano", "recuperacao"]:
		drive = -beat * .83
	elif collapse:
		drive = hold
	if bone == "tronco":
		return Vector3(drive * (.78 if body in ["mole", "golem", "mantis"] else .35),
			.16 * drive, hold * .84 if collapse else .10 * beat)
	if bone == "mandibula":
		return Vector3(-.41 * beat if label in ["ataque", "especial", "distancia"] else -.12 * beat, 0, 0)
	if label in ["mira", "distancia"] and (bone.begins_with("braco") or bone.begins_with("orbita") or bone.begins_with("asa")):
		var press := smoothstep(.0, 1.0, u) if label == "mira" else 1.0 - smoothstep(.17, 1.0, u)
		return Vector3(-.82 * press, side * .54 * press, side * -.43 * press)
	if bone in ["prisma", "coletor"]:
		return Vector3(.36 * beat, (TAU if ceremonial else 2.3) * u, .19 * beat)
	if bone.begins_with("braco") and body == "resonator":
		var accent := sin(PI * clampf((u - at * .09) / .73, 0.0, 1.0))
		return Vector3(accent * (1.12 if ceremonial else .96) + drive * .31, drive * .55, accent * (1.0 if at % 2 == 0 else -1.0))
	if body == "chorus" and (bone.begins_with("coluna") or bone.begins_with("ancora")):
		var staggered := sin(PI * clampf((u - at * .11) / .75, 0.0, 1.0))
		return Vector3(staggered * .56, drive * (.30 + at * .19), staggered * (.73 if ceremonial else .36))
	if bone == "broca":
		return Vector3(.29 * drive, 0, TAU * u * (1.0 if ceremonial else 2.0))
	if bone.begins_with("escora"):
		return Vector3(.51 * drive, -.21 * drive * side, side * (.76 * beat if ceremonial else .38 * drive))
	if bone.begins_with("asa") or bone.begins_with("orbita"):
		return Vector3(.37 * drive, .41 * beat, side * (.82 * drive + .21 * beat))
	if bone.begins_with("cauda") or bone.begins_with("tentaculo"):
		return Vector3(.21 * drive, sin(u * TAU - at * .6) * .68 * beat, 0)
	if bone.begins_with("ornamento"):
		return Vector3(.09 * sin(u * TAU - index * .17) * beat, 0, .07 * drive)
	if bone.begins_with("pata"):
		return Vector3(-.24 * drive, 0, .21 * side * drive)
	return Vector3(-drive * 1.20, side * drive * .61, side * beat * .22)

static func _offset(body: String, bone: String, rest: Vector3, label: String, u: float) -> Vector3:
	var arc := sin(u * PI)
	var smooth := smoothstep(0.0, 1.0, u)
	if bone != "tronco":
		if label == "transformacao":
			return Vector3(rest.x * .55, (.30 + rest.y * .12) * (1.0 if bone.begins_with("coluna") else .65), rest.z * .55) * arc
		if label == "derrota":
			return Vector3(rest.x * .24, -.18, rest.z * .24) * smooth
		return Vector3.ZERO
	match label:
		"preparo", "defesa":
			return Vector3(0, -.12 * smooth, -.13 * smooth)
		"ataque", "especial":
			return Vector3(0, -.14 * arc, .21 * arc * ANATOMIES[body].x)
		"mira":
			return Vector3(0, .12 * smooth, -.11 * smooth)
		"distancia":
			return Vector3(0, .07 * arc, -.15 * arc)
		"rugido":
			return Vector3.UP * .13 * arc
		"respiracao":
			return Vector3.UP * sin(TAU * u) * (.062 if body in FLOATING else .028)
		"derrota":
			return Vector3(0, -.35 * smooth, 0)
		"despertar":
			return Vector3(0, -.32 * (1.0 - smooth), 0)
		"transformacao":
			return Vector3(0, .34 * arc, 0)
		_:
			return Vector3.UP * (sin(u * TAU) * (.09 if body in FLOATING else .018))
