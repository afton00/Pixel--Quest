extends SceneTree

const Game = preload("res://client/main.tscn")
const Talk = preload("res://characters/npcs/resident_dialogue.gd")
const City = preload("res://world/cities/city_commands.gd")
const Routine = preload("res://characters/npcs/resident_routine.gd")
const Weather = preload("res://world/regional_weather.gd")
const Mission = preload("res://quests/catalog.tres")
const Portraits = preload("res://characters/npcs/resident_portraits.gd")
const Persistence = preload("res://persistence/progress_document.gd")
const Rig = preload("res://characters/npcs/resident_rig.gd")
const Session = preload("res://networking/session.gd")

var checks := 0
var failures := 0
var epoch := 0.0
var game: Node
var session: Session
var hub: City.Plan
var last_page := {}

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: " + label)

func at_hour(hour: float, wanted: String = "clear") -> float:
	for day in 8:
		var time := day * Weather.DAY_SECONDS + hour * 30.0
		if Weather.sample(time).weather == wanted:
			return time
	return hour * 30.0

func wait_frames(count: int) -> void:
	for index in count:
		await physics_frame

func until(predicate: Callable, duration: float = 6.0) -> bool:
	var limit := Time.get_ticks_msec() + int(duration * 1000)
	while Time.get_ticks_msec() < limit:
		if predicate.call():
			return true
		await process_frame
	return false

func configure(alias: String, online: bool) -> void:
	if not alias.is_empty():
		set_meta("nexoria_profile", {"alias": alias, "kit": 0, "credential": alias.sha256_text()})
		set_meta("nexoria_join", online)
	game = Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	session = game.session
	session.resident_clock = func() -> float: return epoch
	session.exploration_feedback.connect(func(page: Dictionary) -> void:
		if page.has("npc"):
			last_page = page)

func place(at: Vector3) -> void:
	var actor := session.own_player()
	actor.position = at
	actor.velocity = Vector3.ZERO
	session.region_runtime.prepare_position(at)
	await wait_frames(3)

func run() -> void:
	var flags := OS.get_cmdline_user_args()
	hub = City.Catalog.find(City.Plan.HUB).city
	epoch = at_hour(12.0)
	if "--server" in flags:
		configure("", false)
		await server_fixture()
		return
	if "--join" in flags:
		await network_case("--other" not in flags, "--reconnect" in flags)
		await session.leave_server()
	else:
		await test_solo()
	print("Moradores 07: %d/%d verificações" % [checks - failures, checks])
	quit(int(failures > 0))

func data_audit() -> void:
	var people := Talk.Catalog.in_region(hub.id)
	check(people.size() == 27 and Talk.Catalog.residents.size() == 51, "27 moradores no Vale, 51 no total")
	var codes := {}
	var identities := {}
	var outfits := {}
	var subjects := {}
	for person: Dictionary in Talk.Catalog.residents:
		var area := City.Catalog.find(person.region).city
		var contract_ok: bool = Talk.Catalog.lot(area, person.home) >= 0 and Talk.Catalog.lot(area, person.work) >= 0 			and Talk.station_point(person).is_finite() and not person.day.is_empty() and person.day != person.night
		check(contract_ok, "endereços e fala própria de " + String(person.name))
		check(Mission.find(Talk.Catalog.mission_id(person)).valid() and person.choices.size() == 3,
			"missão e alternativas de " + String(person.name))
		check(ResourceLoader.exists("res://assets/npcs/%02d.png" % person.code, "Texture2D")
			and Portraits.find(person) != null, "retrato importado de " + String(person.name))
		codes[person.code] = true
		identities[person.id] = true
		outfits[str(person.design.slice(1, 6)) + String(person.motion)] = true
		subjects[person.subject] = true
	check(codes.size() == 51 and identities.size() == 51 and outfits.size() == 51, "identidades e silhuetas não repetidas")
	for subject in ["Matemática", "Física", "Química", "Biologia", "História", "Geografia", "Literatura",
			"Programação", "Engenharia", "Astronomia", "Agricultura", "Educação financeira"]:
		check(subjects.has(subject), "educador de " + subject)
	var legacy_ids := PackedStringArray()
	for visitor: Dictionary in Talk.Catalog.campaign_people:
		legacy_ids.append(visitor.id)
	check(legacy_ids.has("iara") and legacy_ids.has("miro") and legacy_ids.has("ayla") and legacy_ids.has("patrulheira"),
		"acervo inclui os quatro personagens legados com seus identificadores estáveis")
	var has_every_state := {}
	var livia := Talk.Catalog.named("livia")
	for quarter in 96:
		var sampled := Routine.decision(livia, quarter / 4.0, 0.0, false, false)
		has_every_state[sampled] = true
	check(has_every_state.size() == 10, "ciclo diário visita os dez estados normais de agenda")
	check(Routine.decision(livia, 10.0, .9, false, false) == Routine.State.SHELTER, "chuva ativa abrigo")
	check(Routine.decision(livia, 3.0, .9, true, false) == Routine.State.RUN, "risco tem prioridade")
	check(Routine.decision(Talk.Catalog.named("jonas"), 21.0, .0, false, false) == Routine.State.GUARD,
		"vigia exerce o turno noturno")
	check(Routine.decision(Talk.Catalog.named("celina"), 20.0, 0.0, false, false) == Routine.State.STUDY
		and Routine.decision(Talk.Catalog.named("celina"), 20.0, 0.0, false, true) == Routine.State.MEET,
		"reparo do Arquivo altera agenda de Celina")

