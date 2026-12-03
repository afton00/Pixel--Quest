extends Node3D

const Layout = preload("res://world/forest/primordial_layout.gd")
const Kit: PackedScene = preload("res://world/forest/primordial_kit.glb")
const CANOPIES := [Color("#43694a"), Color("#4c7553"), Color("#567d5c"), Color("#637e48"),
	Color("#3d7268"), Color("#79635c"), Color("#806c4c")]
const UNDERGROWTH := [Color("#567d4d"), Color("#6c8a4e"), Color("#8b8a5c"), Color("#44876b")]

var prototype: Dictionary[String, Mesh] = {}
var foliage: ShaderMaterial
var small_foliage: ShaderMaterial
var bark: ShaderMaterial
var stone: ShaderMaterial

func build(draw: bool) -> void:
	if draw:
		var source := Kit.instantiate()
		for part in source.find_children("*", "MeshInstance3D", true, false):
			prototype[part.name] = part.mesh
		source.free()
	for z in range(Layout.START_Z, Layout.END_Z, Layout.CHUNK):
		for x in range(Layout.START_X, Layout.END_X, Layout.CHUNK):
			var chunk := Node3D.new()
			chunk.position = Vector3(x, 0, z)
			chunk.name = "Bosque_%d_%d" % [x, z]
			add_child(chunk)
			var size := Vector2(
				mini(Layout.CHUNK, Layout.END_X - x),
				mini(Layout.CHUNK, Layout.END_Z - z))
			build_chunk(chunk, Vector2i(x, z), size, draw)

func build_chunk(chunk: Node3D, origin: Vector2i, size: Vector2, draw: bool) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 718463 + origin.x * 31 + origin.y * 103
	var trees: Array[Transform3D] = []
	var crowns: Array[Color] = []
	var sprouts: Array[Transform3D] = []
	var greens: Array[Color] = []
	var rocks: Array[Transform3D] = []
	var minerals: Array[Color] = []
	var body := StaticBody3D.new()
	body.name = "Troncos"
	chunk.add_child(body)
	for row in range(5):
		for column in range(5):
			var at := Vector2((column + random.randf_range(0.14, 0.86)) / 5.0 * size.x,
				(row + random.randf_range(0.14, 0.86)) / 5.0 * size.y)
			var point := Vector2(origin) + at
			var scale := random.randf_range(0.79, 1.45)
			var orientation := random.randf_range(-PI, PI)
			var canopy: Color = CANOPIES[random.randi_range(0, CANOPIES.size() - 1)]
			if blocked_by_structure(point) or not Layout.can_grow(point, scale * 0.65):
				continue
			trees.append(Transform3D(Basis(Vector3.UP, orientation).scaled(Vector3(scale * .90, scale, scale * .90)),
				Vector3(at.x, Layout.ground_height(point), at.y)))
			crowns.append(canopy)
			var shape := CylinderShape3D.new()
			shape.radius = 0.31 * scale
			shape.height = 2.8 * scale
			var trunk := CollisionShape3D.new()
			trunk.shape = shape
			trunk.position = trees[-1].origin + Vector3.UP * shape.height * 0.5
			body.add_child(trunk)
	if not draw:
		return
	for i in range(38):
		var at := Vector2(random.randf_range(0.05, size.x), random.randf_range(0.05, size.y))
		var point := Vector2(origin) + at
		if blocked_by_structure(point) or not Layout.can_grow(point, -0.22):
			continue
		var scale := random.randf_range(0.72, 1.58)
		var at_ground := Vector3(at.x, Layout.ground_height(point), at.y)
		var transform := Transform3D(Basis(Vector3.UP, random.randf_range(-PI, PI)).scaled(Vector3.ONE * scale), at_ground)
		if i % 4 == 0:
			rocks.append(transform)
			minerals.append(Color("#b7b9a8") if i % 8 else Color("#a9aa89"))
		else:
			sprouts.append(transform)
			greens.append(UNDERGROWTH[random.randi_range(0, UNDERGROWTH.size() - 1)])
	var bounds := AABB(Vector3(-3, -1, -3), Vector3(size.x + 6, 8.0, size.y + 6))
	batch(chunk, "Lenho", "Tronco", trees, [], bark, bounds, 0.0, 53.0)
	batch(chunk, "CopaDetalhe", "Copa", trees, crowns, foliage, bounds, 0.0, 27.0)
	batch(chunk, "CopaDistante", "CopaBaixa", trees, crowns, foliage, bounds, 27.0, 59.0)
	batch(chunk, "Samambaias", "Samambaia", sprouts, greens, small_foliage, bounds, 0.0, 22.0)
	batch(chunk, "Seixos", "Seixo", rocks, minerals, stone, bounds, 0.0, 27.0)

func blocked_by_structure(point: Vector2) -> bool:
	# Keep the caves' passage and the escarpment free of tree colliders.
	return Rect2(23, 93, 15, 23).has_point(point) or Rect2(-33, 88, 10, 11).has_point(point)

func batch(parent: Node3D, label: String, mesh_key: String, transforms: Array[Transform3D], colors: Array[Color],
		material: ShaderMaterial, bounds: AABB, near_range: float, far_range: float) -> void:
	if transforms.is_empty():
		return
	var mesh: Mesh = prototype.get(mesh_key)
	if mesh == null:
		push_error("Malha primordial ausente: " + mesh_key)
		return
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = not colors.is_empty()
	multimesh.mesh = mesh
	multimesh.custom_aabb = bounds
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
		if multimesh.use_colors:
			multimesh.set_instance_color(i, colors[i])
	var instance := MultiMeshInstance3D.new()
	instance.name = label
	instance.multimesh = multimesh
	instance.material_override = material
	instance.visibility_range_begin = near_range
	instance.visibility_range_end = far_range
	if mesh_key in ["CopaBaixa", "Samambaia", "Seixo"]:
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
