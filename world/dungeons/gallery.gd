extends Node3D

const Plan = preload("res://world/dungeons/layout.gd")
const Geo = preload("res://world/geometry.gd")
const Art = preload("res://art/surfaces.gd")
const Build = preload("res://world/cities/mesh_builder.gd")
const WALL := Color("#4f575c")
const FLOOR := Color("#434553")
const CALCITE := Color("#ac997e")
const AMBER := Color("#ffd59a")
const AQUA := Color("#6cdcca")

var _g := Geo.new()
var _gates: Array[StaticBody3D] = []
var _routes: Array[Label3D] = []
var _chest: Node3D
var _records: Label3D
var _warning: MeshInstance3D
var _circuits: Array[MeshInstance3D] = []
var kind: int
var scene_label := ""
var _frame_armed := [true, true, true]
var _room_light: OmniLight3D

func build(mode: int, draw: bool, palette: Color = Color.TRANSPARENT) -> void:
	kind = mode
	var wet := mode == Plan.CISTERN
	var stone := WALL.lerp(Color("#36556b"), .52) if wet else WALL
	var mineral := Color("#a1caff") if wet else (palette if palette.a > .0 else AQUA)
	_floor(Vector3(0, -.41, -31), Vector3(18.5, .8, 91))
	_floor(Vector3(11.15, -.40, -7.2), Vector3(5.2, .8, 5.8))
	for side: float in [-1, 1]:
		var x := 9.35 * side
		for segment: Vector2 in [Vector2(-76.5, -10.2), Vector2(-4.15, 14.4)] if side > 0 else [Vector2(-76.5, 14.4)]:
			_wall(Vector3(x, 1.15, (segment.x + segment.y) * .5), Vector3(.58, 2.3, segment.y - segment.x), stone, draw)
	for z: float in [-76.0, 14.35]:
		_wall(Vector3(0, 1.1, z), Vector3(19, 2.2, .58), stone, draw)
	_wall(Vector3(13.70, 1.0, -7.18), Vector3(.55, 2.0, 5.9), stone, draw)
	for z: float in [-10.05, -4.35]:
		_wall(Vector3(11.5, .94, z), Vector3(4.9, 1.88, .54), stone, draw)
	for index in Plan.GATES.size():
		var at: float = Plan.GATES[index]
		for side: float in [-1.0, 1.0]:
			_wall(Vector3(side * 6.17, 1.25, at), Vector3(6.2, 2.5, .60), stone, draw)
		var gate := Geo.obstacle(self, Vector3(0, 1.13, at), Vector3(6.10, 2.26, .46))
		_gates.append(gate)
		if draw:
			var painter := Build.new()
			for x in range(-5, 6):
				painter.box(Vector3(x * .52, -.06, 0), Vector3(.16, 2.12, .24), CALCITE, "metal")
			for bar: float in [-.72, .72]:
				painter.box(Vector3(0, bar, 0), Vector3(6.12, .13, .42), mineral, "crystal", Basis.IDENTITY, .47)
			painter.finish(gate, 90.0)
	if wet:
		_plumbing(stone, mineral, draw)
	if not draw:
		return
	_add_surface(stone, mineral, wet)
	_objects(mineral)
	var room_light := OmniLight3D.new()
	add_child(room_light)
	room_light.position = Vector3(1.3, 4.1, -60)
	room_light.omni_range = 16.0
	room_light.light_color = mineral
	room_light.light_energy = 1.28
	_room_light = room_light

func _floor(at: Vector3, bounds: Vector3) -> void:
	Geo.obstacle(self, at, bounds)

func _wall(at: Vector3, bounds: Vector3, tint: Color, draw: bool) -> void:
	Geo.obstacle(self, at, bounds)
	if draw:
		var top := _g.box(self, at - Vector3.UP * .38, bounds * Vector3(1, .68, 1), tint)
		top.material_override = Art.material(tint, "calcite", true)
		_g.box(self, at + Vector3.UP * (bounds.y * .34), Vector3(bounds.x + .14, .17, bounds.z + .14), CALCITE.darkened(.26))

func _add_surface(stone: Color, mineral: Color, wet: bool) -> void:
	var painter := Build.new()
	for z: int in range(-75, 15, 3):
		for x: int in range(-8, 9, 2):
			var stripe: bool = absi(x) < 2 or z % 9 == 0
			var pigment := (CALCITE.darkened(.27) if stripe else FLOOR).lightened(float(posmod(z + x * 7, 5)) * .035)
			painter.box(Vector3(x, -.036, z), Vector3(1.96, .08, 2.94), pigment, "paving")
		if z % 6 != 0:
			continue
		for side: float in [-1, 1]:
			var base := Vector3(side * 8.52, .26, z)
			painter.box(base, Vector3(.40, .59, .72), stone, "brick")
			painter.box(base + Vector3.UP * .52, Vector3(.36, .50, .37), mineral, "crystal", Basis(Vector3.FORWARD, .27 * side), .92)
			if wet:
				painter.box(Vector3(side * 7.40, .038, z), Vector3(.86, .05, 5.56), mineral.darkened(.39), "water")
	for z: int in range(-73, -52, 2):
		for x: int in [-5, 5]:
			painter.box(Vector3(x, .026, z), Vector3(.26, .06, 1.65), mineral, "crystal", Basis.IDENTITY, .35)
	for x: int in range(9, 14):
		painter.box(Vector3(x, -.03, -7.2), Vector3(.97, .09, 5.70), CALCITE.darkened(.35), "paving")
	painter.finish(self, 94.0)

