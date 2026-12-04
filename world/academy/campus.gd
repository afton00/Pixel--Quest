extends Node3D

const Plan = preload("res://world/academy/layout.gd")
const Viz = preload("res://education/academy/experiment_motion.gd")
const Curr = preload("res://education/academy/curriculum.tres")
const Build = preload("res://world/cities/mesh_builder.gd")
const Geo = preload("res://world/geometry.gd")
const Art = preload("res://art/surfaces.gd")
const Rig = preload("res://characters/npcs/resident_rig.gd")
const Routine = preload("res://characters/npcs/resident_routine.gd")
const People = preload("res://characters/npcs/residents.tres")
const STONE := Color("#a89675")
const MORTAR := Color("#786f62")
const WOOD := Color("#795642")
const GOLD := Color("#edc17e")
const TEAL := Color("#519990")
const GRASS := Color("#71824e")

var campus_draw := false
var bridge_open := false
var _barriers: Array[StaticBody3D] = []
var bridge_deck: Node3D
var _mentors: Array[Dictionary] = []
const STATION_INSTRUMENTS := [
	"canal", "mapa", "cartas", "caderno", "placas", "estratos", "balança", "indicadores", "amostras",
	"gnômon", "pareceres", "bacias", "robô", "sensores", "ponte", "livro-caixa", "mudas", "arquivo", "portas",
]
var _near := Vector3.INF
var _scenes: Dictionary[int, Node3D] = {}
var _observed: Dictionary = {}

func build(draw: bool) -> void:
	position = Plan.ORIGIN
	campus_draw = draw
	set_process(draw)
	for side: float in [-1, 1]:
		var ground := Build.new()
		for quarter in 4:
			var x := (quarter - 1.5) * 34.5
			box(ground, Vector3(x, -.53, side * 25.78), Vector3(34.53, 1.04, 44.44), GRASS, "moss", true)
			street(ground, Vector3(x, .023, side * 17.75), Vector2(34.50, 4.1))
			street(ground, Vector3(x, .026, side * 7.9), Vector2(34.50, 3.25))
			for z: float in [8, 17, 38]:
				lamp(ground, Vector3(x + 13.5, 0, side * z))
			ground.finish(self, 100.0)
		outline(Vector3(0, 1, side * 48), Vector3(138, 2, .28))
		for boundary: float in [-1, 1]:
			outline(Vector3(boundary * 69, 1, side * 24.0), Vector3(.25, 2, 48.10))
	study_grid()
	river()
	for pavilion: Array in Plan.PAVILIONS:
		hall(pavilion)
	gardens()
	observatory()
	for index in Plan.STATIONS.size():
		station(index)
	plaza()
	furnish()
	set_bridge(false)

func street(mesh: Build, at: Vector3, size: Vector2) -> void:
	if not campus_draw:
		return
	mesh.box(at, Vector3(size.x, .04, size.y), MORTAR, "road")
	var flat := size.x > size.y
	var span := size.x if flat else size.y
	for index in int(span / 1.58):
		var moved := (index - (int(span / 1.58) - 1) / 2.0) * 1.58
		var shift := Vector3(moved, .026, 0) if flat else Vector3(0, .026, moved)
		var tile := Vector3(.51, .022, size.y - .30) if flat else Vector3(size.x - .30, .022, .51)
		mesh.box(at + shift, tile, STONE.darkened((index % 3) * .074), "paving")

func box(mesh: Build, at: Vector3, shape: Vector3, tint: Color, family: String, solid: bool = false) -> void:
	if solid:
		Geo.obstacle(self, at, shape)
	if campus_draw:
		mesh.box(at, shape, tint, family)

func outline(at: Vector3, size: Vector3) -> void:
	Geo.obstacle(self, at, size)
	if campus_draw:
		var model := Build.new()
		model.box(Vector3(at.x, .39, at.z), Vector3(size.x, .78, size.z), MORTAR, "brick")
		model.box(Vector3(at.x, .81, at.z), Vector3(size.x + .13, .12, size.z + .13), STONE, "brick")
		model.finish(self, 95.0)

