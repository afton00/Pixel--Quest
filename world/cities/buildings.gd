extends RefCounted

const Geo = preload("res://world/geometry.gd")
const Meshwork = preload("res://world/cities/mesh_builder.gd")
const Plan = preload("res://world/cities/city_plan.gd")
const OAK := Color("#765341")
const IRON := Color("#424652")
const WARM := Color("#ffce81")
const PAPER := Color("#e6d1a3")
const BED := Color("#7896a3")

var plan: Plan
var model := Meshwork.new()
var width: float
var height: float
var depth: float
var kind: String
var stone: Color
var roof: Color
var trim: Color
var display_name: String
var working_y := 0.0

func _init(source: Plan, index: int) -> void:
	plan = source
	var size := plan.dimensions(index)
	width = size.x
	height = size.y
	depth = size.z
	kind = plan.lots[index].kind
	display_name = plan.lots[index].name
	var tone := (int(plan.lots[index].slot) % 4 - 1) * .045
	stone = plan.stone.lightened(tone)
	roof = plan.roof.lightened(-tone)
	trim = plan.trim
	if plan.style in ["capital", "academic"]:
		stone = stone.lerp(Color("#a59c84"), .24)
		roof = roof.lerp(Color("#3c5069"), .33)

func outside(parent: Node3D, index: int, draw: bool) -> Node3D:
	var lot := Node3D.new()
	lot.name = "Lote%02d_%s" % [int(plan.lots[index].slot), kind]
	lot.position = plan.lot_origin(index)
	lot.rotation.y = plan.turn(index)
	parent.add_child(lot)
	if not plan.has_interior(index):
		civic_object(lot, draw)
		return lot
	Geo.obstacle(lot, Vector3(0, height * .5, 0), Vector3(width, height, depth))
	if not draw:
		return lot
	var masonry := "brick" if plan.style in ["capital", "tech", "mountain", "cave", "ancient"] else "plaster"
	model.box(Vector3(0, height * .50, 0), Vector3(width, height, depth), stone, masonry)
	model.box(Vector3(0, .22, 0), Vector3(width + .23, .44, depth + .26), stone.darkened(.23), "brick")
	model.box(Vector3(0, height - .12, 0), Vector3(width + .34, .24, depth + .35), stone.darkened(.12), masonry)
	for side: float in [-1.0, 1.0]:
		var corner := width * .5 - .07
		model.box(Vector3(side * corner, height * .49, depth * .5 + .02), Vector3(.28, height * .81, .28), stone.darkened(.26), "wood")
		model.box(Vector3(side * corner, height * .49, -depth * .5 - .02), Vector3(.28, height * .81, .28), stone.darkened(.26), "wood")
		var panes := 2 if width > 6.0 else 1
		for index_window in panes:
			window(Vector3(side * (width * .25 + index_window * .82), height * .49, depth * .5 + .13), 0.0)
		for panel in 2:
			window(Vector3(side * (width * .5 + .13), height * .54, (panel - .5) * depth * .52), side * PI * .5)
		model.box(Vector3(side * .88, 1.14, depth * .5 + .15), Vector3(.20, 2.08, .30), stone.darkened(.26), "wood")
	model.box(Vector3(0, 1.05, depth * .5 + .013), Vector3(1.49, 2.08, .05), Color("#292332"), "plaster")
	var hinge := Node3D.new()
	hinge.name = "Porta"
	hinge.position = Vector3(-.74, 0, depth * .5 + .085)
	lot.add_child(hinge)
	var door := Meshwork.new()
	door.box(Vector3(.74, 1.05, 0), Vector3(1.48, 2.07, .13), OAK.darkened(.22), "wood")
	for stripe in 4:
		door.box(Vector3(.23 + stripe * .34, 1.05, .084), Vector3(.30, 1.91, .04), OAK.lightened(stripe * .021), "wood")
	door.box(Vector3(1.25, 1.05, .117), Vector3(.11, .12, .08), WARM, "metal")
	door.finish(hinge, 60.0)
	model.box(Vector3(0, .06, depth * .5 + .24), Vector3(1.86, .12, .70), stone.darkened(.24), "brick")
	model.box(Vector3(0, 2.27, depth * .5 + .15), Vector3(1.99, .24, .43), trim, masonry)
	lantern(Vector3(.97, 1.88, depth * .5 + .28))
	match kind:
		"castle":
			terrace(.60)
			for sign: float in [-1.0, 1.0]:
				var x := sign * (width * .5 - .72)
				model.box(Vector3(x, height, depth * .5 - .77), Vector3(1.72, 3.40, 1.72), stone, "brick")
				hip(Vector3(x, height + 1.7, depth * .5 - .77), 2.06, 2.06, 1.25, roof)
		"tower":
			steeple(false)
		"observatory":
			steeple(true)
		"mill":
			hip(Vector3(0, height, 0), width + .45, depth + .42, 1.74, roof)
			mill_wheel(lot)
		"market", "port", "stable", "farm":
			if plan.style in ["ancient", "tech"]:
				terrace(.26)
			else:
				gabled(.87, false)
			awning()
			if kind in ["market", "stable"]:
				_parked_cart(lot)
			if kind == "farm":
				planter(Vector3(width * .33, .11, depth * .5 + .60), .98)
		"museum", "academy", "library", "school", "research":
			if plan.style in ["capital", "ancient", "academic"]:
				pediment()
			elif plan.style == "tech":
				sawtooth()
			else:
				gabled(1.12, true)
				awning()
		"laboratory", "workshop", "smithy":
			if plan.style == "tech":
				sawtooth()
			else:
				gabled(.93, false)
			model.box(Vector3(-width * .27, height + .75, -depth * .23), Vector3(.57, 1.85, .64), IRON, "brick")
			model.box(Vector3(-width * .27, height + 1.67, -depth * .23), Vector3(.72, .17, .77), trim, "metal")
			if kind in ["workshop", "smithy"]:
				_chimney(lot)
		_:
			if plan.style in ["ancient", "cave"]:
				terrace(.22)
			elif plan.style in ["capital", "port", "island"]:
				hip(Vector3(0, height, 0), width + .61, depth + .65, 1.35, roof)
			else:
				gabled(1.22 if plan.style in ["mountain", "forest"] else .95, true)
			if kind in ["inn", "mansion"]:
				awning()
			if kind == "house":
				planter(Vector3(width * .31, .33, depth * .5 + .22), 1.13)
	dress_facade()
	model.finish(lot, 60.0)
	var signpost := Node3D.new()
	signpost.name = "PlacaSuspensa"
	signpost.position = Vector3(0, 2.83, depth * .5 + .48)
	lot.add_child(signpost)
	var sign_model := Meshwork.new()
	for side: float in [-.56, .56]:
		sign_model.box(Vector3(side, -.14, 0), Vector3(.045, .27, .050), IRON, "metal")
	sign_model.box(Vector3(0, -.36, 0), Vector3(1.51, .30, .10), OAK.darkened(.27), "wood")
	sign_model.finish(signpost, 19.0)
	var plaque := Geo.marker(signpost, Vector3(0, -.36, .075), display_name, PAPER.lerp(trim, .18))
	plaque.pixel_size = .0036
	plaque.visibility_range_end = 11
	return lot

