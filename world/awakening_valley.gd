extends Node3D

const Geo = preload("res://world/geometry.gd")
const INTERACTION_DISTANCE: float = 2.15
const VALVE := Vector3(-3.5, 0, -3.7)
const DUMMY := Vector3(5.4, 0, -0.8)
const GATE := Vector3(0, 0, -9.1)
const SPAWN := Vector3(0, 0.06, 2.4)
const GOLD := Color("#e9bc79")
const IVORY := Color("#fae1af")
const MINT := Color("#94ebc9")
const WATER := Color("#4ca9a4")

const TREE_SPOTS: Array[Vector2] = [
	Vector2(-7, 3), Vector2(-6.6, -10.9), Vector2(-7.8, 10), Vector2(7.8, 3.8),
	Vector2(9.6, 0.5), Vector2(12, -5), Vector2(13, 6), Vector2(5.1, -10.5), Vector2(2.8, 8.1),
	Vector2(-6.2, 6.9), Vector2(12.1, -10.8), Vector2(-12.8, 5.5), Vector2(-13.2, -4), Vector2(6.8, 8.5),
]

var gate: Node3D
var gate_body: StaticBody3D
var channels: Array[Node3D] = []
var sprout_groups: Array[Node3D] = []
var g := Geo.new()
var rng := RandomNumberGenerator.new()

func build(draw: bool) -> void:
	rng.seed = 551704
	Geo.obstacle(self, Vector3(0, -0.4, 0), Vector3(34, 0.8, 28))
	for edge: float in [-1.0, 1.0]:
		Geo.obstacle(self, Vector3(16.3 * edge, 1.2, 0), Vector3(1, 2.6, 28))
		Geo.obstacle(self, Vector3(0, 1.2, 13.6 * edge), Vector3(34, 2.6, 1))
	Geo.obstacle(self, Vector3(-10.1, 0.5, 0), Vector3(3.2, 1.5, 28))
	Geo.obstacle(self, Vector3(-5.6, 1.3, -7.85), Vector3(3.3, 2.6, 2.5))
	Geo.obstacle(self, Vector3(10.2, 1.2, -8.8), Vector3(7.6, 2.4, 3.6))
	Geo.obstacle(self, Vector3(0, 0.42, -11.45), Vector3(0.9, 0.84, 0.74))
	for spot in TREE_SPOTS:
		Geo.obstacle(self, Vector3(spot.x, 0.7, spot.y), Vector3(0.36, 1.4, 0.36))
	Geo.obstacle(self, Vector3(-4.7, 0.55, GATE.z), Vector3(7.0, 1.1, 0.40))
	Geo.obstacle(self, Vector3(5.1, 0.55, GATE.z), Vector3(8.0, 1.1, 0.40))
	gate_body = Geo.obstacle(self, GATE + Vector3(0, 0.65, 0), Vector3(2.55, 1.3, 0.42))
	for side: float in [-1.0, 1.0]:
		Geo.obstacle(self, Vector3(1.57 * side, 1.4, GATE.z), Vector3(0.54, 2.8, 0.75))
	if not draw:
		return
	add_lighting()
	add_terrain()
	add_arch()
	add_cottage()
	add_irrigation()
	add_arena()
	add_landmarks()

func add_lighting() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#35565b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#e4f1da")
	env.ambient_light_energy = 0.48
	env.fog_enabled = true
	env.fog_light_color = Color("#83a99a")
	env.fog_density = 0.013
	env.fog_sky_affect = 0.0
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-49, -32, 0)
	sun.light_color = Color("#ffe2ad")
	sun.light_energy = 0.77
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 43
	add_child(sun)

