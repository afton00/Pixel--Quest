extends Node3D

const Art = preload("res://art/surfaces.gd")
const Geo = preload("res://world/geometry.gd")

const ROAD := [Vector2(0, 12.55), Vector2(0, 16), Vector2(1.6, 18.9), Vector2(1.65, 23.15),
	Vector2(0, 27.4), Vector2(0, 36.02)]
const OVERLOOK := [Vector2(.85, 17.6), Vector2(-3.6, 19), Vector2(-6.6, 21.8), Vector2(-7.25, 24.3),
	Vector2(-5.4, 27.05), Vector2(-2.8, 28.1), Vector2(0, 28.0)]
const GROVE := [Vector2(-5.33, 15.6), Vector2(5.65, 17.25), Vector2(-5.91, 17.6), Vector2(6.28, 21.85),
	Vector2(8.45, 24.27), Vector2(5.14, 27.22), Vector2(-5.47, 31.52), Vector2(6.39, 32.76)]
const OUTER_GROVE := [Vector2(-14.1, 17.6), Vector2(-16.3, 22.1), Vector2(-13.7, 26.7), Vector2(-15.8, 29.1),
	Vector2(-13.6, 34.5), Vector2(14.2, 19.3), Vector2(15.5, 23.2), Vector2(13.7, 30.2), Vector2(15.6, 34.2)]
const STONE := Color("#667c74")
const STONE_CUT := Color("#929582")
const GOLD := Color("#f5c47d")
const MINT := Color("#91e1b5")
const OAK := Color("#745b49")
const WIDTH: float = 12.0

var g := Geo.new()
var rng := RandomNumberGenerator.new()

func build(draw: bool) -> void:
	add_collisions()
	if not draw:
		return
	g.scenery = true
	rng.seed = 222408
	add_slope()
	add_paths()
	add_cairns()
	add_outlook()
	add_waystone()
	add_ground_cover()

func add_collisions() -> void:
	Geo.obstacle(self, Vector3(0, -.4, 24.99), Vector3(2.0 * WIDTH, .8, 22.04))
	for side: float in [-1.0, 1.0]:
		Geo.obstacle(self, Vector3(side * WIDTH, 1.45, 24.85), Vector3(1.2, 3.0, 22.0))
		# Leave a four-meter seam for the walking connection at z=36.
		Geo.obstacle(self, Vector3(side * 7.15, 1.3, 35.80), Vector3(10.30, 2.8, .4))
		Geo.obstacle(self, Vector3(side * 2.32, 1.0, 14.18), Vector3(.55, 2.0, .55))
	Geo.obstacle(self, Vector3(-8.68, .53, 20.35), Vector3(.19, 1.06, 12.50))
	Geo.obstacle(self, Vector3(1.74, .77, 27.88), Vector3(.64, 1.54, .52))
	for point: Vector2 in GROVE:
		Geo.obstacle(self, Vector3(point.x, .65, point.y), Vector3(.32, 1.3, .32))

func add_slope() -> void:
	var terrain_material := Art.ground()
	var surroundings := g.box(self, Vector3(0, -.43, 24.98), Vector3(46.0, .726, 22.04), STONE)
	surroundings.material_override = terrain_material
	surroundings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var grass := g.box(self, Vector3(0, -.36, 24.98), Vector3(23.8, .726, 22.04), STONE)
	grass.material_override = terrain_material
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var water := g.box(self, Vector3(-10.26, .015, 26.40), Vector3(3.24, .045, 3.85), STONE)
	water.material_override = Art.water(-10.26, 1.62, Color("#153241"), Color("#4c9286"))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.family_override = "cliff"
	for side: float in [-1.0, 1.0]:
		for index in range(14):
			var z := 14.20 + index * 1.68
			var x := (WIDTH - .24 - rng.randf_range(0, .80)) * side
			var height := rng.randf_range(1.50, 3.15) if side > 0.0 else rng.randf_range(.62, 2.0)
			rock(Vector3(x, height * .38, z), Vector3(rng.randf_range(2.0, 3.4), height, 2.65))
		for index in range(6):
			var x := side * (3.05 + index * 1.59)
			var height := rng.randf_range(1.5, 3.4)
			rock(Vector3(x, height * .34, 35.52), Vector3(rng.randf_range(1.80, 2.42), height, 2.30))
		for index in range(4):
			var x := (3.24 + index * 1.84) * side
			rock(Vector3(x, .52, 14.1), Vector3(1.59, rng.randf_range(.75, 1.75), 1.11))
	for z: float in [26.75, 27.27, 27.78, 28.28]:
		rock(Vector3(-9.26 + rng.randf_range(-.3, .3), .17, z), Vector3(.93, rng.randf_range(.34, .70), .87))
	g.family_override = ""