func test_solo() -> void:
	configure("Ensaio sete " + str(Time.get_ticks_usec()), false)
	data_audit()
	await place(hub.center + Vector3(.2, .04, -2.1))
	await wait_frames(28)
	check(session.population.residents.size() == 27, "comunidade instanciada junta")
	var nav_ready := await until(func() -> bool:
		var town: Node = session.region_runtime.get_scene(hub.id)
		var map: RID = town.navigation.get_navigation_map()
		return NavigationServer3D.map_get_iteration_id(map) > 0)
	check(nav_ready, "mapa de navegação está sincronizado")
	await test_motion()
	await test_dialogue()
	await test_bench()
	await test_expansion()

func test_motion() -> void:
	var residents := session.population.residents
	var actor = residents[2]
	var before: Vector3 = actor.position
	epoch = at_hour(20.0)
	await wait_frames(41)
	var after_start: Vector3 = actor.position
	check(actor.agent is NavigationAgent3D and before.distance_to(after_start) > .22, "moradora passa do mercado ao encontro por navegação")
	var moving := 0
	for resident in residents.values():
		moving += int(resident.movement > .2)
	check(moving >= 8, "múltiplos moradores percorrem ruas simultaneamente")
	var largest_step := 0.0
	var last: Vector3 = actor.position
	for tick in 65:
		await physics_frame
		largest_step = maxf(largest_step, last.distance_to(actor.position))
		last = actor.position
	check(largest_step < .18, "deslocamento interpola sem salto nas ruas")
	var height_before: float = actor.position.y
	check(height_before < hub.center.y + .20 and absf(height_before) < .2, "trajeto permanece no piso")
	session.population.report_stress(hub.center)
	await wait_frames(29)
	check(actor.intent == Routine.State.RUN and actor.state == Routine.State.RUN, "reação de fuga no alerta regional")
	epoch = at_hour(10.0, "rain")
	for tick in 400:
		await physics_frame
	check(actor.intent == Routine.State.SHELTER, "abrigo persiste sob chuva após passar o susto")
	var clipped := false
	var found := 0
	for resident in residents.values():
		if resident.indoor_lot >= 0:
			found += 1
			continue
		for lot in hub.lots.size():
			var center := hub.center + hub.lot_origin(lot)
			var offset: Vector3 = resident.position - center
			var ext := hub.dimensions(lot) * .5 - Vector3(.14, 0, .14)
			clipped = clipped or (absf(offset.x) < ext.x and absf(offset.z) < ext.z)
	check(not clipped and found > 0, "corpos respeitam construções e moradores chegam a recintos")
	epoch = at_hour(2.0)
	await place(Vector3(0, .05, 3))
	await place(hub.center + Vector3(.2, .04, -2.1))
	await wait_frames(33)
	check(residents[2].state == Routine.State.SLEEP or session.population.residents[2].state == Routine.State.SLEEP,
		"sala de moradia abriga a moradora adormecida")
	epoch = at_hour(6.2)
	await wait_frames(41)
	check(session.population.residents[2].state == Routine.State.WAKE, "moradora acorda ao mudar o turno")

