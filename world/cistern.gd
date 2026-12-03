extends Node3D

const Regions = preload("res://world/regions/catalog.tres")
const Build = preload("res://world/cities/mesh_builder.gd")
const Geo = preload("res://world/geometry.gd")
const Art = preload("res://art/surfaces.gd")
const Kit = preload("res://characters/voxel_kit.gd")
const MIRO := Vector3(-1.6, 0, -5.8)
const AYLA := Vector3(-7.25, 0, 6.5)
const PORTAL := Vector3(0, 0, -10.42)
const ENTRY := Vector3(46, 0.06, 9.0)
const EXIT := Vector3(46, 0, 10.60)
const CHEST := Vector3(46, 0, -11.0)
const BOSS := Vector3(46, 0, -7.9)
const LOCK := Vector3(46, 0, -3.45)
const SWITCHES: Array[Vector3] = [Vector3(41.6, 0, -.72), Vector3(50.4, 0, -.72)]
const GUARDS: Array[Vector3] = [Vector3(43.2, 0, 4.4), Vector3(48.8, 0, 2.9)]
const MARKS: Array[Vector3] = [Vector3(-7.65, 0, 3.87), Vector3(6.55, 0, 5.1), Vector3(1.20, 0, -6.75)]
const HERBS: Array[Vector3] = [Vector3(-5.8, 0, 4.87), Vector3(-7.25, 0, -1.6), Vector3(2.98, 0, 6.1), Vector3(8.48, 0, 4.8)]
const TITLES: Array[String] = ["Ponte oeste", "Colina leste", "Marco norte"]
const GOLD := Color("#ddb47a")
const WATER := Color("#579f9c")
const STONE := Color("#4f566c")
const INK := Color("#292f43")

var loot_nodes: Array[Node3D] = []
var marker_nodes: Array[Node3D] = []
var switches: Array[MeshInstance3D] = []
var gate_body: StaticBody3D
var shutter: Node3D
var treasure: Node3D
var portal: Node3D
var showing_phase: int = -1
var showing_switches: int = -1
var g := Geo.new()
var villagers: Array[Node3D] = []
var afternoon: float = 0.0
var cistern_scenery: Node3D
var village_scenery: Node3D

static func in_cistern(point: Vector3) -> bool:
	return Regions.region_at(point).id == "tide_cistern"

static func close_to(point: Vector3, target: Vector3, distance: float = 1.50) -> bool:
	return point.distance_squared_to(target) <= distance * distance

func build(draw: bool) -> void:
	Geo.obstacle(self, Vector3(46, -.38, 0), Vector3(16, .76, 24))
	for side in [-1.0, 1.0]:
		Geo.obstacle(self, Vector3(46 + side * 7.8, .8, 0), Vector3(.65, 1.6, 24.0))
		Geo.obstacle(self, Vector3(46, .8, side * 11.8), Vector3(16, 1.6, .55))
		Geo.obstacle(self, LOCK + Vector3(side * 4.70, .6, 0), Vector3(6.2, 1.2, .52))
		Geo.obstacle(self, Vector3(46 + side * 4.6, .60, -8.4), Vector3(.82, 1.2, .83))
	gate_body = Geo.obstacle(self, LOCK + Vector3(0, 1.02, 0), Vector3(3.1, 2.03, .49))
	if not draw:
		return
	g.scenery = true
	var collision_count := get_child_count()
	draw_village()
	village_scenery = collect_scenery("Vila", collision_count)
	var room_start := get_child_count()
	draw_rooms()
	decorate_cistern()
	cistern_scenery = collect_scenery("Cisterna", room_start)
	show_region(false)
	show_encounter(0, 0)

func collect_scenery(label: String, first: int) -> Node3D:
	var drawables := get_children().slice(first)
	var group := Node3D.new()
	group.name = label
	add_child(group)
	for part in drawables:
		part.reparent(group, false)
	return group

