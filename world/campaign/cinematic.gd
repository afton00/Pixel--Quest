extends Node3D

const Props = preload("res://world/campaign/stations.gd")
const Catalog = preload("res://world/campaign/cut_catalog.gd")
const Gesture = preload("res://world/campaign/scene_gesture.gd")
const Motif = preload("res://world/campaign/scene_motifs.gd")
const Look = preload("res://ui/components/hud_theme.gd")

signal ended

var _camera: Camera3D
var _shot: Camera3D
var _subject: Node3D
var _light: OmniLight3D
var _insert: Node3D
var _gesture: Gesture
var _tween: Tween
var _caption_layer: CanvasLayer
var current_id := ""

func play(base: Camera3D, at: Vector3, actor: CharacterBody3D) -> void:
	play_scene(base, at, "key_person", "", actor)

func play_page(base: Camera3D, page: Dictionary, actor: CharacterBody3D, subject: Node3D, advance: bool) -> void:
	var sequence := Catalog.sequence(page, advance)
	sequence.speech = clampf(float(String(page.get("feedback", "") if advance else page.get("line", "")).length()) / 65.0, .80, 2.40)
	play_scene(base, page.get("point", actor.global_position), sequence.id, sequence.subtitle, actor, subject, sequence)

func play_scene(base: Camera3D, at: Vector3, event: String, subtitle: String = "",
		actor: CharacterBody3D = null, subject: Node3D = null, plan: Dictionary = {}) -> void:
	if not Catalog.SHOTS.has(event) or not is_instance_valid(base) or not at.is_finite():
		return
	stop()
	current_id = event
	var data: Array = Catalog.SHOTS[event]
	_camera = base
	if event == "key_person" and actor != null and subject == null:
		_subject = Props.figurine(self, Props.speaker_color(String(plan.get("speaker", ""))))
		_subject.global_position = at + Vector3(.5, 0, .2)
		var glance := Vector3(actor.position.x, at.y, actor.position.z)
		if _subject.global_position.distance_squared_to(glance) > .01:
			_subject.look_at(glance, Vector3.UP, true)
	_light = OmniLight3D.new()
	add_child(_light)
	_light.global_position = at + Vector3(0, 2.2, 1.25)
	_light.light_color = Color(data[4])
	_light.omni_range = 6.4
	_light.light_energy = 0.0
	_shot = Camera3D.new()
	_shot.projection = Camera3D.PROJECTION_ORTHOGONAL
	_shot.size = base.size
	_shot.near = .16
	_shot.far = base.far
	add_child(_shot)
	_shot.global_transform = base.global_transform
	_shot.make_current()
	var framing := at + Vector3(.15, .85, .02)
	if is_instance_valid(subject):
		framing = subject.global_position + Vector3.UP * (1.20 if event in ["boss", "transformation"] else .75)
	if plan.get("detail", false):
		framing.y -= .22
	if plan.get("insert", false):
		_insert = Motif.new()
		add_child(_insert)
		var toward := actor.global_position - at if actor != null else Vector3.BACK
		var aside := Vector3.UP.cross(toward.slide(Vector3.UP).normalized()) * .82
		_insert.global_position = at + aside + Vector3(0, .12, .24)
		_insert.build(plan.art, plan.stage, plan.conclusion, toward)
		if plan.detail:
			framing = framing.lerp(_insert.global_position + Vector3.UP * .51, .43)
	var camera_offset: Vector3 = data[1]
	camera_offset = camera_offset.rotated(Vector3.UP, float(plan.get("angle", 0.0)))
	var orientation := Transform3D(Basis.IDENTITY, framing + camera_offset).looking_at(framing)
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_shot, "global_transform", orientation, .64)
	_tween.tween_property(_shot, "size", float(data[2]), .64)
	_tween.tween_property(_light, "light_energy", .72, .60)
	var witness := _subject if _subject != null else subject
	if is_instance_valid(witness) and witness.has_node("MaoD"):
		_gesture = Gesture.new()
		add_child(_gesture)
		var style := String(plan.get("gesture", "dialogue"))
		_gesture.perform(witness, style, int(plan.get("stage", 0)), float(plan.get("speech", 1.12)) / 1.12)
	var hold: float = data[3] if subtitle.is_empty() or event != "key_person" else 2.4
	if not plan.is_empty():
		var finale: Array = plan.get("finale", [])
		var title := String(plan.title)
		_show_caption(title if not title.is_empty() else String(data[0]), subtitle)
		if plan.linger:
			return
		var close_at := framing + Vector3.DOWN * (.15 if plan.detail else 0.0)
		var close := Transform3D(Basis.IDENTITY, close_at + camera_offset.rotated(Vector3.UP, .19) * .85).looking_at(close_at)
		_tween.chain().tween_property(_shot, "global_transform", close, .70)
		_tween.parallel().tween_property(_shot, "size", float(data[2]) * (.76 if plan.detail else .94), .70)
		hold = maxf(hold, 2.4) - .70
		if not finale.is_empty():
			var pullback: Vector3 = finale[0]
			var wide_at := at + Vector3.UP * .78
			var wide := Transform3D(Basis.IDENTITY, wide_at + pullback).looking_at(wide_at)
			_tween.chain().tween_property(_shot, "global_transform", wide, float(finale[3]))
			_tween.parallel().tween_property(_shot, "size", float(finale[1]), float(finale[3]))
			_tween.parallel().tween_property(_light, "light_color", Color(finale[2]), float(finale[3]))
			_tween.chain().tween_callback(_show_caption.bind(String(finale[4]), "Esc para voltar"))
	elif hold > 0.0:
		_show_caption(data[0], subtitle)
	if hold > 0.0:
		_tween.chain().tween_interval(maxf(.3, hold - 1.06))
		_tween.chain().tween_method(_return_camera, 0.0, 1.0, .42)
		_tween.chain().tween_callback(_finish)

