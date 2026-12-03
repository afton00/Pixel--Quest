extends Node3D

const Layout = preload("res://world/forest/primordial_layout.gd")

const MOSS := Color("#4a6946")
const NEEDLES := Color("#49645a")
const BANK := Color("#91734d")
const DIRT := Color("#826953")
const PATH := Color("#a58d63")
const SILT := Color("#294d43")
const GRID_ORIGIN := Vector2i(Layout.START_X - 1, Layout.START_Z - 1)
const GRID_SIZE := Vector2i(Layout.END_X - Layout.START_X + 3, Layout.END_Z - Layout.START_Z + 3)

var surface: Material
var water: Material

func build(draw: bool) -> void:
	var heights := PackedFloat32Array()
	heights.resize(GRID_SIZE.x * GRID_SIZE.y)
	var palette := PackedColorArray()
	if draw:
		palette.resize(heights.size())
	for row in GRID_SIZE.y:
		for col in GRID_SIZE.x:
			var at := Vector2(GRID_ORIGIN + Vector2i(col, row))
			var index := row * GRID_SIZE.x + col
			var shore := Layout.shore_distance(at)
			heights[index] = Layout.height_at_shore(shore)
			if draw and col > 0 and col < GRID_SIZE.x - 1 and row > 0 and row < GRID_SIZE.y - 1:
				palette[index] = soil_color(at, shore)
	for z in range(Layout.START_Z, Layout.END_Z, Layout.CHUNK):
		for x in range(Layout.START_X, Layout.END_X, Layout.CHUNK):
			var extent := Vector2i(mini(x + Layout.CHUNK, Layout.END_X), mini(z + Layout.CHUNK, Layout.END_Z))
			build_chunk(Rect2i(Vector2i(x, z), extent - Vector2i(x, z)), draw, heights, palette)

func build_chunk(area: Rect2i, draw: bool, heights: PackedFloat32Array, palette: PackedColorArray) -> void:
	var chunk := Node3D.new()
	chunk.name = "Solo_%d_%d" % [area.position.x, area.position.y]
	chunk.position = Vector3(area.position.x, 0, area.position.y)
	add_child(chunk)
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var hues := PackedColorArray()
	var indices := PackedInt32Array()
	var wet := false
	var first := area.position - GRID_ORIGIN
	for local_z in range(area.size.y + 1):
		for local_x in range(area.size.x + 1):
			var index := (first.y + local_z) * GRID_SIZE.x + first.x + local_x
			var height := heights[index]
			vertices.append(Vector3(local_x, height, local_z))
			wet = wet or height < Layout.WATER_HEIGHT
			if draw:
				var gradient_x := heights[index + 1] - heights[index - 1]
				var gradient_z := heights[index + GRID_SIZE.x] - heights[index - GRID_SIZE.x]
				normals.append(Vector3(-gradient_x, 2.0, -gradient_z).normalized())
				hues.append(palette[index])
	var stride := area.size.x + 1
	for z in range(area.size.y):
		for x in range(area.size.x):
			var corner := z * stride + x
			var following := corner + stride
			indices.append_array(PackedInt32Array([corner, corner + 1, following, following, corner + 1, following + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_INDEX] = indices
	if draw:
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = hues
	var landscape := ArrayMesh.new()
	landscape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var body := StaticBody3D.new()
	var collision := CollisionShape3D.new()
	collision.shape = landscape.create_trimesh_shape()
	body.add_child(collision)
	chunk.add_child(body)
	if not draw:
		return
	var ground := MeshInstance3D.new()
	ground.mesh = landscape
	ground.material_override = surface
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(ground)
	if wet:
		var plane := PlaneMesh.new()
		plane.size = Vector2(area.size)
		var waves := MeshInstance3D.new()
		waves.mesh = plane
		waves.position = Vector3(area.size.x * 0.5, Layout.WATER_HEIGHT, area.size.y * 0.5)
		waves.material_override = water
		waves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.add_child(waves)

func soil_color(point: Vector2, shore: float) -> Color:
	if shore < -0.3:
		return SILT
	var striation := sin(point.x * 0.32 + sin(point.y * 0.44)) * cos(point.y * 0.18)
	var base := MOSS.lerp(NEEDLES, 0.5 + striation * 0.5)
	var grade := Layout.paths_at(point)
	if shore <= 1.48:
		base = BANK.lerp(base, smoothstep(0.3, 1.48, shore))
	var main_lane := 1.0 - smoothstep(0.85, 2.08, grade.x)
	var footpath := 1.0 - smoothstep(0.32, 1.20, grade.y)
	return base.lerp(DIRT, footpath * 0.87).lerp(PATH, main_lane * 0.92)
