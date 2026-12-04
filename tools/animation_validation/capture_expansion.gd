extends SceneTree

const Game = preload("res://client/main.tscn")
const Lab = preload("res://tools/animation_laboratory/laboratory.tscn")
const Classes = preload("res://characters/progression/catalog.tres")
const Work = preload("res://world/professions/catalog.gd")

var output := ""
var issues := 0

func _initialize() -> void:
	run.call_deferred()

func frames(count: int) -> void:
	for index in count:
		await process_frame

func capture(title: String) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image.save_png(output.path_join(title + ".png")) != OK:
		issues += 1
	else:
		print("Captura " + title)

func run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
	if output.is_empty() or DirAccess.make_dir_recursive_absolute(output) != OK or DisplayServer.get_name() == "headless":
		quit(2)
		return
	set_meta("nexoria_animation_demo", true)
	var game := Game.instantiate()
	root.add_child(game)
	game.pixel_render.apply_profile(1, false)
	game.animation_demo.panel.hide()
	var actor: CharacterBody3D = game.session.own_player()
	var yard: Vector3 = actor.position
	for index in range(3, Classes.selectable_classes.size()):
		game.animation_demo._class(index)
		actor.position = yard
		actor.heading = Vector3(.53,0,.85).normalized()
		actor.velocity = Vector3.ZERO
		actor.dash_left = 0.0
		game.camera.zoom_target = 6.2
		game.camera.size = 6.2
		game.camera.focus(yard, 1.0)
		await frames(7)
		game.session.perform_advanced(1, 102 if index == 3 else 105 if index != 5 else 101)
		await frames(4)
		await capture(Classes.selectable_classes[index])
	game.animation_demo.visit(13)
	game.campaign_interaction(actor, true)
	await frames(9)
	await capture("casa-dos-oficios")
	game.hud.close_overlay()
	game.session.exp_action(Work.BEGIN, 0)
	await frames(19)
	await capture("mineracao")
	game.animation_demo.visit(11)
	await frames(11)
	game.saga_cinematic.play_scene(game.camera, actor.position, "transformation", "Coro da Salmoura", actor)
	await frames(12)
	await capture("cinematica")
	await frames(25)
	root.remove_child(game)
	game.queue_free()
	await process_frame
	var lab := Lab.instantiate()
	root.add_child(lab)
	lab.category.select(2)
	lab.category.item_selected.emit(2)
	for index in [4, 5, 6, 7, 8, 9, 10, 11, 12]:
		lab.subject_menu.select(index)
		lab.subject_menu.item_selected.emit(index)
		await frames(4)
		await capture("fauna-%02d" % index)
	quit(int(issues > 0))
