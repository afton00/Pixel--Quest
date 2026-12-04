extends Node3D

const Vigil = preload("res://quests/bell_vigil.gd")
const Resident = preload("res://characters/npcs/resident_rig.gd")
const Residents = preload("res://characters/npcs/residents.tres")
const Kit = preload("res://characters/voxel_kit.gd")
const Art = preload("res://art/surfaces.gd")
const Geo = preload("res://world/geometry.gd")
const Workshop = preload("res://world/professions/catalog.gd")
const Appearance = preload("res://characters/appearance.gd")
const AcademyPlan = preload("res://world/academy/layout.gd")
const CityRoad = preload("res://world/cities/vale_connection.gd")
const SouthernRoad = preload("res://world/valley_south/route.tscn")
const INTERACTION_DISTANCE: float = 2.15
const VALVE := Vector3(-3.5, 0, -3.7)
const GUIDE := Vector3(-2.75, 0, 0.30)
const SENTINEL := Vector3(4.4, 0, -3.65)
const DUMMY := Vector3(5.4, 0, -0.8)
const GATE := Vector3(0, 0, -9.1)
const SPAWN := Vector3(0, 0.06, 2.4)
const GOLD := Color("#e9bc79")
const IVORY := Color("#fae1af")
const MINT := Color("#94ebc9")
const WATER := Color("#4ca9a4")

const TREE_SPOTS: Array[Vector2] = [
	Vector2(-7, 3), Vector2(-6.6, -10.9), Vector2(-7.8, 10), Vector2(7.8, 3.8),
	Vector2(9.6, 0.5), Vector2(12, -5), Vector2(13.15, 8.2), Vector2(5.1, -10.5), Vector2(2.8, 8.1),
	Vector2(-6.2, 6.9), Vector2(12.1, -10.8), Vector2(-12.8, 5.5), Vector2(-13.2, -4), Vector2(6.8, 8.5),
]

var guide_model: Resident
var valley_light: WorldEnvironment
var key_light: DirectionalLight3D
var valley_scenery: Node3D
var underground: bool = false
var vigil_lamps: Array[MeshInstance3D] = []
var vigil_nodes: Array[Node3D] = []
var guide_clock: float = 0.0
var greet_time: float = 0.0
var gate: Node3D
var gate_body: StaticBody3D
var channels: Array[Node3D] = []
var sprout_groups: Array[Node3D] = []
var g := Geo.new()
var rng := RandomNumberGenerator.new()

func build(draw: bool) -> void:
	rng.seed = 551704
	g.scenery = true
	Geo.obstacle(self, Vector3(0, -0.4, 0), Vector3(34, 0.8, 28))
	for edge: float in [-1.0, 1.0]:
		Geo.obstacle(self, Vector3(9.65 * edge, 1.2, 13.6), Vector3(14.7, 2.6, 1))
	Geo.obstacle(self, Vector3(16.3, 1.2, -4.9), Vector3(1, 2.6, 18.2))
	Geo.obstacle(self, Vector3(16.3, 1.2, 10.89), Vector3(1, 2.6, 6.22))
	Geo.obstacle(self, Vector3(-16.3, 1.2, -6.35), Vector3(1, 2.6, 15.30))
	Geo.obstacle(self, Vector3(-16.3, 1.2, 10.35), Vector3(1, 2.6, 7.30))
	Geo.obstacle(self, Vector3(0, 1.2, -13.6), Vector3(34, 2.6, 1))
	Geo.obstacle(self, Vector3(-10.1, 0.5, -5.45), Vector3(3.2, 1.5, 17.1))
	Geo.obstacle(self, Vector3(-10.1, 0.5, 9.4), Vector3(3.2, 1.5, 9.2))
	for rail_z in [3.02, 4.92]:
		Geo.obstacle(self, Vector3(-10.1, 0.25, rail_z), Vector3(3.7, 0.5, 0.14))
	Geo.obstacle(self, GUIDE + Vector3(0, 0.51, 0), Vector3(0.48, 1.02, 0.34))
	Geo.obstacle(self, Workshop.STATION + Vector3.UP * .33, Vector3(1.56, .66, .63))
	Geo.obstacle(self, Appearance.WORKBENCH + Vector3(0, .34, 0), Vector3(.83, .68, .68))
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
	var southern_road := SouthernRoad.instantiate()
	add_child(southern_road)
	southern_road.build(draw)
	var city_road := CityRoad.new()
	city_road.name = "CaminhoDoCanal"
	add_child(city_road)
	city_road.build(draw)
	if not draw:
		return
	add_lighting()
	add_terrain()
	add_arch()
	add_bell_pads()
	add_cottage()
	add_irrigation()
	add_arena()
	add_landmarks()
	add_guide()
	add_bridge()
	add_market()
	_add_workshop()
	add_forest_detail()
	add_field_surveys()
	batch_static_geometry()
	valley_scenery = Node3D.new()
	valley_scenery.name = "Cenario"
	var scene_parts := get_children()
	add_child(valley_scenery)
	for part in scene_parts:
		if part is Node3D and part != key_light and not part is StaticBody3D:
			part.reparent(valley_scenery, false)