func show_region(in_cistern: bool) -> void:
	if cistern_scenery != null:
		cistern_scenery.visible = in_cistern
		village_scenery.visible = not in_cistern

func draw_village() -> void:
	person(MIRO, "MIRO · CARTÓGRAFO", Color("#597771"), 2.68)
	person(AYLA, "AYLA · HORTELÃ", Color("#946454"), 2.15)
	for i in range(MARKS.size()):
		var marker := Node3D.new()
		marker.position = MARKS[i]
		add_child(marker)
		marker_nodes.append(marker)
		g.cylinder(marker, Vector3(0, .07, 0), .43, .14, STONE)
		g.box(marker, Vector3(0, .32, 0), Vector3(.31, .61, .33), INK)
		var topper := g.box(marker, Vector3(0, .69, 0), Vector3(.23, .23, .23), GOLD)
		topper.rotation.z = PI / 4.0
		Geo.marker(marker, Vector3(0, .97, 0), TITLES[i], GOLD)
	for i in range(HERBS.size()):
		var patch := Node3D.new()
		patch.position = HERBS[i]
		add_child(patch)
		loot_nodes.append(patch)
		g.cylinder(patch, Vector3(0, .065, 0), .31, .13, Color("#654b49"))
		for leaf in range(4):
			var sprig := g.box(patch, Vector3(-.16 + leaf * .11, .26, .04), Vector3(.083, .29, .099), Color("#93b68b"))
			sprig.rotation.z = -.18 + leaf * .15
		luminous(patch, Vector3(0, .49, 0), Color("#a6dcc0"), .12)
	add_shelter(Vector3(-6.8, 0, 7.85), Color("#9d7164"))
	add_shelter(Vector3(9.9, 0, 6.0), Color("#667583"))
	portal = arch(PORTAL, "CISTERNA DAS MARÉS")
	portal.visible = false

func person(at: Vector3, text: String, pigment: Color, angle: float) -> void:
	var torso := Node3D.new()
	torso.position = at
	torso.rotation.y = angle
	add_child(torso)
	Kit.part(torso, &"Miro" if at == MIRO else &"Ayla", pigment)
	villagers.append(torso)
	Geo.marker(self, at + Vector3(0, 2.26, 0), text, GOLD)

func add_shelter(at: Vector3, tint: Color) -> void:
	g.box(self, at + Vector3(0, .48, 0), Vector3(2.7, .19, 1.71), Color("#655246"))
	for post in [-1.1, 1.1]:
		for z in [-.66, .66]:
			g.box(self, at + Vector3(post, .95, z), Vector3(.16, 1.9, .17), Color("#463a42"))
	for board in range(7):
		var roof := g.box(self, at + Vector3(-1.32 + board * .43, 1.84, 0),
			Vector3(.415, .16, 1.92), tint.lightened((board % 3) * .035))
		roof.rotation.x = -.14
	for pot in range(3):
		g.cylinder(self, at + Vector3(-.75 + pot * .75, .67, -.04), .20, .25, GOLD.darkened(.30), 7)

func arch(at: Vector3, text: String) -> Node3D:
	var root := Node3D.new()
	root.position = at
	add_child(root)
	for side in [-1.0, 1.0]:
		g.box(root, Vector3(.74 * side, .72, 0), Vector3(.34, 1.4, .37), STONE)
		luminous(root, Vector3(.74 * side, 1.46, 0), WATER, .16)
	g.box(root, Vector3(0, 1.66, 0), Vector3(1.90, .25, .43), STONE)
	Geo.marker(root, Vector3(0, 1.92, 0), text, GOLD)
	return root

