extends SceneTree
## Same positions, times and camera on the Etapa 10 and Prompt 23 builds.

const Game = preload("res://client/main.tscn")
const Academy = preload("res://world/academy/layout.gd")
const Regions = preload("res://world/regions/catalog.tres")
const CASES := [
	["vale-dia", Vector3(5.6, .05, 6.3), 300.0, 7.9],
	["vale-noite", Vector3(5.6, .05, 6.3), 636.0, 7.9],
	["floresta-vegetacao", Vector3(4.7, .10, 81.0), 300.0, 8.4],
	["floresta-chuva", Vector3(4.7, .10, 81.0), 395.0, 8.4],
	["floresta-nevoa", Vector3(4.7, .10, 81.0), 605.0, 8.4],
	["lagoa", Vector3(-25.1, .10, 59.0), 318.0, 9.0],
	["bairro-dia", Vector3(47.0, .07, -42.73), 301.0, 9.4],
	["bairro-noite", Vector3(47.0, .07, -42.73), 632.0, 9.4],
	["campus", Academy.ORIGIN + Vector3(0, .10, 17.75), 312.0, 9.2],
]

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var output := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
	if DisplayServer.get_name() == "headless" or output.is_empty() or DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(2)
		return
	set_meta("nexoria_animation_demo", true)
	var game := Game.instantiate()
	root.add_child(game)
	var demo: Node = game.get("animation_demo")
	if demo != null:
		demo.panel.hide()
	var session: Node = game.session
	session.set_physics_process(false)
	game.set_physics_process(false)
	game.pixel_render.apply_profile(1, false)
	var actor: CharacterBody3D = session.own_player()
	var failed := false
	for scene: Array in CASES:
		var at: Vector3 = scene[1]
		var epoch: float = scene[2]
		actor.position = at
		session.region_runtime.prepare_position(at)
		session.region_runtime.refresh([at])
		var region := Regions.region_at(at)
		game.camera.zoom_target = scene[3]
		game.camera.size = scene[3]
		game.camera.focus(at, 1.0)
		game._update_city_view(region, at)
		game.world.update_biome(false)
		if game.world.valley_scenery != null:
			game.world.valley_scenery.visible = region.id != Academy.ID
		var climate: Dictionary = game.regional_weather.sample_urban(region.city, epoch) if region.city != null else {}
		game.update_regional_weather(region.id, at, epoch, .16, climate)
		if game.has_method("_update_landmarks"):
			game._update_landmarks(region, at, epoch, .19)
			if is_instance_valid(game._city_view):
				game._city_view.animate_at(at, climate.hour, 1, true, .18)
		for frame in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var result := root.get_texture().get_image().save_png(output.path_join(String(scene[0]) + ".png"))
		if result == OK:
			print("Captura ", scene[0])
		else:
			failed = true
	quit(int(failed))