func add_terrain() -> void:
	var grass := g.box(self, Vector3(0, -0.41, 0), Vector3(54, 0.80, 49), Color("#788967"))
	grass.material_override = pixel_ground()
	var river := g.box(self, Vector3(-10.3, 0.014, 0), Vector3(3.3, 0.045, 49), Color("#387c7e"))
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for index in range(58):
		var ripple := g.box(self, Vector3(rng.randf_range(-11.65, -9.0), 0.054, rng.randf_range(-23, 23)),
			Vector3(rng.randf_range(0.05, 0.38), 0.008, rng.randf_range(0.04, 0.38)), WATER.darkened(rng.randf_range(0, 0.3)))
		ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for index in range(34):
		g.rock(self, Vector3(-8.55 + rng.randf_range(-0.15, 0.15), 0.10, -13.5 + index * 0.8),
			Vector3(0.8, rng.randf_range(0.15, 0.45), rng.randf_range(0.5, 0.95)), Color("#61776a"))
	# Build stone paving with a reusable tile mesh. Tints vary at tile scale.
	var tile := BoxMesh.new()
	tile.size = Vector3(0.66, 0.038, 0.64)
	for row in range(-17, 19):
		for col in range(-15, 16):
			var x := col * 0.70 + 0.15 * (row % 2)
			var z := row * 0.68
			var main_road := absf(x) < 1.45 or (absf(z - 1.8) < 1.0 and absf(x) < 7.7)
			var plaza := Vector2(x + 0.4, z + 0.75).length() < 3.25
			if not main_road and not plaza:
				continue
			if not plaza and absf(x) > 1.27 and rng.randf() < 0.19:
				continue
			var tint := rng.randi_range(0, 5)
			var colors := [Color("#aeab86"), Color("#a1a280"), Color("#929379"), Color("#bbb38f"),
				Color("#8e967c"), Color("#b4a583")]
			var paver := g.put(self, Vector3(x, 0.024, z), tile, colors[tint])
			paver.rotation.y = rng.randf_range(-0.065, 0.065)
	for step in range(28):
		g.rock(self, Vector3(-16 + step * 1.21, rng.randf_range(0.55, 1.65), -12.55),
			Vector3(rng.randf_range(1.4, 2.8), rng.randf_range(1.7, 4.2), rng.randf_range(1.5, 3.7)),
			Color("#546865").lightened(rng.randf_range(0, 0.18)))
	for spot in TREE_SPOTS:
		add_tree(Vector3(spot.x, 0, spot.y), rng.randf_range(0.75, 1.20))
	var tuft := BoxMesh.new()
	tuft.size = Vector3(0.057, 0.21, 0.052)
	for step in range(174):
		var x := rng.randf_range(-8.3, 14.0)
		var z := rng.randf_range(-11.9, 12.0)
		if absf(x) < 1.7 or absf(z - 1.85) < 1.38 or (z < -2.2 and z > -6.3 and x < -1.5 and x > -6.8):
			continue
		var clump := g.put(self, Vector3(x, 0.105, z), tuft, Color("#61784c"))
		clump.rotation.z = rng.randf_range(-0.45, 0.45)
		clump.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if step % 7 == 0:
			g.box(self, Vector3(x, 0.22, z), Vector3(0.12, 0.05, 0.11), GOLD if step % 2 == 0 else Color("#ebcfb1"))

func pixel_ground() -> StandardMaterial3D:
	var texture_image := Image.create_empty(32, 32, false, Image.FORMAT_RGB8)
	var flecks: Array[Color] = [Color("#788967"), Color("#7c8e67"), Color("#718261"), Color("#83936c"), Color("#82936e")]
	for y in range(32):
		for x in range(32):
			texture_image.set_pixel(x, y, flecks[rng.randi_range(0, flecks.size() - 1)])
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(texture_image)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.22, 0.22, 0.22)
	m.roughness = 1.0
	return m

func add_tree(center: Vector3, height: float) -> void:
	var tree := Node3D.new()
	tree.position = center
	tree.scale = Vector3.ONE * height
	tree.rotation.y = rng.randf_range(-PI, PI)
	add_child(tree)
	g.box(tree, Vector3(0, 0.87, 0), Vector3(0.33, 1.74, 0.37), Color("#5d5140"))
	g.box(tree, Vector3(0.11, 0.54, 0.14), Vector3(0.13, 1.08, 0.16), Color("#7d6549"))
	g.rock(tree, Vector3(0, 1.91, 0), Vector3(2.1, 1.1, 1.9), Color("#435f4b"))
	g.rock(tree, Vector3(0.35, 2.37, -0.13), Vector3(1.75, 1.15, 1.6), Color("#677d58"))
	g.rock(tree, Vector3(-0.27, 2.74, 0.07), Vector3(1.55, 1.0, 1.5), Color("#849563"))
	g.box(tree, Vector3(-0.40, 2.01, 0.65), Vector3(0.34, 0.19, 0.2), Color("#748952"))

