extends SceneTree

const Heroes = preload("res://characters/hero_assets.gd")
const Rig = preload("res://characters/explorer_rig.gd")
const Kit = preload("res://characters/voxel_kit.gd")
const CLASSES := ["guardian", "explorer", "arcanist"]

var checks: int
var failures: int

func _initialize() -> void:
	run.call_deferred()

func check(result: bool, reason: String) -> void:
	checks += 1
	if not result:
		failures += 1
		printerr("FAIL: " + reason)

func run() -> void:
	var rig := Rig.new()
	root.add_child(rig)
	rig.build(Kit.AMBER)
	var slots := rig.visual_slots
	rig.show_legacy_parts(false)
	var previous_mesh: Mesh
	var preset := PackedInt32Array()
	preset.resize(11)
	for id: String in CLASSES:
		Heroes.mount(slots, id, preset)
		var torso := piece(slots["torso"])
		check(torso != null and torso.mesh.get_surface_count() == 1, "torso modular de superfície única: " + id)
		if torso != null:
			check(torso.mesh != previous_mesh, "torso próprio: " + id)
			previous_mesh = torso.mesh
		check(piece(slots["head"]) != null and piece(slots["boot_left"]) != null and piece(slots["glove_right"]) != null, "rosto, bota e luva para " + id)
		check((piece(slots["left_hand"]) != null) == (id != "arcanist"), "arma da mão esquerda: " + id)
		check((piece(slots["right_hand"]) != null) == (id != "explorer"), "arma da mão direita: " + id)
		for option: int in [1, 2]:
			preset.fill(option)
			Heroes.mount(slots, id, preset)
			check(piece(slots["head"]).get_instance_shader_parameter("skin") == option, "pele individual")
			check(piece(slots["head"]).get_instance_shader_parameter("eyes") == option, "íris individual")
			check(is_equal_approx(piece(slots["torso"]).scale.x, Heroes.FRAME_WIDTHS[option]), "silhueta ajustada")
			check(piece(slots["torso"]).mesh != previous_mesh, "roupa, armadura e acessório mudam geometria")
			previous_mesh = piece(slots["torso"]).mesh
		preset.fill(0)
		Heroes.show_weapons(slots, false)
		var weapon := piece(slots["left_hand"]) if id != "arcanist" else piece(slots["right_hand"])
		check(not weapon.visible, "arma ocultável ao montar")
		Heroes.show_weapons(slots, true)
		check(weapon.visible, "arma reaparece ao desmontar")
	Heroes.show_tide_charm(slots, true)
	check(slots["torso"].has_node(Heroes.CHARM_NODE), "amuleto equipado aparece no corpo")
	Heroes.mount(slots, "guardian", preset)
	check(slots["torso"].has_node(Heroes.CHARM_NODE), "personalização conserva o amuleto equipado")
	Heroes.unmount(slots)
	check(piece(slots["torso"]) == null and slots["torso"].has_node(Heroes.CHARM_NODE), "vestimenta legada admite amuleto")
	Heroes.show_tide_charm(slots, false)
	check(not slots["torso"].has_node(Heroes.CHARM_NODE), "retirar o amuleto atualiza o corpo")
	print("Modelos modulares Etapa 03: %d/%d verificações" % [checks - failures, checks])
	quit(int(failures > 0))

func piece(point: Node3D) -> MeshInstance3D:
	return point.get_node_or_null(Heroes.PIECE_NODE) as MeshInstance3D