func rock(at: Vector3, size: Vector3) -> void:
	var shades := [Color("#516c61"), Color("#607467"), Color("#6e7667")]
	var boulder := g.rock(self, at, size, shades[rng.randi_range(0, shades.size() - 1)])
	boulder.rotation.y = rng.randf_range(0.0, PI)

func add_paths() -> void:
	var stone := BoxMesh.new()
	stone.size = Vector3(.57, .035, .55)
	var gravel := BoxMesh.new()
	gravel.size = Vector3(.37, .021, .39)
	var sets: Array[Array] = [[], [], [], []]
	for row in range(40):
		var z := 12.78 + row * .59
		for col in range(-19, 10):
			var x := col * .60 + .16 * (row % 2)
			var point := Vector2(x, z)
			var road_dist := distance_to_path(point, ROAD)
			var variation := rng.randf()
			if road_dist < 1.38 or (road_dist < 1.55 and variation < .39):
				sets[rng.randi_range(0, 2)].append(Transform3D(Basis(Vector3.UP, rng.randf_range(-.09, .09)), Vector3(x, .034, z)))
			elif distance_to_path(point, OVERLOOK) < .64 + .20 * variation:
				sets[3].append(Transform3D(Basis(Vector3.UP, rng.randf_range(-.38, .38)), Vector3(x, .023, z)))
	var paving_colors: Array[Color] = [Color("#777978"), Color("#706e72"), Color("#89817f"), Color("#8c7657")]
	for index in paving_colors.size():
		var primary := index < 3
		var material := Art.material(paving_colors[index], "road" if primary else "dirt", true, 0, .92, .95)
		place_batch(stone if primary else gravel, material, sets[index], 35.0)

func distance_to_path(point: Vector2, path: Array) -> float:
	var distance: float = INF
	for index in range(1, path.size()):
		var closest := Geometry2D.get_closest_point_to_segment(point, path[index - 1], path[index])
		distance = minf(distance, point.distance_to(closest))
	return distance

func place_batch(mesh: Mesh, material: Material, transforms: Array, range_limit: float) -> void:
	if transforms.is_empty():
		return
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for index in transforms.size():
		multi.set_instance_transform(index, transforms[index])
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = multi
	batch.material_override = material
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.visibility_range_end = range_limit
	batch.visibility_range_end_margin = 4.0
	add_child(batch)

func add_cairns() -> void:
	var entry := Vector3(0, 0, 14.18)
	g.family_override = "brick"
	for side: float in [-1.0, 1.0]:
		var at := entry + Vector3(side * 2.32, 0, 0)
		g.box(self, at + Vector3(0, .11, 0), Vector3(.85, .22, .74), STONE_CUT)
		for tier in range(5):
			g.box(self, at + Vector3(0, .42 + tier * .36, 0), Vector3(.60, .34, .65), STONE.lightened(tier * .034))
		g.box(self, at + Vector3(0, 2.22, 0), Vector3(.82, .25, .76), STONE_CUT)
		g.box(self, at + Vector3(0, 2.41, 0), Vector3(.56, .13, .52), STONE)
		for z: float in [16.95, 31.2, 34.52]:
			var post := Vector3(side * 1.66, 0, z)
			g.box(self, post + Vector3(0, .13, 0), Vector3(.29, .26, .29), STONE)
			g.box(self, post + Vector3(0, .3, 0), Vector3(.21, .08, .21), STONE_CUT)
			var lantern := g.box(self, post + Vector3(0, .40, 0), Vector3(.14, .13, .15), GOLD)
			lantern.material_override = Art.material(GOLD, "crystal", false, .28)
			g.box(self, post + Vector3(0, .5, 0), Vector3(.23, .07, .24), OAK)
	g.family_override = ""
	Geo.marker(self, entry + Vector3(0, 2.66, 0), "CAMINHO DOS MARCOS", GOLD)
	Geo.marker(self, Vector3(0, 1.7, 35.0), "FLORESTA PRIMORDIAL", MINT)

