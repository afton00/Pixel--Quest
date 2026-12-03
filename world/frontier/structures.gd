extends RefCounted

const Geo = preload("res://world/geometry.gd")
const Layout = preload("res://world/frontier/layout.gd")
const WaterShader = preload("res://world/forest/primordial_water.gdshader")
const Ripple = preload("res://world/forest/primordial_dapple.png")
const WOOD := Color("#765041")
const DARK_WOOD := Color("#44383b")
const BRONZE := Color("#d29a56")
const LIGHT := Color("#ffd487")

var layout: Layout
var draw: bool
var geometry := Geo.new()
var wheels: Array[Node3D] = []

func _init(terrain: Layout, render: bool) -> void:
	layout = terrain
	draw = render
	geometry.scenery = true

func place(host: Node3D, info: Dictionary, chunk_origin: Vector2) -> void:
	var point: Vector2 = info.at
	var site := Node3D.new()
	var local := point - chunk_origin
	site.position = Vector3(local.x, layout.elevation(point), local.y)
	site.rotation.y = float(info.get("turn", 0.0))
	host.add_child(site)
	var stone := layout.rock_color
	match String(info.kind):
		"cottage": cottage(site, stone, false)
		"marsh_hut": cottage(site, WOOD, true)
		"mill": mill(site)
		"bridge": bridge(site, point)
		"dock": dock(site)
		"orchard": orchard(site)
		"gateway": arch(site, stone, true)
		"ruin": ruin(site, stone)
		"grotto": grotto(site, stone)
		"lookout": lookout(site, stone)
		"strata": strata(site, stone)
		"shelter": shelter(site)
	var label := String(info.get("label", ""))
	if draw and not label.is_empty():
		Geo.marker(site, Vector3(0, 3.65, 0), label, LIGHT)

func station(host: Node3D, index: int, chunk_origin: Vector2) -> void:
	var point := layout.stations[index]
	var local := point - chunk_origin
	var site := Node3D.new()
	site.position = Vector3(local.x, layout.elevation(point), local.y)
	host.add_child(site)
	if not draw:
		return
	match index:
		0:
			box(site, Vector3(.72, .09, 0), Vector3(.82, .18, .82), layout.rock_color)
			surveyor(site)
		1:
			box(site, Vector3(.86, .45, 0), Vector3(.14, .9, .16), BRONZE)
			var top := box(site, Vector3(.86, .91, 0), Vector3(.36, .18, .26), LIGHT)
			top.rotation.y = PI * .25
			for line in 4:
				box(site, Vector3(.86, .31 + line * .12, -.1), Vector3(.19, .025, .05), DARK_WOOD)
		2:
			box(site, Vector3(.64, .25, 0), Vector3(.72, .48, .52), DARK_WOOD)
			box(site, Vector3(.64, .48, 0), Vector3(.76, .19, .52), WOOD)
			for side: float in [.42, .86]:
				box(site, Vector3(side, .37, 0), Vector3(.055, .55, .54), BRONZE)
	Geo.marker(site, Vector3(.46, 1.85, 0), layout.station_names[index], Color("#e1e9bc"))