func add_lighting() -> void:
	var world_env := WorldEnvironment.new()
	world_env.name = "ValeLuz"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#1c2335")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#879abb")
	env.ambient_light_energy = .52
	env.fog_enabled = true
	env.fog_light_color = Color("#394860")
	env.fog_density = 0.008
	env.fog_sky_affect = 0.0
	world_env.environment = env
	valley_light = world_env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-49, -32, 0)
	sun.light_color = Color("#ffd1a2")
	sun.light_energy = 0.88
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 26
	sun.shadow_blur = 0.6
	add_child(sun)
	key_light = sun

func add_terrain() -> void:
	var grass := g.box(self, Vector3(0, -0.41, 0), Vector3(54, 0.80, 49), Color("#788967"))
	grass.material_override = Art.ground()
	var river := g.box(self, Vector3(-10.3, 0.014, 0), Vector3(3.3, 0.045, 49), Color("#387c7e"))
	river.material_override = Art.water(-10.30, 1.65, Color("#112c48"), Color("#408d87"))
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.family_override = "cliff"
	for index in range(34):
		g.rock(self, Vector3(-8.55 + rng.randf_range(-0.15, 0.15), 0.10, -13.5 + index * 0.8),
			Vector3(0.8, rng.randf_range(0.15, 0.45), rng.randf_range(0.5, 0.95)), Color("#61776a"))
	var tile := BoxMesh.new()
	tile.size = Vector3(0.66, 0.038, 0.64)
	var tile_colors: Array[Color] = [Color("#656a75"), Color("#6f7179"), Color("#6a6471"), Color("#756e66"),
		Color("#5d6871"), Color("#75757c")]
	var tile_groups: Array[Array] = [[], [], [], [], [], []]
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
			var rotation := rng.randf_range(-0.065, 0.065)
			tile_groups[tint].append(Transform3D(Basis(Vector3.UP, rotation), Vector3(x, 0.024, z)))
			if rng.randf() < 0.085:
				g.box(self, Vector3(x + 0.20, 0.046, z - 0.10), Vector3(.13, .01, .035), Color("#453e51"))
	for tint in range(tile_groups.size()):
		var tiles := MultiMesh.new()
		tiles.transform_format = MultiMesh.TRANSFORM_3D
		tiles.mesh = tile
		tiles.instance_count = tile_groups[tint].size()
		for index in range(tiles.instance_count):
			tiles.set_instance_transform(index, tile_groups[tint][index])
		var paving := MultiMeshInstance3D.new()
		paving.material_override = Art.material(tile_colors[tint].darkened(.12), "road" if tint < 3 else "paving", false, 0, .93, .95)
		paving.multimesh = tiles
		paving.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(paving)
	for step in range(28):
		g.rock(self, Vector3(-16 + step * 1.21, rng.randf_range(0.55, 1.65), -12.55),
			Vector3(rng.randf_range(1.4, 2.8), rng.randf_range(1.7, 4.2), rng.randf_range(1.5, 3.7)),
			Color("#546865").lightened(rng.randf_range(0, 0.18)))
	g.family_override = ""
	for spot in TREE_SPOTS:
		add_tree(Vector3(spot.x, 0, spot.y), rng.randf_range(0.75, 1.20))
	var tuft := BoxMesh.new()
	tuft.size = Vector3(0.057, 0.21, 0.052)
	for step in range(174):
		var x := rng.randf_range(-8.3, 14.0)
		var z := rng.randf_range(-11.9, 12.0)
		if absf(x) < 1.7 or absf(z - 1.85) < 1.38 or (z < -2.2 and z > -6.3 and x < -1.5 and x > -6.8):
			continue
		var clump := g.put(self, Vector3(x, 0.105, z), tuft, Color("#4a6752"))
		clump.rotation.z = rng.randf_range(-0.45, 0.45)
		clump.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if step % 7 == 0:
			g.box(self, Vector3(x, 0.22, z), Vector3(0.12, 0.05, 0.11), GOLD if step % 2 == 0 else Color("#ebcfb1"))

