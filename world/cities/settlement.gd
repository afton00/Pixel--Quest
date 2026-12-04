extends Node3D

const Plan = preload("res://world/cities/city_plan.gd")
const Cart = preload("res://world/cities/cargo_cart.gd")
const Buildings = preload("res://world/cities/buildings.gd")
const Geometry = preload("res://world/cities/mesh_builder.gd")
const Geo = preload("res://world/geometry.gd")
const Art = preload("res://art/surfaces.gd")
const WARM := Color("#f1c482")
const WOOD := Color("#765640")
const BLOCK := .5

var plan: Plan
var exterior: Node3D
var navigation: NavigationRegion3D
var _drawing: bool
var _meshes := Geometry.new()
var _blocks: Array[Rect2] = []
var _rooms: Dictionary[int, Node3D] = {}
var _visible_room := -1
var _doors: Dictionary[int, Node3D] = {}
var _window_glow: StandardMaterial3D
var _street_lamps: Array[OmniLight3D] = []
var _signs: Array[Node3D] = []
var _chimneys: Array[Node3D] = []
var _torches: Array[MeshInstance3D] = []
var _ambient_time := 0.0
var _cart: Cart

func configure(source: Plan) -> void:
	plan = source
	position = source.center

func build(draw: bool) -> void:
	_drawing = draw
	exterior = Node3D.new()
	exterior.name = "RuasELotes"
	add_child(exterior)
	ground()
	for index in plan.lots.size():
		var building := Buildings.new(plan, index)
		var facade := building.outside(exterior, index, draw)
		if draw and plan.has_interior(index):
			_doors[index] = facade.get_node("Porta")
			_signs.append(facade.get_node("PlacaSuspensa"))
			var chimney := facade.get_node_or_null("FumacaDaOficina") as Node3D
			if chimney != null:
				_chimneys.append(chimney)
		var at := plan.lot_origin(index)
		var structure := plan.dimensions(index)
		if not plan.has_interior(index):
			at.z -= .28 * cos(plan.turn(index))
			structure = Vector3(2.15, 1.0, 1.65)
		_exclude(at, structure)
	civic_square()
	landscape()
	local_landmark()
	if draw:
		_build_window_lights()
		_cart = Cart.new()
		exterior.add_child(_cart)
		_cart.build(plan.trim, plan.id.hash())
	_meshes.finish(exterior)
	make_navigation()

func stream_at(positions: Array[Vector3]) -> void:
	var needed: Dictionary[int, bool] = {}
	for at in positions:
		var room := plan.room_at(at)
		if room >= 0:
			needed[room] = true
			if not _rooms.has(room):
				var building := Buildings.new(plan, room)
				_rooms[room] = building.inside(self, room, _drawing)
				_rooms[room].visible = room == _visible_room
	for room in _rooms.keys():
		if not needed.has(room):
			remove_child(_rooms[room])
			_rooms[room].queue_free()
			_rooms.erase(room)

func show_at(at: Vector3) -> void:
	var room := plan.room_at(at)
	if room == _visible_room:
		return
	_visible_room = room
	exterior.visible = room < 0
	for key in _rooms:
		_rooms[key].visible = key == room

func animate_at(at: Vector3, hour: float, profile: int, motion: bool, delta: float, epoch := -1.0) -> void:
	if not _drawing or not exterior.visible:
		return
	var night := 1.0 - smoothstep(-.21, .15, sin((hour - 6.0) / 24.0 * TAU))
	_window_glow.emission_energy_multiplier = night * 1.25
	_window_glow.albedo_color = Color("#ddab68").lerp(Color("#ffdb93"), night)
	for lamp: OmniLight3D in _street_lamps:
		var brightness := maxf(night, .60 if plan.style == "cave" else 0.0)
		lamp.visible = brightness > .08 and at.distance_squared_to(lamp.global_position) < 100.0
		lamp.light_energy = brightness * (.74 if profile > 0 else .38)
	_ambient_time += delta
	_cart.place(epoch if epoch >= 0.0 else _ambient_time, motion)
	_cart.visible = at.distance_squared_to(_cart.global_position) < 32.0 ** 2
	for index in _torches.size():
		var flame := _torches[index]
		flame.visible = night > .06 and at.distance_squared_to(flame.global_position) < 24.0 ** 2
		flame.scale.y = maxf(.06, night * (1.0 + .15 * sin(_ambient_time * 12.0 + index)) if motion else night)
	for index in _signs.size():
		var signboard := _signs[index]
		if at.distance_squared_to(signboard.global_position) < 19.0 ** 2 or not motion:
			signboard.rotation.x = .12 * sin(_ambient_time * 1.64 + index * 1.8) if motion else 0.0
	for chimney in _chimneys:
		chimney.visible = motion and at.distance_squared_to(chimney.global_position) < 24.0 ** 2
		if not chimney.visible:
			continue
		for index in chimney.get_child_count():
			var puff := chimney.get_child(index) as Node3D
			puff.visible = profile > 0 or index % 2 == 0
			var phase := fposmod(_ambient_time * .67 + index * .25, 1.0)
			puff.position = Vector3(phase * .45, phase * 1.62, -phase * .31)
			puff.scale = Vector3.ONE * (.65 + phase) * (1.0 - smoothstep(.72, 1.0, phase))
	var blend := 1.0 - exp(-10.0 * delta)
	for index: int in _doors:
		var opened := motion and plan.near_front(at, index)
		var hinge: Node3D = _doors[index]
		hinge.rotation.y = lerpf(hinge.rotation.y, -1.06 if opened else 0.0, blend)

