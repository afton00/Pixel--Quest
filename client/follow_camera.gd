extends Camera3D

const OFFSET := Vector3(7.0, 11.0, 9.55)
const START_SIZE: float = 9.15
var zoom_target: float = START_SIZE
var encounter_zoom := 0.0
var followed: Node3D
var height_target: float = OFFSET.y
var _view_offset := OFFSET
var motion_effects := true
var _impact := 0.0
var _elapsed := 0.0
var _subject: Node3D
var _arrival := 0.0
var _focus_weight := 0.0
var _last_target := Vector3.ZERO
var _lead := Vector3.ZERO

func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	size = START_SIZE
	near = 0.5
	far = 85.0
	current = true
	focus(Vector3.ZERO, 1.0)

func focus(point: Vector3, mix: float) -> void:
	var framing := point + Vector3(-0.10, 0.84, -0.66)
	position = position.lerp(framing + _view_offset, mix)
	look_at(position - _view_offset)

func track(body: Node3D) -> void:
	if is_instance_valid(body) and followed != body:
		_last_target = body.global_position
		_lead = Vector3.ZERO
		focus(body.global_position, 1.0)
	followed = body

func _process(delta: float) -> void:
	_elapsed += delta
	_impact = move_toward(_impact, 0.0, delta * .58)
	h_offset = sin(_elapsed * 54.0) * _impact if motion_effects else 0.0
	v_offset = cos(_elapsed * 67.0) * _impact * .56 if motion_effects else 0.0
	if is_instance_valid(followed):
		var displaced := (position - _view_offset).distance_squared_to(followed.global_position) > 64.0
		_view_offset.y = height_target if displaced else lerpf(_view_offset.y, height_target, 1.0 - exp(-9.0 * delta))
		_arrival = maxf(0.0, _arrival - delta)
		_focus_weight = lerpf(_focus_weight, 0.53 if _arrival > 0.0 else 0.0, 1.0 - exp(-5.5 * delta)) if motion_effects else 0.0
		var target := followed.global_position
		var travel := target - _last_target
		_last_target = target
		travel.y = 0.0
		if not motion_effects or displaced or delta <= 0.0:
			_lead = Vector3.ZERO
		else:
			var predicted := (travel * (.13 / delta)).limit_length(.82)
			_lead = _lead.lerp(predicted, 1.0 - exp(-8.0 * delta))
		if is_instance_valid(_subject) and target.distance_squared_to(_subject.global_position) < 65.0:
			target = target.lerp(_subject.global_position, _focus_weight)
		focus(target + _lead * (1.0 - _focus_weight), 1.0 if displaced else 1.0 - exp(-8.0 * delta))
	var framing := maxf(zoom_target, encounter_zoom) + _focus_weight * 1.6 if motion_effects else zoom_target
	size = lerpf(size, framing, 1.0 - exp(-12.0 * delta)) if motion_effects else framing

func introduce(subject: Node3D) -> void:
	if motion_effects:
		_subject = subject
		_arrival = 1.30

func dismiss_intro() -> void:
	_arrival = 0.0

func impact(strength: float) -> void:
	if motion_effects:
		_impact = maxf(_impact, clampf(strength, 0.0, .11))

func zoom(step: float) -> void:
	zoom_target = clampf(zoom_target + step, 5.3, 16.0)

static func map_direction(input: Vector2) -> Vector2:
	var down := Vector2(OFFSET.x, OFFSET.z).normalized()
	var right := Vector2(down.y, -down.x)
	return right * input.x + down * input.y
