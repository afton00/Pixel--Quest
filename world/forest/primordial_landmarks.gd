extends Node3D

const Geo = preload("res://world/geometry.gd")
const Art = preload("res://art/surfaces.gd")
const Layout = preload("res://world/forest/primordial_layout.gd")
const DARK_ROCK := Color("#44534e")
const ROCK := Color("#647570")
const RIVER_ROCK := Color("#5e7374")
const MOSS := Color("#627d48")
const TIMBER := Color("#795f48")
const OAK := Color("#695245")
const CLOTH := Color("#c5a676")
const MINT := Color("#bbdca4")
const IRON := Color("#bfab7b")
const RIDGE_TOP := [Vector2(23.94, 104.67), Vector2(26.35, 104.21), Vector2(27.72, 103.92),
	Vector2(31.78, 103.92), Vector2(33.00, 104.80), Vector2(32.91, 105.65), Vector2(34.24, 106.72),
	Vector2(34.26, 109.68), Vector2(33.52, 110.74), Vector2(33.18, 112.09), Vector2(31.63, 113.71),
	Vector2(30.08, 114.20), Vector2(28.68, 115.09), Vector2(27.02, 114.22), Vector2(25.67, 114.11),
	Vector2(24.37, 112.81), Vector2(23.82, 111.45), Vector2(24.20, 109.76), Vector2(23.51, 107.80)]
const RIDGE_CENTER := Vector2(29.0, 109.5)
const RIDGE_LEVELS := [-.12, .68, 1.31, 2.12, 2.63, 3.12, 3.60]
const ROCK_TINTS := [Color("#485650"), Color("#68716a"), Color("#535e61"),
	Color("#65736d"), Color("#778178"), Color("#5c6b63")]

var g := Geo.new()
var waterfall: Material
var ridge_material: Material
var draw: bool

func build(render: bool) -> void:
	draw = render
	g.scenery = true
	perimeter()
	waystation()
	bridge(Vector3(-19.4, 0.13, 62), 6.7)
	bridge(Vector3(-13.0, 0.13, 82.8), 6.3)
	ruins()
	growth_clearing()
	hidden_cave()
	escarpment()
	if draw:
		stream_details()
		trail_markers()

func perimeter() -> void:
	Geo.obstacle(self, Vector3(-37.8, 1.6, 76.0), Vector3(.55, 5.0, 80))
	Geo.obstacle(self, Vector3(37.8, 1.6, 76.0), Vector3(.55, 5.0, 80))
	for side: float in [-1.0, 1.0]:
		Geo.obstacle(self, Vector3(side * 21.0, 1.6, 115.75), Vector3(34, 5.0, .55))
	for side: float in [-1.0, 1.0]:
		Geo.obstacle(self, Vector3(side * 20.12, 1.6, 36.13), Vector3(35.8, 5.0, .44))
	if not draw:
		return
	var random := RandomNumberGenerator.new()
	random.seed = 10457
	for side: float in [-1.0, 1.0]:
		piece(Vector3(side * 47.9, -.463, 82.4), Vector3(20.2, .75, 92.8), DARK_ROCK, "moss")
	piece(Vector3(0, -.464, 122), Vector3(76.1, .75, 12.1), DARK_ROCK, "moss")
	for i in range(14):
		var side := -1.0 if i % 2 else 1.0
		var x := side * random.randf_range(42, 46)
		var z := 39.4 + i * 6.0 + random.randf_range(-1.2, 1.2)
		cliff(Vector3(x, .29, z), Vector3(3.0, random.randf_range(0.9, 2.4), 4.2), DARK_ROCK)
	for z in range(37, 115, 4):
		for side: float in [-1.0, 1.0]:
			if side < 0 and z >= 44 and z <= 52:
				continue
			var at := Vector3(side * random.randf_range(37.25, 38.25), random.randf_range(.55, 1.10), z + random.randf_range(-0.36, 0.36))
			var height := random.randf_range(1.9, 4.6)
			if side > 0.0 and z > 101 and z < 115:
				at.y = .15
				height = .62
			cliff(at, Vector3(3.7, height, 5.2), ROCK)
	for x in range(-37, 37, 4):
		cliff(Vector3(x, .74, 115), Vector3(4.8, random.randf_range(2.0, 4.1), 3.9), DARK_ROCK)
		if absf(float(x)) > 4:
			cliff(Vector3(x, .50, 36), Vector3(4.6, random.randf_range(1.25, 2.9), 2.7), ROCK)

