extends Camera3D

const OFFSET := Vector3(7.0, 11.0, 9.55)
const START_SIZE: float = 8.75
var zoom_target: float = START_SIZE
var framing_offset := Vector3(-.10, .84, -.66)
var framing_target := framing_offset
var obscured := false
var _visibility_time := 0.0
var followed: Node3D
var height_target: float = OFFSET.y
var _view_offset := OFFSET

func _ready() -> void:
	projection = PROJECTION_ORTHOGONAL
	size = START_SIZE
	near = 0.5
	far = 85.0
	current = true
	focus(Vector3.ZERO, 1.0)

func focus(point: Vector3, mix: float) -> void:
	var framing := point + framing_offset
	position = position.lerp(framing + _view_offset, mix)
	look_at(position - _view_offset)

func track(body: Node3D) -> void:
	if is_instance_valid(body) and followed != body:
		focus(body.global_position, 1.0)
	followed = body

func _process(delta: float) -> void:
	if is_instance_valid(followed):
		framing_offset = framing_offset.lerp(framing_target, 1.0 - exp(-6.0 * delta))
		var displaced := (position - _view_offset).distance_squared_to(followed.global_position) > 64.0
		_view_offset.y = height_target if displaced else lerpf(_view_offset.y, height_target, 1.0 - exp(-9.0 * delta))
		focus(followed.global_position, 1.0 if displaced else 1.0 - exp(-8.0 * delta))
	size = lerpf(size, zoom_target, 1.0 - exp(-12.0 * delta))

func sample_obstruction(body: Node3D, delta: float) -> void:
	_visibility_time += delta
	if _visibility_time < .16 or DisplayServer.get_name() == "headless":
		return
	_visibility_time = 0.0
	var chest := body.global_position + Vector3.UP * .95
	var source := project_ray_origin(unproject_position(chest))
	var query := PhysicsRayQueryParameters3D.create(source, chest, 1)
	obscured = not get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func zoom(step: float) -> void:
	zoom_target = clampf(zoom_target + step, 5.3, 16.0)

static func map_direction(input: Vector2) -> Vector2:
	var down := Vector2(OFFSET.x, OFFSET.z).normalized()
	var right := Vector2(down.y, -down.x)
	return right * input.x + down * input.y
