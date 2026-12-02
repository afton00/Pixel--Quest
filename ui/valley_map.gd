extends Control

var walker := Vector3.ZERO

func _ready() -> void:
	custom_minimum_size = Vector2(137, 104)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func project(x: float, z: float) -> Vector2:
	return Vector2((x + 13.0) * size.x / 28.0, (z + 14.0) * size.y / 28.0)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#131624"))
	draw_line(project(-10.3, -14), project(-10.3, 14), Color("#425c78"), 13.0)
	draw_polyline(PackedVector2Array([project(0, 13), project(0, -10), project(-5, -8)]), Color("#71717e"), 6.0)
	draw_line(project(-7, 1.8), project(8, 1.8), Color("#71717e"), 4.0)
	draw_circle(project(-3.5, -3.7), 3.4, Color("#7bd4bc"))
	draw_circle(project(-2.75, 0.30), 4.0, Color("#e7bb83"))
	draw_circle(project(5.4, -0.8), 3.0, Color("#cb8975"))
	draw_circle(project(walker.x, walker.z), 4.5, Color("#eee2b6"))
	draw_arc(project(walker.x, walker.z), 7, 0, TAU, 16, Color("#b998df"), 1.3)