func draw_rooms() -> void:
	g.family_override = "brick"
	g.box(self, Vector3(46, -.42, 0), Vector3(16, .79, 24), INK)
	for side in [-1.0, 1.0]:
		g.box(self, Vector3(46 + side * 7.8, .65, 0), Vector3(.74, 1.3, 24), STONE)
		g.box(self, Vector3(46, .65, 11.8 * side), Vector3(16, 1.3, .61), STONE)
		g.box(self, LOCK + Vector3(side * 4.7, .6, 0), Vector3(6.2, 1.2, .52), STONE)
		var channel_x: float = 46 + side * 5.7
		var channel := g.box(self, Vector3(channel_x, .023, 0), Vector3(1.2, .045, 22.7), WATER.darkened(.42))
		channel.material_override = Art.water(channel_x, .60, Color("#122b44"), Color("#446b8a"))
		channel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for z in [-9.4, -5.2, -.28, 4.6, 8.7]:
			var base := Vector3(46 + side * 6.21, 0, z)
			g.cylinder(self, base + Vector3(0, .55, 0), .36, 1.1, STONE)
			luminous(self, base + Vector3(0, 1.28, 0), Color("#b590ef"), .22)
	var tile := BoxMesh.new()
	tile.size = Vector3(.955, .03, .955)
	for row_pattern in range(2):
		var tiles := MultiMesh.new()
		tiles.transform_format = MultiMesh.TRANSFORM_3D
		tiles.mesh = tile
		tiles.instance_count = 144
		var index := 0
		for x in range(12):
			for z in range(24):
				if (x + z) % 2 == row_pattern:
					tiles.set_instance_transform(index, Transform3D(Basis.IDENTITY, Vector3(40.5 + x, .013, -11.5 + z)))
					index += 1
		var blend := MultiMeshInstance3D.new()
		blend.multimesh = tiles
		blend.material_override = Art.material(Color("#4f5c67").lightened(.077 * row_pattern), "paving" if row_pattern == 0 else "road", false, 0, .96, .98)
		blend.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(blend)
	shutter = Node3D.new()
	shutter.position = LOCK
	add_child(shutter)
	for column in range(7):
		g.box(shutter, Vector3(-1.41 + column * .47, 1.0, 0), Vector3(.34, 1.98, .45), GOLD.darkened(.24))
	for i in range(SWITCHES.size()):
		var point := SWITCHES[i]
		g.cylinder(self, point + Vector3(0, .16, 0), .53, .32, STONE, 7)
		switches.append(luminous(self, point + Vector3(0, .60, 0), WATER, .22))
		Geo.marker(self, point + Vector3(0, .99, 0), ["VÁLVULA OESTE", "VÁLVULA LESTE"][i], GOLD)
	arch(EXIT, "RETORNO AO VALE")
	treasure = Node3D.new()
	treasure.position = CHEST
	add_child(treasure)
	g.family_override = "wood"
	g.box(treasure, Vector3(0, .28, 0), Vector3(1.03, .56, .74), Color("#816151"))
	g.box(treasure, Vector3(0, .57, 0), Vector3(1.13, .25, .82), GOLD)
	luminous(treasure, Vector3(0, .83, 0), Color("#b590ef"), .21)
	Geo.marker(treasure, Vector3(0, 1.22, 0), "TESOURO DAS MARÉS", GOLD)
	g.family_override = ""

func luminous(parent: Node3D, at: Vector3, pigment: Color, size: float) -> MeshInstance3D:
	var shape := g.box(parent, at, Vector3.ONE * size, pigment)
	shape.rotation = Vector3(.34, PI / 4.0, .46)
	shape.material_override = Kit.material(pigment, .57)
	return shape

func show_encounter(phase: int, mask: int) -> void:
	if phase != showing_phase:
		showing_phase = phase
		gate_body.set_deferred("collision_layer", 1 if phase < 2 else 0)
		if shutter != null:
			shutter.visible = phase < 2
			treasure.visible = phase == 3
	if mask != showing_switches:
		showing_switches = mask
		for i in range(switches.size()):
			switches[i].material_override = Kit.material(GOLD if mask & (1 << i) else WATER, .58)

func show_profile(state: RefCounted, unlocked: bool) -> void:
	for i in range(loot_nodes.size()):
		loot_nodes[i].visible = (state.collected & (1 << i)) == 0
	for i in range(marker_nodes.size()):
		marker_nodes[i].visible = state.map_stage == i + 1
	if portal != null:
		portal.visible = unlocked

