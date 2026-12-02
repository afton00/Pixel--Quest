extends RefCounted

const SOURCE := "res://assets/voxel/vale_kit.glb"
const CARVED = preload("res://shaders/carved.gdshader")
const OUTLINE = preload("res://shaders/ink.gdshader")
const PROFILE_NAMES: Array[String] = ["Vigia da Cinza", "Batedor do Musgo"]
const AMBER := Color("#c36545")
const SAGE := Color("#669064")
static var meshes: Dictionary[StringName, Mesh] = {}
static var materials: Dictionary = {}
static var ink: ShaderMaterial

static func part(parent: Node3D, piece: StringName, accent: Color = AMBER) -> MeshInstance3D:
	if meshes.is_empty():
		var source: PackedScene = load(SOURCE)
		var components: Node = source.instantiate()
		for node in components.find_children("*", "MeshInstance3D", true, false):
			var model := node as MeshInstance3D
			meshes[model.name] = model.mesh
		components.free()
	var paint_node := MeshInstance3D.new()
	paint_node.name = piece
	paint_node.mesh = meshes.get(piece)
	if paint_node.mesh == null:
		push_error("Peça Blender ausente: %s" % piece)
		parent.add_child(paint_node)
		return paint_node
	paint(paint_node, accent)
	if ink == null:
		ink = ShaderMaterial.new()
		ink.shader = OUTLINE
	paint_node.material_overlay = ink
	parent.add_child(paint_node)
	return paint_node

static func paint(instance: MeshInstance3D, accent: Color) -> void:
	for index in range(instance.mesh.get_surface_count()):
		var base := instance.mesh.surface_get_material(index) as StandardMaterial3D
		if base == null:
			continue
		var pigment := base.albedo_color
		if base.resource_name == "Cloth":
			pigment = accent
		elif base.resource_name == "Hem":
			pigment = accent.darkened(0.37)
		var lum := 0.55 if base.resource_name in ["Lantern", "Crystal", "Violet"] else 0.0
		var grit := 0.105 if base.resource_name in ["Skin", "SkinLight", "CopperSkin", "White", "Eye"] else 0.16
		instance.set_surface_override_material(index, material(pigment, lum, 48.0, grit))

static func material(color: Color, glow: float = 0.0, density: float = 51.0, grain: float = 0.27) -> ShaderMaterial:
	var key := [color, glow, density, grain]
	if not materials.has(key):
		var surface := ShaderMaterial.new()
		surface.shader = CARVED
		surface.set_shader_parameter("pigment", color)
		surface.set_shader_parameter("glow", glow)
		surface.set_shader_parameter("density", density)
		surface.set_shader_parameter("grain", grain)
		materials[key] = surface
	return materials[key]