func bridge(center: Vector3, length: float) -> void:
	# Stair lips are shallow slopes, so both directions are walkable at normal speed.
	platform(center - Vector3(0, .09, 0), Vector3(length, .18, 1.95), OAK, "wood")
	for sign_x: float in [-1.0, 1.0]:
		platform(center + Vector3((length * .5 + .46) * sign_x, -.168, 0),
			Vector3(.99, .20, 1.95), TIMBER, "wood", -sign_x * .21)
	if not draw:
		return
	for i in range(ceili(length / .30)):
		var x := (float(i) + .50) / ceili(length / .30) * length - length * .50
		piece(center + Vector3(x, 0.015, 0), Vector3(.280, .04, 2.00), TIMBER.lightened((i % 3) * .035), "wood")
	for side: float in [-1.0, 1.0]:
		for dx: float in [-length * .43, 0.0, length * .43]:
			piece(center + Vector3(dx, .31, side * 1.02), Vector3(.15, .70, .17), OAK, "bark")
		piece(center + Vector3(0, .45, side * 1.02), Vector3(length * .94, .05, .065), CLOTH, "wood")

func waystation() -> void:
	platform(Vector3(-1.2, .34, 43.1), Vector3(.67, .68, .58), ROCK, "cliff")
	supports(Vector3(-3.55, 0, 84.10), Vector2(1.88, 1.18), 2.28)
	if not draw:
		return
	var at := Vector3(-1.2, 0, 43.1)
	for i in range(3):
		piece(at + Vector3(0, .78 + .22 * i, 0), Vector3(.57 - .095 * i, .22, .50 - .06 * i),
			ROCK.lightened(.08 * i), "cliff")
	var lamp := piece(at + Vector3(0, 1.46, 0), Vector3(.23, .19, .215), MINT, "crystal")
	lamp.material_override = Art.material(MINT, "crystal", true, .35)
	piece(at + Vector3(0, .66, 0), Vector3(.81, .13, .72), MOSS, "moss")
	Geo.marker(self, Vector3(0, 1.35, 43), "Marco do Caminhante", MINT)
	var hall := Vector3(-3.55, 0, 84.10)
	for i in range(13):
		var slat := piece(hall + Vector3((i - 6) * .335, 2.33, 0),
			Vector3(.33, .17, 2.87), TIMBER.lightened((i % 3) * .07), "wood")
		slat.rotation.z = sin(i * .32) * .06
	piece(hall + Vector3(0, 2.21, -.77), Vector3(4.4, .30, .95), CLOTH, "linen")
	piece(hall + Vector3(-.36, .43, -.77), Vector3(1.75, .14, .57), OAK, "wood")
	for i in range(5):
		piece(hall + Vector3(-.93 + i * .25, .55, -.76), Vector3(.17, .13, .24),
			CLOTH.darkened(i * .07), "brick")
	Geo.marker(self, hall + Vector3(0, 2.8, 0), "Estação das Sementes", MINT)

func supports(center: Vector3, span: Vector2, height: float) -> void:
	for x: float in [-span.x, span.x]:
		for z: float in [-span.y, span.y]:
			platform(center + Vector3(x, height * .5, z), Vector3(.21, height, .24), TIMBER, "bark")

func ruins() -> void:
	var center := Vector3(11.1, 0, 79)
	for offset: Vector2 in [Vector2(-2.3, -1.95), Vector2(2.35, -1.95), Vector2(-2.3, 1.95), Vector2(2.35, 1.95)]:
		var at := center + Vector3(offset.x, 0, offset.y)
		platform(at + Vector3(0, .37, 0), Vector3(.71, .72, .68), ROCK, "brick")
		if not draw:
			continue
		var height := 4 if offset.x < 0.0 or offset.y > 0.0 else 2
		for layer in range(height):
			piece(at + Vector3(0.018 * layer, .88 + layer * .39, 0),
				Vector3(.59 if layer % 2 == 0 else .52, .36, .58), ROCK.lightened(.055 * layer), "brick")
		piece(at + Vector3(.06, .88 + height * .39, .0), Vector3(.81, .18, .83), MOSS, "moss")
	if not draw:
		return
	piece(center + Vector3(-2.22, 2.57, .46), Vector3(.73, .33, 3.42), ROCK, "brick").rotation.x = -.13
	for row in range(7):
		for column in range(9):
			if (row * 17 + column * 23) % 11 < 2:
				continue
			piece(center + Vector3((column - 4) * .56, .009, (row - 3) * .60),
				Vector3(.53, .032, .56), RIVER_ROCK.lightened(((row + column) % 4) * .025), "paving")
	Geo.marker(self, center + Vector3(0, 2.0, 0), "Arcos da Memória", MINT)

