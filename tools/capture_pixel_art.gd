extends SceneTree

const FX = preload("res://art/combat_fx.gd")
var directory := ""

func _initialize() -> void:
	capture.call_deferred()

func shot(name: String) -> bool:
	await RenderingServer.frame_post_draw
	var path := directory.path_join(name + ".png")
	var result := root.get_texture().get_image().save_png(path)
	if result != OK:
		printerr("Falha ao salvar ", path, ": ", error_string(result))
		return false
	print("Captura: ", path)
	return true

func capture() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):
			directory = arg.trim_prefix("--output=")
	if DisplayServer.get_name() == "headless" or directory.is_empty():
		printerr("Abra uma janela e forneça --output com o diretório das capturas.")
		quit(2)
		return
	var result := DirAccess.make_dir_recursive_absolute(directory)
	if result != OK:
		printerr("Falha ao criar o diretório: ", error_string(result))
		quit(2)
		return
	var game: Node = (load("res://client/main.tscn") as PackedScene).instantiate()
	root.add_child(game)
	await process_frame
	var actor: CharacterBody3D = game.session.own_player()
	actor.position = Vector3(-1.51, 0.0, 1.0)
	for profile in [0, 1, 2]:
		game.pixel_render.apply_profile(profile, profile == 0)
		await create_timer(.35).timeout
		if not await shot(["economico", "vale", "detalhado"][profile]):
			quit(1)
			return
	game.pixel_render.apply_profile(1, false)
	actor.position = game.campaign.ENTRY + Vector3(0, 0, -3)
	await create_timer(.5).timeout
	if not await shot("cisterna"):
		quit(1)
		return
	game.session.expedition.boss.activate()
	game.session.expedition.set_phase(2, 3)
	actor.position = game.campaign.BOSS + Vector3(0, 0, 1.95)
	var deadline := Time.get_ticks_msec() + 6000
	while not game.session.expedition.boss.windup and Time.get_ticks_msec() < deadline:
		await physics_frame
	if not game.session.expedition.boss.windup:
		printerr("O Guardião não iniciou o ataque de validação.")
		quit(1)
		return
	game.show_pose_effect(1, &"selo")
	await RenderingServer.frame_post_draw
	if not await shot("guardiao"):
		quit(1)
		return
	actor.position = Vector3(-1.51, 0.0, 1.0)
	await create_timer(.42).timeout
	game.toggle_overlay(&"visual")
	if not await shot("hud"):
		quit(1)
		return
	game.hud.close_overlay()
	for i in range(FX.NAMES.size()):
		var row := floori(i / 5.0)
		var offset := Vector3((i % 5 - 2) * .95, .15, (row - 1) * .95)
		FX.emit_at(game, actor.position + offset, FX.NAMES[i], 1.08, .8)
	var saved := await shot("efeitos")
	quit(0 if saved else 1)
