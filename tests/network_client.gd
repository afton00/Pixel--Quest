extends SceneTree

var game: Node
var checks: int = 0
var failures: Array[String] = []
var lead: bool = false

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)

func wait_for(condition: Callable, timeout_seconds: float = 7.0) -> bool:
	var expires := Time.get_ticks_msec() + int(timeout_seconds * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < expires:
		await process_frame
	return condition.call()

func run() -> void:
	lead = "--lead" in OS.get_cmdline_user_args()
	var scene: PackedScene = load("res://client/main.tscn")
	game = scene.instantiate()
	root.add_child(game)
	var two_players := await wait_for(func() -> bool: return game.session.players.size() == 2)
	check(two_players, "dois jogadores reais aparecem neste cliente")
	if not two_players:
		report()
		return
	var own_id := get_multiplayer().get_unique_id()
	var other_id: int
	for id: int in game.session.players:
		if id != own_id:
			other_id = id
	var own: CharacterBody3D = game.session.players[own_id]
	var other: CharacterBody3D = game.session.players[other_id]
	var initial: Vector3 = own.global_position if lead else other.global_position
	if lead:
		Input.action_press("move_up")
		var reached := await wait_for(func() -> bool: return own.global_position.distance_to(game.world.VALVE) < 1.65)
		Input.action_release("move_up")
		check(reached and own.global_position.distance_to(initial) > 3.0, "servidor executa o movimento até a comporta")
		if reached:
			check(game.interact(), "interação abre o regulador on-line")
			for target: Vector2i in [Vector2i(4, 8), Vector2i(6, 12)]:
				for channel in range(2):
					for step in range(target[channel]):
						game.adjust_irrigation(channel, 1)
						await create_timer(0.08).timeout
				var accumulated := await wait_for(func() -> bool: return game.irrigation.flow == target)
				check(accumulated, "servidor confirma a vazão %s" % str(target))
				game.test_irrigation()
				await create_timer(0.20).timeout
			check(game.irrigation.completed and not game.world.gate.visible, "servidor valida reparo e replica liberação da trilha")
		# Mantenha a sessão viva até o observador receber a abertura.
		await create_timer(0.9).timeout
		get_multiplayer().multiplayer_peer.close()
	else:
		game.session.request_valve(0, 1)
		await create_timer(0.30).timeout
		check(game.irrigation.flow == Vector2i.ZERO, "servidor rejeita ajuste fora de alcance")
		var moved := await wait_for(func() -> bool: return other.global_position.distance_to(initial) > 2.0)
		check(moved, "outro cliente observa o movimento replicado")
		var gate_open := await wait_for(func() -> bool: return not game.world.gate.visible, 9.0)
		check(gate_open and not game.irrigation.completed, "trilha é compartilhada e aprendizado permanece individual")
		var removed := await wait_for(func() -> bool: return not game.session.players.has(other_id))
		check(removed and game.session.players.has(own_id), "desconexão remove apenas o jogador que saiu")
	report()

func report() -> void:
	for failure in failures:
		printerr("FAIL: ", failure)
	print("ENet %s: %d/%d verificações passaram" % ["operador" if lead else "observador", checks - failures.size(), checks])
	quit(0 if failures.is_empty() else 1)