func add_tree(center: Vector3, height: float) -> void:
	var tree := Node3D.new()
	tree.position = center
	tree.scale = Vector3.ONE * height
	tree.rotation.y = rng.randf_range(-PI, PI)
	add_child(tree)
	g.family_override = "bark"
	g.box(tree, Vector3(0, 0.87, 0), Vector3(0.33, 1.74, 0.37), Color("#5d5140"))
	g.box(tree, Vector3(0.11, 0.54, 0.14), Vector3(0.13, 1.08, 0.16), Color("#7d6549"))
	g.family_override = "leaves"
	g.rock(tree, Vector3(0, 1.91, 0), Vector3(2.1, 1.1, 1.9), Color("#344e50"))
	g.rock(tree, Vector3(0.35, 2.37, -0.13), Vector3(1.75, 1.15, 1.6), Color("#4a5f53"))
	g.rock(tree, Vector3(-0.27, 2.74, 0.07), Vector3(1.55, 1.0, 1.5), Color("#6b7854"))
	for branch in range(4):
		var branch_at := Vector3(cos(branch * PI / 2.0) * .69, 1.96 + sin(branch * 1.9) * .29, sin(branch * PI / 2.0) * .68)
		var leaf := g.rock(tree, branch_at, Vector3(.88, .62, .74), Color("#4e6556").lightened(branch * .048))
		leaf.rotation.y = branch * .29
		leaf.material_override = Art.foliage(Color("#536f4d").lightened(branch * .057))
	g.family_override = "bark"
	var bark := g.box(tree, Vector3(-.08, .84, -.19), Vector3(.052, 1.38, .033), Color("#372e37"))
	bark.rotation.z = 0.10
	for side in [-1.0, 1.0]:
		var root := g.box(tree, Vector3(.21 * side, .11, .031), Vector3(.58, .16, .17), Color("#5e443c"))
		root.rotation.z = -.17 * side
		var crown := g.box(tree, Vector3(.60 * side, 2.05, .33), Vector3(.49, .24, .39), Color("#68814f"))
		crown.material_override = Art.foliage(Color("#526948").lightened(.08 if side > 0 else .0))
	g.family_override = ""

func add_arch() -> void:
	g.family_override = "brick"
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
	g.family_override = ""
	Geo.marker(self, GATE + Vector3(0, 3.36, 0), "TRILHA DO ARQUIVO", IVORY)