func growth_clearing() -> void:
	var fallen := Vector3(15.9, .26, 71.4)
	platform(fallen, Vector3(2.70, .52, .56), OAK, "bark")
	if not draw:
		return
	piece(fallen + Vector3(.38, .26, .06), Vector3(1.73, .09, .48), MOSS, "moss")
	for i in range(7):
		var at := fallen + Vector3(-1.0 + i * .284, .13 + (i % 3) * .09, .32)
		piece(at, Vector3(.062, .13, .061), CLOTH, "wood")
		piece(at + Vector3(0, .071, .035), Vector3(.16, .058, .16),
			Color("#d99665") if i % 2 else Color("#be6f57"), "petals")
	Geo.marker(self, Vector3(12, 1.47, 69), "Clareira da Sucessão", MINT)

func hidden_cave() -> void:
	platform(Vector3(-28.15, 1.08, 91.97), Vector3(1.60, 2.30, 5.55), DARK_ROCK, "cliff")
	platform(Vector3(-23.15, 1.01, 90.75), Vector3(1.19, 2.22, 3.75), ROCK, "cliff")
	platform(Vector3(-25.80, 1.35, 94.2), Vector3(5.60, 2.80, 1.32), DARK_ROCK, "cliff")
	platform(Vector3(-25.67, 2.76, 92.93), Vector3(5.60, .90, 3.05), DARK_ROCK, "cliff")
	platform(Vector3(-26.46, .21, 91.03), Vector3(.84, .39, .73), OAK, "wood")
	if not draw:
		return
	piece(Vector3(-26.46, .45, 91.03), Vector3(.88, .12, .76), OAK.lightened(.15), "wood")
	for z: float in [90.82, 91.22]:
		piece(Vector3(-26.45, .52, z), Vector3(.89, .047, .06), IRON, "metal")
	piece(Vector3(-26.0, .40, 91.02), Vector3(.055, .155, .22), IRON, "metal")
	for i in range(8):
		var at := Vector3(-21.95 - i * .76, .14 + (i % 3) * .08, 88.67 - (i % 2) * .46)
		cliff(at, Vector3(.99, .48 + (i % 3) * .11, .97), MOSS)
	for i in range(7):
		var at := Vector3(-28.38 + i * .89, 2.76, 92.80 + (i % 2) * .36)
		cliff(at, Vector3(1.66, 1.31, 2.34), DARK_ROCK.lightened((i % 3) * .07))
	for i in range(7):
		var at := Vector3(-22.67 + (i % 2) * .27, .24 + (i % 3) * .67, 89.63 + i * .50)
		cliff(at, Vector3(1.39, 1.66 - (i % 3) * .20, 1.24), DARK_ROCK.lightened((i % 3) * .052))
	piece(Vector3(-27.23, .16, 92.32), Vector3(.31, .20, .38), Color("#9db793"), "crystal")

func escarpment() -> void:
	build_ridge()
	# The climb begins flush with the ground and meets the shelf at y=3.6.
	var angle := atan2(3.6, 9.85)
	var ramp := platform(Vector3(29.73, 1.64, 99.08), Vector3(3.55, .33, 10.70), ROCK, "cliff")
	ramp.rotation.x = -angle
	if not draw:
		return
	strata()
	for tread in range(16):
		var shade := ROCK.lightened((tread % 3) * .035) if tread % 6 else MOSS
		var cobble := piece(Vector3((tread % 2 - .5) * 1.25, .182, (float(tread) - 7.5) * .66),
			Vector3(1.12, .048, .56), shade, "paving", ramp)
		cobble.rotation.y = sin(float(tread)) * .08
	waterfall_detail()
	Geo.marker(self, Vector3(29.62, 5.06, 110.9), "Mirante da Nascente", MINT)
	Geo.marker(self, Vector3(17, 1.55, 92), "Pegadas da Encosta", MINT)

