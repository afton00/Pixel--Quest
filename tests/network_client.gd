extends SceneTree

const CameraRig = preload("res://client/follow_camera.gd")
var game: Node
var checks: int = 0
var failures: Array[String] = []
var lead: bool = false
const LEAD_ALIAS := "Runa de Âmbar"
const SECOND_ALIAS := "Vento Turvo"
const DIRECTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)

func wait_for(condition: Callable, timeout_seconds: float = 9.0) -> bool:
	var expires := Time.get_ticks_msec() + int(timeout_seconds * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < expires:
		await process_frame
	return condition.call()

func go_to(actor: Node3D, target: Vector3, tolerance: float) -> bool:
	var right := CameraRig.map_direction(Vector2.RIGHT)
	var down := CameraRig.map_direction(Vector2.DOWN)
	var start := Time.get_ticks_msec()
	while actor.global_position.distance_to(target) > tolerance and Time.get_ticks_msec() - start < 5500:
		var offset := target - actor.global_position
		var flat := Vector2(offset.x, offset.z)
		var lateral := flat.dot(right)
		var depth := flat.dot(down)
		var input := [lateral < -.25, lateral > .25, depth < -.25, depth > .25]
		for index in range(DIRECTIONS.size()):
			if input[index]:
				Input.action_press(DIRECTIONS[index])
			else:
				Input.action_release(DIRECTIONS[index])
		await physics_frame
	for action in DIRECTIONS:
		Input.action_release(action)
	return actor.global_position.distance_to(target) <= tolerance

func run() -> void:
	lead = "--lead" in OS.get_cmdline_user_args()
	var own_alias := LEAD_ALIAS if lead else SECOND_ALIAS
	var file_path := "user://nexoria_network_lead.cfg" if lead else "user://nexoria_network_partner.cfg"
	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(file_path)
	var entry: PackedScene = load("res://client/entry.tscn")
	var menu: Node = entry.instantiate()
	menu.profile_path = file_path
	set_meta("nexoria_returning", true)
	root.add_child(menu)
	current_scene = menu
	check(menu.create_profile(own_alias, 1 if lead else 0), "menu cria personagem antes de conectar")
	menu.enter_world(true)
	await scene_changed
	DirAccess.remove_absolute(file_path)
	game = current_scene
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
	var other_alias := SECOND_ALIAS if lead else LEAD_ALIAS
	var other_registered := await wait_for(func() -> bool: return other.alias == other_alias)
	check(own.alias == own_alias and other_registered and other.kit == (0 if lead else 1), "servidor replica apelido e kit escolhidos no menu")
	var initial: Vector3 = own.global_position if lead else other.global_position
	if lead:
		var guided := await go_to(own, game.world.GUIDE, 1.45)
		check(guided and game.talk_to_guide(), "operador chega a Iara e abre diálogo")
		game.hud.dialogue_action.pressed.emit()
		var accepted := await wait_for(func() -> bool: return game.quest_stage == 1)
		check(accepted, "servidor valida aceite da missão")
		game.chat(1)
		var reached := await go_to(own, game.world.VALVE, 1.48)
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
			check(game.irrigation.completed and not game.world.gate.visible and game.quest_stage == 2,
				"reparo entrega objetivo individual e replica liberação da trilha")
			game.hud.close_overlay()
			var returned := await go_to(own, game.world.GUIDE, 1.42)
			check(returned and game.talk_to_guide(), "operador volta a Iara depois do reparo")
			game.hud.dialogue_action.pressed.emit()
			var rewarded := await wait_for(func() -> bool: return game.quest_stage == 3 and own.experience == 70)
			check(rewarded, "servidor valida entrega e sincroniza 70 XP")
		await create_timer(0.45).timeout
		get_multiplayer().multiplayer_peer.close()
	else:
		game.session.request_valve(0, 1)
		game.session.quest_action(0)
		await create_timer(0.26).timeout
		check(game.irrigation.flow == Vector2i.ZERO and game.quest_stage == 0, "servidor rejeita ajustes e aceite à distância")
		var moved := await wait_for(func() -> bool: return other.global_position.distance_to(initial) > 2.0)
		check(moved, "outro cliente observa o movimento replicado")
		var line_received := await wait_for(func() -> bool: return "Runa de Âmbar · Vamos à comporta." in game.hud.chat_text)
		check(line_received, "mensagem predefinida chega ao outro jogador")
		var gate_open := await wait_for(func() -> bool: return not game.world.gate.visible, 13.0)
		check(gate_open and not game.irrigation.completed and own.experience == 0, "trilha é compartilhada e aprendizado permanece individual")
		var removed := await wait_for(func() -> bool: return not game.session.players.has(other_id))
		check(removed and game.session.players.has(own_id), "desconexão remove apenas o jogador que saiu")
	report()

func report() -> void:
	for failure in failures:
		printerr("FAIL: ", failure)
	print("ENet %s: %d/%d verificações passaram" % ["operador" if lead else "observador", checks - failures.size(), checks])
	quit(0 if failures.is_empty() else 1)
