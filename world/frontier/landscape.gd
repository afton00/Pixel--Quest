extends Node3D

const Ambient = preload("res://world/frontier/ambient.gd")
const Layout = preload("res://world/frontier/layout.gd")
const Structures = preload("res://world/frontier/structures.gd")
const Geo = preload("res://world/geometry.gd")
const STONE = preload("res://world/frontier/stone.gdshader")
const FOREST_KIT = preload("res://world/forest/primordial_kit.glb")
const FOREST_SURFACE = preload("res://world/forest/primordial_surface.gdshader")
const FOREST_FIBER = preload("res://world/forest/primordial_fiber.png")
const GROUND = preload("res://world/frontier/ground.gdshader")
const WATER = preload("res://world/forest/primordial_water.gdshader")
const WATER_PATTERN = preload("res://world/forest/primordial_dapple.png")
const CHUNK := 16
const SAMPLE_STEP := 2
const COLLISION_RANGE := 34.0
const VISUAL_RANGE := 52.0

@export var layout: Layout

var chunks: Dictionary[Vector2i, Node3D] = {}
var drawing := false
var flood := 0.0
var pools: Dictionary[Vector2i, MeshInstance3D] = {}
var surface: ShaderMaterial
var water: ShaderMaterial
var foliage: StandardMaterial3D
var rock_surface: ShaderMaterial
var timber: ShaderMaterial
var grove_surface: ShaderMaterial
var prototype: Dictionary[String, Mesh] = {}
var rocks: CylinderMesh
var box := BoxMesh.new()
var architecture: Structures
var ambient: Ambient
var _last_cells: Array[Vector2i] = []
var _pending_chunks: Array[Vector2i] = []

func build(draw: bool) -> void:
	position = Vector3(layout.origin.x, 0.0, layout.origin.y)
	drawing = draw
	architecture = Structures.new(layout, draw)
	place_boundaries()
	if not draw:
		return
	surface = ShaderMaterial.new()
	surface.shader = GROUND
	surface.set_shader_parameter("marks", layout.pattern)
	surface.set_shader_parameter("track_color", layout.path_color)
	surface.set_shader_parameter("cold_height", 13.4 if layout.biome == Layout.Biome.ALPINE else 90.0)
	water = ShaderMaterial.new()
	water.shader = WATER
	water.set_shader_parameter("ripples", WATER_PATTERN)
	water.set_shader_parameter("spring", layout.water_color.darkened(.25))
	water.set_shader_parameter("glint", layout.water_color.lightened(.28))
	foliage = StandardMaterial3D.new()
	foliage.vertex_color_use_as_albedo = true
	foliage.vertex_color_is_srgb = true
	foliage.roughness = .91
	rocks = CylinderMesh.new()
	rocks.top_radius = .41
	rocks.bottom_radius = .57
	rocks.radial_segments = 5
	rocks.rings = 0
	rock_surface = ShaderMaterial.new()
	rock_surface.shader = STONE
	rock_surface.set_shader_parameter("marks", layout.pattern)
	rock_surface.set_shader_parameter("strata_strength", .9 if layout.biome == Layout.Biome.CANYON else .24)
	if layout.biome in [Layout.Biome.WOODLAND, Layout.Biome.LOWLAND]:
		var kit := FOREST_KIT.instantiate()
		for mesh: MeshInstance3D in kit.find_children("*", "MeshInstance3D", true, false):
			prototype[mesh.name] = mesh.mesh
		kit.free()
		timber = leaf_material(FOREST_FIBER, Color("#604837"), 0.0, .96)
		grove_surface = leaf_material(WATER_PATTERN, Color("#cad9c2"), .13, 1.04)
	ambient = Ambient.new()
	add_child(ambient)
	ambient.populate(layout)