func _return_camera(amount: float) -> void:
	if not is_instance_valid(_camera) or not is_instance_valid(_shot):
		return
	_shot.global_transform = _shot.global_transform.interpolate_with(_camera.global_transform, amount)
	_shot.size = lerpf(_shot.size, _camera.size, amount)

func _show_caption(title: String, subtitle: String) -> void:
	if is_instance_valid(_caption_layer):
		_caption_layer.hide()
		_caption_layer.queue_free()
	_caption_layer = CanvasLayer.new()
	_caption_layer.layer = 6
	add_child(_caption_layer)
	var label := PanelContainer.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	label.offset_left = -226
	label.offset_right = 226
	label.offset_top = 46
	label.add_theme_stylebox_override("panel", Look.style(Look.INK, Look.LINE, .93, 12))
	_caption_layer.add_child(label)
	var copy := VBoxContainer.new()
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_child(copy)
	var heading := Look.title(title, 22, Look.GOLD, HORIZONTAL_ALIGNMENT_CENTER)
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(heading)
	var line := Look.title(subtitle if not subtitle.is_empty() else "Esc para voltar", 13, Look.MINT, HORIZONTAL_ALIGNMENT_CENTER)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(line)

func fit_caption(target: Control) -> void:
	if not is_instance_valid(_caption_layer):
		return
	var label := _caption_layer.get_child(0) as Control
	label.offset_top = maxf(46.0, target.get_global_rect().end.y + 8.0) if target.visible else 46.0

func _finish() -> void:
	_tween = null
	stop()

func stop() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	if is_instance_valid(_camera):
		_camera.make_current()
	if is_instance_valid(_gesture):
		_gesture.clear()
		_gesture.queue_free()
		_gesture = null
	for node in [_shot, _subject, _light, _caption_layer, _insert]:
		if is_instance_valid(node):
			node.queue_free()
	var was_playing := not current_id.is_empty()
	_shot = null
	_light = null
	_insert = null
	_subject = null
	_camera = null
	_caption_layer = null
	current_id = ""
	if was_playing:
		ended.emit()

func active() -> bool:
	return is_instance_valid(_shot)