func talk_at(person: Dictionary) -> bool:
	var actor = session.population.residents.get(person.code)
	if actor == null or not actor.initialized:
		return false
	await place(actor.position + Vector3(0, 0, .50))
	return session.exp_action(Talk.OPEN, person.code)

func pick(code: int, option: int) -> bool:
	return session.exp_action(Talk.CHOOSE, code * Talk.CHOICES + option)

func test_dialogue() -> void:
	var player := session.own_player()
	var livia := Talk.Catalog.named("livia")
	var celina := Talk.Catalog.named("celina")
	var person := Talk.Catalog.named("noemi")
	var objective := Talk.Catalog.mission_id(person)
	var learning := session.solo_lesson.learning
	check(not session.exp_action(Talk.OBSERVE, livia.code), "sem missão observação não avança")
	check(await talk_at(celina) and not pick(celina.code, 1), "reabertura é condição da missão de Celina")
	session.open_archive()
	check(await talk_at(celina) and pick(celina.code, 1), "Arquivo aberto libera proposta")
	check(await talk_at(person) and game.hud.resident_panel.visible and game.hud.resident_view.code == person.code, "diálogo abre com retrato e identidade")
	check(pick(person.code, 0) and String(last_page.line).contains("Pessoas próximas"), "biografia revela relações")
	check(pick(person.code, 1) and pick(person.code, 2) and player.missions.stage(objective) == Talk.Quest.FIELD,
		"caderno aceito pelo diálogo")
	check(last_page.history.size() > 4, "histórico registra os turnos de fala")
	check(not pick(person.code, 13) and player.bag.count(Talk.REWARD) == 0, "resposta fora da etapa é rejeitada")
	game.hud.close_overlay()
	check(session.resident_dialogue.current(1) == 0, "fechar conversa libera rotina")
	await place(Talk.station_point(person))
	var train: InputEventAction = InputEventAction.new()
	train.action = &"interact"
	train.pressed = true
	game._unhandled_input(train)
	check(player.missions.stage(objective) == Talk.Quest.REVIEW and learning.status(objective).evidence.size() == 1
		and last_page.has("sample"), "tecla E registra observação válida na bancada")
	game.hud.close_overlay()
	check(await talk_at(person) and pick(person.code, 6) and Talk.trust(player, person) == 4,
		"escolha cuidadosa aumenta confiança uma única vez")
	check(not pick(person.code, 6), "resposta social não pode ser repetida para subir confiança")
	check(pick(person.code, 4) and pick(person.code, 13) and not learning.mastered(objective), "feedback aceita tentativa incorreta")
	check(pick(person.code, 5) and pick(person.code, person.correct + 13), "resposta fundamentada conclui missão")
	check(player.missions.stage(objective) == Talk.Quest.DONE and learning.mastered(objective)
		and player.bag.count(Talk.REWARD) == 1 and player.experience == 0, "evidência e selo separados de combate")
	check(not pick(person.code, person.correct + 13), "não duplica o selo")
	check(pick(person.code, 9) and pick(person.code, 10) and Talk.favor(player, person) == 1, "amizade desbloqueia recado")
	var receiver := Talk.Catalog.named(person.relations[0])
	check(await talk_at(receiver) and pick(receiver.code, 11) and Talk.favor(player, person) == 2,
		"outro morador recebe um recado em consequência da decisão")
	check(Talk.reputation(player, hub.id) == 2, "reputação soma investigação e recado")
	session.flush_progress()
	var saved := session.progress.repository.load_progress(session.solo_slot)
	check(Persistence.validate(saved) == saved and saved.missions[objective] == 3 and saved.learning[objective].evidence.size() == 2,
		"missão e aprendizagem persistem no formato atual")
	check(Persistence.decode(JSON.parse_string(JSON.stringify(Persistence.encode(saved)))) == saved, "progresso exportável sem migração")
	epoch = at_hour(1.0)
	await wait_frames(30)
	check(await talk_at(person) and String(last_page.line).contains(person.night), "texto noturno escolhido pelo relógio")
	game.hud.close_overlay()
	var rig := Rig.new()
	root.add_child(rig)
	rig.build(person)
	rig.move_pose(.1, 0.0, Routine.State.STUDY, 0.0)
	var before: float = rig.hands[1].rotation.x
	rig.move_pose(.1, .33, Routine.State.WALK, 1.9)
	check(rig.feet[0].position.z != 0.0 and rig.hands[1].rotation.x != before and rig.head.get_child_count() > 0,
		"marcha por distância e leitura movem articulações reais")
	rig.queue_free()