func study_grid() -> void:
	var model := Build.new()
	for x: float in [-60, -37, -12.4, 12.4, 37, 60]:
		for sign: float in [-1, 1]:
			street(model, Vector3(x, .026, sign * 24.6), Vector2(2.7, 42))
		model.finish(self, 79.0)

func river() -> void:
	var rail := Build.new()
	for side: float in [-1, 1]:
		for span: Vector2 in [Vector2(-69,-52),Vector2(-46,-2.35),Vector2(2.35,46),Vector2(52,69)]:
			var midpoint := (span.x + span.y) * .5
			var length := span.y - span.x
			var at := Vector3(midpoint, .72, side * 3.57)
			Geo.obstacle(self, at, Vector3(length, 2.0, .21))
			if campus_draw:
				rail.box(Vector3(midpoint, .44, at.z), Vector3(length, .14, .19), WOOD, "wood")
				rail.box(Vector3(midpoint, .20, at.z), Vector3(length, .11, .17), WOOD, "wood")
				for index in int(length / 3.1) + 1:
					var offset := minf(span.x + index * 3.1, span.y)
					rail.box(Vector3(offset, .43, at.z), Vector3(.20, .84, .21), MORTAR, "brick")
	rail.finish(self, 84.0)
	if campus_draw:
		var surface := MeshInstance3D.new()
		var shape := BoxMesh.new()
		shape.size = Vector3(138, .12, 7.41)
		surface.mesh = shape
		surface.position = Vector3(0, -.36, 0)
		surface.material_override = Art.water(Plan.ORIGIN.z, 3.70, Color("#213f49"), Color("#4e8c83"), Vector2.DOWN)
		surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(surface)
	bridge_deck = Node3D.new()
	add_child(bridge_deck)
	for x: float in [-49, 0, 49]:
		Geo.obstacle(self, Vector3(x, -.25, 0), Vector3(6.0 if x != 0.0 else 4.65, .50, 7.70))
		for side: float in [-1.0, 1.0]:
			Geo.obstacle(self, Vector3(x + side * (2.31 if x == 0.0 else 2.98), .57, 0), Vector3(.16, 1.32, 7.1))
		if campus_draw:
			var parts := Build.new()
			for row in 15:
				parts.box(Vector3(x, .055, (row - 7) * .51), Vector3(6.06 if x != 0.0 else 4.57, .115, .494),
					WOOD.lightened((row % 4) * .079), "wood")
			for sign: float in [-1, 1]:
				parts.box(Vector3(x + sign * (2.18 if x == 0.0 else 2.83), .54, 0), Vector3(.18, .165, 7.7), WOOD, "wood")
				for run: float in [-3.6, -1.2, 1.2, 3.6]:
					parts.box(Vector3(x + sign * (2.18 if x == 0.0 else 2.83), .35, run), Vector3(.22, .70, .22), TEAL, "wood")
			parts.finish(bridge_deck if is_zero_approx(x) else self, 83.0)
	for side: float in [-1, 1]:
		_barriers.append(Geo.obstacle(self, Vector3(0, .60, side * 3.72), Vector3(4.72, 1.60, .22)))
		var gate := Build.new()
		if campus_draw:
			var parent: StaticBody3D = _barriers.back()
			gate.box(Vector3(0, 0, 0), Vector3(4.68, .14, .22), GOLD, "wood")
			for x: float in [-1.75, -.9, 0, .9, 1.75]:
				gate.box(Vector3(x, -.13, 0), Vector3(.18, 1.0, .23), WOOD, "wood")
			gate.finish(parent)

func set_bridge(enabled: bool) -> void:
	if bridge_open == enabled and (bridge_deck == null or bridge_deck.visible == enabled):
		return
	bridge_open = enabled
	if bridge_deck != null:
		bridge_deck.visible = enabled
	for barrier in _barriers:
		barrier.set_deferred("collision_layer", 0 if enabled else 1)
		barrier.visible = not enabled

