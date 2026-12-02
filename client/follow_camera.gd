extends Camera3D

const OFFSET := Vector3(7.0, 11.0, 9.55)
const START_SIZE: float = 9.15
var zoom_target: float = START_SIZE
var followed: Node3D

func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	size = START_SIZE
	near = 0.5
	far = 85.0
	current = true
	focus(Vector3.ZERO, 1.0)

func focus(point: Vector3, mix: float) -> void:
	var framing := point + Vector3(-0.10, 0.84, -0.66)
	position = position.lerp(framing + OFFSET, mix)
	look_at(position - OFFSET)

func track(body: Node3D) -> void:
	if is_instance_valid(body) and followed != body:
		focus(body.global_position, 1.0)
	followed = body

func _process(delta: float) -> void:
	if is_instance_valid(followed):
		var displaced := (position - OFFSET).distance_squared_to(followed.global_position) > 64.0
		focus(followed.global_position, 1.0 if displaced else 1.0 - exp(-8.0 * delta))
	size = lerpf(size, zoom_target, 1.0 - exp(-12.0 * delta))

func zoom(step: float) -> void:
	zoom_target = clampf(zoom_target + step, 5.3, 16.0)

static func map_direction(input: Vector2) -> Vector2:
	var down := Vector2(OFFSET.x, OFFSET.z).normalized()
	var right := Vector2(down.y, -down.x)
	return right * input.x + down * input.y
