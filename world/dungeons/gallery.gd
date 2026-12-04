extends Node3D

const Plan = preload("res://world/dungeons/layout.gd")
const Geo = preload("res://world/geometry.gd")
const Art = preload("res://art/surfaces.gd")
const Cue = preload("res://combat/creatures/telegraph.gd")
const Build = preload("res://world/cities/mesh_builder.gd")
const WALL := Color("#4f575c")
const FLOOR := Color("#434553")
const CALCITE := Color("#ac997e")
const AMBER := Color("#ffd59a")
const AQUA := Color("#6cdcca")

var _g := Geo.new()
var _gates: Array[StaticBody3D] = []
var _gate_visuals: Array[Node3D] = []
var _gate_tweens: Dictionary[int, Tween] = {}
var _routes: Array[Label3D] = []
var _chest: Node3D
var _records: Label3D
var _warning: Cue
var _lid: Node3D
var _open_treasure := false
var _cue_age := 0.0
var _ambient_phase := 0.0
var _coil_mask := 0
const DECK_STOWED := 2.8
const DECK_OPEN := .23
const DECK_SIZE := Vector3(1.9, .18, 2.4)

var _wing_stage := 0
var _decks: Array[AnimatableBody3D] = []
var _deck_tweens: Dictionary[int, Tween] = {}
var _deck_tethers: Array[Node3D] = []
var _torches: Array[MeshInstance3D] = []
var _guardian_heads: Array[Node3D] = []
var _displays: Array[Node3D] = []
var _circuits: Array[MeshInstance3D] = []
var kind: int
var scene_label := ""
var _frame_armed := [true, true, true]
var _room_light: OmniLight3D
var _arena_tint: Color
var _arena_phase := -1
var _arena_channel := false
var _arena_warded := false
var _arena_parts: Array[Node3D] = []
var _arena_pulse := 0.0
var _arena_rays: Array[MeshInstance3D] = []
var _arena_gems: Array[MeshInstance3D] = []
var _channel_kind := ""
var _channel_center := Vector3.ZERO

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
			var bars := Node3D.new()
			gate.add_child(bars)
			painter.finish(bars, 90.0)
			_gate_visuals.append(bars)
	if mode != Plan.TRIAL:
		for wing in Plan.GATES.size():
			_build_deck(wing, draw, stone, mineral)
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
	_arena_tint = mineral
	if mode != Plan.TRIAL:
		_build_arena(mineral)

func _build_deck(wing: int, draw: bool, stone: Color, mineral: Color) -> void:
	var at := Vector3(6.20, DECK_STOWED, -70.0 if wing == 2 else float(Plan.GATES[wing]) - 5.0)
	var deck := AnimatableBody3D.new()
	deck.name = "Passarela%d" % (wing + 1)
	deck.position = at
	deck.sync_to_physics = false
	add_child(deck)
	var surface := CollisionShape3D.new()
	var bounds := BoxShape3D.new()
	bounds.size = DECK_SIZE
	surface.shape = bounds
	deck.add_child(surface)
	_decks.append(deck)
	if draw:
		var deck_surface := _g.box(deck, Vector3.ZERO, DECK_SIZE, stone.lightened(.16))
		deck_surface.material_override = Art.material(stone.lightened(.16), "paving")
		var tethers := Node3D.new()
		tethers.position = Vector3(at.x, DECK_STOWED + .28, at.z)
		add_child(tethers)
		_deck_tethers.append(tethers)
		for side: float in [-1, 1]:
			_g.box(deck, Vector3(side * .82, .11, 0), Vector3(.17, .055, 2.32), mineral)
			_g.box(tethers, Vector3(side * .78, -.5, 0), Vector3(.045, 1.0, .045), CALCITE.darkened(.15))
			_g.box(self, tethers.position + Vector3(side * .78, .06, 0), Vector3(.20, .18, .30), CALCITE)
		_g.box(self, tethers.position + Vector3.UP * .17, Vector3(2.24, .20, .27), stone)
		tethers.scale.y = .20
		var marker := Geo.marker(self, Vector3(at.x, 1.05, at.z + 2.40), "Passarela · ala %d" % (wing + 1), mineral)
		marker.visibility_range_end = 10.0
	for side: float in [-1, 1]:
		var ramp := Geo.obstacle(self, Vector3(at.x, .10, at.z + side * 1.86), Vector3(1.90, .12, 1.39))
		ramp.rotation.x = side * .23
		if draw:
			_g.box(ramp, Vector3.ZERO, Vector3(1.90, .12, 1.39), stone)

