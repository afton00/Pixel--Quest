extends RefCounted

const Art = preload("res://art/surfaces.gd")
var scenery: bool = false
var family_override: String = ""
var materials: Dictionary[Color, StandardMaterial3D] = {}

func material(color: Color) -> StandardMaterial3D:
	if not materials.has(color):
		var surface := StandardMaterial3D.new()
		surface.albedo_color = color
		surface.roughness = 0.88
		materials[color] = surface
	return materials[color]

func box(parent: Node3D, center: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return put(parent, center, mesh, color)

func rock(parent: Node3D, center: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.36
	mesh.bottom_radius = 0.54
	mesh.height = 1.0
	mesh.radial_segments = 5
	var piece := put(parent, center, mesh, color)
	piece.scale = size
	return piece

func cylinder(parent: Node3D, center: Vector3, radius: float, height: float, color: Color, sides: int = 8) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	return put(parent, center, mesh, color)

func put(parent: Node3D, center: Vector3, mesh: PrimitiveMesh, color: Color) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	if scenery:
		var finish := family_override
		if finish.is_empty():
			finish = "cliff" if color.s < .20 else ("moss" if color.g > color.r and color.g > color.b else "wood")
		instance.material_override = Art.material(color, finish, true)
	else:
		instance.material_override = material(color)
	instance.position = center
	parent.add_child(instance)
	return instance

static func obstacle(parent: Node3D, center: Vector3, size: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = center
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)
	return body

static func marker(parent: Node3D, at: Vector3, title: String, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = title
	label.position = at
	label.font_size = 37
	label.pixel_size = 0.0049
	label.modulate = color
	label.outline_modulate = Color("#142425")
	label.outline_size = 11
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	parent.add_child(label)
	return label
