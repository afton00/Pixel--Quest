extends SceneTree

const Game = preload("res://client/main.tscn")
const City = preload("res://world/cities/city_commands.gd")

var output := ""
var failures := 0
var game: Node3D

func _initialize() -> void:
	run.call_deferred()

func frame(at: Vector3, zoom: float) -> void:
	var actor: CharacterBody3D = game.session.own_player()
	actor.position = at
	actor.velocity = Vector3.ZERO
	game.session.region_runtime.prepare_position(at)
	game._physics_process(0.0)
	game.camera.zoom_target = zoom
	game.camera.size = zoom
	game.camera.focus(at, 1.0)
	for tick in 4:
		await process_frame
	await RenderingServer.frame_post_draw

func save(label: String) -> void:
	var result := root.get_texture().get_image().save_png(output.path_join(label + ".png"))
	failures += int(result != OK)
	print("%s · %s" % [label, error_string(result)])

func capture(label: String, at: Vector3, zoom: float) -> void:
	await frame(at, zoom)
	save(label)

func run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	if output.is_empty() or DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(output) != OK:
		printerr("Use uma janela de renderização e --output=/diretório.")
		quit(2)
		return
	game = Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.pixel_render.apply_profile(1, false)
	var hub := City.Catalog.find(City.Plan.HUB).city
	var plans := [hub] + City.list_travel(hub)
	await capture("00-portao-leste", Vector3(14.74, .03, 5.98), 13.0)
	for index in plans.size():
		var plan: City.Plan = plans[index]
		var spot := Vector3(2.0, .05, 3.8)
		if plan.style in ["port", "island"]:
			spot = Vector3(-8.9, .05, 23.65)
		elif plan.style == "farm":
			spot = Vector3(-12.25, .05, -20.8)
		elif plan.style in ["cave", "ancient", "academic"]:
			spot = Vector3(-3.15, .05, -9.0)
		await capture("%02d-%s" % [index + 1, plan.id], plan.center + spot, 19.15)
	for kind in ["market", "library", "laboratory", "inn"]:
		for index in hub.lots.size():
			if hub.lots[index].kind == kind:
				await capture("interior-" + kind, hub.station(index) + Vector3(0, .02, .64), 7.4)
				if kind == "market":
					var session: Node = game.session
					session.own_player().bag.give("mist_leaf", 2)
					session.exp_action(City.READ, index)
					session.exp_action(City.SERVICE, index)
					await process_frame
					await RenderingServer.frame_post_draw
					save("troca-no-mercado")
					game.hud.close_overlay()
				elif kind == "laboratory":
					var session: Node = game.session
					session.exp_action(City.READ, index)
					session.exp_action(City.ANSWER, index * City.OPTIONS + City.Lessons.ACTIVITIES[kind][4])
					await process_frame
					await RenderingServer.frame_post_draw
					save("atividade-laboratorio")
					game.hud.close_overlay()
				break
	await frame(hub.center + City.Plan.DEPOT, 11.8)
	game.hud.show_city_transit(hub)
	await process_frame
	await RenderingServer.frame_post_draw
	save("estacao-civica")
	game.hud.close_overlay()
	await frame(hub.center + Vector3(2.0, .05, 3.8), 15.5)
	game.toggle_overlay(&"atlas")
	await process_frame
	await RenderingServer.frame_post_draw
	save("atlas-urbano")
	game.hud.close_overlay()
	for index in range(3):
		game.pixel_render.apply_profile(index, false)
		await capture("perfil-%d-vale" % index, Vector3(.1, .05, 3.7), 11.0)
	game.pixel_render.apply_profile(1, false)
	await capture("regressao-cisterna", Vector3(46, .05, 5), 11.6)
	await frame(hub.center + Vector3(2.0, .04, 3.8), 15.5)
	await benchmark("Praça do Bairro do Canal")
	await frame(hub.interior_origin(2) + Vector3(0, .04, 0), 7.4)
	await benchmark("Interior da Biblioteca")
	quit(int(failures > 0))

func benchmark(label: String) -> void:
	var samples: Array[float] = []
	var previous := Time.get_ticks_usec()
	for index in 36:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append((now - previous) / 1000.0)
		previous = now
	samples.sort()
	var milliseconds := 0.0
	for sample in samples:
		milliseconds += sample
	var draws := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("%s · 36 quadros · %.2f FPS · p95 %.2f ms · %d chamadas de desenho" %
		[label, 36000.0 / milliseconds, samples[34], int(draws)])