func _build_window_lights() -> void:
	var panes: Array[Transform3D] = []
	for index: int in _doors:
		var size := plan.dimensions(index)
		var axis := Basis(Vector3.UP, plan.turn(index))
		for side: float in [-1.0, 1.0]:
			var offset := Vector3(side * size.x * .25 - .16, size.y * .49 + .18, size.z * .5 + .274)
			panes.append(Transform3D(axis, plan.lot_origin(index) + axis * offset))
			offset.x += .32
			panes.append(Transform3D(axis, plan.lot_origin(index) + axis * offset))
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	var pane := BoxMesh.new()
	pane.size = Vector3(.22, .25, .012)
	batch.mesh = pane
	batch.instance_count = panes.size()
	for index in panes.size():
		batch.set_instance_transform(index, panes[index])
	var windows := MultiMeshInstance3D.new()
	windows.name = "JanelasDoAnoitecer"
	windows.multimesh = batch
	windows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_window_glow = StandardMaterial3D.new()
	_window_glow.emission_enabled = true
	_window_glow.emission = Color("#ffc477")
	_window_glow.emission_energy_multiplier = 0.0
	windows.material_override = _window_glow
	exterior.add_child(windows)

func ground() -> void:
	var waterway := plan.style == "riverside"
	if waterway:
		_slab(0, -9, 50, 26)
		_slab(-12.99, 13, 24.02, 18)
		_slab(12.99, 13, 24.02, 18)
		canal()
	else:
		_slab(0, 0, 50, 44)
	for side: float in [-1.0, 1.0]:
		if waterway and side < 0:
			_wall(Vector3(-25, 1.0, -12.0), Vector3(.23, 2.0, 20.0))
			_wall(Vector3(-25, 1.0, 12.0), Vector3(.23, 2.0, 20.0))
		else:
			_wall(Vector3(side * 25.0, 1.0, 0), Vector3(.23, 2.0, 44))
	_wall(Vector3(0, 1.0, -22), Vector3(50, 2.0, .25))
	if plan.style in ["port", "island"]:
		waterfront()
	else:
		_wall(Vector3(0, 1.0, 22), Vector3(50, 2.0, .25))
	if not _drawing:
		return
	for z: float in [-20.55, -11.8, 0.0, 11.8, 20.55]:
		if waterway and z > 0.0:
			for side: float in [-1.0, 1.0]:
				paving(Vector3(side * 13.0, .024, z), Vector2(24, 1.85), z == 20.55)
		else:
			paving(Vector3(0, .025, z), Vector2(49.6, 3.1 if is_zero_approx(z) else 1.85), absf(z) > 18.0)
	for x: float in [-23.45, 0.0, 23.45]:
		if waterway and is_zero_approx(x):
			paving(Vector3(0, .027, -9), Vector2(2.92, 25.8), false)
			for side: float in [-1.0, 1.0]:
				paving(Vector3(1.84 * side, .025, 13), Vector2(1.50, 17.9), true)
		else:
			paving(Vector3(x, .027, 0), Vector2(2.85, 43.8), not is_zero_approx(x))
	for index in plan.lots.size():
		var at := plan.doorstep(index) - plan.center
		paving(Vector3(at.x, .032, at.z), Vector2(1.47, 1.60), true)
	for x: float in [-22.15, -11.7, 11.7, 22.15]:
		for z: float in [-19.25, -2.23, 2.23, 19.25]:
			lamp(Vector3(x, 0, z))