func _build_arena(tint: Color) -> void:
	for index in range(4):
		var frame := Node3D.new()
		frame.name = "Condutor%d" % index
		add_child(frame)
		frame.position = Plan.BOSS_AT + Vector3(-6.7 if index % 2 == 0 else 6.7, 0, -3.5 if index >= 2 else 2.3)
		_g.cylinder(frame, Vector3.UP * .14, .58, .28, WALL)
		var crown := Node3D.new()
		frame.add_child(crown)
		crown.position.y = .36
		_arena_parts.append(crown)
		if kind == Plan.CISTERN:
			for link in 4:
				var ring := _g.box(crown, Vector3(0, 1.2 - .21 * link, 0), Vector3(.19, .26, .11), CALCITE)
				ring.rotation.y = link * PI * .5
				ring.material_override = Art.material(CALCITE, "ore")
			var sluice := _g.box(crown, Vector3.UP * .07, Vector3(.58, .46, .44), tint)
			sluice.material_override = Art.material(tint, "crystal", false, .45)
		else:
			var crystal := _g.rock(crown, Vector3.UP * .53, Vector3(.59, 1.23, .63), tint)
			crystal.material_override = Art.material(tint, "crystal", false, .63)
			_arena_gems.append(crystal)
		var ray := _g.box(self, Vector3.ZERO, Vector3(.061,.055,1.0), tint)
		ray.material_override = StandardMaterial3D.new()
		ray.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ray.hide()
		_arena_rays.append(ray)

func show_arena(phase: int, warded: bool, channel: bool, pattern: Dictionary = {}) -> void:
	if _arena_phase != phase and phase >= 0:
		_arena_pulse = .92
		if phase > 0 and _arena_phase >= 0 and not _arena_gems.is_empty():
			_fracture_crystals(phase)
	_arena_phase = phase
	_arena_warded = warded
	_arena_channel = channel
	_channel_kind = pattern.get("element", "water" if kind == Plan.CISTERN else "arcane")
	_channel_center = to_local(pattern.at) if pattern.has("slide_from") else Plan.BOSS_AT

