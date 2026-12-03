extends SceneTree

const Game = preload("res://client/main.tscn")
const Talk = preload("res://characters/npcs/resident_dialogue.gd")
const City = preload("res://world/cities/city_commands.gd")
const Weather = preload("res://world/regional_weather.gd")

var output := ""
var game: Node
var epoch := 0.0
var failure := false

func _initialize() -> void:
	run.call_deferred()

func time_at(hour: float, weather: String = "clear") -> float:
	for day in 8:
		var time := day * Weather.DAY_SECONDS + hour * 30.0
		if Weather.sample(time).weather == weather:
			return time
	return hour * 30.0

func prepare(at: Vector3, zoom: float) -> void:
	var actor: CharacterBody3D = game.session.own_player()
	actor.position = at
	actor.velocity = Vector3.ZERO
	game.session.region_runtime.prepare_position(at)
	game._physics_process(0.0)
	game.camera.zoom_target = zoom
	game.camera.size = zoom
	game.camera.focus(at, 1.0)
	for frame in 5:
		await process_frame
	await RenderingServer.frame_post_draw

func save(label: String) -> void:
	var png := root.get_texture().get_image()
	var outcome := png.save_png(output.path_join(label + ".png"))
	failure = failure or outcome != OK
	print("%s · %s" % [label, error_string(outcome)])

func flush_page(label: String) -> void:
	game.hud.resident_view.show_entire_line()
	await process_frame
	await RenderingServer.frame_post_draw
	save(label)

func visit(code: int) -> void:
	var npc: Node3D = game.session.population.residents[code]
	await prepare(npc.position + Vector3(.46, .02, .80), 7.45)
	failure = failure or not game.session.exp_action(Talk.OPEN, code)

func pick(code: int, choice: int) -> void:
	failure = failure or not game.session.exp_action(Talk.CHOOSE, code * Talk.CHOICES + choice)

func run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	if output.is_empty() or DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(output) != OK:
		printerr("Use uma janela e --output=/diretório.")
		quit(2)
		return
	var session_name := "Captura Sete " + str(Time.get_ticks_usec())
	set_meta("nexoria_profile", {"alias": "Exploradora do Vale", "kit": 1, "credential": session_name.sha256_text()})
	game = Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.pixel_render.apply_profile(1, false)
	var hub := City.Catalog.find(City.Plan.HUB).city
	epoch = time_at(12.8)
	game.session.resident_clock = func() -> float: return epoch
	await prepare(hub.center + Vector3(-3.6, .06, -2.65), 12.6)
	save("01-vida-na-praca")
	await visit(8)
	pick(8, 0)
	await flush_page("02-noemi-biografia")
	game.hud.resident_view.toggle_history()
	await flush_page("03-dialogo-historico")
	game.hud.close_overlay()

	await visit(2)
	pick(2, 1)
	pick(2, 2)
	game.hud.close_overlay()
	var livia := Talk.Catalog.find(2)
	await prepare(Talk.station_point(livia), 8.0)
	failure = failure or not game.session.exp_action(Talk.OBSERVE, 2)
	failure = failure or not game.session.exp_action(Talk.TRIAL, 4)
	await flush_page("04-livia-ensaio")
	failure = failure or not game.session.exp_action(Talk.TRIAL, 5)
	await flush_page("05-ensaio-completo")
	game.hud.close_overlay()
	await visit(2)
	pick(2, 4)
	pick(2, 14)
	await flush_page("06-registro-de-evidencia")
	game.hud.close_overlay()

	var cave := City.Catalog.find("galeria_cristalina").city
	await prepare(cave.center + City.Plan.ARRIVAL, 10.6)
	await visit(42)
	await flush_page("07-luz-galeria-cristalina")
	game.hud.close_overlay()
	epoch = time_at(21.0)
	await prepare(hub.center + City.Plan.ARRIVAL, 11.0)
	await visit(20)
	await flush_page("08-jonas-turno-da-noite")
	game.hud.close_overlay()

	await prepare(Vector3(0, .06, 83.0), 11.0)
	game.hud.show_forest_ranger(11.0, false, false)
	await flush_page("09-patrulheira-das-nascentes")
	game.hud.close_overlay()
	for index in 3:
		game.pixel_render.apply_profile(index, false)
		await prepare(Vector3(.1, .05, 3.5), 11.0)
		save("10-vale-perfil-%d" % index)
	game.pixel_render.apply_profile(1, false)
	await prepare(Vector3(46, .05, 5), 11.6)
	save("11-cisterna-das-mares")
	epoch = time_at(13.8)
	await prepare(hub.center + Vector3(-2.6, .05, -2.5), 13.0)
	await measure()
	quit(int(failure))

func measure() -> void:
	var samples: Array[float] = []
	var previous := Time.get_ticks_usec()
	for frame in 36:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append((now - previous) / 1000.0)
		previous = now
	samples.sort()
	var elapsed := 0.0
	for sample in samples:
		elapsed += sample
	var drawing: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var visible_residents := 0
	for npc in game.session.population.residents.values():
		visible_residents += int(npc.visible)
	print("Praça · %d moradores visíveis · %.2f FPS · p95 %.2f ms · %d chamadas de desenho" %
		[visible_residents, 36000.0 / elapsed, samples[34], drawing])