func hall(spec: Array) -> void:
	var nameplate: String = spec[0]
	var site: Vector2 = spec[1]
	var turn: float = spec[2]
	var wall := Color(spec[3])
	var tile := Color(spec[4])
	# Pavilion openings face the avenue. The side walls are low in the camera foreground.
	var front := 1.0 if is_zero_approx(turn) else -1.0
	var center := Vector3(site.x, 0, site.y)
	var model := Build.new()
	box(model, center + Vector3(0, .023, 0), Vector3(18.5, .049, 13.6), wall, "paving")
	box(model, center + Vector3(0, .054, 0), Vector3(2.75, .04, 13.3), tile, "linen")
	for side: float in [-1, 1]:
		box(model, center + Vector3(side * 9.18, .63, 0), Vector3(.26, 1.26, 13.65), wall, "brick", true)
		for quarter: float in [-6.1, -.7, 5.9]:
			box(model, center + Vector3(side * 9.05, 1.55, quarter), Vector3(.68, 3.10, .64), wall.lightened(.09), "brick", true)
			if campus_draw:
				model.box(center + Vector3(side * 9.07, 3.10, quarter), Vector3(.95, .29, .92), GOLD, "brick")
		box(model, center + Vector3(side * 6.2, .65, -front * 6.66), Vector3(6.10, 1.30, .24), wall, "brick", true)
		for sign: float in [-1, 1]:
			box(model, center + Vector3(side * (1.72 if sign < 0.0 else 8.46), 1.53, -front * 6.65),
				Vector3(.64, 3.08, .65), wall.lightened(.12), "brick", true)
		if campus_draw:
			for lane in 3:
				model.box(center + Vector3(side * (8.77 - lane * .37), 3.42 + lane * .20, 0),
					Vector3(.43, .27, 14.3), tile.lightened(lane * .039), "roof")
			model.box(center + Vector3(side * 8.8, 2.63, -front * 5.9), Vector3(.107, 1.28, .77), TEAL, "linen")
			lamp(model, center + Vector3(side * 2.42, 0, -front * 8.9))
	box(model, center + Vector3(0, 1.31, front * 6.65), Vector3(18.45, 2.63, .26), wall, "brick", true)
	if campus_draw:
		model.box(center + Vector3(0, 3.47, -front * 6.65), Vector3(18.74, .56, .63), tile, "roof")
		model.box(center + Vector3(0, 3.44, front * 6.65), Vector3(18.75, .41, .65), tile, "roof")
		for bay in 5:
			var x := (bay - 2) * 2.92
			model.box(center + Vector3(x, 1.06, front * 6.49), Vector3(.85, .89, .08), tile, "wood")
			model.box(center + Vector3(x, 1.12, front * 6.43), Vector3(.64, .64, .05), GOLD, "crystal", Basis.IDENTITY, .28)
		var label := Geo.marker(self, center + Vector3(0, 4.0, -front * 6.54), nameplate, GOLD)
		label.pixel_size = .006
		label.visibility_range_end = 34.0
	model.finish(self, 86.0)

func lamp(model: Build, at: Vector3) -> void:
	if not campus_draw:
		return
	model.box(at + Vector3.UP * .76, Vector3(.17, 1.49, .17), WOOD, "wood")
	model.box(at + Vector3.UP * 1.51, Vector3(.32, .28, .31), GOLD, "crystal", Basis.IDENTITY, .38)
	model.box(at + Vector3.UP * 1.69, Vector3(.46, .11, .45), MORTAR, "metal")

func gardens() -> void:
	var model := Build.new()
	street(model, Vector3(-50.375, .028, 13.35), Vector2(1.15, 10.5))
	for row in 2:
		for index in 6:
			var x := -60.0 + index * 3.85
			var at := Vector3(x, .16, 12.85 + row * 3.1)
			box(model, at, Vector3(2.54, .33, 1.88), WOOD, "wood", true)
			if campus_draw:
				model.box(at + Vector3.UP * .18, Vector3(2.25, .06, 1.57), Color("#73604d"), "dirt")
				for plant in 5:
					var cell := at + Vector3((plant - 2) * .41, .38, (plant % 2 - .50) * .74)
					model.box(cell, Vector3(.35, .41, .35), GRASS.lightened(plant * .07), "leaves")
					model.box(cell + Vector3.UP * .28, Vector3(.19, .15, .18), [GOLD, TEAL, Color("#c7867a")][index % 3], "petals")
	if campus_draw:
		var label := Geo.marker(self, Vector3(-52, 2.25, 18.85), "JARDIM BOTÂNICO E CARTOGRÁFICO", GOLD)
		label.visibility_range_end = 31.0
	model.finish(self, 70.0)