func test_expansion() -> void:
	for destination in City.list_travel(hub):
		await place(destination.center + City.Plan.ARRIVAL)
		await wait_frames(25)
		check(session.population.stages.get(destination.id, []).size() == 2,
			"dupla funcional entra no streaming de " + destination.title)
		check(not session.population.stages.has(hub.id), "população distante descarregada")
	return

func server_fixture() -> void:
	await until(func() -> bool: return session.players.size() >= 2, 12.0)
	var person := Talk.Catalog.named("livia")
	var lot := Routine.lot_for(hub, person, Routine.State.MARKET)
	var at := Routine.exterior_target(hub, lot, person, Routine.State.MARKET)
	session.region_runtime.prepare_position(at)
	for player in session.players.values():
		player.position = at + Vector3(.3, 0, .4)
		player.reset_physics_interpolation()

func send(action: int, target: int) -> void:
	session.exp_action(action, target)
	await create_timer(.27).timeout

func network_case(lead: bool, reconnect: bool) -> void:
	configure("Ensaiador Sete" if lead else "Companhia Sete", true)
	var key := Talk.Catalog.mission_id(Talk.Catalog.named("livia"))
	check(await until(func() -> bool: return session.own_player() != null and session.residents_available()), "negociação de moradores")
	if reconnect:
		check(await until(func() -> bool: return session.own_player().missions.stage(key) == 3 and session.own_player().bag.count(Talk.REWARD) == 1), "missão privada e selo restaurados na admissão")
		return
	check(await until(func() -> bool:
		return (session.population.residents.has(2) and session.population.residents[2].initialized
			and City.Catalog.region_at(session.own_player().position).id == hub.id), 9.0), "posições e estado replicam após montar região")
	var local = session.population.residents.get(2)
	if local == null:
		return
	check(local.state in [Routine.State.MARKET, Routine.State.GREET], "horário autoritativo coincide nos dois clientes")
	await send(Talk.OPEN, 20)
	check(last_page.is_empty(), "interação com morador fora do alcance é recusada")
	await send(Talk.OPEN, 2)
	check(last_page.get("npc") == 2, "conversa autorizada com a mesma moradora")
	await send(Talk.CHOOSE, 2 * Talk.CHOICES)
	check(String(last_page.get("line", "")).contains("Pessoas próximas"), "biografia chega à janela privada")
	check(await until(func() -> bool: return local.performance.get("gesture") == "explain" and local.cue_serial >= 2),
		"gesto da biografia chega ao mesmo morador nos dois clientes")
	if lead:
		await send(Talk.CHOOSE, 2 * Talk.CHOICES + 1)
		await send(Talk.CHOOSE, 2 * Talk.CHOICES + 2)
		check(session.own_player().missions.stage(key) == 1, "aceitação replica apenas ao dono")
		await send(Talk.OBSERVE, 2)
		check(session.own_player().missions.stage(key) == 1, "observação distante recusada pelo servidor")
		await network_complete(key)
		await create_timer(2.15).timeout
	else:
		await create_timer(2.2).timeout
		check(session.own_player().missions.stage(key) == 0 and String(last_page.line).contains("Pessoas próximas"),
			"segundo cliente conserva sua própria ramificação")