func _chimney(lot: Node3D) -> void:
	var chimney := Node3D.new()
	chimney.name = "FumacaDaOficina"
	chimney.position = Vector3(-width * .27, height + 1.78, -depth * .23)
	lot.add_child(chimney)
	var geo := Geo.new()
	for index in 4:
		var puff := geo.box(chimney, Vector3.UP * index * .21, Vector3.ONE * .23, Color("#a6a5a0"))
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		puff.visibility_range_end = 24.0

func _parked_cart(lot: Node3D) -> void:
	var frame := Meshwork.new()
	var at := Vector3(-width * .29, 0, depth * .5 + .82)
	frame.box(at + Vector3.UP * .45, Vector3(.84, .16, .89), OAK, "wood")
	for side: float in [-1.0, 1.0]:
		frame.box(at + Vector3(side * .35, .59, 0), Vector3(.11, .25, .88), trim, "wood")
		frame.box(at + Vector3(side * .29, .39, .63), Vector3(.062, .065, .65), OAK, "wood")
		frame.drum(at + Vector3(side * .44, .23, 0), Vector3(.46, .10, .46), IRON, "wood", 10, Basis(Vector3.BACK, PI * .5))
	frame.finish(lot, 29.0)

func dress_facade() -> void:
	var public_lot := kind in ["library", "school", "museum", "academy", "castle", "research", "observatory"]
	var frontage := depth * .5
	for side: float in [-1, 1]:
		var x := (width * .5 - .21) * side
		if plan.style in ["capital", "academic", "ancient"] or public_lot:
			var pedestal := Vector3(x, .32, frontage + .19)
			model.bevel(pedestal, Vector3(.63, .44, .52), stone.darkened(.16), "brick")
			model.drum(Vector3(x, height * .51, frontage + .22), Vector3(.39, height - .32, .42),
				stone.lightened(.08), "plaster", 8)
			model.bevel(Vector3(x, height - .34, frontage + .22), Vector3(.61, .25, .56), trim.darkened(.18), "brick")
			model.bevel(Vector3(x * .54, height - .40, frontage + .23), Vector3(.28, .58, .13),
				trim.darkened(.24), "linen")
		else:
			var end := Vector3(x, height - .48, frontage + .15)
			for direction: float in [-1, 1]:
				model.bevel(end + Vector3(-side * .29, -.23 - direction * .16, 0),
					Vector3(.13, .65, .107), OAK.darkened(.19), "wood", Basis(Vector3.BACK, side * .63 * direction))
			model.bevel(Vector3(x, .49, frontage + .21), Vector3(.47, .22, .35), stone.lightened(.14), "brick")
		if kind in ["market", "inn", "workshop", "smithy"]:
			var sign_at := Vector3(side * 1.42, 2.50, frontage + .47)
			model.bevel(sign_at, Vector3(.49, .45, .13), OAK.darkened(.25), "wood")
			model.bevel(sign_at + Vector3(0, .02, .083), Vector3(.30, .23, .06), trim, "metal", Basis(Vector3.BACK, PI * .25))
	model.bevel(Vector3(0, 2.31, frontage + .23), Vector3(1.79, .18, .24), stone.lightened(.27), "brick")


