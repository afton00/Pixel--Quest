extends SceneTree

const Game = preload("res://client/main.tscn")
const Appearance = preload("res://characters/appearance.gd")
const Explorer = preload("res://characters/explorer.gd")

var output: String

func _initialize() -> void:
	run.call_deferred()

func record(name: String) -> bool:
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(output.path_join(name + ".png"))
	print("Captura %s · %s" % [name, error_string(result)])
	return result == OK

func focus(game: Node, actor: Explorer, at: Vector3, heading: Vector3, zoom: float) -> void:
	actor.position = at
	actor.heading = heading
	actor.visuals.rotation.y = atan2(-heading.x, -heading.z)
	game.camera.size = zoom
	game.camera.zoom_target = zoom
	game.camera.focus(at, 1.0)

func frames(amount: int) -> void:
	for frame in amount:
		await process_frame

func use_class(actor: Explorer, class_id: String) -> void:
	actor.progression.initialize(actor.kit)
	actor.progression.select_class(class_id)
	actor.set_class_appearance(class_id)
	actor.reset_vitals()
	actor.attack_cooldown = 0.0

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
	game.pixel_render.apply_profile(1, false)
	await process_frame
	var actor: Explorer = game.session.own_player()
	var artwork := ["guardiao", "explorador", "arcanista"]
	var portrait_spots: Array[Vector3] = [Vector3(.2, .05, 1.7), Vector3(3.8, .05, 5.4), Vector3(-1.0, .05, -4.85)]
	var view := Vector3(.59, 0, .81).normalized()
	var ok := true
	for index in Appearance.CLASS_MODELS.size():
		var class_id: String = Appearance.CLASS_MODELS[index]
		use_class(actor, class_id)
		actor.restore_appearance(Appearance.defaults())
		focus(game, actor, portrait_spots[index], view, 5.3)
		await frames(12)
		ok = await record(artwork[index] + "-equipamento") and ok
		var dummy: Node3D = game.session.dummy
		var offset := 1.45 if index == 0 else 2.1
		var direction := Vector3(.68, 0.0, .73).normalized()
		focus(game, actor, dummy.position - direction * offset + Vector3.UP * .04, direction, 6.15)
		await frames(3)
		game.session.attack(1)
		if not actor.actions.is_playing():
			printerr("Ação de combate ausente em " + class_id)
			ok = false
		else:
			actor.actions.pause()
			await frames(4)
			ok = await record(artwork[index] + "-combate") and ok
			actor.actions.stop()
	for index in Appearance.CLASS_MODELS.size():
		use_class(actor, Appearance.CLASS_MODELS[index])
		actor.restore_appearance(PackedInt32Array([index, (index + 1) % 3, index, 2 - index, index, 2, 1, index, 2, 1, 2]))
		focus(game, actor, portrait_spots[index], view, 6.45)
		await frames(9)
		game.hud.set_appearance(actor.appearance, true)
		game.hud.toggle_appearance()
		await frames(12)
		ok = await record(artwork[index] + "-personalizacao") and ok
		game.hud.close_overlay()
	var work_at := Appearance.WORKBENCH + Vector3(.90, .04, .13)
	actor.bag.give("mist_leaf")
	focus(game, actor, work_at, Vector3.LEFT, 5.75)
	await frames(3)
	if game.session.request_hero_action(Appearance.CRAFT):
		actor.actions.seek(.37, true)
		actor.actions.pause()
		await frames(6)
		ok = await record("fabricacao") and ok
	else:
		ok = false
	quit(0 if ok else 1)
