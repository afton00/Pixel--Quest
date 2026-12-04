extends SceneTree
## Normal Godot server and two authenticated players, with a recorded observer on either revision.

const Game = preload("res://client/main.tscn")
const Session = preload("res://networking/session.gd")
const Valley = preload("res://world/awakening_valley.gd")

var _written := false

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var server := "--server" in args
	var recording := "--observer" in args
	var output := ""
	for arg in args:
		if arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
	if not server:
		var alias := "Iara do Vale" if recording else "Nico do Canal"
		set_meta("nexoria_join", true)
		set_meta("nexoria_profile", {"alias": alias, "kit": 0 if recording else 1, "credential": alias.sha256_text()})
	var game := Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var session: Session = game.session
	if server:
		await _arrange(session)
		return
	if not await _wait(func() -> bool:
		var own := session.own_player()
		return (own != null and session.players.size() == 2 and own.replica_position.distance_squared_to(Valley.DUMMY) < 12.0
			and _other_position(session).distance_squared_to(Valley.DUMMY) < 12.0)):
		for player: CharacterBody3D in session.players.values():
			print("Snapshot  ", player.alias, "  ", player.replica_position)
		printerr("FAIL: dois clientes precisam estar presentes na mesma sessão")
		quit(1)
		return
	session.players[session.multiplayer.get_unique_id()].position = session.own_player().replica_position
	if recording:
		game.hud.visible = false
		game.pixel_render.apply_profile(1, false)
		game.camera.zoom_target = 7.8
		game.camera.size = 7.8
		game.camera.focus(Valley.DUMMY + Vector3(0, 0, 1.45), 1.0)
		var start: Vector3 = _other_position(session)
		session.move_local(Vector2(-.56, -.28))
		await create_timer(.44).timeout
		session.move_local(Vector2.ZERO)
		session.request_attack()
		await create_timer(.40).timeout
		if not await _wait(func() -> bool: return _other_position(session).distance_squared_to(start) > .10, 6.0):
			printerr("FAIL: avatar remoto precisa se mover pelo servidor")
			quit(1)
			return
		await RenderingServer.frame_post_draw
		_written = not output.is_empty() and root.get_texture().get_image().save_png(output) == OK
		await create_timer(.46).timeout
	else:
		await create_timer(.28).timeout
		session.move_local(Vector2(.68, -.22))
		await create_timer(.36).timeout
		session.move_local(Vector2.ZERO)
		session.request_attack()
		await create_timer(7.8).timeout
	await session.leave_server()
	print("Multiplayer · %s · dois avatares autenticados%s" % ["observador" if recording else "companheiro",
		" e deslocamento remoto" if _written else ""])
	quit(int(recording and not _written))

func _arrange(session: Session) -> void:
	if not await _wait(func() -> bool: return session.players.size() == 2):
		return
	for body: CharacterBody3D in session.players.values():
		var offset := Vector3(-.90, .05, 1.76) if body.alias == "Iara do Vale" else Vector3(1.10, .05, 1.38)
		session._relocate(body, Valley.DUMMY + offset)
		body.heading = (Valley.DUMMY - body.position).slide(Vector3.UP).normalized()
		print("Posição inicial  ", body.alias, "  ", body.position)

func _other_position(session: Session) -> Vector3:
	var own := session.own_player()
	for body: CharacterBody3D in session.players.values():
		if body != own:
			return body.replica_position
	return Vector3.INF

func _wait(predicate: Callable, duration: float = 13.0) -> bool:
	var deadline := Time.get_ticks_msec() + roundi(1000 * duration)
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await physics_frame
	return predicate.call()