func build_ridge() -> void:
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var polygon := PackedVector2Array(RIDGE_TOP)
	var triangles := Geometry2D.triangulate_polygon(polygon)
	for i in range(0, triangles.size(), 3):
		var a := ridge_vertex(triangles[i], RIDGE_LEVELS.size() - 1)
		var b := ridge_vertex(triangles[i + 1], RIDGE_LEVELS.size() - 1)
		var c := ridge_vertex(triangles[i + 2], RIDGE_LEVELS.size() - 1)
		var tone := MOSS.darkened(.12).lerp(ROCK, float(i * 7 % 16) / 15.0)
		ridge_triangle(builder, a, b, c, Vector3.UP, tone)
	for layer in range(RIDGE_LEVELS.size() - 1):
		for index in range(polygon.size()):
			var next := (index + 1) % polygon.size()
			var direction := polygon[next] - polygon[index]
			var face := Vector3(direction.y, 0, -direction.x).normalized()
			var a := ridge_vertex(index, layer)
			var b := ridge_vertex(next, layer)
			var c := ridge_vertex(next, layer + 1)
			var d := ridge_vertex(index, layer + 1)
			var tone: Color = ROCK_TINTS[layer].lightened(float((index * 7 + layer * 13) % 10) * .009)
			ridge_triangle(builder, a, b, c, face, tone)
			ridge_triangle(builder, a, c, d, face, tone)
	var mesh := builder.commit()
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)
	if not draw:
		return
	var surface := MeshInstance3D.new()
	surface.name = "EstratosDaNascente"
	surface.mesh = mesh
	surface.material_override = ridge_material
	add_child(surface)

func ridge_vertex(index: int, layer: int) -> Vector3:
	var point: Vector2 = RIDGE_TOP[index]
	var y: float = RIDGE_LEVELS[layer]
	if layer < RIDGE_LEVELS.size() - 1:
		var spill_face := point.x > 34.1 or (point.y < 104.05 and point.x > 27.3 and point.x < 32.1)
		if not spill_face:
			var ripple := float((index * 31 + layer * 7) % 13 - 6) * .033
			var talus := (3.60 - y) * .16 + ripple + (.23 if layer % 2 == 0 else -.13)
			point += (point - RIDGE_CENTER).normalized() * talus
	return Vector3(point.x, y, point.y)

func ridge_triangle(builder: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outside: Vector3, tone: Color) -> void:
	var cross := (b - a).cross(c - a)
	var front := cross.dot(outside) <= 0.0
	var normal := (-cross if front else cross).normalized()
	for point: Vector3 in [a, b if front else c, c if front else b]:
		builder.set_normal(normal)
		builder.set_color(tone)
		builder.add_vertex(point)

func strata() -> void:
	for block in range(9):
		var at := Vector3(25.1 + block * .82, 3.66 + (block % 3) * .081, 112.90 + (block % 2) * .57)
		cliff(at, Vector3(1.54, .53 + (block % 3) * .10, 1.45), MOSS if block % 3 else DARK_ROCK)
	for index in range(7):
		cliff(Vector3(23.75 + index * .555, .28, 104.1 - (index % 3) * .40),
			Vector3(1.01, 1.00 + (index % 3) * .11, 1.33), ROCK)
	for index in range(4):
		cliff(Vector3(32.08 + index * .69, .33, 104.03 - (index % 3) * .42),
			Vector3(1.03, 1.07 + (index % 3) * .14, 1.24), ROCK)

