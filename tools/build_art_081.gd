extends SceneTree
## Recortes de pixels agrupados para os materiais do Vale e das cidades.

const FOLDER := "res://assets/textures/atelier/"
const STONE := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(2, 2)]
const LEAF := [Vector2i(0, 2), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 0), Vector2i(2, 1), Vector2i(3, 1)]
const GRAIN := [Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 0), Vector2i(5, 0)]

func _initialize() -> void:
	var folder := ProjectSettings.globalize_path(FOLDER)
	var result := DirAccess.make_dir_recursive_absolute(folder)
	if result != OK:
		quit(result)
		return
	for spec: Array in [
		["moss", 64, .57, 74, LEAF], ["leaves", 32, .56, 30, LEAF], ["dirt", 32, .57, 23, STONE],
		["mud", 16, .54, 7, STONE], ["road", 64, .57, 51, STONE], ["paving", 32, .57, 16, STONE],
		["sand", 32, .62, 14, GRAIN], ["cliff", 128, .56, 82, STONE], ["brick", 64, .59, 28, STONE],
		["roof", 64, .62, 24, GRAIN], ["wood", 64, .58, 17, GRAIN], ["plaster", 32, .60, 12, STONE],
		["bark", 32, .57, 13, GRAIN], ["water", 32, .49, 34, GRAIN]
	]:
		var code := make_surface(spec)
		if code != OK:
			quit(code)
			return
	quit()

func make_surface(spec: Array) -> Error:
	var family: String = spec[0]
	var size: int = spec[1]
	var base: float = spec[2]
	var rng := RandomNumberGenerator.new()
	rng.seed = 81031 + family.hash()
	var image := Image.create_empty(size, size, false, Image.FORMAT_RGB8)
	image.fill(Color(base, base, base))
	var masonry := family == "brick" or family == "roof"
	var timber := family == "wood" or family == "bark"
	if masonry:
		lay_courses(image, family == "roof")
	if timber:
		for row in range(0, size, 8):
			for col in range(size):
				var edge := row + floori(sin(col * TAU / size + row) * 1.22)
				var point := Vector2i(col, edge) if family == "wood" else Vector2i(edge, col)
				mark(image, point, .39)
				mark(image, point + (Vector2i.DOWN if family == "wood" else Vector2i.RIGHT), .67)
	for index in int(spec[3]):
		var at := Vector2i(rng.randi_range(0, size - 1), rng.randi_range(0, size - 1))
		var stamp_scale := 2 if size >= 64 and index % 5 == 0 else 1
		for offset: Vector2i in spec[4]:
			var shift := offset if family != "bark" else Vector2i(offset.y, offset.x)
			var shade := -.13 if offset.x < 2 else .15
			if index % 4 == 0:
				shade *= -1.0
			if family == "water" and index % 3 == 0:
				shade *= 2.0
			var point := at + shift * stamp_scale
			var previous := image.get_pixel(posmod(point.x, size), posmod(point.y, size)).r
			mark(image, point, clampf(previous + shade, .12, .93))
			if stamp_scale == 2:
				mark(image, point + Vector2i.RIGHT, clampf(previous + shade, .12, .93))
	return image.save_png(FOLDER + family + ".png")

func lay_courses(image: Image, tiled: bool) -> void:
	var size := image.get_width()
	var rise := 8 if tiled else 16
	var span := 8 if tiled else 16
	for row in size:
		for col in size:
			var course := row / rise
			var x := posmod(col + (course % 2) * (span / 2), span)
			var y := row % rise
			var base := .57 + float(posmod(course + (col + (course % 2) * (span / 2)) / span, 3)) * .045
			if y == 0 or x == 0:
				base -= .18
			elif y == 1 or x == 1:
				base += .12
			mark(image, Vector2i(col, row), base)

func mark(image: Image, point: Vector2i, shade: float) -> void:
	image.set_pixel(posmod(point.x, image.get_width()), posmod(point.y, image.get_height()), Color(shade, shade, shade))