func observatory() -> void:
	var at := Vector3(42, 0, -12.1)
	var model := Build.new()
	if campus_draw:
		model.drum(at + Vector3.UP * .15, Vector3(11.7, .32, 9.4), MORTAR, "brick", 12)
		model.drum(at + Vector3.UP * .34, Vector3(8.34, .10, 8.05), TEAL, "paving", 12)
		for index in 12:
			var spin := index * TAU / 12
			var foot := at + Vector3(sin(spin) * 3.78, .43, cos(spin) * 3.78)
			model.box(foot, Vector3(.24, .082, .22), GOLD, "metal")
		model.drum(at + Vector3.UP * .95, Vector3(.52, 1.23, .53), WOOD, "wood", 8)
		model.drum(at + Vector3.UP * 1.77, Vector3(.65, 2.46, .66), Color("#6c7d94"), "metal", 8, Basis(Vector3.RIGHT, .83))
		model.drum(at + Vector3(.0, 2.51, .78), Vector3(.77, .26, .78), GOLD, "metal", 8, Basis(Vector3.RIGHT, .83))
		var title := Geo.marker(self, at + Vector3(0, 3.36, -2.0), "OBSERVATÓRIO ASTRONÔMICO", GOLD)
		title.visibility_range_end = 27.0
	Geo.obstacle(self, at + Vector3.UP * .71, Vector3(1.1, 1.42, 1.1))
	model.finish(self, 70.0)

func station(code: int) -> void:
	var at := Plan.station(code) - Plan.ORIGIN
	var activity := Curr.find(code)
	var top := at + Vector3(0, -.04, -1.35)
	var model := Build.new()
	box(model, top + Vector3.UP * .45, Vector3(1.64, .90, .78), WOOD, "wood", true)
	if not campus_draw:
		return
	model.box(top + Vector3.UP * .94, Vector3(1.84, .12, .97), STONE, "wood")
	station_instrument(model, top + Vector3.UP * 1.01, STATION_INSTRUMENTS[code])
	model.finish(self, 48.0)
	var notice := Geo.marker(self, top + Vector3.UP * 1.64, activity.title, Color("#f3d9ac"))
	notice.pixel_size = .0047
	notice.visibility_range_end = 13.5
	var npc := Rig.new()
	npc.position = at + Vector3(1.54, 0, -.69)
	npc.rotation.y = -.26
	npc.visible = false
	add_child(npc)
	var student := Rig.new()
	student.position = at + Vector3(-1.32, 0, -.64)
	student.rotation.y = PI * .74
	student.hide()
	add_child(student)
	_mentors.append({"rig": npc, "student": student, "code": code, "study_clock": code * .83})