func add_cottage() -> void:
	var at := Vector3(-5.6, 0, -7.85)
	var wood := Color("#79563f")
	var plaster := Color("#c4aa7b")
	var slate := Color("#476460")
	g.box(self, at + Vector3(0, 0.14, 0), Vector3(3.50, 0.28, 2.70), Color("#647770"))
	var walls := g.box(self, at + Vector3(0, 1.05, 0), Vector3(3.20, 1.80, 2.42), plaster)
	walls.material_override = Art.material(plaster.darkened(.18), "plaster", true)
	g.box(self, at + Vector3(0, 1.87, 0), Vector3(3.26, 0.16, 2.53), wood)
	for side: float in [-1.0, 1.0]:
		for col in range(9):
			var x := -1.7 + col * 0.42
			var roof := g.box(self, at + Vector3(x, 2.27, side * 0.69),
				Vector3(0.405, 0.19, 1.69), slate.lightened((col % 4) * 0.035))
			roof.rotation.x = side * 0.53
			roof.material_override = Art.material(Color("#74515c").lightened((col % 3) * .052), "roof", false, 0, .96, 1.12)
			if col % 2 == 0:
				g.box(roof, Vector3(0, .07, .74), Vector3(.41, .165, .16), Color("#302e46"))
		g.box(self, at + Vector3(1.45 * side, 1.03, 1.23), Vector3(0.15, 1.69, 0.17), wood)
	g.box(self, at + Vector3(0.22, 0.79, 1.24), Vector3(0.65, 1.24, 0.13), wood)
	g.box(self, at + Vector3(0.42, 0.74, 1.33), Vector3(0.055, 0.085, 0.05), GOLD)
	g.box(self, at + Vector3(-0.86, 1.17, 1.25), Vector3(0.69, 0.59, 0.14), wood)
	g.box(self, at + Vector3(-0.86, 1.17, 1.34), Vector3(0.50, 0.37, 0.035), GOLD)
	g.box(self, at + Vector3(-0.86, 1.17, 1.369), Vector3(0.055, 0.44, 0.04), wood)
	g.box(self, at + Vector3(1.16, 2.63, -0.67), Vector3(0.46, 0.95, 0.49), Color("#776863"))
	for x in [-1.23, 1.20]:
		var timber := g.box(self, at + Vector3(x, 1.39, 1.27), Vector3(.12, 1.26, .12), wood)
		timber.rotation.z = x * .44
	var banner := g.box(self, at + Vector3(1.08, 1.24, 1.31), Vector3(0.39, 0.81, 0.06), Color("#306b66"))
	banner.material_override = Art.material(Color("#6f3d61"), "linen", false)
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
	var sand := Color("#927463")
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

func add_guide() -> void:
	guide_model = Resident.new()
	guide_model.position = GUIDE
	guide_model.rotation.y = 2.74
	add_child(guide_model)
	guide_model.build(Residents.campaign_member("iara"))
	guide_model.tool.hide()
	Geo.marker(self, GUIDE + Vector3(0, 2.02, 0), "◆  IARA VIDAL", GOLD)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#ffa875")
	lamp.light_energy = 0.80
	lamp.omni_range = 2.65
	lamp.position = Vector3(-.4, .66, -.15)
	guide_model.add_child(lamp)

func greet() -> void:
	greet_time = .58

func _process(delta: float) -> void:
	if guide_model == null:
		return
	guide_clock += delta
	greet_time = maxf(0, greet_time - delta)
	guide_model.rotation.z = sin(guide_clock * 1.6) * .026 + sin(greet_time / .58 * PI) * -.11

func add_bridge() -> void:
	var stain := Color("#654941")
	for plank in range(12):
		var x := -12.0 + plank * .31
		var wood := g.box(self, Vector3(x, .05, 3.97), Vector3(.299, .11, 1.86), stain.lightened((plank % 4) * .048))
		wood.material_override = Art.material(stain.lightened((plank % 4) * .048), "wood", false, 0, .94, 1.20)
	for z in [3.02, 4.92]:
		for x in [-11.88, -10.15, -8.51]:
			g.box(self, Vector3(x, .44, z), Vector3(.14, .86, .17), Color("#755649"))
			g.box(self, Vector3(x, .82, z), Vector3(.17, .08, .19), Color("#aa7c5d"))
		g.box(self, Vector3(-10.18, .65, z), Vector3(3.68, .10, .12), Color("#493e47"))

