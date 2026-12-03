extends SceneTree

const Game = preload("res://client/main.tscn")
const Academy = preload("res://education/academy/workshop.gd")
const Grounds = preload("res://world/academy/layout.gd")
const Campus = preload("res://world/academy/campus.gd")
const Session = preload("res://networking/session.gd")
const Vale = preload("res://world/awakening_valley.gd")
const Coast = preload("res://world/cistern.gd")
const Expedition = preload("res://quests/expedition.gd")
const Lesson = preload("res://education/irrigation.gd")
const Document = preload("res://persistence/progress_document.gd")

var checks := 0
var failures := 0
var game: Node
var session: Session
var page: Dictionary = {}

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + detail)

func start(name: String, online: bool) -> void:
	if not name.is_empty():
		set_meta("nexoria_profile", {"alias": name, "kit": 0, "credential": name.sha256_text()})
		set_meta("nexoria_join", online)
	game = Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	session = game.session
	session.exploration_feedback.connect(func(result: Dictionary) -> void:
		if result.has("academy") or result.has("crew"):
			page = result)

func frames(count: int = 3) -> void:
	for index in count:
		await physics_frame

func place(at: Vector3) -> void:
	var actor := session.own_player()
	actor.position = at
	actor.velocity = Vector3.ZERO
	session.region_runtime.prepare_position(at)
	await frames()

func until(predicate: Callable, seconds: float = 6.0) -> bool:
	var limit := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < limit:
		if predicate.call():
			return true
		await process_frame
	return false

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--server" in args:
		start("", false)
		await fixture()
		return
	if "--join" in args:
		await online("--other" not in args, "--reconnect" in args)
		await session.leave_server()
	else:
		start("Ensaio Academia " + str(Time.get_ticks_usec()), false)
		Engine.time_scale = 3.0
		await field()
		await campus_path()
		await lessons()
		await persistence()
	print("Academia 08: %d/%d verificações" % [checks - failures, checks])
	quit(int(failures > 0))

func field() -> void:
	var actor := session.own_player()
	await place(Academy.FIELD[0])
	check(not session.exp_action(Academy.OPEN, 0), "a comporta precisa ser calibrada para o ensaio no Vale")
	var lesson := session.solo_lesson
	for index in 3:
		lesson.try_flow()
	check(lesson.feedback.contains("Em 9 L/min") and lesson.learning.status("direct_proportion").failure_count == 3,
		"irrigação adaptativa oferece exemplo depois de dificuldades")
	lesson.adjust(0, 4)
	lesson.adjust(1, 8)
	check(lesson.try_flow() and not lesson.learning.mastered("direct_proportion"), "primeira calibração preserva a exigência da segunda")
	lesson.adjust(0, 6)
	lesson.adjust(1, 12)
	check(lesson.try_flow() and lesson.learning.mastered("direct_proportion") and game.session.archive_open,
		"duas vazões reabrem o Arquivo pelo domínio original")
	check(session.exp_action(Academy.OPEN, 0) and page.academy == 0, "Iara permite estender a partilha no Vale")
	await place(Coast.MIRO)
	check(session.exp_action(Expedition.MIRO, 0) and actor.bag.map_stage == 1, "Miro ainda inicia o percurso")
	for index in Coast.MARKS.size():
		await place(Coast.MARKS[index])
		check(session.exp_action(Expedition.MARK, index), "marco original validado")
		if index == 0:
			await place(Academy.FIELD[1])
			check(session.exp_action(Academy.OPEN, 1), "bancada da ponte disponível após iniciar percurso")
	await place(Coast.MIRO)
	check(session.exp_action(Expedition.MIRO, 0) and actor.bag.map_stage == 5, "Miro entrega a Carta do Vale")
	check(not session.exp_action(Academy.TRAVEL, Grounds.GATE_ROUTE), "sem embarque remoto")
	game.hud.close_overlay()