func leaf_material(texture: Texture2D, tint: Color, bend: float, repeat_scale: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = FOREST_SURFACE
	material.set_shader_parameter("marks", texture)
	material.set_shader_parameter("pigment", tint)
	material.set_shader_parameter("bend", bend)
	material.set_shader_parameter("repeat_scale", repeat_scale)
	return material

func atmosphere(focus: Vector3, epoch: float, state: Dictionary) -> void:
	if not drawing:
		return
	ambient.follow(focus, epoch, state)
	if grove_surface != null:
		grove_surface.set_shader_parameter("wind", state.get("wind", 0.0))
	if layout.biome == Layout.Biome.WETLAND:
		flood = float(state.get("rain", 0.0)) * .24
		for pool: MeshInstance3D in pools.values():
			pool.position.y = layout.waterline + flood
	for index in range(architecture.wheels.size() - 1, -1, -1):
		var wheel := architecture.wheels[index]
		if is_instance_valid(wheel):
			wheel.rotation.x = fposmod(epoch * -1.22, TAU)
		else:
			architecture.wheels.remove_at(index)

func stream_at(anchors: Array[Vector3]) -> void:
	var cells: Array[Vector2i] = []
	for anchor in anchors:
		var here := layout.local_at(anchor) / CHUNK
		var key := Vector2i(floori(here.x), floori(here.y))
		if key not in cells:
			cells.append(key)
	if cells != _last_cells:
		_last_cells = cells
		plan_chunks(cells)
	finish_chunks(2)

func plan_chunks(cells: Array[Vector2i]) -> void:
	_pending_chunks.clear()
	var needed: Dictionary[Vector2i, bool] = {}
	var count := Vector2i(ceili(float(layout.extent.x) / CHUNK), ceili(float(layout.extent.y) / CHUNK))
	var radius := chunk_radius()
	for center in cells:
		for z in range(maxi(0, center.y - radius), mini(count.y, center.y + radius + 1)):
			for x in range(maxi(0, center.x - radius), mini(count.x, center.x + radius + 1)):
				var cell := Vector2i(x, z)
				if Vector2(cell - center).length_squared() <= radius * radius + 1:
					needed[cell] = true
	for cell: Vector2i in chunks.keys():
		if not needed.has(cell):
			var removed := chunks[cell]
			chunks.erase(cell)
			pools.erase(cell)
			remove_child(removed)
			removed.queue_free()
	for cell: Vector2i in needed:
		if chunks.has(cell):
			continue
		var immediate := false
		for center in cells:
			var offset := (cell - center).abs()
			if maxi(offset.x, offset.y) <= 1:
				immediate = true
				break
		if immediate:
			build_chunk(cell)
		else:
			_pending_chunks.append(cell)

func finish_chunks(budget: int) -> void:
	for index in mini(budget, _pending_chunks.size()):
		var cell: Vector2i = _pending_chunks.pop_front()
		build_chunk(cell)

func chunk_radius() -> int:
	return ceili((VISUAL_RANGE if drawing else COLLISION_RANGE) / CHUNK)

func build_chunk(cell: Vector2i) -> void:
	var start := cell * CHUNK
	var end := (start + Vector2i.ONE * CHUNK).min(layout.extent)
	var chunk := Node3D.new()
	chunk.name = "Parcela_%d_%d" % [cell.x, cell.y]
	chunk.position = Vector3(start.x, 0, start.y)
	add_child(chunk)
	chunks[cell] = chunk
	var mesh := terrain_mesh(start, end)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	chunk.add_child(body)
	add_navigation(chunk, mesh)
	var area := Rect2(Vector2(start), Vector2(end - start))
	for item in layout.structures:
		if area.has_point(item.at):
			architecture.place(chunk, item, Vector2(start))
	for index in layout.stations.size():
		if area.has_point(layout.stations[index]):
			architecture.station(chunk, index, Vector2(start))
	decorate(chunk, area, cell)
	if not drawing:
		return
	var earth := MeshInstance3D.new()
	earth.name = "Relevo"
	earth.mesh = mesh
	earth.material_override = surface
	earth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(earth)
	if not layout.watercourse.is_empty() and _near_water(area):
		var plane := PlaneMesh.new()
		plane.size = area.size
		var flow := MeshInstance3D.new()
		flow.mesh = plane
		flow.position = Vector3(area.size.x * .5, layout.waterline + flood, area.size.y * .5)
		pools[cell] = flow
		flow.material_override = water
		flow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.add_child(flow)

func add_navigation(chunk: Node3D, terrain: ArrayMesh) -> void:
	var data := terrain.surface_get_arrays(0)
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var navigation := NavigationMesh.new()
	navigation.vertices = vertices
	var offset := Vector2(chunk.position.x, chunk.position.z)
	for triangle in range(0, indices.size(), 3):
		var a: Vector3 = vertices[indices[triangle]]
		var b: Vector3 = vertices[indices[triangle + 1]]
		var c: Vector3 = vertices[indices[triangle + 2]]
		var center := (a + b + c) / 3.0
		var slope := absf((c - a).cross(b - a).normalized().y)
		if slope > .72 and center.y >= layout.waterline - .15 and not near_building(offset + Vector2(center.x, center.z)):
			navigation.add_polygon(PackedInt32Array([indices[triangle], indices[triangle + 1], indices[triangle + 2]]))
	if navigation.get_polygon_count() == 0:
		return
	var region := NavigationRegion3D.new()
	region.navigation_mesh = navigation
	chunk.add_child(region)

func _near_water(area: Rect2) -> bool:
	var upper := layout.waterline + (.24 if layout.biome == Layout.Biome.WETLAND else 0.0)
	for z in range(0, int(area.size.y) + 1, SAMPLE_STEP):
		for x in range(0, int(area.size.x) + 1, SAMPLE_STEP):
			var point := area.position + Vector2(x, z)
			if layout.elevation(point) < upper:
				return true
	return false

func terrain_mesh(start: Vector2i, end: Vector2i) -> ArrayMesh:
	var width: int = (end.x - start.x) / SAMPLE_STEP + 1
	var rows: int = (end.y - start.y) / SAMPLE_STEP + 1
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for z in rows:
		for x in width:
			var local := Vector2(x, z) * SAMPLE_STEP
			var sample := Vector2(start) + local
			var height := layout.elevation(sample)
			points.append(Vector3(local.x, height, local.y))
			if drawing:
				var dx := layout.elevation(sample + Vector2.RIGHT) - layout.elevation(sample + Vector2.LEFT)
				var dz := layout.elevation(sample + Vector2.DOWN) - layout.elevation(sample + Vector2.UP)
				normals.append(Vector3(-dx, 2.0, -dz).normalized())
				colors.append(terrain_tint(sample, height))
			if x < width - 1 and z < rows - 1:
				var offset := z * width + x
				indices.append_array(PackedInt32Array([offset, offset + 1, offset + width,
					offset + width, offset + 1, offset + width + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = indices
	if drawing:
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
	var result := ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result

func terrain_tint(at: Vector2, height: float) -> Color:
	var swatch := layout.ground_color
	var lanes := layout.road_distance(at)
	var drift := .5 + .5 * sin(at.x * .24) * cos(at.y * .13)
	swatch = swatch.lerp(layout.rock_color, drift * .34)
	if layout.biome == Layout.Biome.CANYON:
		var band := fposmod(floorf(height / 1.8), 3.0) / 2.0
		swatch = swatch.lerp(layout.rock_color.darkened(.23), band * .69)
	elif height < layout.waterline + .38:
		swatch = swatch.lerp(layout.path_color.lightened(.2), .6)
	var distance_main := Layout.distance_to_line(at, layout.main_road)
	swatch.a = maxf(.82 * (1.0 - smoothstep(.46, 1.8, lanes)), 1.0 - smoothstep(.95, 3.05, distance_main))
	return swatch

func decorate(chunk: Node3D, area: Rect2, cell: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = layout.seed_value + cell.x * 1031 + cell.y * 4397
	var blocks: Array[Transform3D] = []
	var colors := PackedColorArray()
	var boulders: Array[Transform3D] = []
	var stone := PackedColorArray()
	var trees: Array[Transform3D] = []
	var leaves := PackedColorArray()
	var sprouts: Array[Transform3D] = []
	var fronds := PackedColorArray()
	var woodland := layout.biome == Layout.Biome.WOODLAND
	var grove := woodland or layout.biome == Layout.Biome.LOWLAND
	var trunks := StaticBody3D.new() if grove else null
	if trunks != null:
		chunk.add_child(trunks)
	for index in (63 if woodland else 39):
		var local := Vector2(rng.randf_range(.15, area.size.x - .15), rng.randf_range(.15, area.size.y - .15))
		var point := area.position + local
		var grade := layout.elevation(point)
		var from_road := layout.road_distance(point)
		if from_road < 1.4 or near_building(point):
			continue
		var at := Vector3(local.x, grade, local.y)
		var yaw := rng.randf_range(0, TAU)
		var size := rng.randf_range(.65, 1.45)
		if grade < layout.waterline - .44:
			continue
		var tall := index % (4 if woodland else 7) == 0 and from_road > 3.0
		if tall and grade > layout.waterline and grove:
			var crown_scale := size * (1.15 if woodland else .87)
			var trunk := CollisionShape3D.new()
			var capsule := CylinderShape3D.new()
			capsule.radius = .31 * crown_scale
			capsule.height = 2.6 * crown_scale
			trunk.position = at + Vector3.UP * capsule.height * .5
			trunk.shape = capsule
			trunks.add_child(trunk)
			if drawing:
				prop(trees, leaves, at, Vector3(crown_scale * .87, crown_scale, crown_scale * .88),
					layout.leaf_color.lerp(Color("#304b35"), float(index % 3) * .17), yaw)
		elif not drawing:
			continue
		elif tall and layout.biome in [Layout.Biome.ALPINE, Layout.Biome.CANYON]:
			var cliff := layout.biome == Layout.Biome.CANYON
			var height := size * (1.85 + index % 3 * .95) if cliff else size * (1.0 + index % 4 * .66)
			var width := size * (3.5 if cliff else 2.15)
			var hue := Color("#b0c4cd") if grade > 14.2 and not cliff else layout.rock_color
			prop(boulders, stone, at + Vector3.UP * (height * .24), Vector3(width, height, width * .73), hue, yaw)
			if index % 3 == 0:
				prop(boulders, stone, at + Vector3(width * .34, height * .83, .19),
					Vector3(width * .79, height * 1.1, width * .71), hue.darkened(.12), yaw * .57)
		elif layout.biome == Layout.Biome.WETLAND and layout.shore(point) < 3.7:
			for leaf in range(4):
				var stem := Vector3((leaf - 1) * .10, size * .40, (leaf - 1) * .075)
				var reed := layout.leaf_color.lightened(.1 + leaf * .042)
				prop(blocks, colors, at + stem, Vector3(.055, size * .80, .061), reed, yaw)
				if leaf % 2 == 0:
					prop(blocks, colors, at + stem + Vector3.UP * size * .43, Vector3(.09, .18, .097), Color("#8d6e44"), yaw)
		elif not prototype.is_empty() and index % 3 == 0:
			prop(sprouts, fronds, at, Vector3.ONE * (.28 + size * .54), layout.leaf_color.lightened(drift(index)), yaw)
		else:
			var tuft := Vector3(size * .32, size * .17, size * .23)
			prop(blocks, colors, at + Vector3.UP * tuft.y * .25, tuft, layout.leaf_color.darkened(drift(index)), yaw)
	if not drawing:
		return
	batch(chunk, blocks, colors, box, foliage, 0.0, 38.0)
	batch(chunk, boulders, stone, rocks, rock_surface, 0.0, 76.0)
	if not trees.is_empty():
		batch(chunk, trees, leaves, prototype.Tronco, timber, 0.0, 63.0)
		batch(chunk, trees, leaves, prototype.Copa, grove_surface, 0.0, 29.0, true)
		batch(chunk, trees, leaves, prototype.CopaBaixa, grove_surface, 29.0, 64.0)
	if not sprouts.is_empty():
		batch(chunk, sprouts, fronds, prototype.Samambaia, grove_surface, 0.0, 25.0)

func drift(index: int) -> float:
	return float(index % 4) * .055

func near_building(point: Vector2) -> bool:
	for structure in layout.structures:
		if point.distance_squared_to(structure.at) < 18.0:
			return true
	return false

func prop(transforms: Array[Transform3D], hues: PackedColorArray, at: Vector3, size: Vector3, tint: Color, turn: float) -> void:
	transforms.append(Transform3D(Basis(Vector3.UP, turn).scaled_local(size), at))
	hues.append(tint)

func batch(chunk: Node3D, transforms: Array[Transform3D], hues: PackedColorArray, mesh: Mesh,
		material: Material, near: float, far: float, casts_shadow: bool = false) -> void:
	if transforms.is_empty():
		return
	var set := MultiMesh.new()
	set.transform_format = MultiMesh.TRANSFORM_3D
	set.use_colors = true
	set.mesh = mesh
	set.instance_count = transforms.size()
	for index in transforms.size():
		set.set_instance_transform(index, transforms[index])
		set.set_instance_color(index, hues[index])
	var model := MultiMeshInstance3D.new()
	model.multimesh = set
	model.material_override = material
	model.visibility_range_begin = near
	model.visibility_range_end = far
	model.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(model)

func place_boundaries() -> void:
	for edge: String in ["north", "south", "east", "west"]:
		var horizontal := edge in ["north", "south"]
		var length := float(layout.extent.x if horizontal else layout.extent.y)
		var gap: Vector2 = layout.openings.get(edge, Vector2.ZERO)
		if gap == Vector2.ZERO:
			boundary(edge, 0.0, length)
		else:
			boundary(edge, 0.0, gap.x)
			boundary(edge, gap.y, length)

func boundary(edge: String, from: float, to: float) -> void:
	var mid := (to + from) * .5
	match edge:
		"north": Geo.obstacle(self, Vector3(mid, 16, .40), Vector3(to - from, 36, .8))
		"south": Geo.obstacle(self, Vector3(mid, 16, layout.extent.y - .40), Vector3(to - from, 36, .8))
		"west": Geo.obstacle(self, Vector3(.40, 16, mid), Vector3(.8, 36, to - from))
		"east": Geo.obstacle(self, Vector3(layout.extent.x - .40, 16, mid), Vector3(.8, 36, to - from))