func add_market() -> void:
	var bark := Color("#76544c")
	var canvas := Color("#824b58")
	var cloth := Color("#ba8b6d")
	var at := Vector3(-4.42, 0.0, .48)
	g.box(self, at + Vector3(0, .58, 0), Vector3(.94, .13, 1.36), bark)
	for z in [-.60, .60]:
		for x in [-.39, .39]:
			g.box(self, at + Vector3(x, .94, z), Vector3(.10, 1.9, .10), bark)
	for row in range(7):
		var roof := g.box(self, at + Vector3(.08, 1.92, -.72 + row * .24), Vector3(1.42, .067, .235), canvas if row % 2 == 0 else cloth)
		roof.rotation.z = -.14
		roof.material_override = Art.material(canvas if row % 2 == 0 else cloth, "linen", false)
		g.box(self, at + Vector3(.76, 1.81, -.72 + row * .24), Vector3(.07, .22, .224), canvas if row % 2 == 0 else cloth)
	for jar in range(4):
		var at_jar := at + Vector3(-.24 + (jar % 2) * .41, .74, -.41 + .68 * int(jar >= 2))
		g.cylinder(self, at_jar, .129, .22, Color("#9b7162").lightened(.04 * jar))
		g.cylinder(self, at_jar + Vector3(0, .12, 0), .085, .075, Color("#bf9578"))
	for at_crate: Vector3 in [Vector3(-3.86, .23, -.66), Vector3(-5.14, .28, 1.28)]:
		g.box(self, at_crate, Vector3(.42, .43, .44), bark)
		for edge in [-.14, .14]:
			g.box(self, at_crate + Vector3(edge, 0, .226), Vector3(.064, .44, .046), Color("#c08868"))
	var bench := Appearance.WORKBENCH
	g.box(self, bench + Vector3(0, .62, 0), Vector3(.94, .13, .74), bark)
	for x: float in [-.33, .33]:
		g.box(self, bench + Vector3(x, .30, 0), Vector3(.14, .59, .56), bark.darkened(.11))
	g.cylinder(self, bench + Vector3(-.24, .76, .06), .13, .16, Color("#4f6779"))
	g.cylinder(self, bench + Vector3(-.24, .89, .06), .097, .11, MINT.darkened(.32))
	g.box(self, bench + Vector3(.15, .70, -.12), Vector3(.31, .08, .29), Color("#a4aa77"))
	Geo.marker(self, bench + Vector3(0, 1.05, 0), "BANCA DE PIGMENTOS", IVORY)
	add_habitat()
	add_fireflies()

func add_habitat() -> void:
	var flora_spots: Array[Vector3] = [Vector3(-3.8, 0, -.3), Vector3(-4.9, 0, -.61),
		Vector3(-6.35, 0, .20), Vector3(-6.15, 0, -1.8), Vector3(-2.62, 0, 3.4),
		Vector3(-2.45, 0, 4.5), Vector3(2.88, 0, -2.55), Vector3(3.35, 0, -4.21),
		Vector3(-7.46, 0, 2.45), Vector3(-5.85, 0, -5.1), Vector3(-6.24, 0, -4.3),
		Vector3(3.42, 0, 2.96), Vector3(5.5, 0, 4.1)]
	for at in flora_spots:
		var terrain := g.rock(self, at + Vector3(0, .035, 0), Vector3(.88, .06, .91), Color("#465850"))
		terrain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for blade in range(5):
			var angle := float(blade) * TAU / 5.0 + at.z
			var offset := Vector3(cos(angle), 0, sin(angle)) * (.08 + .075 * blade)
			var herb := g.box(self, at + offset + Vector3(0, .15, 0), Vector3(.095, .30 - .025 * blade, .064),
				Color("#70865e").darkened(blade * .06))
			herb.rotation = Vector3(-sin(angle) * .38, angle, cos(angle) * .38)
			herb.material_override = Art.foliage(Color("#70865e").darkened(blade * .06))
			herb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if blade % 2 == 0:
				var blossom := g.box(herb, Vector3(0, .115, 0), Vector3(.104, .048, .087),
					Color("#cf8a7f") if at.x > -4 else Color("#d6af72"))
				blossom.material_override = Art.foliage(Color("#dc847b") if at.x > -4 else Color("#e7bd72"), true)
				blossom.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var front := Vector3(-5.6, 0, -6.56)
	for side in [-1.0, 1.0]:
		g.box(self, front + Vector3(-.84 + side * .35, 1.17, .039), Vector3(.12, .57, .081), Color("#55464a"))
	g.box(self, front + Vector3(-.85, .87, .098), Vector3(.76, .09, .27), Color("#674553"))
	for x in [-1.20, -.97, -.73, -.51]:
		g.rock(self, front + Vector3(x, 1.04, .13), Vector3(.20, .17, .22), Color("#74896b"))