func window(at: Vector3, angle: float) -> void:
	var axis := Basis(Vector3.UP, angle)
	model.box(at, Vector3(.79, .96, .17), stone.darkened(.45), "wood", axis)
	model.box(at + axis.z * .10, Vector3(.59, .74, .05), WARM, "crystal", axis, .17)
	model.box(at + axis.z * .14, Vector3(.067, .76, .07), OAK, "wood", axis)
	model.box(at + axis.z * .14, Vector3(.65, .063, .07), OAK, "wood", axis)
	model.box(at + Vector3(0, -.50, 0), Vector3(.94, .11, .34), stone.lightened(.12), "brick", axis)

func gabled(rise: float, across: bool) -> void:
	var span := (depth if across else width) + .67
	var ridge := (width if across else depth) + .66
	var slope := atan2(rise, span * .5)
	var rotation := Basis(Vector3.UP, PI * .5 if across else 0.0)
	var length := Vector2(span * .5, rise).length()
	for side: float in [-1.0, 1.0]:
		for strip in 3:
			var along := (strip + .5) / 3.0
			var at := Vector3(side * span * .5 * along, height + rise * (1.0 - along), 0)
			var tilt := rotation * Basis(Vector3.BACK, -slope * side)
			model.box(rotation * at, Vector3(length / 3 + .055, .18, ridge), roof.lightened(.034 * strip), "roof", tilt)
		for band in 4:
			var layer_width := span * (1.0 - band / 4.0) - .65
			model.box(rotation * Vector3(0, height + rise * (band + .45) / 4.0, side * (ridge - .63) * .5),
				Vector3(layer_width, rise * .255, .25), stone, "plaster", rotation)
	model.box(Vector3(0, height + rise + .08, 0), Vector3(.24, .16, ridge + .08), roof.darkened(.24), "roof", rotation)

