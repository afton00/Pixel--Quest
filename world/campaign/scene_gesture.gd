extends AnimationPlayer

const POSES := {
	"dialogue": [Vector3(-.76, .23, -.34), Vector3(-.22, -.12, .24), Vector3(.13, -.27, .07)],
	"choice": [Vector3(-.42, .30, -.67), Vector3(-.41, -.30, .68), Vector3(-.09, .0, .11)],
	"rescue": [Vector3(-1.06, .33, -.26), Vector3(-.93, -.23, .28), Vector3(.20, .13, .04)],
	"escort": [Vector3(-1.22, .41, -.31), Vector3(.15, -.10, .13), Vector3(.03, .39, -.08)],
	"conclusion": [Vector3(-.89, .24, -.38), Vector3(-.91, -.24, .42), Vector3(-.15, .02, 0)],
}
const PARTS := [^"MaoD", ^"MaoE", ^"Cabeca"]
var _witness: Node3D
var _rest: Array[Vector3] = []
var _eye_scale := Vector3.ONE

func perform(witness: Node3D, kind: String, stage: int, tempo: float) -> void:
	if not is_instance_valid(witness) or not witness.has_node("MaoD"):
		return
	_witness = witness
	root_node = get_path_to(witness)
	var pose: Array = POSES.get(kind, POSES.dialogue)
	var clip := Animation.new()
	clip.length = 1.12 * tempo
	for index in PARTS.size():
		var anchor := witness.get_node(PARTS[index]) as Node3D
		var rest := anchor.rotation
		_rest.append(rest)
		var accent: Vector3 = pose[index] * (1.0 + (stage % 3 - 1) * .12)
		_track(clip, NodePath(String(PARTS[index]) + ":rotation"), [rest, rest + accent * .45, rest + accent, rest])
	var eyes := witness.get_node("Cabeca/Olhos") as Node3D
	_eye_scale = eyes.scale
	_track(clip, ^"Cabeca/Olhos:scale", [_eye_scale, _eye_scale * Vector3(1, .14, 1), _eye_scale, _eye_scale])
	var bank := AnimationLibrary.new()
	bank.add_animation(&"gesto", clip)
	add_animation_library(&"", bank)
	play(&"gesto")

func clear() -> void:
	stop()
	if not is_instance_valid(_witness):
		return
	for index in _rest.size():
		var part := _witness.get_node_or_null(PARTS[index]) as Node3D
		if part != null:
			part.rotation = _rest[index]
	var eyes := _witness.get_node_or_null("Cabeca/Olhos") as Node3D
	if eyes != null:
		eyes.scale = _eye_scale

static func _track(clip: Animation, path: NodePath, samples: Array) -> void:
	var track := clip.add_track(Animation.TYPE_VALUE)
	clip.track_set_path(track, path)
	for index in samples.size():
		var u: float = [0.0, .26, .45, 1.0][index]
		clip.track_insert_key(track, u * clip.length, samples[index])
