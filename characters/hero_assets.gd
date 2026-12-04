extends RefCounted

const Body = preload("res://characters/class_body.gd")
const Weapons = preload("res://characters/equipment/weapon_families.gd")
const Kit = preload("res://characters/voxel_kit.gd")
const SOURCE := "res://assets/heroes/hero_kit.glb"
const ATLAS_PATH := "res://assets/heroes/hero_atlas.png"
const SHADE = preload("res://assets/heroes/hero_surface.gdshader")
const PIECE_NODE := "HeroPiece"
const CHARM_NODE := "TideCharm"
const KITS := ["guardian", "explorer", "arcanist"]
const OUTLINES := ["head", "torso", "cape", "shoulder_left", "shoulder_right", "left_hand", "right_hand"]
const HANDS := ["left_hand", "right_hand"]
const ASSEMBLY_LIMIT := 256
const FRAME_WIDTHS := [1.0, .88, 1.13]

static var _geometry: Dictionary[String, Mesh] = {}
static var _assembly_cache: Dictionary[String, Mesh] = {}
static var _shade: ShaderMaterial

static func mount(slots: Dictionary, class_id: String, values: PackedInt32Array, weapon_family: String = "") -> void:
	var identity := class_id
	if Weapons.COSTUMES.has(class_id):
		class_id = Weapons.COSTUMES[class_id][0]
	var custom_kit := identity != class_id or weapon_family == "bow" or (not weapon_family.is_empty() and weapon_family != Weapons.default_for(identity))
	if class_id not in KITS:
		unmount(slots)
		return
	_load_kit()
	var face := _choice(values, 0)
	var hair := _choice(values, 1)
	var skin := _choice(values, 2)
	var eyes := _choice(values, 3)
	var form := _choice(values, 4)
	var clothes := _choice(values, 5)
	var armor := _choice(values, 6)
	var helmet := _choice(values, 7)
	var boots := _choice(values, 8)
	var gloves := _choice(values, 9)
	var accessory := _choice(values, 10)
	var prefix := class_id + "_"
	var head_parts := PackedStringArray(["face%d" % face])
	if helmet > 0:
		head_parts.append(prefix + "helmet%d" % helmet)
	var plan := {
		"head": head_parts,
		"hair": PackedStringArray([prefix + "hair%d" % hair]),
		"carry": PackedStringArray([prefix + "accessory%d" % accessory]),
		"torso": PackedStringArray([prefix + "body", prefix + "clothes%d" % clothes, prefix + "armor%d" % armor]),
		"cape": PackedStringArray([prefix + "cape"]),
	}
	for side: String in ["left", "right"]:
		plan["shoulder_" + side] = PackedStringArray([prefix + ("shoulderL" if side == "left" else "shoulderR") + str(armor)])
		plan["thigh_" + side] = PackedStringArray([prefix + "thigh%d" % clothes])
		plan["knee_" + side] = PackedStringArray([prefix + "shin"])
		plan["boot_" + side] = PackedStringArray([prefix + "boots%d" % boots])
		plan["glove_" + side] = PackedStringArray([prefix + "gloves%d" % gloves])
	match class_id:
		"guardian":
			plan.left_hand = PackedStringArray(["guardian_shield"])
			plan.right_hand = PackedStringArray(["guardian_weapon"])
		"explorer":
			plan.left_hand = PackedStringArray(["explorer_bow"])
		"arcanist":
			plan.right_hand = PackedStringArray(["arcanist_staff"])
	if custom_kit:
		plan.erase("left_hand")
		plan.erase("right_hand")
	for key: Variant in slots:
		var point := slots[key] as Node3D
		if point == null:
			continue
		_remove_piece(point, PIECE_NODE)
		_remove_piece(point, "ClassInsignia")
		_remove_piece(point, Body.NAME)
		var parts: PackedStringArray = plan.get(key, PackedStringArray())
		if parts.is_empty():
			continue
		var item := _place(point, PIECE_NODE, _assemble(parts), skin, eyes, key in OUTLINES)
		if item != null and key not in ["head", "hair"] and key not in HANDS:
			item.scale.x = float(FRAME_WIDTHS[form])
		if item != null:
			item.set_instance_shader_parameter("class_tint", Weapons.tint(identity))
	Body.install(slots, identity, form)
	if custom_kit:
		Weapons.build(slots, weapon_family, identity)
		Weapons.costume(slots, identity)
		return
	# Tips rest beside the head. The arm controls attack and cast arcs.
	var right: Node3D = slots.get("right_hand")
	if right != null:
		var held := right.get_node_or_null(PIECE_NODE) as Node3D
		if held != null:
			held.rotation_degrees = Vector3(-39, 0, -48) if class_id == "guardian" else Vector3(-64, 0, -28)
			if weapon_family == "staff":
				Weapons.install_ranged(held, weapon_family, Color("#9b78c1"))