func hip(at: Vector3, x: float, z: float, rise: float, tile: Color) -> void:
	for row in 6:
		var factor := 1.0 - row * .135
		model.box(at + Vector3(0, (row + .47) * rise / 6, 0), Vector3(x * factor, rise / 6 + .012, z * factor),
			tile.lightened((row % 3) * .043), "roof")
	model.box(at + Vector3.UP * rise, Vector3(x * .18, .16, z * .18), trim, "metal")

func terrace(extra: float) -> void:
	model.box(Vector3(0, height + .11, 0), Vector3(width + .47, .22, depth + .48), roof, "roof")
	for side: float in [-1.0, 1.0]:
		model.box(Vector3(side * width * .49, height + .29, 0), Vector3(.29, .32, depth + .37), stone, "brick")
		for block in int(width / .67):
			if extra > .3 and block % 2 != 0:
				continue
			model.box(Vector3(-width * .45 + block * .67, height + .24 + extra * .5, side * depth * .48),
				Vector3(.50, .22 + extra, .27), stone.lightened(.13), "brick")

func pediment() -> void:
	terrace(.18)
	for post in 4:
		var x := lerpf(-width * .43, width * .43, post / 3.0)
		model.box(Vector3(x, 1.54, depth * .5 + .51), Vector3(.36, 2.95, .40), stone.lightened(.17), "brick")
		model.box(Vector3(x, .17, depth * .5 + .50), Vector3(.61, .33, .63), stone.darkened(.18), "brick")
	for tier in 4:
		model.box(Vector3(0, 3.14 + tier * .32, depth * .5 + .47), Vector3(width * (.94 - tier * .17), .32, .76),
			trim if tier % 2 == 0 else stone, "brick")

func sawtooth() -> void:
	for index in 3:
		var x := (index - 1) * width / 3.0
		model.box(Vector3(x, height + .37, 0), Vector3(width * .31, .69, depth + .19), IRON, "metal")
		model.box(Vector3(x + .12, height + .68, 0), Vector3(width * .37, .17, depth + .43), roof, "metal", Basis(Vector3.BACK, -.29))
		model.box(Vector3(x - width * .15, height + .48, 0), Vector3(.13, .25, depth * .80), trim, "crystal", Basis.IDENTITY, .30)

func steeple(dome: bool) -> void:
	model.drum(Vector3(0, height + 1.02, 0), Vector3(width * .73, 2.63, depth * .73), stone, "brick", 8)
	for side: float in [-1.0, 1.0]:
		window(Vector3(side * width * .365, height + 1.74, 0), side * PI * .5)
	window(Vector3(0, height + 1.74, depth * .365), 0)
	var lip := height + 2.39
	for tier in (5 if dome else 8):
		var fraction := tier / (5.0 if dome else 8.0)
		var scale := sqrt(1.0 - fraction * fraction) if dome else 1.0 - fraction
		model.drum(Vector3(0, lip + tier * .29, 0), Vector3(width * .79 * scale, .31, depth * .81 * scale),
			roof.lightened(.10 * fraction), "roof", 8)
	model.box(Vector3(0, lip + (1.53 if dome else 2.33), 0), Vector3(.28, .39, .29), trim, "metal")

func mill_wheel(lot: Node3D) -> void:
	var axle := Node3D.new()
	axle.position = Vector3(0, height + .32, depth * .5 + .39)
	lot.add_child(axle)
	var sails := Meshwork.new()
	for index in 4:
		var axis := Basis(Vector3.BACK, .42 + index * PI * .5)
		sails.box(axis * Vector3(0, 1.04, 0), Vector3(.15, 2.2, .16), OAK, "wood", axis)
		sails.box(axis * Vector3(.28, 1.48, 0), Vector3(.52, 1.28, .13), PAPER, "linen", axis)
	sails.finish(axle, 54.0)
	var rotation := lot.create_tween().set_loops()
	rotation.tween_property(axle, "rotation:z", TAU, 17.0)
	rotation.tween_callback(func() -> void: axle.rotation.z = 0.0)

func awning() -> void:
	for stripe in 8:
		model.box(Vector3(-1.29 + stripe * .37, 2.62, depth * .5 + .50), Vector3(.365, .085, 1.31),
			trim if stripe % 2 == 0 else PAPER, "linen", Basis(Vector3.RIGHT, .18))
		for edge: float in [-1.0, 1.0]:
			if stripe == 0:
				model.box(Vector3(edge * 1.52, 1.24, depth * .5 + 1.02), Vector3(.13, 2.48, .12), OAK, "wood")

