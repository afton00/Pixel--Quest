extends Node3D

const Geo = preload("res://world/geometry.gd")
const Geometry = preload("res://world/cities/mesh_builder.gd")
const LEFT := 22.05
const RIGHT := 25.84
const NORTH := -44.82
const SOUTH := 7.78
const STONE := Color("#a18d6d")
const MOSS := Color("#687a56")
const AMBER := Color("#e6bf7f")

func build(draw: bool) -> void:
	var mesh := Geometry.new()
	var bend := (LEFT + RIGHT) * .5
	var width := RIGHT - LEFT
	var road_depth := SOUTH - NORTH
	var end := NORTH + 3.70
	Geo.obstacle(self, Vector3(21.06, -.40, 6.0), Vector3(11.06, .80, 3.56))
	Geo.obstacle(self, Vector3(bend, -.40, (NORTH + SOUTH) * .5), Vector3(width, .80, road_depth))
	var barriers := [
		[Vector3((15.82 + LEFT) * .5, 1.08, 4.20), Vector3(LEFT - 15.82, 2.16, .19)],
		[Vector3((15.82 + RIGHT) * .5, 1.08, SOUTH), Vector3(RIGHT - 15.82, 2.16, .19)],
		[Vector3(LEFT, 1.08, (NORTH + 4.19) * .5), Vector3(.19, 2.16, 4.19 - NORTH)],
		[Vector3(RIGHT, 1.08, (end + SOUTH) * .5), Vector3(.19, 2.16, SOUTH - end)],
		[Vector3(bend, 1.08, NORTH), Vector3(width + .20, 2.16, .19)],
		[Vector3(25.92, 1.08, -41.11), Vector3(.49, 2.16, .18)],
		[Vector3(25.92, 1.08, NORTH), Vector3(.49, 2.16, .18)],
	]
	for barrier: Array in barriers:
		var at: Vector3 = barrier[0]
		var size: Vector3 = barrier[1]
		Geo.obstacle(self, at, size)
		if draw:
			mesh.box(Vector3(at.x, .25, at.z), Vector3(size.x, .50, size.z), STONE, "brick")
	if not draw:
		return
	mesh.box(Vector3(21.06, -.27, 6.0), Vector3(11.06, .56, 3.56), MOSS, "moss")
	mesh.box(Vector3(bend, -.27, (NORTH + SOUTH) * .5), Vector3(width, .56, road_depth), MOSS, "moss")
	for x_index in 23:
		mesh.box(Vector3(9 + x_index * .64, .033, 6.0), Vector3(.63, .047, 2.18),
			STONE.darkened(.16 + (x_index % 3) * .05), "paving")
	for segment in 8:
		for row in 10:
			var z := NORTH + .37 + (segment * 10 + row) * .63
			mesh.box(Vector3(bend, .036, z), Vector3(2.19, .047, .60),
				STONE.darkened(.17 + (row % 4) * .028), "paving")
		var post := Vector3(LEFT + .34, 0, NORTH + segment * 6.35 + 1.34)
		mesh.box(post + Vector3.UP * .68, Vector3(.17, 1.37, .18), STONE.darkened(.35), "wood")
		mesh.box(post + Vector3.UP * 1.41, Vector3(.245, .16, .24), AMBER, "crystal", Basis.IDENTITY, .52)
		mesh.finish(self, 37.0)
	mesh.box(Vector3(25.55, .027, -42.92), Vector3(3.18, .045, 2.94), STONE.darkened(.13), "paving")
	mesh.finish(self, 45.0)
	for side: float in [-1.0, 1.0]:
		for tier in 4:
			mesh.box(Vector3(15.90, .22 + tier * .45, 6.0 + side * 1.97),
				Vector3(.69, .43, .68), STONE.lightened(tier * .028), "brick")
		mesh.box(Vector3(15.90, 2.02, 6.0 + side * 1.97), Vector3(.92, .17, .91), STONE, "brick")
		mesh.box(Vector3(15.90, 2.21, 6.0 + side * 1.97), Vector3(.30, .31, .29), AMBER, "crystal", Basis.IDENTITY, .42)
	mesh.finish(self, 42.0)
	Geo.marker(self, Vector3(16.10, 2.40, 6.0), "BAIRRO DO CANAL →", AMBER)
	Geo.marker(self, Vector3(24.1, 2.38, -43), "VALE DO DESPERTAR", AMBER)