func waterfall_detail() -> void:
	for i in range(10):
		var stream_z := 107.1 + i * .251
		var ribbon := piece(Vector3(34.36 + (i % 4) * .062, 1.80 - (i % 4) * .045, stream_z),
			Vector3(.104, 3.73, .25), Color.WHITE, "water")
		ribbon.material_override = waterfall
		ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var stream := PackedVector2Array([Vector2(30.45, 108.20), Vector2(30.83, 107.81), Vector2(31.49, 107.61),
		Vector2(32.37, 107.66), Vector2(33.28, 107.24), Vector2(34.43, 107.07), Vector2(34.43, 109.59),
		Vector2(33.41, 109.49), Vector2(32.38, 109.04), Vector2(31.43, 108.99), Vector2(30.76, 108.69)])
	var triangles := Geometry2D.triangulate_polygon(stream)
	var water_mesh := SurfaceTool.new()
	water_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, triangles.size(), 3):
		var a := stream[triangles[i]]
		var b := stream[triangles[i + 1]]
		var c := stream[triangles[i + 2]]
		ridge_triangle(water_mesh, Vector3(a.x, 3.64, a.y), Vector3(b.x, 3.64, b.y),
			Vector3(c.x, 3.64, c.y), Vector3.UP, Color.WHITE)
	var source := MeshInstance3D.new()
	source.mesh = water_mesh.commit()
	source.material_override = waterfall
	source.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(source)
	var foam_material := Art.material(MINT, "water", true, .12)
	for i in range(11):
		var foam := piece(Vector3(34.45 + (i % 3) * .21, -.056 + (i % 2) * .017, 106.96 + i * .25),
			Vector3(.45, .045, .26), MINT, "water")
		foam.material_override = foam_material
	for i in range(9):
		var ripple := piece(Vector3(34.96 + (i % 3) * .24, -.067, 107.08 + i * .22),
			Vector3(.21, .021, .075), MINT.darkened(.13), "water")
		ripple.material_override = foam_material
	for i in range(7):
		var at := Vector3(30.71 + i * .48, 3.68 + (i % 3) * .07, 107.56 - i * .086)
		cliff(at, Vector3(.64 + (i % 2) * .19, .33 + (i % 3) * .20, .56), RIVER_ROCK)
		at.z = 108.88 + i * .096
		cliff(at, Vector3(.61, .30 + (i % 3) * .115, .52 + (i % 2) * .12), RIVER_ROCK)

func stream_details() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 596728
	for i in range(94):
		var angle := random.randf_range(0.0, TAU)
		var band := random.randf_range(.92, 1.15)
		var spot := Layout.LAKE + Vector2(cos(angle), sin(angle)) * Layout.LAKE_RADIUS * band
		if not Layout.can_grow(spot, -1.20):
			continue
		var at := Vector3(spot.x, Layout.ground_height(spot), spot.y)
		if i % 6 == 0:
			cliff(at + Vector3(0, .15, 0), Vector3(.75, .42, .58), RIVER_ROCK)
		else:
			for tuft in range(3):
				var height := random.randf_range(.17, .48)
				var offset := Vector3(tuft * .07, height * .49, random.randf_range(.04, .18))
				piece(at + offset, Vector3(.04, height, .049), Color("#8c9866"), "moss").rotation.z = (tuft - 1) * .16
	for i in range(14):
		var start := Vector3(-31.6 + i * .38, .029, 58.1 + sin(i * .77) * .17)
		if Layout.ground_height(Vector2(start.x, start.z)) > -.09:
			piece(start, Vector3(.20 + (i % 3) * .13, .047, .20), CLOTH, "sand")
	Geo.marker(self, Vector3(-26.6, 1.57, 57.8), "Lago das Folhas", MINT)
	Geo.marker(self, Vector3(-11, 1.27, 61), "Brejo do Cedro", MINT)

func trail_markers() -> void:
	for at: Vector3 in [Vector3(1.27, 0, 40.3), Vector3(-0.8, 0, 51), Vector3(2.95, 0, 63.6),
		Vector3(9, 0, 65.4), Vector3(-8.4, 0, 58.7), Vector3(-5.53, 0, 82.06),
		Vector3(-21.1, 0, 85.84), Vector3(19.9, 0, 95)]:
		piece(at + Vector3.UP * .35, Vector3(.15, .70, .17), OAK, "bark")
		piece(at + Vector3.UP * .62, Vector3(.42, .16, .13), CLOTH, "wood")

func platform(at: Vector3, size: Vector3, color: Color, family: String, tilt: float = 0.0) -> StaticBody3D:
	var body := Geo.obstacle(self, at, size)
	body.rotation.z = tilt
	if draw:
		piece(Vector3.ZERO, size, color, family, body)
	return body

func piece(at: Vector3, size: Vector3, color: Color, family: String, parent: Node3D = null) -> MeshInstance3D:
	g.family_override = family
	return g.box(parent if parent != null else self, at, size, color)

func cliff(at: Vector3, size: Vector3, color: Color) -> void:
	g.family_override = "cliff"
	g.rock(self, at, size, color)
