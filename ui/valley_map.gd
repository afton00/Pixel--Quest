extends Control

var walker := Vector3.ZERO
var underground: bool = false
var cartography: int = 0
const Coast = preload("res://world/cistern.gd")

func _ready() -> void:
	custom_minimum_size = Vector2(137, 104)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func project(x: float, z: float) -> Vector2:
	return Vector2((x + 13.0) * size.x / 28.0, (z + 14.0) * size.y / 28.0)

func _draw() -> void:
	if underground:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#141423"))
		var room := Rect2(Vector2(30, 12), Vector2(size.x - 60, size.y - 24))
		draw_rect(room, Color("#3d455b"))
		draw_line(Vector2(room.position.x, size.y * .38), Vector2(room.end.x, size.y * .38), Color("#b09169"), 2)
		var loc := Vector2(clampf((walker.x - 38) / 16, 0, 1), clampf((walker.z + 12) / 24, 0, 1))
		draw_circle(room.position + loc * room.size, 4.0, Color("#eee2b6"))
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#131624"))
	draw_line(project(-10.3, -14), project(-10.3, 14), Color("#425c78"), 13.0)
	draw_polyline(PackedVector2Array([project(0, 13), project(0, -10), project(-5, -8)]), Color("#71717e"), 6.0)
	draw_line(project(-7, 1.8), project(8, 1.8), Color("#71717e"), 4.0)
	draw_circle(project(-3.5, -3.7), 3.4, Color("#7bd4bc"))
	draw_circle(project(-2.75, 0.30), 4.0, Color("#e7bb83"))
	draw_circle(project(5.4, -0.8), 3.0, Color("#cb8975"))
	draw_circle(project(walker.x, walker.z), 4.5, Color("#eee2b6"))
	draw_arc(project(walker.x, walker.z), 7, 0, TAU, 16, Color("#b998df"), 1.3)

	if cartography >= 1 and cartography <= Coast.MARKS.size():
		var target := Coast.MARKS[cartography - 1]
		draw_circle(project(target.x, target.z), 3.5, Color("#bde9ec"))
	elif cartography >= 4:
		var at := Coast.PORTAL if cartography == 5 else Coast.MIRO
		draw_circle(project(at.x, at.z), 3.5, Color("#bde9ec"))