func lantern(at: Vector3) -> void:
	model.box(at, Vector3(.19, .27, .20), WARM, "crystal", Basis.IDENTITY, .45)
	for height_shift: float in [-.16, .16]:
		model.box(at + Vector3.UP * height_shift, Vector3(.27, .09, .29), IRON, "metal")

func planter(at: Vector3, span: float) -> void:
	model.box(at, Vector3(span, .30, .34), OAK, "wood")
	for index in 4:
		model.box(at + Vector3(span * (-.35 + index * .23), .25, 0), Vector3(.19, .25 + (index % 2) * .11, .27),
			plan.green.lightened(index * .045), "leaves")
		model.box(at + Vector3(span * (-.35 + index * .23), .41 + (index % 2) * .05, 0), Vector3(.11, .08, .11), trim, "petals")

func civic_object(lot: Node3D, draw: bool) -> void:
	Geo.obstacle(lot, Vector3(0, .48, -.28), Vector3(2.15, .96, 1.65))
	if not draw:
		return
	model.box(Vector3(0, .04, 0), Vector3(width, .08, depth), stone, "paving")
	if kind == "monument":
		model.drum(Vector3(0, .25, -.28), Vector3(2.3, .50, 1.9), stone.darkened(.15), "brick")
		model.box(Vector3(0, 1.09, -.28), Vector3(.82, 1.39, .69), stone.lightened(.13), "brick")
		model.box(Vector3(0, 2.10, -.28), Vector3(.70, .70, .70), trim, "crystal",
			Basis(Vector3.BACK, PI * .25), .35)
	else:
		model.drum(Vector3(0, .35, -.28), Vector3(2.16, .69, 1.71), stone.darkened(.20), "brick")
		model.drum(Vector3(0, .70, -.28), Vector3(1.91, .056, 1.43), trim, "crystal")
		model.drum(Vector3(0, .97, -.28), Vector3(.32, .64, .32), stone, "brick")
		for side: float in [-1.0, 1.0]:
			planter(Vector3(side * 1.66, .22, -.22), .86)
	model.finish(lot, 48.0)
	var plaque := Geo.marker(lot, Vector3(0, 1.34, depth * .5), display_name, PAPER)
	plaque.visibility_range_end = 11