func add_arch() -> void:
	var slate := Color("#637974")
	var light := Color("#8c9c8b")
	for side: float in [-1.0, 1.0]:
		var x := 1.57 * side
		for row in range(5):
			g.box(self, Vector3(x, 0.29 + row * 0.47, GATE.z), Vector3(0.73, 0.44, 0.78), slate if row % 2 == 0 else light)
		g.box(self, Vector3(x, 2.58, GATE.z), Vector3(0.85, 0.18, 0.89), light)
		for step in range(9):
			g.box(self, Vector3((1.94 + step * 0.72) * side, 0.44, GATE.z), Vector3(0.67, 0.85, 0.47), slate)
	g.box(self, GATE + Vector3(0, 2.84, 0), Vector3(3.69, 0.36, 0.80), slate)
	g.box(self, GATE + Vector3(0, 3.05, 0), Vector3(2.43, 0.16, 0.71), light)
	var gem := g.box(self, GATE + Vector3(0, 2.82, 0.46), Vector3(0.37, 0.37, 0.10), MINT)
	gem.rotation.z = PI * 0.25
	gate = Node3D.new()
	add_child(gate)
	for post in range(7):
		g.box(gate, GATE + Vector3(-1.08 + post * 0.36, 0.67, 0), Vector3(0.23, 1.29, 0.19), Color("#664c3a"))
	g.box(gate, GATE + Vector3(0, 0.44, 0.12), Vector3(2.52, 0.13, 0.09), GOLD.darkened(0.31))
	var archive := Vector3(0, 0, -11.45)
	g.cylinder(self, archive + Vector3(0, 0.09, 0), 0.65, 0.18, slate)
	g.box(self, archive + Vector3(0, 0.46, 0), Vector3(0.82, 0.68, 0.65), slate)
	g.box(self, archive + Vector3(0, 0.80, 0), Vector3(1.02, 0.16, 0.89), light)
	var folio := g.box(self, archive + Vector3(0, 0.96, 0), Vector3(0.53, 0.09, 0.38), GOLD)
	folio.rotation.x = 0.14
	g.box(folio, Vector3(0, 0.056, 0), Vector3(0.042, 0.026, 0.37), Color("#476460"))
	Geo.marker(self, GATE + Vector3(0, 3.36, 0), "TRILHA DO ARQUIVO", IVORY)

func add_cottage() -> void:
	var at := Vector3(-5.6, 0, -7.85)
	var wood := Color("#79563f")
	var plaster := Color("#c4aa7b")
	var slate := Color("#476460")
	g.box(self, at + Vector3(0, 0.14, 0), Vector3(3.50, 0.28, 2.70), Color("#647770"))
	g.box(self, at + Vector3(0, 1.05, 0), Vector3(3.20, 1.80, 2.42), plaster)
	g.box(self, at + Vector3(0, 1.87, 0), Vector3(3.26, 0.16, 2.53), wood)
	for side: float in [-1.0, 1.0]:
		for col in range(9):
			var x := -1.7 + col * 0.42
			var roof := g.box(self, at + Vector3(x, 2.27, side * 0.69),
				Vector3(0.405, 0.19, 1.69), slate.lightened((col % 4) * 0.035))
			roof.rotation.x = side * 0.53
		g.box(self, at + Vector3(1.45 * side, 1.03, 1.23), Vector3(0.15, 1.69, 0.17), wood)
	g.box(self, at + Vector3(0.22, 0.79, 1.24), Vector3(0.65, 1.24, 0.13), wood)
	g.box(self, at + Vector3(0.42, 0.74, 1.33), Vector3(0.055, 0.085, 0.05), GOLD)
	g.box(self, at + Vector3(-0.86, 1.17, 1.25), Vector3(0.69, 0.59, 0.14), wood)
	g.box(self, at + Vector3(-0.86, 1.17, 1.34), Vector3(0.50, 0.37, 0.035), GOLD)
	g.box(self, at + Vector3(-0.86, 1.17, 1.369), Vector3(0.055, 0.44, 0.04), wood)
	g.box(self, at + Vector3(1.16, 2.63, -0.67), Vector3(0.46, 0.95, 0.49), Color("#776863"))
	var banner := g.box(self, at + Vector3(1.08, 1.24, 1.31), Vector3(0.39, 0.81, 0.06), Color("#306b66"))
	g.box(banner, Vector3(0, -0.24, 0.04), Vector3(0.37, 0.045, 0.04), GOLD)

