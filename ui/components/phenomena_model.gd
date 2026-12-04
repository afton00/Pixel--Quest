extends Control

const Sim = preload("res://education/academy/phenomena.gd")
const Look = preload("res://ui/components/hud_theme.gd")

var topic := 0
var a := 8.0
var b := 4.0
var clock := 0.0
var alternate := false
const GOLD := Color("#e1b56f")
const BLUE := Color("#67bdc8")
const PINK := Color("#e08d98")
const GRID := Color("#414c63")

func _ready() -> void:
	custom_minimum_size.y = 182

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#171e31"))
	for y in range(26, int(size.y), 26):
		draw_line(Vector2(0, y), Vector2(size.x, y), GRID.darkened(.44))
	for x in range(26, int(size.x), 26):
		draw_line(Vector2(x, 0), Vector2(x, size.y), GRID.darkened(.44))
	var elapsed := minf(clock, Sim.duration(topic, a, b))
	var values := Sim.read(topic, a, b, elapsed, alternate)
	var center := size * .5
	match topic:
		0:
			var floor_y := size.y - 43.0
			draw_line(Vector2(23, floor_y), Vector2(size.x - 23, floor_y), GRID.lightened(.40), 2)
			var final_x: float = maxf(1.0, Sim.read(0, a, b, Sim.duration(0, a, b)).x)
			var at := Vector2(35 + (size.x - 114) * float(values.x) / final_x, floor_y - 15)
			draw_rect(Rect2(at + Vector2(-19, -16), Vector2(38, 22)), GOLD)
			for dx in [-12, 12]:
				draw_circle(at + Vector2(dx, 11), 5, BLUE)
			arrow(at + Vector2(24, -10), at + Vector2(30 + a, -10), PINK)
			draw_rect(Rect2(Vector2(24, 16), Vector2(clampf(values.energy / 70.0, 0, 1) * (size.x - 48), 8)), BLUE)
		1:
			var limit := Sim.duration(topic, a, b)
			var distance: float = Sim.read(1, a, b, limit).x
			var height: float = Sim.read(1, a, b, limit * .5).y
			var previous := Vector2(24, size.y - 24)
			for index in range(1, 31):
				var sample := Sim.read(1, a, b, limit * index / 30)
				var point := trajectory(sample, distance, height)
				draw_line(previous, point, BLUE.darkened(.40), 2)
				previous = point
			draw_circle(trajectory(values, distance, height), 7, GOLD, true, -1, true)
		2:
			var base := Vector2(center.x, center.y + 35)
			var width := b * 2.6 + 24
			draw_rect(Rect2(base - Vector2(width * .5, 11), Vector2(width, 21)), GOLD)
			for x in range(roundi(-width / 2), roundi(width / 2), 10):
				var height := clampf(values.pressure / 700.0, 2, 31)
				draw_line(base + Vector2(x, 11), base + Vector2(x, 11 + height), PINK, 2.0)
			arrow(base + Vector2(0, -22 - a * .43), base - Vector2(0, 14), BLUE)
		3:
			var points := [Vector2(42, 39), Vector2(size.x - 42, 39), Vector2(size.x - 42, size.y - 39), Vector2(42, size.y - 39)]
			wire(points, float(values.current), 0.0)
			resistor(Vector2(center.x - 60, 39))
			if alternate:
				wire([Vector2(42, center.y), Vector2(size.x - 42, center.y)], float(values.current) * .5, .24, false)
				resistor(Vector2(center.x - 60, center.y))
			else:
				resistor(Vector2(center.x + 60, 39))
			draw_rect(Rect2(Vector2(center.x - 5, size.y - 53), Vector2(10, 28)), PINK)
		4:
			var scale_factor := minf(2.15, 84.0 / maxf(a, b))
			gear(Vector2(center.x - b * scale_factor, center.y), a * scale_factor, roundi(a), values.driver, GOLD)
			gear(Vector2(center.x + a * scale_factor, center.y), b * scale_factor, roundi(b), values.driven + PI / b, BLUE)
		5:
			var position: Vector2 = values.position
			var unit := minf(14.0, 106.0 / a)
			var origin := center - Vector2(a * unit * .5, a * unit * .5)
			draw_rect(Rect2(origin, Vector2.ONE * unit * a), BLUE.darkened(.33), false, 2)
			var at := origin + position * unit
			draw_circle(at, 9, GOLD)
			arrow(at, at + Vector2(20, 0).rotated(float(values.turns) * PI / 2.0), PINK)
		6:
			var point: Vector3 = values.position
			var orbit := Vector2(a * 58, a * (36 * cos(deg_to_rad(b)) - 8 * sin(deg_to_rad(b))))
			draw_set_transform(center, 0.0, orbit)
			draw_arc(Vector2.ZERO, 1.0, 0, TAU, 48, BLUE, .02, true)
			draw_set_transform(Vector2.ZERO)
			draw_circle(center, 11, GOLD, true, -1, true)
			draw_circle(center + Vector2(point.x * 58, point.z * 36 - point.y * 8), 7, PINK, true, -1, true)
		7:
			for series: String in ["prey", "predators"]:
				var previous := Vector2(20, size.y - 20)
				for index in range(49):
					var t := minf(clock, Sim.duration(topic, a, b) * index / 48.0)
					var sample := Sim.read(topic, a, b, t)
					var point := Vector2(20 + (size.x - 40) * t / 28.0, size.y - 20 - float(sample[series]) * 1.9)
					if index > 0:
						draw_line(previous, point, GOLD if series == "prey" else PINK, 2)
					previous = point
					if t >= clock:
						break
		8, 9:
			var tank := Rect2(center - Vector2(93, 52), Vector2(186, 108))
			var level := float(values.fraction) if topic == 8 else .56
			draw_rect(tank, BLUE, false, 2)
			var water := Rect2(Vector2(tank.position.x + 2, tank.end.y - 106.0 * level), Vector2(182, 106.0 * level))
			draw_rect(water, BLUE.darkened(.55))
			if topic == 8 and level < 1.0:
				draw_line(Vector2(center.x, 12), Vector2(center.x, water.position.y), BLUE, 2.0 + a * .4)
			if topic == 9:
				var block_y := water.position.y - (1.0 - float(values.fraction)) * 31.0 if values.floats else (water.position.y + 12.0 if is_equal_approx(values.density, 1.0) else tank.end.y - 31.0)
				draw_rect(Rect2(Vector2(center.x - 26, block_y), Vector2(52, 29)), GOLD)
		10:
			var vessel := Rect2(center - Vector2(98, 49), Vector2(196, 102))
			draw_rect(vessel, BLUE, false, 2)
			var water_height := (1.0 - float(values.steam)) * 52.0
			var content := Rect2(Vector2(vessel.position.x + 3, vessel.end.y - water_height), Vector2(vessel.size.x - 6, water_height))
			draw_rect(content, BLUE.darkened(.48))
			var ice := float(values.solid)
			if ice > 0:
				draw_rect(Rect2(content.position, Vector2(content.size.x * ice, content.size.y)), BLUE.lightened(.44))
			for index in ceili(float(values.steam) * 24):
				var x := fposmod(index * 43.17 + clock * 12, 177.0)
				var y := fposmod(index * 11.31 + clock * 27, 76.0)
				draw_circle(vessel.position + Vector2(8 + x, 79 - y), 2, BLUE.lightened(.45))
			draw_rect(Rect2(Vector2(center.x - 98, vessel.end.y + 6), Vector2(196 * elapsed / 4.0, 6)), GOLD)

