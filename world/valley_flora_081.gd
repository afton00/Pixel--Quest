extends Node3D

const Build = preload("res://world/cities/mesh_builder.gd")
const STARTS := [Vector2(-6.85, 1.12), Vector2(-7.75, 4.9), Vector2(-6.45, 6.8),
	Vector2(2.61, 3.22), Vector2(5.10, 3.35), Vector2(7.3, .24), Vector2(7.2, 4.66),
	Vector2(-6.53, -3.07), Vector2(-7.71, -1.85), Vector2(3.12, -1.76),
	Vector2(8.25, -4.43), Vector2(-3.81, 5.63)]
const CROWNS := [Color("#607f42"), Color("#5b855a"), Color("#8b8e48"), Color("#437363")]
const BARK := Color("#69503c")

func tree(at: Vector3, height: float, index: int) -> void:
	var tree_node := Node3D.new()
	tree_node.position = at
	tree_node.rotation.y = index * 2.39
	tree_node.scale = Vector3.ONE * height
	add_child(tree_node)
	var mesh := Build.new()
	mesh.use_world_coordinates = false
	var type := index % CROWNS.size()
	var pigment: Color = CROWNS[type]
	var rise: float = [2.05, 2.85, 2.35, 3.15][type]
	var span: float = [1.22, .84, 1.42, .70][type]
	var bend := -0.18 + type * .12
	stem(mesh, Vector3.ZERO, Vector3(bend, rise * .83, .03), .29 - type * .018, BARK)
	stem(mesh, Vector3(bend * .60, rise * .67, .03), Vector3(bend * 1.9, rise * 1.02, .02), .16, BARK.lightened(.11))
	for i in range(4):
		var theta := i * TAU / 4.0 + type * .24
		var ray := Vector3(cos(theta), 0, sin(theta))
		stem(mesh, ray * .48 + Vector3.UP * .04, Vector3.UP * (.23 - i * .019), .11, BARK.darkened(.14))
		var tip := ray * (span * (.54 + i * .08)) + Vector3(bend, rise * (.82 + i * .059), 0)
		stem(mesh, Vector3(0, rise * (.48 + i * .065), 0), tip, .10, BARK.lightened(i * .035))
		var tier := 1.15 if type == 3 else .78
		mesh.canopy(tip + Vector3.UP * .17, Vector3(span * 1.27, tier, span * 1.31), pigment.darkened(.28 - i * .051))
		mesh.canopy(tip + .32 * ray + Vector3.UP * .41,
			Vector3(span * .81, tier * .75, span * .84), pigment.lightened(.045 + i * .023))
		for spray in range(3):
			var axis := Basis(Vector3.UP, spray * 1.65) * ray
			mesh.canopy(tip + axis * span * .38 + Vector3.UP * (.14 + spray * .11),
				Vector3(span * .48, tier * .53, span * .49), pigment.darkened(.19 - spray * .08))
	mesh.canopy(Vector3(bend, rise + .40, 0), Vector3(span * 1.51, .92, span * 1.45), pigment.lightened(.17))
	mesh.finish(tree_node, 48.0)

func stem(mesh: Build, base: Vector3, tip: Vector3, width: float, tint: Color) -> void:
	var axis := (tip - base).normalized()
	var turn := Basis(Quaternion(Vector3.UP, axis))
	mesh.bevel((base + tip) * .5, Vector3(width, base.distance_to(tip), width * .84), tint, "bark", turn)

func understory() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 81057
	var seedling := Build.new()
	seedling.use_world_coordinates = false
	var pigments := [Color("#7f9c56"), Color("#4d8054"), Color("#aaa859"), Color("#54775c")]
	for center: Vector2 in STARTS:
		for index in 10:
			var offset := Vector2.from_angle(rng.randf_range(-PI, PI)) * rng.randf_range(.05, .73)
			var origin := Vector3(center.x + offset.x, 0.018, center.y + offset.y)
			var scale := rng.randf_range(.63, 1.12)
			var tint: Color = pigments[rng.randi_range(0, pigments.size() - 1)]
			for frond in 3:
				var heading := rng.randf_range(-PI, PI)
				var rot := Basis(Vector3.UP, heading) * Basis(Vector3.BACK, -.58)
				seedling.bevel(origin + Vector3.UP * (.15 * scale), Vector3(.06, .29, .024) * scale,
					tint.darkened(frond * .075), "leaves", rot)
			if index % 4 == 0:
				seedling.drum(origin + Vector3.UP * .265 * scale, Vector3(.094, .042, .094) * scale,
					Color("#e4ae6a") if index % 8 == 0 else Color("#d4cdb1"), "petals", 5)
	seedling.finish(self, 24.0, false)