func _slab(x: float, z: float, width: float, length: float) -> void:
	var at := Vector3(x, -.49, z)
	var size := Vector3(width, .96, length)
	Geo.obstacle(exterior, at, size)
	if _drawing:
		var finish := "sand" if plan.style in ["ancient", "island", "trade"] else "moss"
		if plan.style in ["cave", "tech", "mountain"]:
			finish = "cliff"
		_meshes.box(at, size, plan.earth, finish)

func _wall(at: Vector3, size: Vector3) -> void:
	Geo.obstacle(exterior, at, size)
	_exclude(at, size)
	if _drawing:
		var rise := .29 if plan.style in ["port", "island"] else .49
		_meshes.box(Vector3(at.x, rise * .5, at.z), Vector3(size.x, rise, size.z), plan.stone.darkened(.18), "brick")
		_meshes.box(Vector3(at.x, rise + .02, at.z), Vector3(size.x + .084, .08, size.z + .084), plan.stone, "brick")

func paving(at: Vector3, size: Vector2, pale: bool) -> void:
	var tint := plan.stone.lerp(plan.earth, .30 if pale else .56)
	_meshes.box(at, Vector3(size.x, .043, size.y), tint, "paving" if pale else "road")
	var counter := roundi(maxf(size.x, size.y) / 1.16)
	var horizontal := size.x > size.y
	for i in counter:
		var shift := (i - (counter - 1) * .5) * 1.08
		var marker := at + (Vector3(shift, .025, 0) if horizontal else Vector3(0, .025, shift))
		var tile := Vector3(.49, .015, maxf(.55, size.y - .32)) if horizontal else Vector3(maxf(.55, size.x - .32), .015, .49)
		_meshes.box(marker, tile, tint.lightened(.06 if i % 2 == 0 else -.06), "paving")

func lamp(at: Vector3) -> void:
	_meshes.box(at + Vector3.UP * .15, Vector3(.39, .31, .40), plan.stone.darkened(.22), "brick")
	_meshes.box(at + Vector3.UP * .93, Vector3(.15, 1.65, .16), WOOD.darkened(.22), "wood")
	_meshes.box(at + Vector3.UP * 1.74, Vector3(.27, .23, .30), WARM, "crystal", Basis.IDENTITY, .6)
	_meshes.box(at + Vector3.UP * 1.91, Vector3(.40, .11, .40), plan.roof, "metal")

func civic_square() -> void:
	var board := Plan.DEPOT + Vector3(-.36, .78, 0)
	var fountain := Vector3(3.43, 0, -.45)
	var basin_size := Vector3(2.23, .65, 2.23)
	Geo.obstacle(exterior, fountain + Vector3.UP * .33, basin_size)
	_exclude(fountain, basin_size)
	Geo.obstacle(exterior, board, Vector3(.35, 1.57, 1.27))
	_exclude(board, Vector3(.35, 1.57, 1.27))
	if not _drawing:
		return
	paving(Vector3(-.75, .033, 0), Vector2(10.0, 6.0), false)
	_meshes.drum(fountain + Vector3.UP * .30, basin_size, plan.stone, "brick", 8)
	_meshes.drum(fountain + Vector3.UP * .64, Vector3(1.86, .041, 1.86), Color("#51aea5"), "crystal", 8)
	_meshes.drum(fountain + Vector3.UP * .81, Vector3(.44, .48, .44), plan.trim, "brick", 6)
	_meshes.box(fountain + Vector3.UP * 1.20, Vector3(.23, .32, .23), plan.trim, "crystal", Basis(Vector3.BACK, .6), .35)
	for offset: float in [-.55, .55]:
		_meshes.box(board + Vector3(0, -.13, offset), Vector3(.13, 1.32, .14), WOOD, "wood")
	_meshes.box(board + Vector3(0, .55, 0), Vector3(.18, .74, 1.53), plan.roof, "wood")
	_meshes.box(board + Vector3(.11, .53, 0), Vector3(.028, .53, 1.32), Color("#e6d3a4"), "linen")
	_meshes.box(board + Vector3(.13, .55, 0), Vector3(.025, .035, 1.10), plan.trim, "metal")
	_meshes.box(board + Vector3(0, 1.0, 0), Vector3(.39, .13, 1.69), plan.roof, "roof")
	var caption := Geo.marker(exterior, board + Vector3.UP * 1.34, "ESTAÇÃO CÍVICA", WARM)
	caption.visibility_range_end = 14.0
	for side: float in [-1.0, 1.0]:
		var bench := Vector3(side * 4.96, .25, -2.18)
		_meshes.box(bench, Vector3(1.53, .13, .41), WOOD, "wood")
		_meshes.box(bench + Vector3(0, .20, -.19), Vector3(1.53, .35, .10), WOOD, "wood")
		var at := Vector3(side * 5.06, 0, 2.18)
		lamp(at)
		var torch := Vector3(side * 5.6, 0, -2.18)
		_meshes.box(torch + Vector3.UP * .62, Vector3(.17, 1.24, .17), WOOD, "wood")
		_meshes.box(torch + Vector3.UP * 1.24, Vector3(.21, .20, .21), plan.roof, "metal")
		var flame := Geo.new().rock(exterior, torch + Vector3.UP * 1.46, Vector3(.18, .38, .18), WARM)
		flame.material_override = Art.material(WARM, "crystal", false, .84)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.hide()
		_torches.append(flame)
		var light := OmniLight3D.new()
		light.position = at + Vector3.UP * 1.78
		light.light_color = Color("#9ecced") if plan.style == "cave" else WARM
		light.light_energy = .37
		light.omni_range = 6.20
		light.omni_attenuation = 1.40
		exterior.add_child(light)
		_street_lamps.append(light)