func campus_path() -> void:
	await place(Academy.Town.center + Academy.Town.DEPOT + Vector3(.66, 0, 0))
	check(session.exp_action(Academy.TRAVEL, Grounds.GATE_ROUTE), "a Estação Cívica abre a Academia")
	await frames()
	var campus := session.region_runtime.get_scene(Grounds.ID) as Campus
	check(campus != null and session.own_player().is_on_floor(), "campus preparado com colisão antes da chegada")
	check(not session.exp_action(Academy.OPEN, 12), "bancada remota não abre")
	var start := Grounds.ORIGIN
	check(await walk(start + Vector3(0, 0, 17.5)), "porta da biblioteca leva fisicamente à avenida")
	for target in [Vector3(-50.37, 0, 17.5), Vector3(-50.37, 0, 6.0), Vector3(-49, 0, 5.4), Vector3(-49, 0, -8.1), Vector3(-49, 0, -17)]:
		check(await walk(start + target), "percurso físico até %s · posição %s" % [target, session.own_player().position])
	check(await walk(Grounds.station(6)), "porta da ala de Física liga a avenida à bancada")
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	game._unhandled_input(press)
	check(game.hud.academy_lab.station == 6 and game.hud.academy_lab_panel.visible, "E abre estação pelo fluxo normal")
	game.hud.close_overlay()
	await place(Grounds.ORIGIN + Vector3(0, .04, -6.2))
	var crossed := await walk(Grounds.ORIGIN + Vector3(0, 0, 5.5), 72)
	check(not crossed and session.own_player().position.z < Grounds.ORIGIN.z - 3.5, "ponte central fechada tem colisão")
	await place(Grounds.CREW_NORTH)
	check(session.exp_action(Academy.COOPERATE, 8) and page.text.contains("dois exploradores"),
		"ensaio em solo explica a cooperação sem conceder selo")
	for index in Grounds.STATIONS.size():
		var at := Grounds.station(index)
		var body: CharacterBody3D = session.own_player()
		var request := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.5, at - Vector3.UP)
		request.exclude = [body.get_rid()]
		var spot := body.get_world_3d().direct_space_state.intersect_ray(request)
		check(not spot.is_empty() and absf(spot.position.y - at.y) < .16, "piso acessível da bancada %d" % index)

func walk(point: Vector3, limit: int = 480) -> bool:
	var actor := session.own_player()
	for index in limit:
		var d := point - actor.position
		var direction := Vector2(d.x, d.z)
		if direction.length() <= .28:
			session.move_local(Vector2.ZERO)
			return true
		session.move_local(direction.normalized(), false, direction.length() > 1.4)
		await physics_frame
	session.move_local(Vector2.ZERO)
	return false

func run_case(code: int, scenario: int, values: Array) -> bool:
	return session.exp_action(Academy.RUN, Academy.encode(code, scenario, PackedInt32Array(values)))

func lessons() -> void:
	var record := session.solo_lesson.learning
	var chart := Academy.Curriculum.find(1)
	await place(Grounds.station(1))
	check(not run_case(1, 0, [4,2]), "teste exige bancada aberta")
	check(session.exp_action(Academy.OPEN, 1), "nova carta inicializada")
	for row in [[1,2], [2,2], [3,2]]:
		check(run_case(1, 0, row) and not page.passed, "erro produz resultado de localização")
	check(page.guide.contains("Exemplo resolvido") and page.guide.contains("equivalente"), "adaptação oferece dica e ensaio equivalente")
	check(session.exp_action(Academy.PRACTICE, 1) and page.case == 3, "alternativa usa outro cenário")
	check(run_case(1, 3, chart.cases[3].answer) and page.passed and record.status("academy_survey").evidence.is_empty(),
		"ensaio guiado não conta no domínio")
	var subjects := {}
	for code in Academy.Curriculum.activities.size():
		var activity := Academy.Curriculum.find(code)
		var identifier := Academy.Curriculum.key(activity)
		subjects[activity.discipline] = true
		check(not activity.reference.is_empty() and not activity.review_required.is_empty() and not activity.objective.is_empty(),
			"metadados de " + activity.discipline)
		for index in activity.cases.size():
			var setup := PackedInt32Array(activity.cases[index].answer)
			var result := Academy.Simulator.evaluate(activity, index, setup)
			check(result.passed, "solução é válida em %s, situação %d · %s" % [activity.id, index, result.text])
		await place(Grounds.station(code))
		for stage in 3:
			check(session.exp_action(Academy.OPEN, code) and page.case == stage, "acesso ao cenário progressivo de " + activity.id)
			check(run_case(code, stage, activity.cases[stage].answer) and page.passed and page.stage == stage + 1,
				"aplicação validada de " + activity.id)
			check(record.mastered(identifier) == (stage == 2), "domínio exige três evidências de " + activity.id)
		check(session.exp_action(Academy.OPEN, code) and page.case == Academy.PRACTICE_CASE, "reabertura para revisão livre")
	check(subjects.size() == 19, "todas as dezenove disciplinas são jogáveis")
	var math := Academy.Curriculum.find(0)
	await place(Grounds.station(0))
	check(session.exp_action(Academy.OPEN, 0) and not run_case(0, 0, math.cases[0].answer), "versão anterior do exercício é recusada")
	check(not run_case(0, 3, [31,0,0]), "valor além do limite é recusado")
	check(game.hud.academy_lab_panel.visible and game.hud.academy_lab.choices.size() == 3, "HUD usa os controles da bancada real")

