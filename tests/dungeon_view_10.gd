extends SceneTree

const Game = preload("res://client/main.tscn")
const Dungeons = preload("res://world/dungeons/director.gd")
const Plan = preload("res://world/dungeons/layout.gd")
const Coast = preload("res://world/cistern.gd")
const Valley = preload("res://world/awakening_valley.gd")

var game: Node3D
var session: Node
var actor: CharacterBody3D
var count := 0
var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, note: String) -> void:
	count += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + note)

func exercise() -> void:
	var output := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):
			output = arg.trim_prefix("--capturas=")
	if not output.is_empty():
		DirAccess.make_dir_recursive_absolute(output)
	game = Game.instantiate()
	root.add_child(game)
	session = game.session
	session.set_physics_process(false)
	actor = session.own_player()
	actor.position = Plan.GALLERY_PORTAL
	session.region_runtime.prepare_position(actor.position)
	await physics_frame
	check(session.exp_action(Dungeons.CREATE, Plan.GALLERY), "pórtico abre as Galerias")
	var run: Dungeons.Run = session.dungeons.run_for(1)
	var unit := run.enemies[1]
	actor.position = unit.global_position + Vector3(0, 0, 1.55)
	run.update(.05, session.players)
	check(unit.state == Dungeons.Enemy.State.WINDUP and unit._cue != null, "aviso geométrico no plano de combate")
	game.camera.focus(actor.position, 1.0)
	for profile in 3:
		game.pixel_render.apply_profile(profile, false)
		await physics_frame
		await RenderingServer.frame_post_draw
		var samples: Array[float] = []
		var draws := 0
		for repeat in 16:
			var before := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			samples.append(float(Time.get_ticks_usec() - before) / 1000.0)
			draws += int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		samples.sort()
		var elapsed := float(samples.reduce(func(a: float, b: float) -> float: return a + b, 0.0))
		print("Galeria · perfil %d · %.2f FPS · p95 %.2f ms · %.0f chamadas em média" % [
			profile, 16000.0 / maxf(1.0, elapsed), samples[15], float(draws) / 16])
		var frame := root.get_texture().get_image()
		check(not frame.is_empty() and frame.get_size().x >= 1000 and game.hud.map_view.dungeon_slot == run.slot,
			"perfil %d renderiza a Galeria e o mapa local" % profile)
		if not output.is_empty():
			frame.save_jpg(output.path_join("galeria-perfil-%d.jpg" % profile), .87)
	for enemy: Dungeons.Enemy in [run.enemies[1], run.enemies[2]]:
		session.dungeons.hit(1, actor, enemy, 350)
	run.weights = Vector2i(8, 4)
	actor.position = run.global_position + Plan.SUM_LEVER
	session.exp_action(Dungeons.INTERACT, 3)
	for current: Dungeons.Enemy in run.enemies.values():
		if current.species.rank == "mini":
			session.dungeons.hit(1, actor, current, 350)
	actor.position = run.global_position + Vector3(1.65, 0, -56.5)
	run.update(.02, session.players)
	run._boss._strike_index = 1
	run._boss._set_state(Dungeons.Enemy.State.RECOVER)
	run.update(.05, session.players)
	game.camera.focus(actor.position, 1.0)
	await physics_frame
	await RenderingServer.frame_post_draw
	check(run._boss._rig.skeleton.get_bone_count() >= 5 and run._boss._cue != null, "Arconte animado com aviso de área nativo")
	if not output.is_empty():
		root.get_texture().get_image().save_jpg(output.path_join("arconte-anel.jpg"), .90)
	actor.position = run.global_position + Plan.LOBBY_RETURN
	session.exp_action(Dungeons.INTERACT, 0)
	for profile in 3:
		game.pixel_render.apply_profile(profile, false)
		actor.position = Coast.ENTRY
		game.camera.focus(actor.position, 1.0)
		await physics_frame
		await RenderingServer.frame_post_draw
		check(game.campaign.cistern_scenery.visible, "perfil %d preserva apresentação da Cisterna" % profile)
		actor.position = Valley.SPAWN
		game.camera.focus(actor.position, 1.0)
		await physics_frame
		await RenderingServer.frame_post_draw
		check(game.world.valley_scenery.visible and game.hud.map_view.dungeon_slot < 0, "perfil %d preserva apresentação do Vale" % profile)
	root.remove_child(game)
	game.queue_free()
	await process_frame
	print("Expedições 10 gráficas: %d/%d verificações" % [count - failures, count])
	quit(int(failures > 0))