func canal() -> void:
	_slab(0, 13, 2.0, 18) # Canal bed and bridge supports.
	for segment: Vector2 in [Vector2(4, 7.65), Vector2(9.75, 13.1), Vector2(15.23, 19.21), Vector2(21.41, 22)]:
		var length := segment.y - segment.x
		var z := (segment.x + segment.y) * .5
		for side: float in [-1.0, 1.0]:
			_wall(Vector3(side * 1.04, .90, z), Vector3(.15, 1.80, length))
		_exclude(Vector3(0, 0, z), Vector3(2, 0, length))
	if not _drawing:
		return
	water(Vector3(0, .043, 13), Vector3(1.95, .045, 18.0))
	for z: float in [8.7, 14.16, 20.31]:
		for board in 7:
			_meshes.box(Vector3(0, .095, z + (board - 3) * .30), Vector3(2.60, .145, .28), WOOD.lightened((board % 3) * .052), "wood")
		# Decks rise only above the visual water layer; movement remains level.
		for side: float in [-1.0, 1.0]:
			_meshes.box(Vector3(0, .49, z + side * 1.06), Vector3(2.77, .12, .13), WOOD, "wood")
			for x: float in [-1.23, 1.23]:
				_meshes.box(Vector3(x, .29, z + side * 1.06), Vector3(.14, .55, .14), WOOD, "wood")

