extends SceneTree

const Game = preload("res://client/main.tscn")
const Entry = preload("res://client/entry.tscn")
const Regions = preload("res://world/regions/catalog.tres")
const Academy = preload("res://world/academy/layout.gd")
const Weather = preload("res://world/regional_weather.gd")
const Cistern = preload("res://world/cistern.gd")
const Expedition = preload("res://quests/expedition.gd")

var output := ""
var benchmark_only := false
var portraits_only := false
var failed := false
var game: Node3D
var epoch := 2.0 * Weather.DAY_SECONDS + 13.0 * 30.0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument == "--benchmark":
			benchmark_only = true
		if argument == "--portraits":
			portraits_only = true
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	if DisplayServer.get_name() == "headless" or output.is_empty() or DirAccess.make_dir_recursive_absolute(output) != OK:
		printerr("Abra com janela e forneça --output=/diretório.")
		quit(2)
		return
	root.size = Vector2i(1280, 720)
	print("Adaptador: ", RenderingServer.get_video_adapter_name())
	if not benchmark_only:
		var menu := Entry.instantiate()
		root.add_child(menu)
		menu.show_page("creation")
		for class_id: String in ["guardian", "explorer", "arcanist"]:
			menu.editor.select_class(class_id)
			await capture("classe-" + class_id)
		menu.queue_free()
		await process_frame

	set_meta("nexoria_profile", {"alias": "Viajante do Vale", "kit": 1, "credential": "ensaio-081".sha256_text()})
	game = Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.camera.set_process(false)
	game.session.resident_clock = func() -> float: return epoch
	if portraits_only:
		await at("personagem", Vector3(.25, .07, 2.4), 6.1)
		quit(int(failed))
		return
	var hub := Regions.find("vale_bairro").city
	var capital := Regions.find("capital_sabedoria").city
	for profile in range(3):
		game.pixel_render.apply_profile(profile, false)
		await stand(Vector3(.8, .07, 3.75), 11.25)
		if benchmark_only:
			await RenderingServer.frame_post_draw
			await measure("Vale %d" % profile)
		else:
			await capture("vale-perfil-%d" % profile)
	game.pixel_render.apply_profile(1, false)
	if benchmark_only:
		await stand(Vector3(46, .08, 5), 11.0)
		await RenderingServer.frame_post_draw
		await measure("Cisterna")
		quit()
		return
	await at("personagem", Vector3(.25, .07, 2.4), 6.1)
	await at("arquivo", Vector3(.42, .07, -7.41), 13.5)
	await at("npc", hub.center + Vector3(2.0, .06, 1.5), 8.3)
	await at("rio", Vector3(-8, .06, 4.1), 10.3)
	await at("floresta", Vector3(1.4, .07, 59), 16.2)
	await at("bairro", hub.center + Vector3(2.0, .05, 3.8), 16.0)
	await at("capital", capital.center + Vector3(-3.15, .05, -9), 18.0)
	await at("academia", Academy.ORIGIN + Vector3(-2.1, .04, 26.0), 17.0)
	await at("academia-canal", Academy.ORIGIN + Vector3(-4.7, .07, 6.6), 18.0)
	await at("observatorio", Academy.ORIGIN + Vector3(40.9, .07, -9.0), 15.1)
	await at("interior", hub.station(2) + Vector3(0, .02, .64), 7.4)
	await at("cisterna", Vector3(46, .08, 5), 11.0)
	await stand(Cistern.BOSS + Vector3(0, .08, 2.45), 8.4)
	game.session.expedition.phase = Expedition.Phase.WARDEN
	game.session.set_physics_process(false)
	game.session.expedition.boss.synchronize(true, 96, 1)
	await capture("chefe")
	game.session.expedition.boss.reset()
	game.session.set_physics_process(true)
	await stand(Vector3(3.65, .07, -.78), 8.5)
	game.session.own_player().heading = Vector3.RIGHT
	var attack := InputEventAction.new()
	attack.action = &"attack"
	attack.pressed = true
	game._unhandled_input(attack)
	await capture("combate", 1)
	await at("hud", Vector3(-1.0, .07, .3), 10.3)
	epoch = 3.0 * Weather.DAY_SECONDS + 22.0 * 30.0
	await at("noite", Vector3(-1.0, .07, 1.1), 11.0)
	await at("cidade-noite", hub.center + Vector3(2.0, .05, 3.8), 13.2)
	quit(int(failed))

func at(label: String, point: Vector3, zoom: float) -> void:
	await stand(point, zoom)
	await capture(label)

func stand(point: Vector3, zoom: float) -> void:
	var actor: CharacterBody3D = game.session.own_player()
	actor.position = point
	actor.velocity = Vector3.ZERO
	actor.reset_physics_interpolation()
	var started := Time.get_ticks_usec()
	game.session.region_runtime.prepare_position(point)
	var load_ms := float(Time.get_ticks_usec() - started) / 1000.0
	game._physics_process(0.0)
	game.camera.zoom_target = zoom
	game.camera.size = zoom
	game.camera.focus(point, 1.0)
	var region = Regions.region_at(point)
	var climate := Weather.sample_for(region.id, epoch, point.y)
	if region.city != null and region.city.room_at(point) < 0:
		climate = Weather.sample_urban(region.city, epoch)
	if region.city == null or region.city.room_at(point) < 0:
		game.update_regional_weather(region.id, point, epoch, 0.0, climate)
	print("%s · preparo %.1f ms" % [region.id, load_ms])

func capture(label: String, warmup: int = 4) -> void:
	for tick in range(warmup):
		await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(output.path_join(label + ".png"))
	print("%s · %s" % [label, error_string(result)])
	failed = failed or result != OK

func measure(label: String) -> void:
	var times: Array[float] = []
	var previous := Time.get_ticks_usec()
	for tick in range(24):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append(float(now - previous) / 1000.0)
		previous = now
	times.sort()
	var total: float = 0.0
	for interval in times:
		total += interval
	print("%s · %.2f FPS · p95 %.2f ms · %d chamadas · %.1f MiB de RAM estática · %.1f MiB de texturas reportadas" % [
		label, 24000.0 / total, times[22], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0])