func add_irrigation() -> void:
	var stone := Color("#718a80")
	g.cylinder(self, VALVE + Vector3(0, 0.2, 0), 0.68, 0.4, stone, 7)
	g.cylinder(self, VALVE + Vector3(0, 0.41, 0), 0.56, 0.045, WATER, 7)
	g.box(self, VALVE + Vector3(0, 0.68, 0), Vector3(0.21, 0.57, 0.23), Color("#485e5a"))
	var wheel := g.cylinder(self, VALVE + Vector3(0, 0.91, 0.12), 0.26, 0.16, GOLD, 6)
	wheel.rotation.x = PI / 2.0
	Geo.marker(self, VALVE + Vector3(0, 1.47, 0), "COMPORTA", MINT)
	for channel_id in range(2):
		var sign_x := -1.0 if channel_id == 0 else 1.0
		var canal := Node3D.new()
		var crops := Node3D.new()
		add_child(canal)
		add_child(crops)
		channels.append(canal)
		sprout_groups.append(crops)
		canal.visible = false
		var channel_at := VALVE + Vector3(sign_x * 1.08, 0.024, -0.27)
		g.box(self, channel_at, Vector3(1.53, 0.07, 0.30), Color("#5b6653"))
		g.box(canal, channel_at + Vector3(0, 0.047, 0), Vector3(1.53, 0.023, 0.21), WATER)
		for plot in range(channel_id + 1):
			var bed := VALVE + Vector3(sign_x * 1.75, 0.10, -0.8 - plot * 0.92)
			g.box(self, bed, Vector3(1.48, 0.20, 0.73), Color("#6e503b"))
			for seed in range(4):
				var base := bed + Vector3(-0.53 + seed * 0.34, 0.12, 0)
				g.box(self, base, Vector3(0.13, 0.055, 0.16), Color("#af8551"))
				g.box(crops, base + Vector3(0, 0.09, 0), Vector3(0.12, 0.18, 0.13), Color("#82a65d"))
				g.box(crops, base + Vector3(0.06, 0.15, -0.04), Vector3(0.16, 0.075, 0.13), Color("#c4c777"))
		crops.visible = false

func update_irrigation(flow: Vector2i, completed: bool) -> void:
	for index in range(channels.size()):
		channels[index].visible = completed or flow[index] > 0
		sprout_groups[index].visible = completed
	if completed:
		gate_body.set_deferred("collision_layer", 0)
		if gate != null:
			gate.hide()

func add_arena() -> void:
	var sand := Color("#bc9a70")
	var border := Color("#7a7760")
	g.cylinder(self, Vector3(DUMMY.x, 0.020, DUMMY.z + 0.35), 2.44, 0.046, border, 12)
	g.cylinder(self, Vector3(DUMMY.x, 0.046, DUMMY.z + 0.35), 2.29, 0.046, sand, 12)
	for index in range(43):
		var angle := rng.randf() * TAU
		var radius := sqrt(rng.randf()) * 2.13
		g.box(self, DUMMY + Vector3(cos(angle) * radius, 0.072, sin(angle) * radius + 0.35),
			Vector3(0.11, 0.009, 0.082), sand.darkened(0.09))
	for side: float in [-1.0, 1.0]:
		var post := DUMMY + Vector3(side * 2.05, 0, -1.47)
		g.box(self, post + Vector3(0, 0.8, 0), Vector3(0.13, 1.6, 0.14), Color("#685242"))
		g.box(self, post + Vector3(0, 1.39, 0.13), Vector3(0.62, 0.62, 0.055), Color("#9a6352"))
		g.box(self, post + Vector3(0, 1.13, 0.17), Vector3(0.60, 0.065, 0.03), GOLD)
		g.box(self, post + Vector3(0, 1.72, 0), Vector3(0.17, 0.19, 0.17), GOLD)

func add_landmarks() -> void:
	var stone := Color("#758874")
	for index in range(14):
		var x := 6.9 + float(index % 7) * 1.11
		var z := -8.2 - (0.85 if index >= 7 else 0.0)
		g.rock(self, Vector3(x, 0.68, z), Vector3(1.8, rng.randf_range(1.3, 2.55), 1.95), stone.darkened(0.18))
	for at: Vector3 in [Vector3(2.5, 0, -4.0), Vector3(4.25, 0, -5.45), Vector3(-3.8, 0, 3.1), Vector3(3.5, 0, 4.8)]:
		g.cylinder(self, at + Vector3(0, 0.125, 0), 0.34, 0.25, stone)
		g.box(self, at + Vector3(0, 0.39, 0), Vector3(0.31, 0.54, 0.32), stone.darkened(0.25))
		g.box(self, at + Vector3(0, 0.66, 0), Vector3(0.27, 0.17, 0.24), GOLD)
		g.box(self, at + Vector3(0, 0.78, 0), Vector3(0.34, 0.07, 0.31), stone)
	for index in range(10):
		var pos := Vector3(8.4 + index * 0.44, 0.14, -6.2 - rng.randf())
		g.rock(self, pos, Vector3(0.89, rng.randf_range(0.35, 0.85), 0.8), stone)