func add_fireflies() -> void:
	var emitter := GPUParticles3D.new()
	emitter.amount = 18
	emitter.lifetime = 3.4
	emitter.preprocess = 3.2
	emitter.position = GUIDE + Vector3(-.75, .62, -.56)
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(1.45, .12, 1.04)
	process.gravity = Vector3(0, .16, 0)
	process.initial_velocity_min = .09
	process.initial_velocity_max = .27
	process.scale_min = .48
	process.scale_max = 1.45
	emitter.process_material = process
	var spark := BoxMesh.new()
	spark.size = Vector3(.037, .037, .037)
	var pigment := StandardMaterial3D.new()
	pigment.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pigment.albedo_color = Color("#e8c48b")
	spark.material = pigment
	emitter.draw_pass_1 = spark
	add_child(emitter)

func batch_static_geometry() -> void:
	var bins: Dictionary = {}
	for child in get_children():
		var instance := child as MeshInstance3D
		if instance == null or instance.get_child_count() != 0 or instance.material_overlay != null:
			continue
		var material := instance.material_override as ShaderMaterial
		if material == null or material.shader != Art.CARVED or material.get_shader_parameter("scenery") != true:
			continue
		var chunk := Vector2i(floori(instance.position.x / 9.0), floori(instance.position.z / 9.0))
		var group := [chunk, instance.material_override, instance.cast_shadow]
		if not bins.has(group):
			bins[group] = []
		bins[group].append(instance)
	for group: Array in bins:
		var pieces: Array = bins[group]
		if pieces.size() < 3:
			continue
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for instance: MeshInstance3D in pieces:
			surface.append_from(instance.mesh, 0, instance.transform)
		var batch := MeshInstance3D.new()
		batch.mesh = surface.commit()
		batch.material_override = group[1]
		batch.cast_shadow = group[2]
		add_child(batch)
		for instance: MeshInstance3D in pieces:
			remove_child(instance)
			instance.queue_free()

func add_bell_pads() -> void:
	for i in range(Vigil.PADS.size()):
		var at := Vigil.PADS[i]
		var stand := Node3D.new()
		stand.position = at
		add_child(stand)
		vigil_nodes.append(stand)
		g.cylinder(stand, Vector3(0, .061, 0), .84, .11, Color("#3d3447"), 8)
		g.cylinder(stand, Vector3(0, .112, 0), .72, .041, Color("#ae8766"), 8)
		g.cylinder(stand, Vector3(0, .145, 0), .54, .042, Color("#706080"), 8)
		var plinth := Vector3(0, 0, -.92)
		for side in [-1.0, 1.0]:
			g.box(stand, plinth + Vector3(.27 * side, .55, 0), Vector3(.12, 1.05, .16), Color("#4a4655"))
		g.box(stand, plinth + Vector3(0, 1.04, 0), Vector3(.67, .14, .21), Color("#6d5a67"))
		var lamp := g.rock(stand, plinth + Vector3(0, .79, 0), Vector3(.39, .37, .38), Color("#9c7557"))
		vigil_lamps.append(lamp)
		Geo.marker(stand, plinth + Vector3(0, 1.43, 0), ["SINO OESTE", "SINO LESTE"][i], GOLD)
	show_vigil(0, 0)
	set_bells_visible(false)

func set_bells_visible(show: bool) -> void:
	for pad in vigil_nodes:
		pad.visible = show

func show_vigil(mask: int, amount: float) -> void:
	for index in range(vigil_lamps.size()):
		var active := (mask & (1 << index)) != 0
		var pigment := Color("#62d6b5") if amount >= 1.0 else Color("#ce99ed")
		vigil_lamps[index].material_override = Kit.material(pigment if active else Color("#a47853"), .7 if active else .1)