func cottage(host: Node3D, wall: Color, stilts: bool) -> void:
	var floor_height := .80 if stilts else .10
	solid(host, Vector3(0, floor_height + 1.0, 1.48), Vector3(4.5, 2.0, .26), wall)
	for side: float in [-1.0, 1.0]:
		solid(host, Vector3(side * 2.15, 1.0 + floor_height, 0), Vector3(.25, 2.0, 3.03), wall)
		solid(host, Vector3(side * 1.35, 1.0 + floor_height, -1.48), Vector3(1.64, 2.0, .25), wall)
		if draw:
			box(host, Vector3(side * 1.24, 1.30 + floor_height, -1.63), Vector3(.56, .56, .14), DARK_WOOD)
			box(host, Vector3(side * 1.24, 1.30 + floor_height, -1.72), Vector3(.37, .35, .05), LIGHT.darkened(.18))
			for z: float in [-1.74, 1.62]:
				box(host, Vector3(side * 2.18, 1.10, z), Vector3(.24, 2.25, .23), DARK_WOOD)
	if stilts:
		var access := Geo.obstacle(host, Vector3(0, .38, -2.68), Vector3(1.24, .13, 2.62))
		access.rotation.x = -.29
		if draw:
			var ramp := box(host, access.position, Vector3(1.32, .13, 2.62), WOOD)
			ramp.rotation.x = access.rotation.x
			for side_x: float in [-1.98, 1.98]:
				for side_z: float in [-1.34, 1.34]:
					box(host, Vector3(side_x, -.18, side_z), Vector3(.26, 1.93, .25), DARK_WOOD)
			box(host, Vector3(0, .28, 1.34), Vector3(4.18, .13, .18), WOOD)
	var floor_at := Vector3(0, floor_height - .10, 0)
	solid(host, floor_at, Vector3(4.42, .22, 3.25), WOOD)
	solid(host, Vector3(0, 2.07 + floor_height, 0), Vector3(4.48, .24, 3.14), wall)
	if not draw:
		return
	var tile := Color("#6e6c5a") if stilts else Color("#81514c").lerp(layout.rock_color, .35)
	geometry.family_override = "roof"
	for side: float in [-1.0, 1.0]:
		var roof := box(host, Vector3(0, 2.43 + floor_height, side * .89), Vector3(5.05, .20, 2.1), tile)
		roof.rotation.x = side * -.43
		box(host, Vector3(0, 2.23 + floor_height, side * 1.60), Vector3(4.86, .21, .21), DARK_WOOD)
	geometry.family_override = ""
	box(host, Vector3(0, 2.19 + floor_height, -1.61), Vector3(1.58, .36, .18), DARK_WOOD)
	box(host, Vector3(1.17, 3.13 + floor_height, .53), Vector3(.42, .83, .46), wall)
	box(host, Vector3(1.17, 3.55 + floor_height, .53), Vector3(.53, .15, .58), wall.darkened(.21))
	add_lantern(host, Vector3(.87, 1.68 + floor_height, -1.87))

func mill(host: Node3D) -> void:
	cottage(host, layout.rock_color, false)
	if not draw:
		return
	var pivot := Node3D.new()
	pivot.position = Vector3(3.30, .91, 0)
	host.add_child(pivot)
	wheels.append(pivot)
	for segment in 12:
		var angle := float(segment) * TAU / 12.0
		var at := Vector3(0, cos(angle), sin(angle))
		var paddle := box(pivot, at * 1.49, Vector3(.73, .13, .70), WOOD)
		paddle.rotation.x = angle
		var spoke := box(pivot, at * .66, Vector3(.13, 1.43, .13), DARK_WOOD)
		spoke.rotation.x = angle
	var axle := geometry.cylinder(host, pivot.position, .24, 1.9, BRONZE, 8)
	axle.rotation.z = PI * .5
	var waterfall := box(host, Vector3(3.42, .42, -1.32), Vector3(.78, 1.09, .059), layout.water_color)
	var flowing := ShaderMaterial.new()
	flowing.shader = WaterShader
	flowing.set_shader_parameter("ripples", Ripple)
	flowing.set_shader_parameter("vertical", true)
	flowing.set_shader_parameter("spring", layout.water_color.darkened(.25))
	flowing.set_shader_parameter("glint", layout.water_color.lightened(.37))
	waterfall.material_override = flowing
	waterfall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func bridge(host: Node3D, at: Vector2) -> void:
	var flagged := layout.biome == Layout.Biome.CANYON
	var deck_y := -.14
	if not flagged and layout.shore(at) < 2.0:
		deck_y = maxf(.12, layout.waterline - host.position.y) - .12
	var hint := layout.rock_color if flagged else WOOD
	solid(host, Vector3(0, deck_y, 0), Vector3(10.6, .19, 2.3), hint)
	if not draw:
		return
	for x in range(-5, 6):
		box(host, Vector3(x, deck_y + .125, 0), Vector3(.95, .056, 2.25), hint.lightened(.034 * posmod(x, 3)))
	for side in [-1.08, 1.08]:
		box(host, Vector3(0, deck_y + .83, side), Vector3(10.5, .14, .13), hint.darkened(.19))
		for post in range(-5, 6, 2):
			box(host, Vector3(post, deck_y + .46, side), Vector3(.19, .89, .19), hint.darkened(.19))

