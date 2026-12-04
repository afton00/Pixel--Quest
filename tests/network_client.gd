extends SceneTree

const Vigil = preload("res://quests/bell_vigil.gd")
const CameraRig = preload("res://client/follow_camera.gd")
var game: Node
var checks: int = 0
var failures: Array[String] = []
var lead: bool = false
const LEAD_ALIAS := "Runa de Âmbar"
const SECOND_ALIAS := "Vento Turvo"
const GUIDE_BYPASS := Vector3(-1.14, 0, -1.26)
const GUIDE_EXIT := Vector3(-0.82, 0, 1.28)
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
	var reached := actor.global_position.distance_to(target) <= tolerance
	if not reached:
		printerr("Trajeto interrompido em %s. Destino %s." % [actor.global_position, target])
	return reached

func run() -> void:
	lead = "--lead" in OS.get_cmdline_user_args()
	var own_alias := LEAD_ALIAS if lead else SECOND_ALIAS
	var file_path := "user://nexoria_network_lead.cfg" if lead else "user://nexoria_network_partner.cfg"
	var reconnect := "--reconnect" in OS.get_cmdline_user_args()
	var entry: PackedScene = load("res://client/entry.tscn")
	var menu: Node = entry.instantiate()
	menu.profile_path = file_path
	set_meta("nexoria_returning", true)
	root.add_child(menu)
	current_scene = menu
	if reconnect:
		check(menu.select_profile(0), "personagem original ainda está no menu")
	else:
		check(menu.create_profile(own_alias, 1 if lead else 0), "menu cria personagem antes de conectar")
	menu.enter_world(true)
	await scene_changed
	game = current_scene
	if "--expect-rejected" in OS.get_cmdline_user_args():
		var denied := await wait_for(func() -> bool: return game.hud.session_status == "Este personagem já está conectado.")
		check(denied and game.session.own_player() == null, "mesma chave em duas sessões é recusada")
		report()
		return
	if reconnect:
		var restored := await wait_for(func() -> bool: return game.session.own_player() != null and game.session.own_player().experience == (110 if lead else 40))
		check(restored, "progresso reaparece após reiniciar o servidor")
		if restored:
			var actor: CharacterBody3D = game.session.own_player()
			check(actor.bells_completed and game.session.archive_open, "estado cooperativo recuperado e trilha disponível")
			if lead:
				check(game.quest_stage == 3 and game.irrigation.completed and actor.kit == 0 and actor.trail_step, "recupera kit trocado, talento, missão e aprendizagem")
		if "--hold-session" in OS.get_cmdline_user_args() and restored:
			print("Perfil restaurado e mantido para teste de duplicata")
			var release_file := ""
			for argument in OS.get_cmdline_user_args():
				if argument.begins_with("--release-file="):
					release_file = argument.trim_prefix("--release-file=")
			if release_file.is_empty():
				await create_timer(3.2).timeout
			else:
				var released := await wait_for(func() -> bool: return FileAccess.file_exists(release_file), 25.0)
				check(released, "teste de duplicata termina com o personagem original conectado")
		report()
		return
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
	var replicas_ready := await wait_for(func() -> bool:
		return own.alias == own_alias and other.alias == other_alias and other.kit == (0 if lead else 1))
	check(replicas_ready, "servidor replica apelido e kit escolhidos no menu")
	var initial: Vector3 = own.global_position if lead else other.global_position
	if lead:
		var guided := await go_to(own, game.world.GUIDE, 1.45)
		check(guided and game.talk_to_guide(), "operador chega a Iara e abre diálogo")
		game.hud.dialogue_action.pressed.emit()
		var accepted := await wait_for(func() -> bool: return game.quest_stage == 1)
		check(accepted, "servidor valida aceite da missão")
		game.chat(1)
		await go_to(own, GUIDE_EXIT, 0.46)
		await go_to(own, GUIDE_BYPASS, 0.54)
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
			await go_to(own, GUIDE_BYPASS, 0.54)
			var returned := await go_to(own, game.world.GUIDE, 1.42)
			check(returned and game.talk_to_guide(), "operador volta a Iara depois do reparo")
			game.hud.dialogue_action.pressed.emit()
			var rewarded := await wait_for(func() -> bool: return game.quest_stage == 3 and own.experience == 70)
			check(rewarded, "servidor valida entrega e sincroniza 70 XP")
		await go_to(own, GUIDE_EXIT, 0.46)
		await go_to(own, GUIDE_BYPASS, 0.54)
		var west := await go_to(own, Vigil.PADS[0], 0.40)
		check(west, "primeiro explorador alcança a placa oeste")
		var alone := await wait_for(func() -> bool: return game.session.vigil_mask == 1)
		check(alone and not own.bells_completed, "uma placa sozinha não completa a missão")
		var duet := await wait_for(func() -> bool: return own.bells_completed and own.experience == 110, 22.0)
		check(duet, "placas simultâneas completam e premiam o operador")
		game.session.learn_trail()
		game.session.equip(0)
		await create_timer(0.32).timeout
		check(own.kit == 0 and own.trail_step, "ajustes de progresso são aplicados no servidor")
		await game.session.leave_server()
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
		var waiting := await wait_for(func() -> bool: return game.session.vigil_mask == 1, 12.0)
		await create_timer(Vigil.HOLD_SECONDS + .2).timeout
		check(waiting and game.session.vigil_mask == 1 and game.session.vigil_progress == 0 and own.experience == 0,
			"três segundos com só a primeira placa não dão recompensa")
		var east := await go_to(own, Vigil.PADS[1], 0.40)
		check(east, "segundo explorador alcança a placa leste")
		var started := await wait_for(func() -> bool: return game.session.vigil_progress > .13)
		Input.action_press("move_down")
		await create_timer(.46).timeout
		Input.action_release("move_down")
		var reset := await wait_for(func() -> bool: return game.session.vigil_progress == 0 and game.session.vigil_mask == 1)
		check(started and reset and not own.bells_completed, "sair de uma placa reinicia a contagem")
		await go_to(own, Vigil.PADS[1], 0.40)
		var shared := await wait_for(func() -> bool: return own.bells_completed and own.experience == 40, 10.0)
		check(shared, "segunda placa mantida até o fim premia o parceiro")
		var removed := await wait_for(func() -> bool: return not game.session.players.has(other_id))
		check(removed and game.session.players.has(own_id), "desconexão remove apenas o jogador que saiu")
	report()

func report() -> void:
	for failure in failures:
		printerr("FAIL: ", failure)
	print("Rede %s: %d/%d verificações passaram" % ["operador" if lead else "observador", checks - failures.size(), checks])
	quit(0 if failures.is_empty() else 1)
