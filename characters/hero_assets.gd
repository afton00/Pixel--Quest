extends RefCounted

const Build = preload("res://world/cities/mesh_builder.gd")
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
static var _fittings: Dictionary[String, Mesh] = {}

static func mount(slots: Dictionary, class_id: String, values: PackedInt32Array) -> void:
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
	var head_parts := PackedStringArray(["face%d" % face, prefix + "hair%d" % hair])
	if helmet > 0:
		head_parts.append(prefix + "helmet%d" % helmet)
	var plan := {
		"head": head_parts,
		"torso": PackedStringArray([prefix + "body", prefix + "clothes%d" % clothes,
			prefix + "armor%d" % armor, prefix + "accessory%d" % accessory]),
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
	for key: Variant in slots:
		var point := slots[key] as Node3D
		if point == null:
			continue
		_remove_piece(point, PIECE_NODE)
		var parts: PackedStringArray = plan.get(key, PackedStringArray())
		if parts.is_empty():
			continue
		var item := _place(point, PIECE_NODE, _assemble(parts), skin, eyes, key in OUTLINES)
		if item != null and key != "head" and key not in HANDS:
			item.scale.x = float(FRAME_WIDTHS[form])
		if item != null and key == "torso":
			_fit_class_badge(item, class_id, clothes)
	# Tips rest beside the head. The arm controls attack and cast arcs.
	var right: Node3D = slots.get("right_hand")
	if right != null:
		var held := right.get_node_or_null(PIECE_NODE) as Node3D
		if held != null:
			held.rotation_degrees = Vector3(-39, 0, -48) if class_id == "guardian" else Vector3(-64, 0, -28)

static func unmount(slots: Dictionary) -> void:
	for point: Node3D in slots.values():
		_remove_piece(point, PIECE_NODE)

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

static func _fit_class_badge(part: MeshInstance3D, class_id: String, clothes: int) -> void:
	var key := class_id + str(clothes)
	if _fittings.has(key):
		var detail := MeshInstance3D.new()
		detail.mesh = _fittings[key]
		detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.add_child(detail)
		return
	var adornment := Build.new()
	adornment.use_world_coordinates = false
	var at := Vector3(.108, .074, -.379 - clothes * .007)
	match class_id:
		"guardian":
			adornment.bevel(at, Vector3(.145, .143, .034), Color("#af8c51"), "metal", Basis(Vector3.BACK, PI * .25))
			adornment.bevel(at + Vector3(0, 0, -.017), Vector3(.094, .093, .031), Color("#1f5355"), "metal", Basis(Vector3.BACK, PI * .25))
		"explorer":
			adornment.bevel(at, Vector3(.12, .145, .044), Color("#b49a6e"), "leather", Basis(Vector3.BACK, -.31))
			for vein in 3:
				adornment.bevel(at + Vector3(.015 * vein, .016 * vein - .022, -.026), Vector3(.063, .032, .026),
					Color("#62804b").lightened(vein * .08), "linen", Basis(Vector3.BACK, -.51))
		"arcanist":
			adornment.drum(at, Vector3(.16, .038, .16), Color("#c8a477"), "metal", 8, Basis(Vector3.RIGHT, PI * .5))
			adornment.bevel(at + Vector3(0, .003, -.030), Vector3(.084, .124, .052), Color("#858ed2"), "crystal")
	adornment.finish(part, 0, false)
	var detail := part.get_child(-1) as MeshInstance3D
	_fittings[key] = detail.mesh

static func _remove_piece(point: Node3D, id: String) -> void:
	if point == null:
		return
	var piece := point.get_node_or_null(id)
	if piece != null:
		point.remove_child(piece)
		piece.queue_free()
