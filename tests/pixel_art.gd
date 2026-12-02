extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if not ResourceLoader.exists("res://art/pixel_render.gd"):
		printerr("FAIL: falta camada de renderização independente da interface")
		quit(1)
		return
	var scene: PackedScene = load("res://client/main.tscn")
	var game: Node = scene.instantiate()
	root.add_child(game)
	await process_frame
	var render: CanvasLayer = game.pixel_render
	var failed := 0
	if render.layer >= game.hud.layer:
		failed += 1
	if not render.apply_profile(0, false) or not is_equal_approx(root.scaling_3d_scale, .65):
		failed += 1
	if not render.apply_profile(2, false) or not is_equal_approx(root.scaling_3d_scale, 1.0):
		failed += 1
	if render.apply_profile(-1, false):
		failed += 1
	var art: Script = load("res://art/surfaces.gd")
	for family: String in art.FAMILIES:
		var tex: Texture2D = art.texture(family)
		if tex == null or tex.get_width() not in [16, 32, 64, 128]:
			failed += 1
	var hero: Node3D = game.session.own_player()
	if not is_instance_valid(hero.skeleton) or game.world.get_node_or_null("ValeLuz") == null:
		failed += 1
	hero.position = game.campaign.ENTRY
	await physics_frame
	await physics_frame
	if not game.campaign.cistern_scenery.visible or game.world.valley_scenery.visible:
		failed += 1
	if game.campaign.gate_body.collision_layer != 1:
		failed += 1
	hero.position = Vector3.ZERO
	await physics_frame
	await physics_frame
	if not game.world.valley_scenery.visible or game.campaign.cistern_scenery.visible:
		failed += 1
	print("Pixel 3D: %d falhas · %d famílias verificadas" % [failed, art.FAMILIES.size()])
	quit(0 if failed == 0 else 1)
