extends RefCounted
## One indexed surface per static lot or urban block. Vertex attributes carry
## the pigment, pixel texture layer and emission of each architectural piece.

const Art = preload("res://art/surfaces.gd")
const MASONRY = preload("res://world/cities/masonry.gdshader")
static var _material: ShaderMaterial
static var _actor_material: ShaderMaterial
var use_world_coordinates := true
static var _box: Array
static var _bevel: Array
static var _beveled_mesh: ArrayMesh
static var _canopy: Array
static var _drums: Dictionary[int, Array] = {}

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _finishes := PackedVector2Array()
var _indices := PackedInt32Array()

func box(at: Vector3, size: Vector3, tint: Color, family: String, turn: Basis = Basis.IDENTITY, glow: float = 0.0) -> void:
	if _box.is_empty():
		_box = BoxMesh.new().get_mesh_arrays()
	_add(_box, Transform3D(turn.scaled_local(size), at), tint, family, glow)

func bevel(at: Vector3, size: Vector3, tint: Color, family: String, turn := Basis.IDENTITY) -> void:
	beveled_mesh()
	_add(_bevel, Transform3D(turn.scaled_local(size), at), tint, family, 0)

static func beveled_mesh() -> ArrayMesh:
	if _bevel.is_empty():
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(-1)
		var perimeter := PackedVector2Array([Vector2(-.32, -.50), Vector2(.32, -.50),
			Vector2(.5, -.32), Vector2(.50, .32), Vector2(.32, .50), Vector2(-.32, .50),
			Vector2(-.50, .32), Vector2(-.50, -.32)])
		for index in perimeter.size():
			var first := perimeter[index]
			var next := perimeter[(index + 1) % perimeter.size()]
			var a := Vector3(first.x, -.40, first.y)
			var b := Vector3(next.x, -.40, next.y)
			var c := Vector3(first.x, .40, first.y)
			var d := Vector3(next.x, .40, next.y)
			var e := Vector3(first.x * .78, .50, first.y * .78)
			var f := Vector3(next.x * .78, .50, next.y * .78)
			var g := Vector3(first.x * .82, -.50, first.y * .82)
			var h := Vector3(next.x * .82, -.50, next.y * .82)
			for vertex: Vector3 in [a, b, c, b, d, c, c, d, e, d, f, e, e, f, Vector3(0, .5, 0),
					g, h, a, h, b, a, h, g, Vector3(0, -.5, 0)]:
				tool.add_vertex(vertex)
		tool.generate_normals()
		tool.index()
		_beveled_mesh = tool.commit()
		_bevel = _beveled_mesh.surface_get_arrays(0)
	return _beveled_mesh

func canopy(at: Vector3, size: Vector3, tint: Color, turn := Basis.IDENTITY) -> void:
	if _canopy.is_empty():
		var form := SphereMesh.new()
		form.radius = .5
		form.height = 1.0
		form.radial_segments = 7
		form.rings = 2
		_canopy = form.get_mesh_arrays()
	_add(_canopy, Transform3D(turn.scaled_local(size), at), tint, "leaves", 0)

func drum(at: Vector3, size: Vector3, tint: Color, family: String, sides: int = 8, turn: Basis = Basis.IDENTITY) -> void:
	if not _drums.has(sides):
		var mesh := CylinderMesh.new()
		mesh.radial_segments = sides
		mesh.rings = 0
		mesh.top_radius = .5
		mesh.bottom_radius = .5
		mesh.height = 1
		_drums[sides] = mesh.get_mesh_arrays()
	_add(_drums[sides], Transform3D(turn.scaled_local(size), at), tint, family, 0)

func _add(arrays: Array, at: Transform3D, tint: Color, family: String, glow: float) -> void:
	var offset := _vertices.size()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var triangles: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var normal_basis := at.basis.inverse().transposed()
	var finish_attributes := Vector2(Art.FAMILIES.find(family), glow)
	for i in points.size():
		_vertices.append(at * points[i])
		_normals.append((normal_basis * normals[i]).normalized())
		_colors.append(tint)
		_finishes.append(finish_attributes)
	for index in triangles:
		_indices.append(offset + index)

func finish(parent: Node3D, range_end: float = 0.0, shadows: bool = true) -> void:
	if _vertices.is_empty():
		return
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV2] = _finishes
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _shared_material(use_world_coordinates))
	var scenery := MeshInstance3D.new()
	scenery.mesh = mesh
	scenery.visibility_range_end = range_end
	if not shadows:
		scenery.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(scenery)
	_vertices.clear()
	_normals.clear()
	_colors.clear()
	_finishes.clear()
	_indices.clear()

static func _shared_material(use_world: bool) -> ShaderMaterial:
	if _material == null:
		var layers: Array[Image] = []
		var density := PackedFloat32Array()
		for family: String in Art.FAMILIES:
			density.append(float(Art.TILE_DENSITY.get(family, .9)))
			var texture := Art.texture(family)
			var pixels := texture.get_image()
			if pixels.is_compressed():
				pixels.decompress()
			pixels.convert(Image.FORMAT_RGBA8)
			pixels.resize(64, 64, Image.INTERPOLATE_NEAREST)
			pixels.generate_mipmaps()
			layers.append(pixels)
		var atlas := Texture2DArray.new()
		atlas.create_from_images(layers)
		_material = ShaderMaterial.new()
		_material.shader = MASONRY
		_material.set_shader_parameter("surfaces", atlas)
		_material.set_shader_parameter("densities", density)
		_material.set_shader_parameter("grass_layer", Art.FAMILIES.find("moss"))
		_material.set_shader_parameter("leaf_layer", Art.FAMILIES.find("leaves"))
	if use_world:
		return _material
	if _actor_material == null:
		_actor_material = _material.duplicate()
		_actor_material.set_shader_parameter("world_coordinates", false)
	return _actor_material