func dock(host: Node3D) -> void:
	solid(host, Vector3(0, -.03, 0), Vector3(2.64, .16, 5.0), WOOD)
	if draw:
		for side: float in [-1.18, 1.18]:
			for z: float in [-2.3, -.2, 2.3]:
				box(host, Vector3(side, .05, z), Vector3(.22, 1.48, .22), DARK_WOOD)
		add_lantern(host, Vector3(-1.0, .89, -2.2))

func orchard(host: Node3D) -> void:
	for row in 3:
		for column in 4:
			var at := Vector3(-4.2 + column * 2.18, 0, row * 2.1)
			Geo.obstacle(host, at + Vector3.UP * .68, Vector3(.26, 1.36, .26))
			if not draw:
				continue
			box(host, at + Vector3.UP * .78, Vector3(.28, 1.61, .26), WOOD)
			box(host, at + Vector3.UP * 1.74, Vector3(1.55, .97, 1.34), layout.leaf_color)
			for offset: Vector3 in [Vector3(.41, 1.78, -.54), Vector3(-.55, 1.61, .32), Vector3(-.21, 2.10, -.36)]:
				box(host, at + offset, Vector3.ONE * .15, Color("#c78841"))

func arch(host: Node3D, stone: Color, lit: bool) -> void:
	for side in [-1.65, 1.65]:
		solid(host, Vector3(side, 1.32, 0), Vector3(.64, 2.7, .85), stone)
		if draw:
			box(host, Vector3(side, .28, 0), Vector3(.94, .49, 1.13), stone.darkened(.22))
			box(host, Vector3(side, 2.78, 0), Vector3(.94, .28, 1.1), stone.lightened(.15))
			if lit:
				add_lantern(host, Vector3(side, 2.05, -.57))
	solid(host, Vector3(0, 3.09, 0), Vector3(3.94, .37, .94), stone)
	if draw and lit:
		box(host, Vector3(0, 3.11, -.49), Vector3(.75, .29, .078), BRONZE)

func ruin(host: Node3D, stone: Color) -> void:
	for index in 5:
		var tall := 1.1 + posmod(index * 7, 4) * .40
		solid(host, Vector3(-3.5 + index * 1.47, tall / 2.0, 1.51), Vector3(1.31, tall, .67), stone.lightened(.033 * index))
	if draw:
		for index in 9:
			var at := Vector3(-2.8 + index * .61, .12, -2.5 + sin(index * 1.7) * 1.28)
			var block := box(host, at, Vector3(.77, .28, .48), stone.darkened(.09))
			block.rotation.y = index * .51

func grotto(host: Node3D, stone: Color) -> void:
	for side in [-2.24, 2.24]:
		solid(host, Vector3(side, 1.32, .45), Vector3(1.23, 3.23, 6.6), stone)
	solid(host, Vector3(0, 3.37, .38), Vector3(5.64, 1.61, 6.47), stone)
	solid(host, Vector3(0, 1.21, 3.53), Vector3(4.0, 3.13, .46), stone.darkened(.22))
	if draw:
		add_lantern(host, Vector3(-1.35, 1.2, -1.7))
		for side in [-1.25, 1.25]:
			var shard := geometry.rock(host, Vector3(side, .42, 2.8), Vector3(.43, .85, .54), layout.rock_color.lightened(.52))
			shard.rotation.z = side * .41