func test_bench() -> void:
	epoch = at_hour(12.0)
	var person := Talk.Catalog.named("livia")
	var objective := Talk.Catalog.mission_id(person)
	var player := session.own_player()
	if not await talk_at(person):
		check(false, "professora encontrada para ensaio")
		return
	check(pick(person.code, 1) and pick(person.code, 2), "professora oferece ensaio de vazão")
	game.hud.close_overlay()
	check(not session.exp_action(Talk.TRIAL, person.code * 2), "medição não pode ser forjada a distância")
	await place(Talk.station_point(person))
	check(session.exp_action(Talk.OBSERVE, person.code) and last_page.trials.size() == 2,
		"bancada oferece duas condições")
	check(session.exp_action(Talk.TRIAL, person.code * 2) and last_page.sample.contains("8 L")
		and player.missions.stage(objective) == 1, "primeira medida gera o valor e preserva a etapa")
	check(session.exp_action(Talk.TRIAL, person.code * 2) and last_page.trials.size() == 1,
		"repetir a mesma condição não adianta o caderno")
	check(session.exp_action(Talk.TRIAL, person.code * 2 + 1) and last_page.sample.contains("32 L")
		and player.missions.stage(objective) == 2, "diferentes condições produzem observação completa")
	check(not session.exp_action(Talk.TRIAL, person.code * 2 + 1), "medição não é duplicada depois de completar")
	game.hud.close_overlay()

func network_complete(key: String) -> void:
	var person := Talk.Catalog.named("livia")
	var school := Talk.Catalog.lot(hub, person.station)
	var player := session.own_player()
	game.hud.close_overlay()
	check(await nav_walk(hub.doorstep(school, 1.16)), "cliente caminha até a escola")
	await send(City.DOOR, school)
	if not await until(func() -> bool: return hub.room_at(player.position) == school):
		check(false, "servidor abre o laboratório do caderno")
		return
	check(await nav_walk(hub.station(school), true), "cliente caminha até a bancada")
	await send(Talk.OBSERVE, 2)
	await send(Talk.TRIAL, 4)
	await send(Talk.TRIAL, 5)
	check(player.missions.stage(key) == 2 and String(last_page.get("sample", "")).contains("32 L"),
		"servidor compõe os dois resultados e replica a etapa")
	game.hud.close_overlay()
	await nav_walk(hub.exit_point(school), true)
	await send(City.DOOR, school)
	check(await until(func() -> bool: return hub.room_at(player.position) < 0), "saída de sala confirmada")
	var resident = session.population.residents[2]
	var point: Vector3 = resident.position + Vector3(-.65, 0, .90)
	check(await nav_walk(point), "cliente retorna à professora")
	await send(Talk.OPEN, 2)
	await send(Talk.CHOOSE, 2 * Talk.CHOICES + 4)
	await send(Talk.CHOOSE, 2 * Talk.CHOICES + int(person.correct) + 13)
	check(await until(func() -> bool: return player.missions.stage(key) == 3 and player.bag.count(Talk.REWARD) == 1),
		"servidor valida evidência e entrega um selo ao dono")
	await send(Talk.CHOOSE, 2 * Talk.CHOICES + int(person.correct) + 13)
	check(player.bag.count(Talk.REWARD) == 1, "resposta repetida não duplica selo")

func nav_walk(goal: Vector3, indoors: bool = false) -> bool:
	var player := session.own_player()
	var route := PackedVector3Array([goal])
	if not indoors:
		var town: Node3D = session.region_runtime.get_scene(hub.id)
		if town == null:
			return false
		var navigation: RID = town.navigation.get_navigation_map()
		if not await until(func() -> bool: return NavigationServer3D.map_get_iteration_id(navigation) > 0):
			return false
		route = NavigationServer3D.map_get_path(navigation, player.replica_position, goal, true)
		if route.size() < 2:
			return player.replica_position.distance_to(goal) <= .45
	for waypoint in route:
		var end := Time.get_ticks_msec() + 5500
		while Time.get_ticks_msec() < end:
			var offset := waypoint - player.replica_position
			var direction := Vector2(offset.x, offset.z)
			if direction.length() <= .32:
				break
			session.move_local(direction.normalized(), false, direction.length() > 1.0)
			await physics_frame
		var error := waypoint - player.replica_position
		if Vector2(error.x, error.z).length() > .50:
			session.move_local(Vector2.ZERO)
			printerr("Trajeto até %s interrompido em %s" % [waypoint, player.replica_position])
			return false
	session.move_local(Vector2.ZERO)
	return true