func station_instrument(model: Build, at: Vector3, instrument: String) -> void:
	match instrument:
		"canal", "bacias":
			for index in 3:
				var cell := at + Vector3((index - 1) * .38, .06, 0)
				model.box(cell, Vector3(.34, .12, .42), WOOD, "wood")
				model.box(cell + Vector3.UP * .066, Vector3(.29, .02, .35), TEAL, "crystal")
		"balança", "ponte":
			model.box(at + Vector3(0, .12, 0), Vector3(.15, .24, .25), TEAL, "metal")
			model.box(at + Vector3(0, .26, 0), Vector3(1.16, .055, .21), GOLD, "wood")
			for side: float in [-1, 1]:
				model.box(at + Vector3(.48 * side, .32, 0), Vector3(.19, .10, .19), WOOD, "metal")
		"gnômon":
			model.drum(at + Vector3.UP * .028, Vector3(.64, .055, .57), WOOD, "paving", 8)
			model.box(at + Vector3.UP * .19, Vector3(.035, .34, .035), GOLD, "metal")
		"indicadores", "amostras", "mudas", "estratos":
			for index in 3:
				var cell := at + Vector3((index - 1) * .36, .06, 0)
				var pigment: Color = [TEAL, GOLD, Color("#a47871")][index]
				model.box(cell, Vector3(.25, .12, .24), WOOD, "wood")
				match instrument:
					"mudas":
						model.box(cell + Vector3.UP * .18, Vector3(.095, .25, .095), GRASS, "leaves")
					"estratos":
						for layer in 3:
							model.box(cell + Vector3.UP * (.09 + layer * .048), Vector3(.23, .045, .19), pigment.darkened(layer * .16), "ore")
					_:
						model.drum(cell + Vector3.UP * .16, Vector3(.14, .19, .14), pigment, "crystal", 8)
		"robô", "sensores", "portas":
			for column in 5:
				for row in 3:
					var pigment := TEAL if (row + column) % 2 == 0 else MORTAR
					model.box(at + Vector3((column - 2) * .16, .025, (row - 1) * .14), Vector3(.149, .04, .13), pigment, "metal")
			var device := Vector3(.32, .14, .02)
			model.box(at + device, Vector3(.19, .23, .19), GOLD, "metal")
			model.box(at + device + Vector3(0, .11, .10), Vector3(.12, .055, .036), TEAL, "crystal")
		_:
			model.box(at + Vector3(0, .027, 0), Vector3(.90, .052, .49), WOOD, "wood")
			for side: float in [-1.0, 1.0]:
				var page := at + Vector3(.20 * side, .06, 0)
				model.box(page, Vector3(.38, .025, .37), GOLD, "linen")
				for line in 3:
					var mark := .12 + (.046 * line if instrument == "mapa" else .068)
					model.box(page + Vector3(0, .018, (line - 1) * .084), Vector3(mark, .009, .021), TEAL, "linen")
			if instrument in ["placas", "arquivo", "livro-caixa"]:
				model.box(at + Vector3(.58, .17, -.08), Vector3(.24, .31, .25), TEAL, "wood")

func plaza() -> void:
	var model := Build.new()
	street(model, Vector3(0, .027, 19), Vector2(11.0, 9.4))
	for landmark: Array in [
		[Plan.RETURN_POST, "REGRESSO AO VALE", TEAL],
		[Plan.BOARD, "CONSELHO DAS ÁGUAS", GOLD],
		[Plan.PHENOMENA, "BANCADA DE FENÔMENOS", TEAL],
		[Plan.LIBRARY, "BIBLIOTECA PESSOAL", TEAL],
		[Plan.CREW_NORTH, "APOIO NORTE", GOLD],
		[Plan.CREW_SOUTH, "APOIO SUL", GOLD],
	]:
		var at: Vector3 = landmark[0] - Plan.ORIGIN
		if campus_draw:
			model.box(at + Vector3(-.4, .68, -.83), Vector3(.21, 1.37, .23), WOOD, "wood")
			model.box(at + Vector3(-.4, 1.34, -.83), Vector3(1.18, .47, .17), landmark[2], "wood")
			var title := Geo.marker(self, at + Vector3(-.4, 1.78, -.83), landmark[1], GOLD)
			title.visibility_range_end = 21.0
	model.finish(self, 69.0)

func show_near(at: Vector3) -> void:
	_near = at

func _process(delta: float) -> void:
	for visitor: Dictionary in _mentors:
		var rig: Rig = visitor.rig
		var student: Rig = visitor.student
		var close: bool = rig.global_position.distance_squared_to(_near) <= 14.0 * 14.0
		rig.visible = close
		student.visible = close
		if not close:
			continue
		if not visitor.has("ready"):
			var person: Dictionary = People.find(1 + visitor.code % 27)
			rig.build(person)
			student.build(People.find(1 + (visitor.code * 3 + 11) % 27))
			visitor.ready = true
		var reaction: Dictionary = visitor.get("reaction", {})
		if not reaction.is_empty():
			reaction.time = float(reaction.time) + delta
			var elapsed: float = reaction.time
			rig.cue_age = elapsed
			rig.performance = {"gesture": "explain", "mood": "atento"} if elapsed < 1.15 else {}
			student.cue_age = elapsed - .45
			student.performance = {"gesture": "affirm", "mood": "alegre"} if reaction.passed else {"gesture": "ponder", "mood": "atento"}
			if elapsed < .45 or elapsed > 1.48:
				student.performance = {}
			if elapsed > 1.48:
				visitor.erase("reaction")
		rig.move_pose(delta, 0.0, Routine.State.TALK, 0.0)
		visitor.study_clock = fposmod(float(visitor.study_clock) + delta, 7.5)
		var studying: bool = visitor.study_clock < 5.5
		student.move_pose(delta, 0.0, Routine.State.STUDY if studying else Routine.State.TALK, 0.0)

