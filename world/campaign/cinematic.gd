extends Node3D

const Props = preload("res://world/campaign/stations.gd")
var _camera: Camera3D
var _shot: Camera3D
var _subject: Node3D
var _light: OmniLight3D
var _tween: Tween

func play(base: Camera3D, at: Vector3, actor: CharacterBody3D) -> void:
	stop()
	_camera = base
	_subject = Props.figurine(self, Color("#5f7d83"))
	_subject.global_position = at + Vector3(.5, 0, .2)
	_light = OmniLight3D.new()
	add_child(_light)
	_light.global_position = at + Vector3(0, 1.40, 1.0)
	_light.light_color = Color("#ffcf9b")
	_light.omni_range = 4.2
	_light.light_energy = 0.0
	_shot = Camera3D.new()
	_shot.projection = Camera3D.PROJECTION_ORTHOGONAL
	_shot.size = base.size
	_shot.near = .1
	_shot.far = base.far
	add_child(_shot)
	_shot.global_transform = base.global_transform
	_shot.make_current()
	var framing := at + Vector3(.15, .85, .02)
	var destination := framing + Vector3(3.9, 3.7, 5.4)
	var orientation := Transform3D(Basis.IDENTITY, destination).looking_at(framing)
	var glance := Vector3(actor.position.x, at.y, actor.position.z)
	if _subject.global_position.distance_squared_to(glance) > .01:
		_subject.look_at(glance, Vector3.UP, true)
	var head := _subject.get_node("Cabeca") as Node3D
	var eyes := head.get_node("Olhos") as Node3D
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_shot, "global_transform", orientation, .72)
	_tween.tween_property(_shot, "size", 5.2, .72)
	_tween.tween_property(_light, "light_energy", .85, .72)
	_tween.tween_property(_subject, "position", _subject.position + Vector3(-.24, 0, -.12), .55)
	_tween.tween_property(head, "rotation:x", -.24, .36)
	_tween.tween_property(eyes, "scale:y", .15, .11).set_delay(.23)
	_tween.chain().tween_property(head, "rotation:x", .10, .38)
	_tween.parallel().tween_property(eyes, "scale:y", 1.0, .16)

func stop() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	if is_instance_valid(_camera):
		_camera.make_current()
	for node in [_shot, _subject, _light]:
		if is_instance_valid(node):
			node.queue_free()
	_shot = null
	_light = null
	_subject = null
	_camera = null

func active() -> bool:
	return is_instance_valid(_shot)