func lookout(host: Node3D, stone: Color) -> void:
	for side in [-2.1, 2.1]:
		solid(host, Vector3(side, 1.02, .78), Vector3(.37, 2.13, .45), stone)
		if draw:
			box(host, Vector3(side, .77, -.99), Vector3(.15, 1.47, .15), DARK_WOOD)
	if draw:
		box(host, Vector3(0, 2.13, .95), Vector3(4.8, .22, 2.0), WOOD)
		for post in range(-2, 3):
			box(host, Vector3(post * .81, .41, 1.55), Vector3(.15, .98, .15), WOOD)
		box(host, Vector3(0, .95, 1.55), Vector3(4.24, .11, .14), WOOD)

func strata(host: Node3D, stone: Color) -> void:
	for layer in 3:
		var base := Color("#6f493e").lerp(stone, layer * .31)
		solid(host, Vector3(0, .66 + layer * 1.36, .4 + layer * .14), Vector3(9.9 - layer * .46, 1.4, 2.65), base)
		if draw:
			box(host, Vector3(0, 1.14 + layer * 1.36, -.96 + layer * .14), Vector3(10 - layer * .46, .18, .072), base.lightened(.4))
	if draw:
		var occlusion := BoxOccluder3D.new()
		occlusion.size = Vector3(8.9, 3.55, 1.82)
		var solid_rock := OccluderInstance3D.new()
		solid_rock.occluder = occlusion
		solid_rock.position = Vector3(0, 1.87, .65)
		host.add_child(solid_rock)

func shelter(host: Node3D) -> void:
	for side in [-1.8, 1.8]:
		Geo.obstacle(host, Vector3(side, .9, 1.2), Vector3(.17, 1.8, .17))
	solid(host, Vector3(0, .67, 1.42), Vector3(3.58, 1.35, .25), WOOD)
	if not draw:
		return
	for side in [-1.8, 1.8]:
		box(host, Vector3(side, .97, -1.34), Vector3(.16, 1.98, .18), DARK_WOOD)
		box(host, Vector3(side, .97, 1.24), Vector3(.18, 1.98, .18), DARK_WOOD)
	var roof := box(host, Vector3(0, 2.24, -.08), Vector3(4.34, .13, 3.22), layout.path_color.darkened(.25))
	roof.rotation.x = -.11
	add_lantern(host, Vector3(-1.52, 1.51, -1.21))

func surveyor(host: Node3D) -> void:
	var clothing := layout.leaf_color.lerp(layout.rock_color, .31)
	box(host, Vector3(.72, .67, 0), Vector3(.38, .58, .27), clothing)
	for side in [.61, .83]:
		box(host, Vector3(side, .30, 0), Vector3(.12, .37, .16), DARK_WOOD)
		box(host, Vector3(side, .15, -.05), Vector3(.17, .11, .23), DARK_WOOD)
	box(host, Vector3(.72, 1.12, 0), Vector3(.31, .32, .29), Color("#c5936d"))
	box(host, Vector3(.72, 1.28, 0), Vector3(.41, .11, .35), DARK_WOOD)
	box(host, Vector3(.72, 1.31, 0), Vector3(.28, .14, .25), clothing.darkened(.13))
	box(host, Vector3(.72, .66, -.17), Vector3(.31, .25, .064), Color("#d1c498"))

func add_lantern(host: Node3D, at: Vector3) -> void:
	box(host, at, Vector3(.23, .31, .23), LIGHT)
	box(host, at - Vector3.UP * .16, Vector3(.30, .053, .29), DARK_WOOD)
	box(host, at + Vector3.UP * .17, Vector3(.29, .053, .29), DARK_WOOD)

func box(host: Node3D, at: Vector3, dimensions: Vector3, tint: Color) -> MeshInstance3D:
	return geometry.box(host, at, dimensions, tint)

func solid(host: Node3D, at: Vector3, dimensions: Vector3, tint: Color) -> void:
	Geo.obstacle(host, at, dimensions)
	if draw:
		box(host, at, dimensions, tint)