func decorate_cistern() -> void:
	var relief := Build.new()
	var brass := Color("#9a754c")
	var slate := Color("#546977")
	var bright := Color("#78c3b8")
	for sign: float in [-1, 1]:
		var wall_x := 46 + sign * 7.48
		for bay in range(8):
			var z := (bay - 3.5) * 2.92
			var at := Vector3(wall_x, 0, z)
			relief.bevel(at + Vector3(0, .23, 0), Vector3(.79, .49, .77), slate.darkened(.27), "brick")
			relief.drum(at + Vector3(0, .86, 0), Vector3(.61, 1.36, .57), slate, "brick", 8)
			relief.bevel(at + Vector3(0, 1.53, 0), Vector3(.74, .18, .72), slate.lightened(.27), "brick")
			for link in range(3):
				relief.bevel(at + Vector3(-sign * .46, 1.05 + link * .151, .46), Vector3(.108, .20, .10),
					brass.darkened(.15), "metal", Basis(Vector3.BACK, (-1.0 if link % 2 else 1.0) * .36))
			relief.bevel(at + Vector3(-sign * .46, .84, .46), Vector3(.19, .34, .25), Color("#2d776f"), "crystal",
				Basis(Vector3.BACK, sign * .32))
		for section in range(5):
			var seam := -10.20 + section * 4.32
			relief.box(Vector3(46 + sign * 4.97, .026, seam), Vector3(.21, .026, 3.43), slate.lightened(.21), "brick")
			relief.box(Vector3(46 + sign * 4.75, .039, seam), Vector3(.09, .012, 2.97), brass, "metal")
	for center: Vector3 in SWITCHES:
		relief.bevel(center + Vector3.UP * .18, Vector3(.96, .35, .96), slate, "brick")
		relief.drum(center + Vector3.UP * .43, Vector3(.86, .132, .86), brass, "metal", 8)
		for spoke in range(6):
			var direction := Basis(Vector3.UP, spoke * TAU / 6.0)
			relief.bevel(center + direction * Vector3(0, .53, .17), Vector3(.122, .032, .35), brass.lightened(.14), "metal", direction)
		relief.box(center + Vector3(0, .351, .445), Vector3(.42, .095, .020), bright, "crystal", Basis.IDENTITY, .17)
	relief.finish(self, 0, false)
	for side in [-1.0, 1.0]:
		for z in [-9.8, -6.2, -1.55, 3.96, 7.15]:
			var at := Vector3(46 + side * 6.57, 0, z)
			g.family_override = "cliff"
			g.rock(self, at + Vector3(0, .29, -.27), Vector3(.78, .65, .71), Color("#505875"))
			g.rock(self, at + Vector3(-.22 * side, .13, .31), Vector3(.57, .29, .49), Color("#44485f"))
			g.family_override = "ore"
			var mineral := g.rock(self, at + Vector3(0, .58, -.14), Vector3(.33, .60, .32), Color("#8c80ae"))
			mineral.rotation.z = .20 * side
			mineral.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			g.family_override = "brick"
			g.box(self, at + Vector3(.30 * side, .98, .82), Vector3(.42, 1.92, .53), Color("#596180"))
	for x in [44.45, 47.55]:
		for z in [-9.2, -7.9, -6.60]:
			g.family_override = "metal"
			var path_rim := g.box(self, Vector3(x, .043, z), Vector3(.16, .024, .93), Color("#ae885b"))
			path_rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.family_override = ""

func _process(delta: float) -> void:
	if villagers.is_empty() or not village_scenery.visible:
		return
	afternoon += delta
	for i in range(villagers.size()):
		var person_model := villagers[i]
		person_model.rotation.z = sin(afternoon * (1.5 + i * .3) + i * 2.0) * .030
		person_model.position.y = .012 + sin(afternoon * 1.2 + i * .7) * .013