func preview(page: Dictionary) -> void:
	if not campus_draw:
		return
	var code: int = page.academy
	if code not in range(Plan.STATIONS.size()) or not page.tested:
		return
	var fingerprint: Array = [page.case, page.values, page.passed]
	if _observed.get(code, []) == fingerprint:
		return
	_observed[code] = fingerprint
	if _scenes.has(code):
		_scenes[code].queue_free()
	var activity := Curr.find(code)
	var reference: Dictionary = activity.cases[page.case]
	var group := Node3D.new()
	group.position = Plan.station(code) - Plan.ORIGIN + Vector3(0, 1.15, -1.37)
	add_child(group)
	Viz.draw(group, activity, reference, page.values, page.passed)
	_scenes[code] = group
	_mentors[code].reaction = {"time": .0, "passed": page.passed}

func furnish() -> void:
	var model := Build.new()
	for wall: float in [-1, 1]:
		for bay in 3:
			var at := Vector3(wall * 6.16, 0, 25.1 + bay * 2.85)
			box(model, at + Vector3.UP * .97, Vector3(.61, 1.96, 1.51), WOOD, "wood", true)
			if campus_draw:
				for row in 4:
					for book in 6:
						var pigment: Color = [GOLD, TEAL, Color("#a86f64"), Color("#a6a978")][(row + book + bay) % 4]
						model.box(at + Vector3(-wall * .30, .20 + row * .43, (book - 2.5) * .211),
							Vector3(.21, .31 - (book % 3) * .045, .16), pigment, "linen")
	for x: float in [-30.5, -25.8, 19.4, 24.7, 43.6]:
		var desk := Vector3(x, .37, 32.5)
		box(model, desk, Vector3(2.52, .74, 1.23), WOOD, "wood", true)
		if campus_draw:
			model.box(desk + Vector3.UP * .43, Vector3(2.66, .16, 1.33), STONE, "wood")
	for x: float in [-53.8, -46.2, -28.5, -21.5, 21.5, 28.5, 45.0, 54.6]:
		var stand := Vector3(x, .38, -31.1)
		box(model, stand, Vector3(1.07, .76, 1.13), WOOD, "wood", true)
		if campus_draw:
			model.drum(stand + Vector3.UP * .65, Vector3(.53, .56, .54), TEAL if x < 0 else GOLD, "crystal", 6)
			model.box(stand + Vector3.UP * .95, Vector3(.67, .19, .68), STONE, "brick")
	if campus_draw:
		var light := OmniLight3D.new()
		light.position = Vector3(0, 2.6, 29.3)
		light.light_color = Color("#f2cc91")
		light.light_energy = .28
		light.omni_range = 9.0
		add_child(light)
		for wing: float in [-1, 1]:
			var corner := Vector3(wing * 4.1, 0, 20.5)
			model.box(corner + Vector3.UP * 1.75, Vector3(.61, 3.5, .61), STONE, "brick")
			model.box(corner + Vector3.UP * 3.64, Vector3(.89, .25, .89), GOLD, "brick")
			model.box(corner + Vector3(0, 2.54, .37), Vector3(.49, 1.17, .09), TEAL, "linen")
		model.box(Vector3(0, 3.61, 20.5), Vector3(8.75, .37, .63), MORTAR, "brick")
		var crest := Geo.marker(self, Vector3(0, 4.5, 20.5), "ACADEMIA DO CONHECIMENTO", GOLD)
		crest.pixel_size = .0077
		crest.visibility_range_end = 48
	model.finish(self, 82.0)
