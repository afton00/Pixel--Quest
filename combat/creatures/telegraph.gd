extends MeshInstance3D

const SHADER = preload("res://shaders/creature_warning.gdshader")
const SIDES := 32
const FORMS := ["circle", "ring", "cone", "line", "rect", "cross"]

static func center(pattern: Dictionary, remaining: float) -> Vector3:
	if not pattern.has("slide_from"):
		return pattern.at
	var duration := maxf(.01, float(pattern.duration))
	var progress := smoothstep(.0, .82, 1.0 - clampf(remaining / duration, .0, 1.0))
	var from: Vector3 = pattern.slide_from
	return from.lerp(pattern.slide_to, progress)

static func contains(pattern: Dictionary, at: Vector3) -> bool:
	var from: Vector3 = pattern.at
	if absf(at.y - from.y) > 1.5:
		return false
	var delta := Vector2(at.x - from.x, at.z - from.z)
	var forward: Vector3 = pattern.heading
	var along := delta.dot(Vector2(forward.x, forward.z))
	var across := delta.dot(Vector2(forward.z, -forward.x))
	var reach := float(pattern.reach)
	var width := float(pattern.width)
	match pattern.shape:
		"circle":
			return delta.length_squared() <= reach * reach
		"ring":
			var measure := delta.length_squared()
			return measure <= reach * reach and measure >= width * width
		"cone":
			var inner := float(pattern.get("inner", .0))
			return delta.length_squared() <= reach * reach and delta.length_squared() >= inner * inner and along >= delta.length() * cos(width)
		"line":
			return along >= 0 and along <= reach and absf(across) <= width
		"rect":
			return absf(along) <= reach and absf(across) <= width
		"cross":
			return (absf(along) <= reach and absf(across) <= width) or (absf(across) <= reach and absf(along) <= width)
	return false

func display(pattern: Dictionary, at: Vector3) -> void:
	position = pattern.at - at + Vector3.UP * .041
	var direction: Vector3 = pattern.heading
	rotation.y = atan2(direction.x, direction.z)
	var shape := ImmediateMesh.new()
	shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var reach := float(pattern.reach)
	var width := float(pattern.width)
	match pattern.shape:
		"circle", "ring", "cone":
			var half_angle := width if pattern.shape == "cone" else PI
			var near := width if pattern.shape == "ring" else float(pattern.get("inner", .0))
			for index in SIDES:
				var a := lerpf(-half_angle, half_angle, float(index) / SIDES)
				var b := lerpf(-half_angle, half_angle, float(index + 1) / SIDES)
				var edge_a := Vector3(sin(a), 0, cos(a))
				var edge_b := Vector3(sin(b), 0, cos(b))
				_quad(shape, edge_a * near, edge_b * near, edge_b * reach, edge_a * reach)
		_:
			var first := 0.0 if pattern.shape == "line" else -reach
			_quad(shape, Vector3(-width, 0, first), Vector3(width, 0, first),
				Vector3(width, 0, reach), Vector3(-width, 0, reach))
			if pattern.shape == "cross":
				_quad(shape, Vector3(-reach, 0, -width), Vector3(reach, 0, -width),
					Vector3(reach, 0, width), Vector3(-reach, 0, width))
	shape.surface_end()
	mesh = shape
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter("hazard", Color(pattern.get("color", "#ff793b")))
	paint.set_shader_parameter("outline_form", FORMS.find(pattern.shape))
	paint.set_shader_parameter("span", reach)
	paint.set_shader_parameter("breadth", width)
	paint.set_shader_parameter("inner_radius", float(pattern.get("inner", .0)))
	paint.set_shader_parameter("moving_zone", pattern.has("slide_from"))
	material_override = paint
	set_remaining(float(pattern.get("left", .7)), float(pattern.get("duration", .7)))

func set_remaining(left: float, duration: float) -> void:
	if material_override != null:
		material_override.set_shader_parameter("charge", clampf(1.0 - left / maxf(.01, duration), .0, 1.0))

static func _quad(buffer: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for vertex in [a, b, c, a, c, d]:
		buffer.surface_add_vertex(vertex)