func inside(parent: Node3D, index: int, draw: bool) -> Node3D:
	var room := Node3D.new()
	room.name = "Interior%02d" % index
	room.position = plan.interior_origin(index) - plan.center
	parent.add_child(room)
	var w := width * .5
	var d := depth * .5
	block(room, Vector3(0, -.20, 0), Vector3(width, .40, depth), OAK, "wood", draw)
	for side: float in [-1.0, 1.0]:
		Geo.obstacle(room, Vector3(side * (w - .09), 1.25, 0), Vector3(.20, 2.50, depth))
		var wall_height := 2.52 if side < 0 else .32
		if draw:
			model.box(Vector3(side * (w - .09), wall_height * .5, 0), Vector3(.20, wall_height, depth), stone, "plaster")
	block(room, Vector3(0, 1.27, -d + .09), Vector3(width, 2.54, .20), stone, "brick", draw)
	# The low foreground walls expose the interior to the orthographic camera.
	for side: float in [-1.0, 1.0]:
		var span := w - .92
		Geo.obstacle(room, Vector3(side * (w + .92) * .5, 1.24, d - .08), Vector3(span, 2.49, .20))
		if draw:
			model.box(Vector3(side * (w + .92) * .5, .18, d - .08), Vector3(span, .36, .20), stone, "brick")
	block(room, Vector3(0, 1.07, d - .06), Vector3(1.84, 2.14, .17), OAK.darkened(.17), "wood", draw)
	if draw:
		model.box(Vector3(.53, 1.00, d - .18), Vector3(.09, .13, .07), WARM, "metal")
		model.box(Vector3(0, .013, d - .44), Vector3(1.72, .021, .59), trim, "linen")
		model.box(Vector3(0, -.43, 0), Vector3(23, .14, 21), Color("#222631"), "cliff")
		model.box(Vector3(0, .014, .14), Vector3(1.58, .024, depth - 1.25), roof.lightened(.16), "linen")
		for x: float in [-w + .24, w - .24]:
			model.box(Vector3(x, .085, 0), Vector3(.20, .14, depth - .35), trim.darkened(.22), "wood")
		lantern(Vector3(-w + .28, 1.85, -.17))
		lantern(Vector3(w - .35, 1.67, -d + .31))
		window(Vector3(-w + .20, 1.67, .69), PI * .5)
		window(Vector3(w * .49, 1.7, -d + .16), 0.0)

	if kind in ["library", "castle", "academy", "museum", "research", "observatory", "mansion"]:
		dais(room, draw)
	var work := Vector3(0, working_y, -depth * .37)
	match kind:
		"house", "inn", "mansion", "infirmary":
			beds(room, draw)
			table(room, work, 1.17, .56, draw)
			if draw:
				model.box(work + Vector3(0, .86, 0), Vector3(.29, .16, .22), PAPER, "linen")
				model.box(work + Vector3(.33, .89, .06), Vector3(.16, .24, .17), trim, "crystal")
		"library", "school", "academy", "castle", "museum":
			for side: float in [-1.0, 1.0]:
				shelves(room, Vector3(side * (w - .44), 0, -.56), draw)
			table(room, work, 1.41, .66, draw)
			if draw:
				model.box(work + Vector3(0, .87, .03), Vector3(.56, .09, .40), PAPER, "linen")
				if kind == "museum":
					model.drum(work + Vector3(0, 1.11, 0), Vector3(.41, .42, .41), trim, "brick", 6)
				if kind == "school":
					model.box(Vector3(-1.37, 1.59, -d + .20), Vector3(1.30, .81, .12), Color("#405d50"), "wood")
		"laboratory", "research", "observatory":
			for side: float in [-1.0, 1.0]:
				table(room, Vector3(side * (w - .67), 0, -.54), .94, 1.22, draw)
			table(room, work, 1.56, .66, draw)
			if draw:
				instruments(work)
		"smithy", "workshop", "mill":
			table(room, work, 1.55, .66, draw)
			block(room, Vector3(-w + .64, .52, -.44), Vector3(.90, 1.04, 1.16), IRON, "brick", draw)
			if draw:
				model.box(work + Vector3(0, .97, 0), Vector3(.65, .31, .40), IRON, "metal")
				model.box(work + Vector3(.47, .87, -.06), Vector3(.33, .13, .11), WARM, "metal")
				model.box(Vector3(-w + .65, .77, .15), Vector3(.50, .31, .08), roof.lightened(.40), "crystal", Basis.IDENTITY, .4)
		_:
			for side: float in [-1.0, 1.0]:
				block(room, Vector3(side * (w - .56), .35, -.47), Vector3(.68, .70, .94), OAK, "wood", draw)
				if draw:
					model.box(Vector3(side * (w - .56), .76, -.47), Vector3(.74, .12, .98), trim, "linen")
			table(room, work, 1.63, .67, draw)
			if draw:
				for x: float in [-.44, 0, .44]:
					model.drum(work + Vector3(x, .94, 0), Vector3(.26, .27, .26), WARM if kind == "market" else trim, "wood", 6)
	if draw:
		model.finish(room)
		var nameplate := Geo.marker(room, Vector3(0, working_y + 1.83, work.z + .14), display_name, PAPER)
		nameplate.pixel_size = .0046
		var exit_label := Geo.marker(room, Vector3(0, 2.34, d - .14), "SAÍDA", WARM)
		exit_label.pixel_size = .0037
		room_light(room, Vector3(-w + .64, 2.84, -.10), Color("#ffd3a0"))
		room_light(room, Vector3(w - .67, 2.17, -d + .60), Color("#b3e9e6"))
	return room

func block(parent: Node3D, at: Vector3, size: Vector3, pigment: Color, family: String, draw: bool = true) -> void:
	Geo.obstacle(parent, at, size)
	if draw:
		model.box(at, size, pigment, family)