static func unmount(slots: Dictionary) -> void:
	for point: Node3D in slots.values():
		_remove_piece(point, PIECE_NODE)
		_remove_piece(point, "ClassInsignia")
		_remove_piece(point, Body.NAME)

static func show_weapons(slots: Dictionary, visible: bool) -> void:
	for hand: String in HANDS:
		var point := slots.get(hand) as Node3D
		if point != null:
			var piece := point.get_node_or_null(PIECE_NODE) as Node3D
			if piece != null:
				piece.visible = visible

static func show_tide_charm(slots: Dictionary, equipped: bool) -> void:
	var torso := slots.get("torso") as Node3D
	if torso == null:
		return
	if not equipped:
		_remove_piece(torso, CHARM_NODE)
	elif not torso.has_node(CHARM_NODE):
		_load_kit()
		_place(torso, CHARM_NODE, _geometry.get("tide_charm"), 0, 0, false)

static func _choice(values: PackedInt32Array, index: int) -> int:
	return clampi(values[index], 0, 2) if index < values.size() else 0

static func _load_kit() -> void:
	if not _geometry.is_empty():
		return
	var source := load(SOURCE) as PackedScene
	if source == null:
		push_error("Kit de personagens 3D indisponível.")
		return
	var library := source.instantiate()
	for part: Node in library.find_children("*", "MeshInstance3D", true, false):
		var model := part as MeshInstance3D
		_geometry[String(model.name)] = model.mesh
	library.free()
	_shade = ShaderMaterial.new()
	_shade.shader = SHADE
	_shade.set_shader_parameter("atlas", load(ATLAS_PATH))

static func _assemble(parts: PackedStringArray) -> Mesh:
	if parts.size() == 1:
		return _geometry.get(parts[0])
	var id := "|".join(parts)
	if _assembly_cache.has(id):
		return _assembly_cache[id]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: String in parts:
		var mesh: Mesh = _geometry.get(part)
		if mesh == null:
			push_error("Peça Blender ausente: " + part)
			continue
		surface.append_from(mesh, 0, Transform3D.IDENTITY)
	var result := surface.commit()
	if result != null and _assembly_cache.size() < ASSEMBLY_LIMIT:
		_assembly_cache[id] = result
	return result

static func _place(point: Node3D, id: String, mesh: Mesh, skin: int, eyes: int, outline: bool) -> MeshInstance3D:
	if mesh == null:
		return null
	var component := MeshInstance3D.new()
	component.name = id
	component.mesh = mesh
	component.material_override = _shade
	component.set_instance_shader_parameter("skin", skin)
	component.set_instance_shader_parameter("eyes", eyes)
	if outline:
		Kit.outline(component)
	point.add_child(component)
	return component

static func _remove_piece(point: Node3D, id: String) -> void:
	if point == null:
		return
	var piece := point.get_node_or_null(id)
	if piece != null:
		point.remove_child(piece)
		piece.queue_free()