func _fracture_crystals(phase: int) -> void:
	for index in _arena_gems.size():
		var crystal := _arena_gems[index]
		crystal.rotation.z += (.26 if index % 2 == 0 else -.26) * phase
		crystal.scale *= Vector3(.84,.71,.84)
		for side in [-1, 1]:
			var from := to_local(crystal.global_position)
			var chip := _g.rock(self, from, Vector3(.16,.33,.15), _arena_tint.lightened(.28))
			chip.material_override = crystal.material_override
			var motion := chip.create_tween().set_parallel()
			motion.tween_property(chip, "position", from + Vector3(side * .62, -.34, .41), .64).set_trans(Tween.TRANS_QUAD)
			motion.tween_property(chip, "rotation:z", side * 2.2, .64)
			motion.tween_property(chip, "scale", Vector3.ONE * .02, .24).set_delay(.40)
			motion.chain().tween_callback(chip.queue_free)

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
	_lid = Node3D.new()
	_lid.position = Vector3(0, .48, -.27)
	_chest.add_child(_lid)
	_g.box(_lid, Vector3(0, 0, .26), Vector3(1.01, .17, .58), tint)
	Geo.marker(_chest, Vector3(0, 1.41, 0), "Acervo recuperado", AMBER)
	_chest.hide()
	_warning = Cue.new()
	add_child(_warning)
	_warning.display({"at": global_position + Vector3(0, 0, -13.2), "heading": Vector3.BACK,
		"shape": "rect", "width": 9.0, "reach": .82, "color": "#f76a42"}, global_position)
	_warning.hide()
	for index in range(4):
		var beam := _g.box(self, Vector3(-6.6 + index * 4.4, .37, -13.2), Vector3(.22, .72, .26), CALCITE)
		beam.material_override = Art.material(CALCITE, "ore")
	_geo_secret(tint)
	for wing in Plan.GATES.size():
		var z: float = Plan.GATES[wing] + 2.7
		var at := Vector3(-7.5, 0, z)
		_g.box(self, at + Vector3.UP * .46, Vector3(.71, .92, .68), WALL)
		_g.box(self, at + Vector3.UP * 1.06, Vector3(.65, .38, .50), CALCITE)
		var head := Node3D.new()
		head.position = at + Vector3.UP * 1.40
		add_child(head)
		_g.box(head, Vector3.ZERO, Vector3(.32, .32, .31), CALCITE)
		_g.box(head, Vector3(.162, .035, 0), Vector3(.033, .052, .169), tint)
		_guardian_heads.append(head)
		var display := Node3D.new()
		display.position = Vector3(7.6, .38, z)
		add_child(display)
		_g.cylinder(display, Vector3.ZERO, .52, .18, WALL, 8)
		var gem := _g.rock(display, Vector3.UP * .25, Vector3(.32, .49, .32), tint)
		gem.material_override = Art.material(tint, "crystal", false, .4)
		_displays.append(display)
		for side: float in [-1.0, 1.0]:
			var mount := Vector3(side * 8.82, 1.08, z + 1.28)
			_g.box(self, mount, Vector3(.22, .52, .3), WALL)
			var flame := _g.rock(self, mount + Vector3.UP * .34, Vector3(.18, .36, .17), AMBER)
			flame.material_override = Art.material(AMBER, "crystal", false, .85)
			flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_torches.append(flame)

func _geo_secret(tint: Color) -> void:
	for index in 4:
		var fragment := _g.rock(self, Plan.SECRET + Vector3((index % 2 - .5) * .73, .40 + index * .12, (index / 2 - .5) * .72), Vector3(.44, .56, .46), tint)
		fragment.material_override = Art.material(tint, "ore", false, .09)
	_g.box(self, Vector3(9.13, .09, -7.3), Vector3(.24, .18, 1.55), WALL.darkened(.31))

func state_changed(stage: int, weights: Vector2i, ratio: Vector3i, coils: int, trap: bool) -> void:
	_wing_stage = stage
	for index in _gates.size():
		var opened := stage >= index + 1
		if _frame_armed[index] == opened:
			_frame_armed[index] = not opened
			_gates[index].set_deferred("collision_layer", 0 if opened else 1)
			if index < _decks.size():
				if _deck_tweens.has(index):
					_deck_tweens[index].kill()
				var motion := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
				motion.tween_property(_decks[index], "position:y", DECK_OPEN if opened else DECK_STOWED, 1.2).set_trans(Tween.TRANS_SINE)
				_deck_tweens[index] = motion
			if index < _gate_visuals.size():
				if _gate_tweens.has(index):
					_gate_tweens[index].kill()
				var tween := create_tween()
				tween.tween_property(_gate_visuals[index], "position:y", 2.70 if opened else 0.0, .46).set_trans(Tween.TRANS_CUBIC)
				_gate_tweens[index] = tween
	if _records == null:
		return
	_routes[0].text = "A · %d N" % weights.x
	_routes[1].text = "B · %d N" % weights.y
	_records.text = "A + B = %d N  ·  B × %d = %d N·m" % [ratio.x, ratio.y, ratio.x * ratio.z]
	if not _chest.visible and stage == 4:
		_open_treasure = false
		_lid.rotation.x = 0.0
	_chest.visible = stage == 4
	if trap and not _warning.visible:
		_cue_age = 0.0
	_warning.visible = trap
	_coil_mask = coils

