extends RefCounted
## One indexed surface per static lot or urban block. Vertex attributes carry
## the pigment, pixel texture layer and emission of each architectural piece.

const Art = preload("res://art/surfaces.gd")
const MASONRY = preload("res://world/cities/masonry.gdshader")
static var _material: ShaderMaterial
static var _actor_material: ShaderMaterial
var use_world_coordinates := true
static var _box: Array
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
		for family: String in Art.FAMILIES:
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
	if use_world:
		return _material
	if _actor_material == null:
		_actor_material = _material.duplicate()
		_actor_material.set_shader_parameter("world_coordinates", false)
	return _actor_material
