extends Control

var walker := Vector3.ZERO
var underground: bool = false
var forest: bool = false
var cartography: int = 0
const Coast = preload("res://world/cistern.gd")

func _ready() -> void:
	custom_minimum_size = Vector2(137, 104)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func project(x: float, z: float) -> Vector2:
	return Vector2((x + 13.0) * size.x / 28.0, (z + 14.0) * size.y / 28.0)

func _draw() -> void:
	if forest:
		draw_forest()
		return
	if underground:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#141423"))
		var room := Rect2(Vector2(30, 12), Vector2(size.x - 60, size.y - 24))
		draw_rect(room, Color("#3d455b"))
		draw_line(Vector2(room.position.x, size.y * .38), Vector2(room.end.x, size.y * .38), Color("#b09169"), 2)
		var loc := Vector2(clampf((walker.x - 38) / 16, 0, 1), clampf((walker.z + 12) / 24, 0, 1))
		draw_circle(room.position + loc * room.size, 4.0, Color("#eee2b6"))
		return
	if walker.z > 13.0:
		draw_south_road()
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

func forest_pixel(x: float, z: float) -> Vector2:
	return Vector2(clampf((x + 38.0) / 76.0, 0.05, 0.95), clampf((z - 36.0) / 80.0, 0.05, 0.95)) * size

func draw_forest() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#152a25"))
	draw_polyline(PackedVector2Array([forest_pixel(-29, 47), forest_pixel(-23, 56), forest_pixel(-12, 61), forest_pixel(-5, 66)]), Color("#487581"), 4.0)
	draw_polyline(PackedVector2Array([forest_pixel(0, 36), forest_pixel(0, 53), forest_pixel(3, 69), forest_pixel(0, 83), forest_pixel(17, 92), forest_pixel(26, 109)]), Color("#85775d"), 3.0)
	draw_line(forest_pixel(3, 69), forest_pixel(12, 69), Color("#85775d"), 2.0)
	for point: Vector2 in [Vector2(-11, 61), Vector2(12, 69), Vector2(17, 92)]:
		draw_circle(forest_pixel(point.x, point.y), 2.8, Color("#7bd4bc"))
	draw_circle(forest_pixel(0, 43), 3.5, Color("#e7bb83"))
	draw_circle(forest_pixel(0, 83), 3.5, Color("#e7bb83"))
	draw_circle(forest_pixel(walker.x, walker.z), 4.0, Color("#eee2b6"))

func road_pixel(x: float, z: float) -> Vector2:
	return Vector2(clampf((x + 13.0) / 26.0, 0.05, 0.95), clampf((z - 12.0) / 24.0, 0.05, 0.95)) * size

func draw_south_road() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#202920"))
	draw_line(road_pixel(-9, 12), road_pixel(-9, 36), Color("#425c78"), 7.0)
	draw_line(road_pixel(0, 12), road_pixel(0, 36), Color("#8d7a58"), 4.0)
	draw_polyline(PackedVector2Array([road_pixel(0, 17), road_pixel(-5, 24), road_pixel(0, 31)]), Color("#7b785a"), 2.0)
	draw_circle(road_pixel(0, 28), 3.5, Color("#e7bb83"))
	draw_circle(road_pixel(walker.x, walker.z), 4.0, Color("#eee2b6"))
