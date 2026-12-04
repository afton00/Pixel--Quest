extends SceneTree
## Records the same solo scene and camera from Godot, with optional extended demonstration shots.

const Game = preload("res://client/main.tscn")
const Hero = preload("res://characters/explorer.gd")
const Valley = preload("res://world/awakening_valley.gd")
const TITLES := ["patio", "agricultor", "ferreiro", "professora", "floresta",
	"criatura-florestal", "quadrupede", "automato", "miniboss", "mares", "arconte", "coro", "academia"]

var game: Node3D
var output := ""
var extended := false
var _errors := 0

func _initialize() -> void:
	run.call_deferred()

func frames(count: int) -> void:
	for frame in count:
		await process_frame

func capture(label: String) -> void:
	if output.is_empty():
		return
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(output.path_join(label + ".png"))
	if result != OK:
		_errors += 1
		printerr("Captura %s: %s" % [label, error_string(result)])
	else:
		print("Captura " + label)

func run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("A captura requer o renderizador gráfico do Godot.")
		quit(2)
		return
	for option: String in OS.get_cmdline_user_args():
		if option.begins_with("--output="):
			output = option.trim_prefix("--output=")
		elif option == "--extended":
			extended = true
	if not output.is_empty() and DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(2)
		return
	if extended:
		set_meta("nexoria_animation_demo", true)
	game = Game.instantiate()
	root.add_child(game)
	game.pixel_render.apply_profile(1, false)
	game.set_physics_process(false)
	await frames(3)
	var actor: Hero = game.session.own_player()
	actor.progression.select_class("guardian")
	actor.set_class_appearance("guardian")
	actor.reset_vitals()
	actor.position = Valley.DUMMY + Vector3(-1.36, .06, 2.4)
	game.camera.zoom_target = 7.2
	game.camera.size = 7.2
	game.camera.focus(actor.position, 1.0)
	game.session.move_local(Vector2(.71, -.71))
	await frames(10)
	await capture("marcha")
	game.session.move_local(Vector2(-.45, .89), false, true)
	await frames(7)
	await capture("corrida")
	game.session.move_local(Vector2.ZERO)
	actor.position = Valley.DUMMY + Vector3(-.36, .06, 1.35)
	actor.heading = (Valley.DUMMY - actor.position) * Vector3(1, 0, 1)
	actor.heading = actor.heading.normalized()
	await frames(4)
	for step in 3:
		actor.attack_cooldown = 0.0
		game.session.attack(1)
		await frames(2)
		await capture("combo-%d" % (step + 1))
		await frames(6)
	game.session.request_dash()
	await frames(4)
	await capture("esquiva")
	await frames(9)
	if extended:
		game.set_physics_process(true)
		var demo: Node = game.get("animation_demo")
		demo.panel.hide()
		for index in range(1, TITLES.size()):
			demo.visit(index)
			game.camera.zoom_target = 8.0
			await frames(9)
			if index in [8, 9, 10, 11]:
				await frames(14)
			await capture(TITLES[index])
			await frames(8)
		demo.clock = 503.0
		demo.visit(4)
		await frames(15)
		await capture("chuva-floresta")
		demo.clock = 682.0
		await frames(10)
		await capture("noite-floresta")
		root.remove_child(game)
		game.queue_free()
		await process_frame
		var laboratory: Node = load("res://tools/animation_laboratory/laboratory.tscn").instantiate()
		root.add_child(laboratory)
		laboratory.category.select(5)
		laboratory.category.item_selected.emit(5)
		laboratory.subject_menu.select(1)
		laboratory.subject_menu.item_selected.emit(1)
		laboratory.collisions.button_pressed = true
		for clip in laboratory.clip_menu.item_count:
			if laboratory.clip_menu.get_item_metadata(clip) == "transformacao":
				laboratory.clip_menu.select(clip)
				laboratory.clip_menu.item_selected.emit(clip)
		await frames(8)
		await capture("laboratorio-arconte")
		await frames(20)
	quit(int(_errors > 0))
