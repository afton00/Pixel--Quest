extends SceneTree

const Game = preload("res://client/main.tscn")
const Campaign = preload("res://quests/campaign/runtime.gd")
const Coast = preload("res://world/cistern.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", detail)

func run() -> void:
	var output := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):
			output = arg.trim_prefix("--capturas=")
	var game := Game.instantiate()
	root.add_child(game)
	var session: Node = game.session
	var actor: CharacterBody3D = session.own_player()
	game.hud.preferences.motion = true
	session.set_physics_process(false)
	var mission := Campaign.Catalog.find("field_01")
	actor.quest_stage = 3
	actor.position = Campaign.point(mission, 0)
	for profile in 3:
		game.pixel_render.apply_profile(profile, profile == 2)
		check(game.campaign_interaction(actor, true).contains("Mesa de Iara"), "perfil %d abre a introdução por E" % profile)
		await create_timer(.82).timeout
		await RenderingServer.frame_post_draw
		var bounds: Rect2 = game.hud.saga_panel.get_global_rect()
		check(root.get_visible_rect().encloses(bounds) and game.saga_cinematic.active(),
			"perfil %d enquadra câmera, fala e botões" % profile)
		var rendered := root.get_texture().get_image()
		check(not rendered.is_empty() and rendered.get_size().x >= 1024, "perfil %d produz quadro nativo" % profile)
		if not output.is_empty():
			DirAccess.make_dir_recursive_absolute(output)
			rendered.save_png(output.path_join("vale-cinematica-%d.png" % profile))
		game.hud.close_overlay()
		check(game.camera.current, "perfil %d restaura a câmera do jogador" % profile)
	var dungeon := Campaign.Catalog.find("field_03")
	actor.missions.set_stage("field_02", Campaign.Catalog.find("field_02").objectives.size() - 1)
	actor.position = Campaign.point(dungeon, 0)
	game.campaign.show_region(true)
	game.world.update_biome(true)
	game.camera.focus(actor.position, 1.0)
	for profile in 3:
		game.pixel_render.apply_profile(profile, false)
		check(game.campaign_interaction(actor, true).contains("Nicho esquerdo"), "perfil %d abre cena da Cisterna" % profile)
		await create_timer(.82).timeout
		await RenderingServer.frame_post_draw
		var rendered := root.get_texture().get_image()
		check(not rendered.is_empty() and Coast.in_cistern(actor.position), "perfil %d renderiza a Cisterna" % profile)
		if not output.is_empty():
			rendered.save_png(output.path_join("cisterna-cinematica-%d.png" % profile))
		game.hud.close_overlay()
	game.hud.preferences.motion = false
	check(session.exp_action(Campaign.OPEN, Campaign.code(Campaign.Catalog.definitions.find(dungeon), 0))
		and not game.saga_cinematic.active() and game.hud.saga_dialogue.buttons[0].visible, "movimento reduzido mantém escolhas")
	root.remove_child(game)
	game.queue_free()
	await process_frame
	print("Campanha 09 gráfica: %d/%d verificações" % [checks - failures, checks])
	quit(int(failures > 0))