func water(at: Vector3, size: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	var along_x := size.x > size.z
	var across := Vector2.DOWN if along_x else Vector2.RIGHT
	var center := Vector2(plan.center.x + at.x, plan.center.z + at.z).dot(across)
	var breadth := minf(size.x, size.z) * .5
	node.material_override = Art.water(center, breadth, Color("#294957"), Color("#577f84"), across)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	exterior.add_child(node)

func waterfront() -> void:
	for x: float in [-18.0, 18.0]:
		_wall(Vector3(x, 1, 22), Vector3(14.0, 2, .24))
	_wall(Vector3(0, 1, 22), Vector3(14.0, 2, .24))
	for x: float in [-9.0, 9.0]:
		Geo.obstacle(exterior, Vector3(x, -.18, 25.50), Vector3(3.40, .36, 7.12))
		for side: float in [-1.0, 1.0]:
			_wall(Vector3(x + 1.68 * side, .91, 25.5), Vector3(.15, 1.82, 7.10))
		_wall(Vector3(x, .91, 29), Vector3(3.23, 1.82, .16))
		if _drawing:
			for plank in 18:
				_meshes.box(Vector3(x, .035, 22.05 + plank * .39), Vector3(3.29, .14, .365),
					WOOD.lightened(plank % 3 * .06), "wood")
			for side: float in [-1.0, 1.0]:
				for z: float in [22.48, 25.33, 28.52]:
					lamp(Vector3(x + 1.56 * side, 0, z))
	if not _drawing:
		return
	water(Vector3(0, -.19, 26.7), Vector3(54, .065, 11.5))
	for x: float in [-13.1, 13.4]:
		_meshes.box(Vector3(x, -.03, 25.8), Vector3(1.44, .31, 4.48), WOOD, "wood")
		_meshes.box(Vector3(x, .20, 25.8), Vector3(1.51, .14, 4.05), plan.roof, "wood")
		_meshes.box(Vector3(x, 1.16, 25.9), Vector3(.12, 2.23, .12), WOOD, "wood")
		_meshes.box(Vector3(x, 1.60, 25.89), Vector3(.073, 1.40, 1.61), plan.trim, "linen")

func landscape() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(plan.id)
	for row in 7:
		for side: float in [-1.0, 1.0]:
			var x := (9 + row * 2.39) * side
			var at := Vector3(x, 0, (22.7 + rng.randf() * 1.1) * (1.0 if row % 3 == 0 else -1.0))
			if plan.style in ["port", "island"] and at.z > 0:
				continue
			if _drawing:
				if plan.style in ["cave", "mountain", "ancient", "trade"]:
					var rise := rng.randf_range(1.4, 3.9) * (1.8 if plan.style == "cave" else 1.0)
					_meshes.drum(at + Vector3.UP * rise * .33, Vector3(3.9, rise, 2.93), plan.earth.darkened(.16), "cliff", 5)
					_meshes.drum(at + Vector3.UP * rise * .74, Vector3(2.43, rise * .58, 2.20), plan.earth.lightened(.08), "cliff", 5)
					if plan.style == "cave":
						_meshes.box(at + Vector3.UP * rise * 1.16, Vector3(.44, 1.58, .39), plan.trim, "crystal", Basis(Vector3.BACK, .39), .45)
				else:
					tree(at, rng.randf_range(.73, 1.28))
	for side: float in [-1.0, 1.0]:
		for z: float in [-16.9, -6.0, 5.6, 16.8]:
			var x := side * 12.95
			if _drawing:
				garden(Vector3(x, 0, z))
			Geo.obstacle(exterior, Vector3(x, .15, z), Vector3(1.45, .34, 2.06))
			_exclude(Vector3(x, 0, z), Vector3(1.45, 0, 2.06))
	if _drawing:
		var header := Geo.marker(exterior, Vector3(0, 2.25, -20.95), plan.title, WARM)
		header.pixel_size = .0057
		header.visibility_range_end = 30.0

func local_landmark() -> void:
	if plan.style in ["port", "island"]:
		return
	var at := Vector3(-3.75, 0, -6.76)
	if plan.style == "riverside":
		at = Vector3(3.86, 0, 9.77)
	var footprint := Vector3(1.45, .70, 1.65)
	Geo.obstacle(exterior, at + Vector3.UP * .35, footprint)
	_exclude(at, footprint)
	if not _drawing:
		return
	_meshes.box(at + Vector3.UP * .12, Vector3(1.52, .24, 1.74), plan.stone.darkened(.21), "brick")
	match plan.style:
		"riverside":
			_meshes.box(at + Vector3.UP * .62, Vector3(.19, 1.14, .20), WOOD, "wood")
			_meshes.drum(at + Vector3.UP * 1.30, Vector3(1.16, .21, 1.16), WOOD, "wood", 8, Basis(Vector3.RIGHT, PI * .5))
			_meshes.drum(at + Vector3(0, 1.30, .13), Vector3(.73, .065, .73), plan.roof, "linen", 8, Basis(Vector3.RIGHT, PI * .5))
			_meshes.drum(at + Vector3(0, 1.30, .18), Vector3(.28, .065, .28), WARM, "linen", 8, Basis(Vector3.RIGHT, PI * .5))
			var signpost := Geo.marker(exterior, at + Vector3.UP * 1.98, "PÁTIO DO SINO", WARM)
			signpost.visibility_range_end = 10
		"cave", "magic":
			for shard in 5:
				var basis := Basis(Vector3.BACK, -.52 + shard * .26)
				var x := -.53 + shard * .26
				var height := 1.28 + .72 * sin(shard * PI / 4.0)
				_meshes.box(at + Vector3(x, height * .56, (shard % 2) * .33), Vector3(.28, height, .31),
					plan.trim.lightened(shard * .058), "crystal", basis, .60)
		"capital", "academic":
			_meshes.drum(at + Vector3.UP * .45, Vector3(1.32, .45, 1.32), plan.stone, "brick", 8)
			_meshes.drum(at + Vector3.UP * .69, Vector3(1.16, .058, 1.16), plan.trim, "metal", 8)
			_meshes.box(at + Vector3.UP * .98, Vector3(.081, .69, .097), WOOD.darkened(.19), "metal", Basis(Vector3.RIGHT, -.34))
			for stripe in 4:
				var axis := Basis(Vector3.UP, stripe * TAU / 4)
				_meshes.box(at + Vector3.UP * .73 + axis.z * .40, Vector3(.09, .045, .27), plan.roof, "metal", axis)
		"trade", "tech":
			_meshes.box(at + Vector3.UP * .79, Vector3(.19, 1.19, .19), plan.roof, "metal")
			_meshes.box(at + Vector3.UP * 1.29, Vector3(1.33, .11, .12), plan.trim, "metal")
			for side: float in [-1.0, 1.0]:
				_meshes.box(at + Vector3(side * .57, 1.02, 0), Vector3(.08, .55, .10), WOOD, "metal")
				_meshes.drum(at + Vector3(side * .57, .75, 0), Vector3(.45, .12, .41), plan.trim, "metal", 6)
		"farm", "forest":
			_meshes.box(at + Vector3.UP * .51, Vector3(1.23, .67, 1.54), WOOD, "wood")
			_meshes.box(at + Vector3.UP * .85, Vector3(1.39, .13, 1.64), plan.green, "wood")
			for plant in 4:
				_meshes.box(at + Vector3(-.40 + .26 * plant, .96, .31), Vector3(.13, .24, .16), WARM, "petals")
		_:
			for tier in 4:
				_meshes.box(at + Vector3.UP * (.35 + tier * .31), Vector3(1.26 - tier * .18, .31, 1.41 - tier * .19),
					plan.stone.lightened(tier * .07), "brick")

func tree(at: Vector3, scale: float) -> void:
	_meshes.drum(at + Vector3.UP * scale, Vector3(.51, 2 * scale, .47), WOOD, "bark", 6)
	for leaf in 5:
		var part := Vector3(cos(leaf * TAU / 5) * .63, 2.10 + .16 * leaf, sin(leaf * TAU / 5) * .65)
		_meshes.canopy(at + part * scale, Vector3(2.09, .83, 1.83) * scale, plan.green.lightened(leaf * .029))
	_meshes.canopy(at + Vector3.UP * 3.10 * scale, Vector3(1.26, .72, 1.45) * scale, plan.green.lightened(.19))

func garden(at: Vector3) -> void:
	_meshes.box(at + Vector3.UP * .14, Vector3(1.50, .29, 2.10), WOOD, "wood")
	_meshes.box(at + Vector3.UP * .28, Vector3(1.20, .052, 1.81), plan.earth.darkened(.29), "dirt")
	for row in 4:
		for col in 3:
			var plant := at + Vector3((col - 1) * .34, .43, (row - 1.5) * .41)
			_meshes.box(plant, Vector3(.16, .29, .22), plan.green.lightened(row * .034), "leaves")
			_meshes.box(plant + Vector3.UP * .16, Vector3(.11, .11, .12), WARM if col % 2 == 0 else plan.trim, "petals")

func _exclude(at: Vector3, size: Vector3) -> void:
	var extent := Vector2(size.x, size.z)
	_blocks.append(Rect2(Vector2(at.x, at.z) - extent * .5, extent).grow(.31))

func make_navigation() -> void:
	var mesh := NavigationMesh.new()
	var vertices := PackedVector3Array()
	var cols := int(Plan.HALF_WIDTH * 2 / BLOCK)
	var rows := int((51.0 if plan.style in ["port", "island"] else 44.0) / BLOCK)
	for z in rows + 1:
		for x in cols + 1:
			vertices.append(Vector3(x * BLOCK - Plan.HALF_WIDTH, .04, z * BLOCK - Plan.HALF_DEPTH))
	mesh.vertices = vertices
	for z in rows:
		for x in cols:
			var point := Vector2(x * BLOCK - Plan.HALF_WIDTH, z * BLOCK - Plan.HALF_DEPTH)
			if point.y >= 22.0 and minf(absf(point.x - 9), absf(point.x + 9)) > 1.21:
				continue
			var cell := Rect2(point, Vector2.ONE * BLOCK)
			var passable := true
			for rect in _blocks:
				if rect.intersects(cell):
					passable = false
					break
			if passable:
				var v := z * (cols + 1) + x
				mesh.add_polygon(PackedInt32Array([v, v + cols + 1, v + cols + 2, v + 1]))
	navigation = NavigationRegion3D.new()
	navigation.name = "MalhaDeRuas"
	navigation.use_edge_connections = false
	navigation.navigation_mesh = mesh
	add_child(navigation)