func add_forest_detail() -> void:
	var pockets: Array[Vector3] = [Vector3(-6.8, 0, 1.2), Vector3(-4.5, 0, 3.15),
		Vector3(2.15, 0, 2.96), Vector3(3.08, 0, -1.4), Vector3(-4.35, 0, -4.74),
		Vector3(6.1, 0, 2.1), Vector3(-6.7, 0, -3.3), Vector3(-5.94, 0, 5.96)]
	for at in pockets:
		g.family_override = "dirt"
		var stain := g.rock(self, at + Vector3(0, -.005, 0), Vector3(1.30, .046, .81), Color("#795d45"))
		stain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.family_override = "cliff"
		for index in range(3):
			var offset := Vector3(rng.randf_range(-.54, .54), .11, rng.randf_range(-.37, .37))
			g.rock(self, at + offset, Vector3(.22, .23, .31) * rng.randf_range(.60, 1.28), Color("#626479"))
		var stalk := g.cylinder(self, at + Vector3(.27, .13, .20), .045, .26, Color("#b3967e"), 5)
		stalk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.family_override = "petals"
		g.rock(self, at + Vector3(.27, .27, .20), Vector3(.29, .17, .29), Color("#b16655"))
		g.family_override = "leaves"
		for index in range(4):
			var spread := Vector3(rng.randf_range(-.67, .67), .025, rng.randf_range(-.58, .58))
			var fallen := g.box(self, at + spread, Vector3(.12, .018, .17), Color("#a47543"))
			fallen.rotation.y = rng.randf_range(0, PI)
			fallen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.family_override = "wood"
	for x in [-6.85, -6.41, -5.98, -5.55]:
		g.box(self, Vector3(x, .42, 2.44), Vector3(.13, .83, .15), Color("#876352"))
	g.box(self, Vector3(-6.20, .55, 2.44), Vector3(1.60, .12, .11), Color("#6c4a42"))
	g.family_override = ""

func update_biome(in_cistern: bool) -> void:
	if in_cistern == underground or valley_light == null:
		return
	underground = in_cistern
	valley_scenery.visible = not underground
	var env := valley_light.environment
	env.background_color = Color("#14162b") if underground else Color("#1c2335")
	env.ambient_light_color = Color("#728bbd") if underground else Color("#879abb")
	env.ambient_light_energy = .43 if underground else .52
	env.fog_light_color = Color("#293354") if underground else Color("#394860")
	key_light.light_color = Color("#a9b9ff") if underground else Color("#ffd1a2")
	key_light.light_energy = .81 if underground else .88


func add_field_surveys() -> void:
	var title := ["PARTILHA DA ÁGUA", "NOVA CARTA DO VALE"]
	for index in AcademyPlan.FIELD.size():
		var at: Vector3 = AcademyPlan.FIELD[index] - Vector3(.76, 0, .43)
		g.family_override = "wood"
		g.box(self, at + Vector3.UP * .43, Vector3(.12, .86, .12), Color("#715949"))
		g.box(self, at + Vector3.UP * .89, Vector3(.61, .13, .38), Color("#9c7858"))
		g.family_override = "paving"
		g.box(self, at + Vector3.UP * .97, Vector3(.46, .032, .28), GOLD)
		g.family_override = ""
		var label := Geo.marker(self, at + Vector3.UP * 1.30, title[index], IVORY)
		label.pixel_size = .0037
		label.visibility_range_end = 9.0

func _add_workshop() -> void:
	var at := Workshop.STATION
	g.family_override = "wood"
	g.box(self, at + Vector3(0, .61, 0), Vector3(1.56, .12, .63), Color("#875f4a"))
	for x: float in [-.61, .61]:
		g.box(self, at + Vector3(x, .28, 0), Vector3(.13, .56, .51), Color("#6b493c"))
	g.family_override = "metal"
	g.box(self, at + Vector3(.42, .77, .03), Vector3(.41,.20,.35), Color("#556c77"))
	g.box(self, at + Vector3(.46, .91, .03), Vector3(.50,.11,.30), Color("#91a7a8"))
	for index in 4:
		g.box(self, at + Vector3(-.59 + index * .17, .72, -.02), Vector3(.086,.10,.15), Color("#d9ad72"))
	g.family_override = ""
	var title := Geo.marker(self, at + Vector3.UP * 1.44, "CASA DOS OFÍCIOS", Color("#f7d399"))
	title.visibility_range_end = 6.5
