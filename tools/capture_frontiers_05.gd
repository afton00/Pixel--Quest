extends SceneTree

const Game = preload("res://client/main.tscn")
const Survey = preload("res://education/field/regional_survey.gd")
const Regions = preload("res://world/regions/catalog.tres")
const Weather = preload("res://world/regional_weather.gd")

var output := ""
var benchmark := false

func _initialize() -> void:
	run.call_deferred()

func screenshot(game: Node, name: String, at: Vector3, zoom: float, epoch: float) -> bool:
	var actor: CharacterBody3D = game.session.own_player()
	actor.position = at
	actor.velocity = Vector3.ZERO
	var region := Regions.region_at(at)
	game.camera.zoom_target = zoom
	game.camera.focus(at, 1.0)
	var start := Time.get_ticks_usec()
	game.session.region_runtime.prepare_position(at)
	var setup_ms := (Time.get_ticks_usec() - start) / 1000.0
	game._physics_process(0.0)
	for frame in 16:
		game.update_regional_weather(region.id, at, epoch + frame * .018, .018)
		game.hud.show_region_context(region.title, region.id == "primordial_forest", Weather.sample_for(region.id, epoch, at.y))
		await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var outcome := image.save_png(output.path_join(name + ".png"))
	print("%s · %s · montagem inicial %.1f ms" % [name, error_string(outcome), setup_ms])
	return outcome == OK

func run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
		elif arg == "--benchmark":
			benchmark = true
	if output.is_empty() or DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(output) != OK:
		printerr("Abra com uma janela e forneça --output=/diretório.")
		quit(2)
		return
	var game: Node = Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.pixel_render.apply_profile(1, false)
	await process_frame
	var cases := [
		["01-vila-dos-moinhos", "vale_mill_basin", Vector2(84, 55), 18.0, 350.0],
		["02-roda-hidraulica", "vale_mill_basin", Vector2(64, 59), 15.0, 330.0],
		["03-bosque-das-nascentes", "forest_deep_wood", Vector2(32, 45), 18.0, 310.0],
		["04-passo-das-sete-lajes", "mountain_kingdom", Vector2(56, 106), 19.0, 390.0],
		["05-vila-das-palafitas", "ancestral_marsh", Vector2(64, 86), 18.8, 350.0],
		["06-paredao-das-camadas", "giants_canyon", Vector2(71, 72), 16.0, 347.0],
	]
	var ok := true
	for entry: Array in cases:
		var region := Survey.layout_for(entry[1])
		ok = (await screenshot(game, entry[0], region.world_at(entry[2], .06), entry[3], entry[4])) and ok
	for index in 3:
		game.pixel_render.apply_profile(index, false)
		ok = (await screenshot(game, "07-prof-%d-vale" % index, Vector3(-.8, .05, 4.0), 12.0, 280.0)) and ok
	game.pixel_render.apply_profile(1, false)
	ok = (await screenshot(game, "08-cisterna", Vector3(46, .05, 5), 12.0, 280.0)) and ok
	var mountains := Survey.layout_for("mountain_kingdom")
	var actor: CharacterBody3D = game.session.own_player()
	actor.position = mountains.world_at(mountains.stations[0], .08)
	game.session.region_runtime.prepare_position(actor.position)
	game._physics_process(0.0)
	game.toggle_overlay(&"atlas")
	game.hud.atlas.show_routes()
	await process_frame
	await RenderingServer.frame_post_draw
	ok = (root.get_texture().get_image().save_png(output.path_join("09-atlas-das-rotas.png")) == OK) and ok
	game.hud.close_overlay()
	game.session.exp_action(Survey.OBSERVE, Survey.BASE + Survey.STATIONS * 2)
	await create_timer(.25).timeout
	await RenderingServer.frame_post_draw
	ok = (root.get_texture().get_image().save_png(output.path_join("10-caderno-de-expedicao.png")) == OK) and ok
	game.hud.close_overlay()
	if benchmark:
		await measure()
	quit(int(not ok))

func measure() -> void:
	var intervals: Array[float] = []
	var start := Time.get_ticks_usec()
	for index in 60:
		await RenderingServer.frame_post_draw
		var finish := Time.get_ticks_usec()
		intervals.append((finish - start) / 1000.0)
		start = finish
	intervals.sort()
	var total := 0.0
	for duration in intervals:
		total += duration
	print("Montanhas · 60 quadros · %.2f FPS · p95 %.2f ms · %d chamadas de desenho" %
		[60000.0 / total, intervals[56], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
