extends SceneTree

const Game = preload("res://client/main.tscn")
const World = preload("res://world/exploration.gd")
const Weather = preload("res://world/regional_weather.gd")

var output: String

func _initialize() -> void:
	run.call_deferred()

func capture(game: Node, name: String, at: Vector3, zoom: float, clock: float) -> bool:
	var actor: CharacterBody3D = game.session.own_player()
	actor.position = at
	game.camera.zoom_target = zoom
	game.camera.focus(at, 1.0)
	var forest := at.z > 36.0
	var first_mount: bool = forest and game.session.region_runtime.get_scene(World.FOREST) == null
	var load_started := Time.get_ticks_msec()
	game.session.region_runtime.prepare_position(at)
	if first_mount:
		print("Montagem inicial da Floresta: %d ms" % (Time.get_ticks_msec() - load_started))
	game._physics_process(0.0)
	var region := World.FOREST if forest else "awakening_valley"
	for frame in range(15):
		var weather_time := clock + frame * 0.025
		game.update_regional_weather(region, at, weather_time, 0.025)
		game.hud.show_region_context("Floresta Primordial" if forest else "Vale do Despertar", forest,
			Weather.sample(weather_time) if forest else {})
		await process_frame
	await RenderingServer.frame_post_draw
	var path := output.path_join(name + ".png")
	var error := root.get_texture().get_image().save_png(path)
	print("Captura %s · %s" % [name, error_string(error)])
	return error == OK

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	if DisplayServer.get_name() == "headless" or output.is_empty() or DirAccess.make_dir_recursive_absolute(output) != OK:
		printerr("Use uma janela e forneça --output=/diretorio.")
		quit(2)
		return
	var game := Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.pixel_render.apply_profile(1, false)
	await process_frame
	var ok := await capture(game, "vale-caminho-dos-marcos", Vector3(.8, .05, 19.5), 12.5, 300.0)
	ok = await capture(game, "vale-mirante-do-canal", Vector3(-5.5, .06, 24.2), 12.5, 300.0) and ok
	ok = await capture(game, "vale-marco-de-viagem", Vector3(.2, .06, 30.1), 12.5, 300.0) and ok
	ok = await capture(game, "floresta-entrada", Vector3(.5, .06, 44), 13.0, 300.0) and ok
	ok = await capture(game, "floresta-lago-e-ponte", Vector3(-23.4, .08, 58.5), 15.0, 300.0) and ok
	ok = await capture(game, "floresta-ruinas", Vector3(12.3, .06, 80.5), 12.5, 300.0) and ok
	ok = await capture(game, "floresta-estacao-na-chuva", Vector3(1.0, .06, 84.9), 13.5, 395.0) and ok
	ok = await capture(game, "floresta-cachoeira-na-neblina", Vector3(36.7, -.12, 110.9), 13.7, 605.0) and ok
	ok = await capture(game, "floresta-cachoeira", Vector3(36.15, -.37, 106.8), 12.5, 300.0) and ok
	ok = await capture(game, "floresta-crista", Vector3(30.4, 3.66, 110.3), 13.2, 300.0) and ok
	ok = await capture(game, "floresta-lume-de-resina", Vector3(12.3, .06, 80.5), 9.0, 595.0) and ok
	var actor: CharacterBody3D = game.session.own_player()
	actor.position = World.STATION_AT
	game.session.exp_action(World.INTERACT, World.STATION)
	game.session.exp_action(World.MOUNT, 0)
	ok = await capture(game, "floresta-cedrilho", Vector3(4.1, .06, 74), 9.0, 300.0) and ok
	actor.set_mounted(false)
	actor.position = World.SITES[0].position
	game.session.exp_action(World.INTERACT, World.SITE_FIRST)
	ok = await capture(game, "floresta-caderno-de-campo", actor.position, 11.0, 300.0) and ok
	quit(0 if ok else 1)