func trajectory(values: Dictionary, distance: float, height: float) -> Vector2:
	return Vector2(24 + (size.x - 48) * float(values.x) / distance, size.y - 24 - (size.y - 48) * float(values.y) / height)

func arrow(from: Vector2, to: Vector2, tint: Color) -> void:
	draw_line(from, to, tint, 2)
	var direction := (to - from).normalized()
	draw_colored_polygon(PackedVector2Array([to, to - direction.rotated(.55) * 8, to - direction.rotated(-.55) * 8]), tint)

func wire(points: Array, current: float, phase: float, closed: bool = true) -> void:
	for index in points.size() if closed else points.size() - 1:
		var start: Vector2 = points[index]
		var end: Vector2 = points[(index + 1) % points.size()]
		draw_line(start, end, BLUE.darkened(.32), 2)
		for offset in 4:
			draw_circle(start.lerp(end, fposmod(clock * current * .32 + phase + offset / 4.0, 1)), 3, GOLD)

func resistor(at: Vector2) -> void:
	draw_rect(Rect2(at - Vector2(17, 6), Vector2(34, 12)), PINK)

func gear(at: Vector2, radius: float, teeth: int, angle: float, tint: Color) -> void:
	var points := PackedVector2Array()
	for index in teeth * 4:
		var tip := radius + 3 if index % 4 in [1, 2] else radius - 3
		points.append(at + Vector2.from_angle(angle + TAU * index / (teeth * 4)) * tip)
	draw_colored_polygon(points, tint.darkened(.27))
	draw_circle(at, maxf(5, radius - 10), tint.darkened(.49))
	draw_line(at, at + Vector2.from_angle(angle) * (radius - 5), tint.lightened(.17), 2)
	draw_circle(at, 3, tint.lightened(.28))
