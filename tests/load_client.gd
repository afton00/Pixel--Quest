extends SceneTree

const Profiles = preload("res://characters/profiles.gd")
const MainScene = preload("res://client/main.tscn")
const LIMIT: int = 8

func _initialize() -> void:
	run.call_deferred()

func barrier(directory: String, label: String, slot: int) -> bool:
	var marker := FileAccess.open(directory.path_join("%s-%d" % [label, slot]), FileAccess.WRITE)
	if marker == null:
		return false
	marker.close()
	var deadline := Time.get_ticks_msec() + 12000
	while Time.get_ticks_msec() < deadline:
		var arrived := 0
		for index in range(1, LIMIT + 1):
			if FileAccess.file_exists(directory.path_join("%s-%d" % [label, index])):
				arrived += 1
		if arrived == LIMIT:
			return true
		await process_frame
	return false

func run() -> void:
	var slot := 0
	var sync_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--slot="):
			slot = int(arg.trim_prefix("--slot="))
		elif arg.begins_with("--sync-dir="):
			sync_dir = arg.trim_prefix("--sync-dir=")
	set_meta("nexoria_profile", {"alias": "Vigia %d" % slot, "kit": slot % 2,
		"credential": Profiles.new_credential()})
	set_meta("nexoria_join", true)
	var game: Node = MainScene.instantiate()
	root.add_child(game)
	var start := Time.get_ticks_msec()
	var converged := false
	while Time.get_ticks_msec() - start < 12000:
		var names_ready := 0
		for player in game.session.players.values():
			if player.alias.begins_with("Vigia "):
				names_ready += 1
		if names_ready == LIMIT:
			converged = true
			break
		await process_frame
	if not converged:
		printerr("Carga %d: %d jogadores visíveis" % [slot, game.session.players.size()])
		quit(1)
		return
	var join_ms := Time.get_ticks_msec() - start
	if not await barrier(sync_dir, "ready", slot):
		printerr("Carga %d: sincronização de início excedeu o prazo" % slot)
		quit(1)
		return
	var own: CharacterBody3D = game.session.own_player()
	var before := own.global_position
	var samples := 0
	for index in range(6):
		var action := &"move_down" if index % 2 == 0 else &"move_up"
		Input.action_press(action)
		await create_timer(.56).timeout
		Input.action_release(action)
		if own.global_position.distance_to(before) > .30:
			samples += 1
		before = own.global_position
	var ok: bool = samples >= 5 and game.session.players.size() == LIMIT
	print("Carga %d: peers=%d convergencia_ms=%d movimento=%d/6" % [slot, game.session.players.size(), join_ms, samples])
	# Todos permanecem conectados até o último cliente medir suas amostras.
	ok = await barrier(sync_dir, "done", slot) and ok
	await create_timer(slot * .07).timeout
	get_multiplayer().multiplayer_peer.close()
	quit(0 if ok else 1)
