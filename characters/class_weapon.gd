extends RefCounted

const Geometry = preload("res://world/geometry.gd")

static func make(socket: Node3D, class_id: String) -> MeshInstance3D:
	var root := MeshInstance3D.new()
	socket.add_child(root)
	var parts := Geometry.new()
	parts.scenery = true
	parts.family_override = "wood"
	if class_id == "explorer":
		root.name = "Bow"
		var grip := Color("#6e452e")
		var wood := Color("#ae8054")
		parts.box(root, Vector3.ZERO, Vector3(.09, .26, .1), grip)
		for side in [-1.0, 1.0]:
			var limb := parts.box(root, Vector3(.09, side * .31, 0), Vector3(.09, .40, .065), wood)
			limb.rotation.z = -side * .36
			parts.box(root, Vector3(.20, side * .51, 0), Vector3(.14, .10, .055), wood)
		parts.box(root, Vector3(.255, 0, 0), Vector3(.014, 1.04, .018), Color("#dfd2a0"))
	else:
		root.name = "ArcaneStaff"
		parts.box(root, Vector3(0, .12, 0), Vector3(.08, 1.2, .08), Color("#5d465c"))
		parts.family_override = "crystal"
		parts.box(root, Vector3(0, .73, 0), Vector3(.18, .10, .15), Color("#a9896d"))
		var crystal := parts.box(root, Vector3(0, .88, 0), Vector3(.21, .21, .21), Color("#92bcee"))
		crystal.rotation.z = PI / 4.0
		crystal.rotation.y = PI / 4.0
		parts.box(root, Vector3(0, .97, 0), Vector3(.10, .11, .10), Color("#d1ebef"))
	return root