func add_outlook() -> void:
	g.family_override = "wood"
	for index in range(11):
		var z := 14.36 + 1.19 * index
		g.box(self, Vector3(-8.68, .43, z), Vector3(.16, .86, .16), OAK)
		g.box(self, Vector3(-8.64, .64, z + .50), Vector3(.105, .10, 1.16), OAK.darkened(.13))
		g.box(self, Vector3(-8.68, .84, z), Vector3(.22, .08, .22), OAK.lightened(.18))
	for index in range(9):
		var x := -8.46 + index * .28
		var plank := g.box(self, Vector3(x, .028, 24.33), Vector3(.267, .05, 2.0), OAK.lightened((index % 3) * .075))
		plank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 1.0]:
		g.box(self, Vector3(-7.68, .185, 24.42 + .70 * side), Vector3(.35, .32, .13), OAK.darkened(.22))
	g.box(self, Vector3(-7.68, .35, 24.42), Vector3(.42, .08, 1.65), OAK.lightened(.12))
	g.family_override = ""
	Geo.marker(self, Vector3(-7.4, 1.38, 24.4), "MIRANTE DO CANAL", MINT)

func add_waystone() -> void:
	var at := Vector3(0, 0, 28)
	g.family_override = "paving"
	g.cylinder(self, at + Vector3(0, .042, 0), .96, .046, STONE, 12)
	g.cylinder(self, at + Vector3(0, .066, 0), .83, .014, STONE_CUT, 12)
	g.cylinder(self, at + Vector3(0, .076, 0), .69, .014, Color("#454a54"), 12)
	var marker := Vector3(1.74, 0, 27.88)
	g.family_override = "brick"
	g.box(self, marker + Vector3(0, .107, 0), Vector3(.91, .214, .72), STONE_CUT)
	g.box(self, marker + Vector3(0, .73, 0), Vector3(.61, 1.16, .51), STONE)
	g.box(self, marker + Vector3(0, 1.38, 0), Vector3(.79, .18, .65), STONE_CUT)
	var crystal := g.rock(self, marker + Vector3(0, 1.68, 0), Vector3(.57, .46, .57), MINT)
	crystal.material_override = Art.material(MINT, "crystal", true, .43, .80, 1.17)
	var inset := g.box(self, marker + Vector3(-.313, .91, 0), Vector3(.022, .38, .23), MINT)
	inset.material_override = crystal.material_override
	g.family_override = ""
	Geo.marker(self, marker + Vector3(0, 1.98, 0), "MARCO DE VIAGEM DO VALE", GOLD)

func add_ground_cover() -> void:
	var tuft := BoxMesh.new()
	tuft.size = Vector3(.075, .27, .08)
	var petal := BoxMesh.new()
	petal.size = Vector3(.12, .053, .13)
	for strip in range(3):
		var cover: Array[Transform3D] = []
		var petals: Array[Transform3D] = []
		for index in range(160):
			var point := Vector2(rng.randf_range(-8.30, WIDTH - .84), rng.randf_range(14.68, 21.45) + strip * 6.72)
			if distance_to_path(point, ROAD) < 1.81 or distance_to_path(point, OVERLOOK) < .90:
				continue
			var basis := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.BACK, rng.randf_range(-.46, .46))
			basis = basis.scaled(Vector3(1, rng.randf_range(.46, 1.24), 1))
			cover.append(Transform3D(basis, Vector3(point.x, .107, point.y)))
			if index % 5 == 0:
				petals.append(Transform3D(Basis(Vector3.UP, index), Vector3(point.x + .025, .24, point.y)))
		place_batch(tuft, Art.foliage(Color("#688b58").darkened(strip * .045)), cover, 25.0)
		place_batch(petal, Art.foliage(Color("#dcaa68").lerp(Color("#c58184"), strip * .30), true), petals, 20.0)
	for point: Vector2 in GROVE:
		add_tree(Vector3(point.x, 0, point.y))
	for point: Vector2 in OUTER_GROVE:
		add_tree(Vector3(point.x, -.07, point.y))

func add_tree(at: Vector3) -> void:
	var height := rng.randf_range(1.75, 2.45)
	g.family_override = "bark"
	g.cylinder(self, at + Vector3(0, height * .48, 0), .19, height, OAK, 5)
	for side: float in [-1.0, 1.0]:
		var branch := g.box(self, at + Vector3(side * .235, height * .82, .03), Vector3(.17, .80, .16), OAK)
		branch.rotation.z = -side * .64
	for row in range(5):
		var angle: float = row * TAU / 5.0 + at.x
		var green := Color("#576e4c").lightened(row * .035)
		var crown := g.rock(self, at + Vector3(cos(angle) * .61, height + row * .063, sin(angle) * .61), Vector3(1.47, .88, 1.43), green)
		crown.material_override = Art.foliage(green)
		crown.rotation.y = angle
	var top := g.rock(self, at + Vector3(0, height + .51, 0), Vector3(1.50, .98, 1.50), STONE)
	top.material_override = Art.foliage(Color("#728455"))
	g.family_override = ""