func table(room: Node3D, at: Vector3, x: float, z: float, draw: bool) -> void:
	Geo.obstacle(room, at + Vector3.UP * .48, Vector3(x, .96, z))
	if not draw:
		return
	model.box(at + Vector3.UP * .76, Vector3(x, .15, z), OAK.lightened(.15), "wood")
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			model.box(at + Vector3(side * x * .4, .37, end * z * .34), Vector3(.15, .74, .16), OAK.darkened(.24), "wood")

func beds(room: Node3D, draw: bool) -> void:
	var beds_count := 2 if kind in ["inn", "infirmary"] else 1
	for index in beds_count:
		var side := -1.0 if index == 0 else 1.0
		var x := side * (width * .5 - .67)
		block(room, Vector3(x, .22, -.63), Vector3(.98, .44, 1.83), OAK.darkened(.19), "wood", draw)
		if draw:
			model.box(Vector3(x, .49, -.66), Vector3(.91, .15, 1.69), PAPER, "linen")
			model.box(Vector3(x, .58, -.35), Vector3(.95, .11, .95), BED if kind == "infirmary" else roof, "linen")
			model.box(Vector3(x, .61, -1.21), Vector3(.68, .12, .34), Color("#f3e2d4"), "linen")
		if kind != "house":
			var divider_z := .47
			block(room, Vector3(x, .79, divider_z), Vector3(1.13, 1.58, .10), trim, "linen", draw)
	if kind == "house":
		block(room, Vector3(width * .5 - .55, .55, -.75), Vector3(.73, 1.10, .65), OAK, "wood", draw)

func shelves(room: Node3D, at: Vector3, draw: bool) -> void:
	Geo.obstacle(room, at + Vector3.UP * .97, Vector3(.53, 1.94, 1.38))
	if not draw:
		return
	model.box(at + Vector3.UP * .96, Vector3(.42, 1.92, 1.40), OAK.darkened(.24), "wood")
	var inner := -signf(at.x)
	for tier in 4:
		model.box(at + Vector3(.11 * inner, .26 + tier * .46, 0), Vector3(.47, .11, 1.43), OAK, "wood")
		for index in 6:
			var pigment := [roof, trim, PAPER][(index + tier) % 3] as Color
			model.box(at + Vector3(.17 * inner, .43 + tier * .46, -.55 + index * .22), Vector3(.39, .24, .15), pigment, "linen")

func instruments(at: Vector3) -> void:
	for index in 4:
		var x := -.59 + index * .19
		model.drum(at + Vector3(x, .95, .04), Vector3(.15, .25, .15), trim, "crystal", 6)
		model.box(at + Vector3(x, 1.10, .04), Vector3(.11, .12, .10), IRON, "metal")
	var instrument := at + Vector3(.40, 1.17, 0)
	model.drum(instrument, Vector3(.29, .91, .29), roof, "metal", 8, Basis(Vector3.RIGHT, 1.0))
	model.box(instrument - Vector3.UP * .30, Vector3(.35, .25, .27), IRON, "metal")

func dais(room: Node3D, draw: bool) -> void:
	working_y = .42
	var edge := -depth * .31
	var rear := -depth * .5 + .18
	block(room, Vector3(0, .21, (rear + edge) * .5), Vector3(width - .36, .42, edge - rear), OAK, "wood", draw)
	# The three treads are rendered above a continuous walkable slope.
	var incline := Basis(Vector3.RIGHT, atan2(.42, .87))
	var smooth := Geo.obstacle(room, Vector3(0, .15, edge + .40), Vector3(1.68, .16, .99))
	smooth.basis = incline
	for side: float in [-1.0, 1.0]:
		var span := width * .5 - 1.02
		block(room, Vector3(side * (span * .5 + .84), .21, edge + .34), Vector3(span, .42, .68), OAK, "wood", draw)
	if draw:
		for tread in 3:
			model.box(Vector3(0, (.36 - tread * .12) * .5, edge + .14 + .27 * tread),
				Vector3(1.68, .36 - .12 * tread, .28), OAK.lightened(.16), "wood")

func room_light(room: Node3D, at: Vector3, pigment: Color) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = pigment
	lamp.light_energy = .80
	lamp.omni_range = 5.4
	room.add_child(lamp)
