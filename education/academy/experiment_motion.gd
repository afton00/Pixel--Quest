extends RefCounted
## Native presentation of the Academy solver's submitted variables and measured path.

const Art = preload("res://art/surfaces.gd")
const Geo = preload("res://world/geometry.gd")
const Build = preload("res://world/cities/mesh_builder.gd")
const Activity = preload("res://education/academy/activity.gd")
const Solver = preload("res://education/academy/simulator.gd")
const TEAL := Color("#519990")
const GOLD := Color("#edc17e")
const WOOD := Color("#795642")

static func draw(group: Node3D, activity: Activity, reference: Dictionary, values: PackedInt32Array, passed: bool) -> void:
	var tint := TEAL if passed else Color("#f18768")
	var platform := Build.new()
	platform.box(Vector3(.77, .19, .03), Vector3(.19, .19, .19), tint, "crystal", Basis.IDENTITY, .62)
	var parameters: Array = reference.params
	match activity.mechanic:
		"water":
			for index in values.size():
				var at := Vector3((index - 1.0) * .40, 0, 0)
				platform.box(at + Vector3(0, .018, 0), Vector3(.32, .038, .31), WOOD, "wood")
				var level := .30 * clampf(float(values[index]) / maxf(1.0, activity.limit), 0.0, 1.0)
				if level > 0.0:
					var water := _piece(group, at, Vector3(.28, 1.0, .27), TEAL.lerp(GOLD, index * .13), "water")
					water.scale.y = .02
					var flow := group.create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					flow.tween_property(water, "scale:y", level, .72)
					flow.tween_property(water, "position:y", .048 + level * .5, .72)
		"lever", "beam":
			var pivot := Node3D.new()
			group.add_child(pivot)
			pivot.position = Vector3(-.11, .29, .02)
			var board := Geo.new()
			var rail := board.box(pivot, Vector3.ZERO, Vector3(1.04, .072, .11), GOLD)
			rail.material_override = Art.material(GOLD, "metal")
			platform.box(Vector3(-.10, .13, .02), Vector3(.09, .28, .25), WOOD, "wood")
			for index in 2:
				var size := .08 + float(values[index]) * .008
				_piece(pivot, Vector3(-.42 if index == 0 else .42, size * .5 + .04, 0), Vector3(.15, size, .14), tint, "metal")
			var right: float = values[1] * parameters[1]
			var left: float = values[0] * parameters[0] if activity.mechanic == "lever" else parameters[0] * parameters[2]
			var imbalance := (right - left) / maxf(1.0, maxf(left, right))
			group.create_tween().tween_property(pivot, "rotation:z", -.35 * imbalance, .68).set_trans(Tween.TRANS_SINE)
		"ph":
			for index in values.size():
				var reading: int = parameters[values[index]]
				var color := Color("#e19679").lerp(Color("#78c5a3"), clampf(float(reading - 2) / 10.0, 0, 1))
				var at := Vector3((index - 1.0) * .31, .13, 0)
				var vial := _piece(group, at, Vector3(.21, .25, .23), color, "crystal")
				vial.scale.y = .15
				group.create_tween().tween_property(vial, "scale:y", 1.0, .49).set_delay(index * .15).set_trans(Tween.TRANS_SINE)
		"robot":
			var route := Solver.trajectory(reference, values)
			for tile: Vector2i in route.path:
				platform.box(_grid(tile), Vector3(.104, .025, .099), tint, "metal")
			var runner := _piece(group, _grid(route.path[0]) + Vector3.UP * .10, Vector3(.12, .13, .11), GOLD, "metal")
			var path := group.create_tween().set_trans(Tween.TRANS_SINE)
			for index in range(1, route.path.size()):
				path.tween_property(runner, "position", _grid(route.path[index]) + Vector3.UP * .10, .26)
		"shadow":
			platform.box(Vector3(-.50, .15, .06), Vector3(.08, .29, .08), GOLD, "metal")
			var length := clampf(float(parameters[values[0]]) / maxf(1.0, float(parameters.max())), .10, 1.0)
			var shade := _piece(group, Vector3(-.50, .036, .06), Vector3(1.0, .030, .15), Color("#41465a"), "paving")
			shade.scale.x = .05
			var motion := group.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
			motion.tween_property(shade, "scale:x", length, .65)
			motion.tween_property(shade, "position:x", -.50 + length * .5, .65)
		_:
			for index in values.size():
				var height := .04 + values[index] * .028
				var piece := _piece(group, Vector3(-.61 + index * .24, .24 + height * .5, .02), Vector3(.15, height, .19), tint, "linen")
				group.create_tween().tween_property(piece, "position:y", .053 + height * .5, .37 + index * .08).set_trans(Tween.TRANS_QUAD)
	platform.finish(group, 30.0)

static func _grid(tile: Vector2i) -> Vector3:
	return Vector3(-.62 + tile.x * .19, .04, -.31 + tile.y * .14)

static func _piece(parent: Node3D, at: Vector3, bounds: Vector3, tint: Color, material: String) -> MeshInstance3D:
	var result := Geo.new().box(parent, at, bounds, tint)
	result.material_override = Art.material(tint, material)
	result.visibility_range_end = 30.0
	return result
