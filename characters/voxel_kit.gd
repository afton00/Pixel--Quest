extends RefCounted

const SOURCE := "res://assets/voxel/vale_kit.glb"
const Art = preload("res://art/surfaces.gd")
const OUTLINE = preload("res://shaders/ink.gdshader")
const PROFILE_NAMES: Array[String] = ["Vigia da Cinza", "Batedor do Musgo"]
const AMBER := Color("#c36545")
const SAGE := Color("#669064")
static var meshes: Dictionary[StringName, Mesh] = {}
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
		ink.set_shader_parameter("width", .0095)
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
		var family := Art.part_family(base.resource_name)
		var grit := .34 if family == "skin" else .87
		var tile := 1.86 if family in ["hair", "metal", "leather"] else 1.18
		instance.set_surface_override_material(index, Art.material(pigment, family, false, lum * .64, grit, tile))

static func material(color: Color, glow: float = 0.0, density: float = 51.0, grain: float = 0.27) -> ShaderMaterial:
	return Art.material(color, "crystal" if glow > 0 else "cliff", false, glow, maxf(grain, .60), density / 34.0)

static func outline(object: MeshInstance3D) -> void:
	if ink == null:
		ink = ShaderMaterial.new()
		ink.shader = OUTLINE
		ink.set_shader_parameter("width", .0095)
	object.material_overlay = ink