func _plumbing(stone: Color, water: Color, draw: bool) -> void:
	var cover := Build.new()
	for side: float in [-1.0, 1.0]:
		for z: float in [-11.45, -17.6, -29.6, -40.0, -49.0, -63.1, -70.2]:
			var at := Vector3(side * 6.7, .70, z)
			Geo.obstacle(self, at, Vector3(.81, 1.4, 1.06))
			if draw:
				cover.box(at, Vector3(.82, 1.4, 1.07), stone, "brick")
				cover.box(at + Vector3.UP * .73, Vector3(.93, .12, 1.13), CALCITE, "metal")
				for valve in 2:
					cover.drum(at + Vector3(side * .43, -.18 + valve * .43, 0),
						Vector3(.44, .13, .44), water, "crystal", 6, Basis(Vector3.FORWARD, side * PI * .5))
	if draw:
		cover.finish(self, 93.0)

func _objects(tint: Color) -> void:
	Geo.marker(self, Vector3(0, 2.35, 9.10), Plan.TITLES[kind], AMBER).visibility_range_end = 19.0
	Geo.marker(self, Plan.LOBBY_RETURN + Vector3.UP * 1.11, "Saída · E", AQUA)
	for index in Plan.PADS.size():
		var at: Vector3 = Plan.PADS[index]
		_g.cylinder(self, at + Vector3.UP * .07, .54, .17, tint.darkened(.54))
		_routes.append(Geo.marker(self, at + Vector3.UP * 1.25, "", AMBER))
	_records = Geo.marker(self, Plan.SUM_LEVER + Vector3.UP * 2.22, "", AQUA)
	_records.visibility_range_end = 13.0
	for at: Vector3 in Plan.COILS:
		var crystal := _g.rock(self, at + Vector3.UP * .72, Vector3(.72, 1.3, .63), tint)
		crystal.material_override = Art.material(tint, "crystal", false, .83)
		_circuits.append(crystal)
		Geo.marker(self, at + Vector3.UP * 1.61, "Isolador · E", AQUA).visibility_range_end = 12.0
	_chest = Node3D.new()
	add_child(_chest)
	_chest.position = Plan.CHEST
	_g.box(_chest, Vector3(0, .26, 0), Vector3(.94, .45, .55), CALCITE)
	_g.box(_chest, Vector3(0, .48, 0), Vector3(1.01, .17, .58), tint)
	Geo.marker(_chest, Vector3(0, 1.41, 0), "Acervo recuperado", AMBER)
	_chest.hide()
	_warning = _g.box(self, Vector3(0, .036, -13.2), Vector3(17.1, .022, 1.64), Color("#f76a42"))
	_warning.hide()
	for index in range(4):
		var beam := _g.box(self, Vector3(-6.6 + index * 4.4, .37, -13.2), Vector3(.22, .72, .26), CALCITE)
		beam.material_override = Art.material(CALCITE, "ore")
	_geo_secret(tint)

func _geo_secret(tint: Color) -> void:
	for index in 4:
		var fragment := _g.rock(self, Plan.SECRET + Vector3((index % 2 - .5) * .73, .40 + index * .12, (index / 2 - .5) * .72), Vector3(.44, .56, .46), tint)
		fragment.material_override = Art.material(tint, "ore", false, .09)
	_g.box(self, Vector3(9.13, .09, -7.3), Vector3(.24, .18, 1.55), WALL.darkened(.31))

func state_changed(stage: int, weights: Vector2i, ratio: Vector3i, coils: int, trap: bool) -> void:
	for index in _gates.size():
		var opened := stage >= index + 1
		if _frame_armed[index] == opened:
			_frame_armed[index] = not opened
			_gates[index].set_deferred("collision_layer", 0 if opened else 1)
			_gates[index].visible = not opened
	if _records == null:
		return
	_routes[0].text = "A · %d N" % weights.x
	_routes[1].text = "B · %d N" % weights.y
	_records.text = "A + B = %d N  ·  B × %d = %d N·m" % [ratio.x, ratio.y, ratio.x * ratio.z]
	_chest.visible = stage == 4
	_warning.visible = trap
	for index in _circuits.size():
		_circuits[index].scale.y = 1.36 if coils & (1 << index) else 1.0
	_room_light.light_energy = 2.15 if coils > 0 else 1.2