func show_claim() -> void:
	if not is_instance_valid(_lid) or _open_treasure:
		return
	_open_treasure = true
	create_tween().tween_property(_lid, "rotation:x", -1.23, .43).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	if _room_light == null:
		return
	_ambient_phase += delta
	for index in _deck_tethers.size():
		var anchors := _deck_tethers[index]
		anchors.scale.y = maxf(.14, anchors.position.y - _decks[index].position.y - .09)
	_arena_pulse = move_toward(_arena_pulse, 0.0, delta)
	var blend := 1.0 - exp(-6.0 * delta)
	for index in _torches.size():
		_torches[index].scale.y = 1.0 + .17 * sin(_ambient_phase * 13.0 + index * 1.7)
	for wing in _guardian_heads.size():
		var cleared := _wing_stage >= wing + 1
		_guardian_heads[wing].rotation.y = lerpf(_guardian_heads[wing].rotation.y, -.63 if cleared else .16, blend)
		_displays[wing].position.y = lerpf(_displays[wing].position.y, .80 if cleared else .38, blend)
	var charge := .50 if _arena_warded else .24 if _arena_channel else 0.0
	var glow := 1.20 + charge + (_arena_pulse * .38) + (.44 if _coil_mask > 0 else 0.0)
	var accent := _arena_tint.lerp(Color("#dfb2f1") if kind == Plan.CISTERN else Color("#f2aa74"), maxf(.0,_arena_phase * .28))
	_room_light.light_energy = lerpf(_room_light.light_energy, glow, blend)
	_room_light.light_color = _room_light.light_color.lerp(accent, blend)
	for index in _arena_parts.size():
		var part := _arena_parts[index]
		part.rotation.y = _ambient_phase * (.17 + charge) * (-1 if index % 2 else 1)
		part.position.y = lerpf(part.position.y, .36 + maxf(0, _arena_phase) * .22 + charge + sin(_ambient_phase * 2.8 + index) * .08, blend)
		part.scale.y = lerpf(part.scale.y, 1.0 + _arena_pulse * .28, blend)
		var ray := _arena_rays[index]
		ray.visible = _arena_phase >= 0 and (_arena_channel or _arena_warded) and (index % 2 == 0 or _arena_phase > 0 or _arena_warded)
		if ray.visible:
			var from := to_local(part.global_position) + Vector3.UP * .52
			var destination := _channel_center + Vector3.UP * (1.12 + .14 * sin(_ambient_phase * 5.0 + index))
			var distance := from.distance_to(destination)
			ray.position = from.lerp(destination, .5)
			ray.look_at(to_global(destination))
			ray.scale = Vector3(.72 + absf(sin(_ambient_phase * 9.0 + index)) * .48, .70, distance)
			var tint := Color("#a4eaf0") if _channel_kind in ["water", "ice"] else Color("#f1cb8f") if _channel_kind in ["lightning", "physical"] else Color("#dba2f2")
			ray.material_override.albedo_color = tint.darkened(.18 if _arena_warded else .07)
	for index in _circuits.size():
		var factor := 1.36 if _coil_mask & (1 << index) else 1.0
		_circuits[index].scale.y = lerpf(_circuits[index].scale.y,
			factor + sin(_ambient_phase * 2.7 + index * 1.1) * .056, 1.0 - exp(-6.0 * delta))
	if _warning.visible:
		_cue_age += delta
		_warning.set_remaining(maxf(0.0, 1.14 - _cue_age), 1.14)
