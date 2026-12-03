extends Control

const Solver = preload("res://education/academy/simulator.gd")
const GOLD := Color("#edc58b")
const GREEN := Color("#79c7ac")
const DARK := Color("#162636")
const EDGE := Color("#5d7a7b")
const ROSE := Color("#df907d")

var activity: Resource
var scenario: Dictionary
var values := PackedInt32Array()
var tested := false

func _ready() -> void:
	custom_minimum_size.y = 146
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DARK)
	draw_rect(Rect2(Vector2.ONE, size - Vector2.ONE * 2), EDGE, false, 1)
	if activity == null or values.is_empty():
		return
	match activity.mechanic:
		"map", "robot":
			grid()
		"lever", "beam":
			lever()
		"board", "logic":
			board()
		"ph":
			indicators()
		_:
			bars()

func word(at: Vector2, title: String, tint: Color = GOLD) -> void:
	draw_string(ThemeDB.fallback_font, at, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, tint)

func grid() -> void:
	var robot: bool = activity.mechanic == "robot"
	var count := 5 if robot else 13
	var step := minf((size.y - 21.0) / count, 20.4)
	var start := Vector2((size.x - count * step) * .5, 8)
	var goal: Vector2i
	var marker: Vector2i
	var west := false
	var south := false
	if robot:
		goal = Vector2i(scenario.params[0], scenario.params[1])
	else:
		goal = Vector2i(scenario.answer[0], scenario.answer[1])
		marker = Vector2i(values[0], values[1])
		if scenario.params[0] == 1:
			west = scenario.params[1] == 1
			south = not west
			goal = Vector2i(goal.y, goal.x)
			marker = Vector2i(marker.y, marker.x)
	for x in count:
		for y in count:
			var at := start + Vector2(count - x - 1 if west else x, y if south else count - y - 1) * step
			var cell := Rect2(at, Vector2.ONE * step)
			draw_rect(cell, EDGE.darkened(.30), false, .8)
			if robot and Solver.mine(scenario, Vector2i(x, y)):
				draw_rect(cell.grow(-2.0), ROSE.darkened(.22))
			if Vector2i(x, y) == goal:
				draw_rect(cell.grow(-1.5), GREEN, false, 2.0)
			if not robot and Vector2i(x, y) == marker:
				draw_circle(cell.get_center(), maxf(2.0, step * .27), GOLD)
	if robot and tested:
		var motion := Solver.trajectory(scenario, values)
		var trace := PackedVector2Array()
		for tile: Vector2i in motion.path:
			trace.append(start + (Vector2(tile.x, count - tile.y - 1) + Vector2.ONE * .5) * step)
		draw_polyline(trace, GOLD, 2.5)
		draw_circle(trace[trace.size() - 1], 4.0, GOLD)
	word(Vector2(12, 22), "□ Destino")
	word(Vector2(12, 42), "■ Obstáculo" if robot else "● Sua marca", ROSE if robot else GOLD)
	if not robot:
		var orientation := "Leste →\nNorte ↑" if scenario.params[0] == 0 else ("°O ←\n°N ↑" if west else "°E →\n°S ↓")
		var segments := orientation.split("\n")
		word(Vector2(12, 67), segments[0])
		word(Vector2(12, 87), segments[1])

func lever() -> void:
	var center := size * .5 + Vector2(0, 14)
	var beam: bool = activity.mechanic == "beam"
	var torque := values[1] * int(scenario.params[1]) - (int(scenario.params[0]) * int(scenario.params[2]) 		if beam else values[0] * int(scenario.params[0]))
	var inclination := clampf(float(torque) * .01, -.24, .24)
	draw_colored_polygon(PackedVector2Array([center, center + Vector2(-30, 38), center + Vector2(30, 38)]), EDGE)
	var span := minf(size.x * .28, 210)
	var from := center + Vector2(-span, 0).rotated(inclination)
	var to := center + Vector2(span, 0).rotated(inclination)
	draw_line(from, to, GOLD, 10)
	for side in 2:
		var at := from if side == 0 else to
		draw_rect(Rect2(at - Vector2(13, 22), Vector2(26, 18)), GREEN if side == 0 else ROSE)
		word(at + Vector2(-12, -28), str(values[side]))
	word(Vector2(12, 22), "Maquete · posição e equilíbrio")

func board() -> void:
	var count := values.size()
	var span := (size.x - 20.0) / count
	for index in count:
		var at := Vector2(10.0 + index * span, 38)
		draw_rect(Rect2(at, Vector2(span - 6.0, 67)), EDGE.darkened(.49))
		draw_rect(Rect2(at + Vector2(9, 9), Vector2(33, 41)), GREEN.darkened(.26))
		word(at + Vector2(18, 37), str(values[index] + 1), DARK)
		word(at + Vector2(10, 62), "Posição %d" % (index + 1))
	word(Vector2(12, 22), "Montagem da bancada")

func indicators() -> void:
	for index in values.size():
		var ph: int = scenario.params[values[index]]
		var tint := ROSE.lerp(GREEN, clampf(float(ph - 3) / 7.0, 0, 1))
		var at := Vector2(size.x * (.21 + index * .29), 48)
		draw_rect(Rect2(at - Vector2(15, 0), Vector2(30, 62)), tint)
		draw_rect(Rect2(at - Vector2(18, 2), Vector2(36, 5)), GOLD)
		word(at + Vector2(-16, 80), "pH %d" % ph)
	word(Vector2(12, 22), "Visores didáticos · 25 °C")

func bars() -> void:
	var count := values.size()
	var span := (size.x - 20.0) / count
	for index in count:
		var score: int = scenario.params[values[index]] if activity.mechanic == "shadow" else values[index]
		var bound: int = 290 if activity.mechanic == "shadow" else activity.limit
		var origin := Vector2(20.0 + index * span, 111)
		var height := 69.0 * float(score) / maxf(bound, 1)
		draw_rect(Rect2(origin - Vector2(0, height), Vector2(span * .65, height)), GREEN.lerp(GOLD, index * .26))
		draw_line(origin, origin + Vector2(span * .75, 0), EDGE, 1.2)
		word(origin + Vector2(0, 19), str(score))
	word(Vector2(12, 22), "Medidas da montagem")