func persistence() -> void:
	var actor := session.own_player()
	var expected := session.solo_lesson.learning.status("academy_survey")
	check(expected.attempt_count == 7 and expected.success_count == 4 and expected.failure_count == 3,
		"contadores separam acertos, erros e ensaio")
	session.flush_progress()
	var raw := session.progress.repository.load_progress(session.solo_slot)
	var translated := Document.decode(JSON.parse_string(JSON.stringify(Document.encode(raw))))
	check(raw == translated and raw.learning.has("academy_survey"), "salvamento local também é portátil")
	var fresh := Lesson.new()
	fresh.restore_learning(raw.learning, 1, true)
	check(fresh.learning.mastered("academy_survey") and fresh.learning.status("academy_survey") == expected,
		"novo registro recupera domínio, acertos, erros e feedback")
	check(not fresh.learning.mastered(Academy.Curriculum.CREW), "evidência solo distinta da evidência de equipe")
	fresh.free()
	game.hud.show_academy_journal()
	var journal: Node = game.hud.academy_journal
	journal.comment.text = "Comparei os eixos antes de marcar o farol."
	journal.save_comment()
	journal.account(journal.scope)
	check(journal.comment.text.contains("farol") and journal.studies.item_count == 19,
		"biblioteca pessoal restaura anotação local e lista todas as disciplinas")
	check(actor.experience == Expedition.CARTOGRAPHY.reward_xp, "as atividades da Academia não concedem XP de combate")
	await place(Grounds.RETURN_POST)
	check(session.exp_action(Academy.TRAVEL, Grounds.RETURN_ROUTE) and actor.position.x < 80, "regresso à Estação Cívica")

func send(action: int, value: int) -> void:
	session.exp_action(action, value)
	await create_timer(.29).timeout

func online(lead: bool, reconnect: bool) -> void:
	start("Guia do Caderno" if lead else "Equipe da Ponte", true)
	check(await until(func() -> bool: return session.own_player() != null and session.academy_available()),
		"capacidade da Academia negociada")
	if reconnect:
		check(await until(func() -> bool: return evidence("academy_waters") == 1 and evidence(Academy.Curriculum.CREW) == 1),
			"progresso privado e cooperação recuperados após reinício")
		return
	var ready := await until(func() -> bool:
		return absf(session.own_player().position.x - Grounds.ORIGIN.x) < 4, 8)
	check(ready, "servidor colocou a dupla em margens opostas")
	if not ready:
		return
	var north := session.own_player().position.z < Grounds.ORIGIN.z
	var role := 0 if north else 1
	await send(Academy.COOPERATE, (1 - role) * Academy.STRIDE + 8)
	check(page.is_empty(), "servidor recusa o posto distante")
	await send(Academy.COOPERATE, role * Academy.STRIDE + (8 if north else 4))
	check(await until(func() -> bool:
		var campus := session.region_runtime.get_scene(Grounds.ID) as Campus
		return campus != null and campus.bridge_open and evidence(Academy.Curriculum.CREW) == 1), "duas contribuições abrem a ponte e registram a equipe")
	if lead:
		check(await until(func() -> bool: return Grounds.close(session.own_player().position, Grounds.station(0))), "jogador chega à bancada de água")
		await send(Academy.OPEN, 0)
		await send(Academy.RUN, Academy.encode(0, 0, PackedInt32Array([3,3,6])))
		check(await until(func() -> bool: return evidence("academy_waters") == 1), "aplicação individual replicada ao proprietário")
		await create_timer(2.0).timeout
	else:
		var entry := Grounds.ORIGIN + Vector3(0, 0, 5.5)
		var exit := Grounds.ORIGIN + Vector3(0, 0, -5.5)
		check(await walk_net(entry) and await walk_net(exit), "cliente atravessa a ponte montada com colisão do servidor")
		check(evidence("academy_waters") == 0, "o colega conserva registro pedagógico separado")

func walk_net(goal: Vector3) -> bool:
	var actor := session.own_player()
	var until_at := Time.get_ticks_msec() + 5200
	while Time.get_ticks_msec() < until_at:
		var movement := Vector2(goal.x - actor.replica_position.x, goal.z - actor.replica_position.z)
		if movement.length() < .46:
			session.move_local(Vector2.ZERO)
			return true
		session.move_local(movement.normalized(), false, movement.length() > 1.5)
		await physics_frame
	session.move_local(Vector2.ZERO)
	return false

func evidence(id: String) -> int:
	return session.owner_combat_view.get("learning", {}).get(id, {}).get("evidence", []).size()

func fixture() -> void:
	if not await until(func() -> bool: return session.players.size() == 2, 10):
		return
	var north_peer := -1
	var south_peer := -1
	for peer: int in session.players:
		if session.players[peer].alias == "Guia do Caderno":
			north_peer = peer
		else:
			south_peer = peer
	session.region_runtime.ensure_mounted(Grounds.ID)
	session.players[north_peer].position = Grounds.CREW_NORTH
	session.players[south_peer].position = Grounds.CREW_SOUTH
	if await until(func() -> bool: return session.academy.bridge_open, 15):
		await create_timer(.85).timeout
		if session.players.has(north_peer):
			session.players[north_peer].position = Grounds.station(0)
