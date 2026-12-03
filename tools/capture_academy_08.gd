extends SceneTree

const Game = preload("res://client/main.tscn")
const Academy = preload("res://education/academy/workshop.gd")
const Map = preload("res://world/academy/layout.gd")
const Campus = preload("res://world/academy/campus.gd")

var game: Node3D
var output := ""
var failures := 0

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
	for index in 6:
		await process_frame
	await RenderingServer.frame_post_draw

func save(name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png(output.path_join(name + ".png"))
	failures += int(result != OK)
	print("%s · %s" % [name, error_string(result)])

func lab(code: int, values: Array = []) -> void:
	await frame(Map.station(code), 9.5)
	failures += int(not game.session.exp_action(Academy.OPEN, code))
	var screen: Node = game.hud.academy_lab
	if values.is_empty():
		return
	for index in values.size():
		var control: Control = screen.choices[index]
		if control is OptionButton:
			control.select(values[index])
			control.item_selected.emit(values[index])
		else:
			(control as SpinBox).value = values[index]
	screen.launch.pressed.emit()
	await process_frame

func run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	if output.is_empty() or DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(output) != OK:
		printerr("Abra com janela e forneça --output=/diretório.")
		quit(2)
		return
	set_meta("nexoria_profile", {"alias": "Exploradora da Primavera", "kit": 1,
		"credential": str(Time.get_ticks_usec()).sha256_text()})
	game = Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.pixel_render.apply_profile(1, false)
	await frame(Map.ORIGIN + Vector3(-7.5, .04, 11.5), 22.0)
	await save("01-academia")
	await frame(Map.ORIGIN + Vector3(-2.1, .04, 28.2), 14.5)
	await save("02-biblioteca-central")
	await frame(Map.ORIGIN + Vector3(-49, .04, 12.2), 16.0)
	await save("03-jardim-botanico")
	await frame(Map.ORIGIN + Vector3(40.5, .04, -8.4), 15.2)
	await save("04-observatorio")
	await lab(0, [3,3,6])
	await save("05-partilha-da-agua")
	game.hud.close_overlay()
	await lab(1, [4,2])
	await save("06-nova-carta")
	game.hud.close_overlay()
	await lab(12, [1,1,0,0])
	await save("07-automato")
	game.hud.close_overlay()
	await lab(7, [1,2,0])
	await save("08-indicadores-de-ph")
	game.hud.close_overlay()
	game.hud.show_academy_journal()
	await save("09-biblioteca-pessoal")
	game.hud.close_overlay()
	var campus := game.session.region_runtime.get_scene(Map.ID) as Campus
	campus.set_bridge(true)
	await frame(Map.ORIGIN + Vector3(1.52, .045, 4.0), 15.0)
	await save("10-ponte-construida")
	game.toggle_overlay(&"atlas")
	await save("11-mapa-da-academia")
	game.hud.close_overlay()
	for index in 3:
		game.pixel_render.apply_profile(index, false)
		await frame(Vector3(0, .08, 3.7), 11.2)
		await save("12-vale-perfil-%d" % index)
	game.pixel_render.apply_profile(1, false)
	await frame(Vector3(46, .08, 5), 10.9)
	await save("13-cisterna")
	await frame(Map.ORIGIN + Vector3(-7.5, .04, 11.5), 22.0)
	await measure()
	quit(int(failures > 0))

func measure() -> void:
	var intervals: Array[float] = []
	var previous := Time.get_ticks_usec()
	for index in 36:
		await RenderingServer.frame_post_draw
		var timestamp := Time.get_ticks_usec()
		intervals.append(float(timestamp - previous) / 1000.0)
		previous = timestamp
	intervals.sort()
	var total := 0.0
	for interval in intervals:
		total += interval
	print("Praça da Academia · %.2f FPS · p95 %.2f ms · %d chamadas de desenho" %
		[36000.0 / total, intervals[34], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
