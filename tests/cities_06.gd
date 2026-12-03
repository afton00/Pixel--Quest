extends SceneTree

const Game = preload("res://client/main.tscn")
const Session = preload("res://networking/session.gd")
const City = preload("res://world/cities/city_commands.gd")
const Settlement = preload("res://world/cities/settlement.gd")
const Store = preload("res://persistence/progress_document.gd")

var checks := 0
var failures := 0
var session: Session

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + note)

func step(count: int = 3) -> void:
	for index in count:
		await physics_frame

func walk(target: Vector2, limit: int = 650) -> bool:
	var actor := session.own_player()
	for frame in limit:
		var at := actor.replica_position if session.mode == Session.Mode.CLIENT else actor.position
		var remaining := target - Vector2(at.x, at.z)
		if remaining.length() < .29:
			session.move_local(Vector2.ZERO)
			return true
		session.move_local(remaining.normalized(), false, remaining.length() > 1.2)
		await physics_frame
	session.move_local(Vector2.ZERO)
	printerr("Trajeto até %s interrompido em %s" % [target, actor.position])
	return false

func until(predicate: Callable, duration: float = 5.0) -> bool:
	var end := Time.get_ticks_msec() + int(duration * 1000.0)
	while Time.get_ticks_msec() < end:
		if predicate.call():
			return true
		await process_frame
	return false

func wait_for_station() -> void:
	var ready_at := Time.get_ticks_msec() + 220
	while Time.get_ticks_msec() < ready_at:
		await process_frame

func start(alias: String, online: bool) -> Node:
	set_meta("nexoria_profile", {"alias": alias, "kit": 0, "credential": alias.sha256_text()})
	set_meta("nexoria_join", online)
	var game := Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	session = game.session
	return game

func walk_from_vale() -> bool:
	for point: Vector2 in [Vector2(1.1, 5.93), Vector2(11.8, 5.17), Vector2(23.93, 5.17),
			Vector2(23.93, -42.95), Vector2(30, -42.95), Vector2(43.8, -42.95)]:
		if not await walk(point):
			return false
	return true

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--server" in args:
		root.add_child(Game.instantiate())
		return
	if "--join" in args:
		await check_network("--lead" in args, "--reconnect" in args)
		await session.leave_server()
	else:
		await check_solo()
	print("Cidades 06: %d/%d verificações" % [checks - failures, checks])
	quit(int(failures > 0))

func check_solo() -> void:
	Engine.time_scale = 3.0
	var game := start("Teste urbano " + str(Time.get_ticks_usec()), false)
	var hub := City.Catalog.find(City.Plan.HUB).city
	var actor := session.own_player()
	var record := session.solo_lesson.learning
	check(not session.exp_action(City.TRANSIT, 0), "a praça não aceita embarque remoto")
	check(await walk_from_vale(), "travessia física contínua pelo portão leste")
	check(City.Catalog.region_at(actor.position).city == hub and absf(actor.position.y) < .1,
		"porta do Vale chega ao chão do Bairro do Canal")
	var destinations := City.list_travel(hub)
	check(destinations.size() == 12, "doze destinos na rede regional")
	var genres: Dictionary[String, bool] = {}
	var lots_count := 0
	var interiors := 0
	var linked := 0
	var failures_before := failures
	for plan: City.Plan in [hub] + destinations:
		var town := session.region_runtime.ensure_mounted(plan.id) as Settlement
		actor.position = plan.center + City.Plan.ARRIVAL
		actor.velocity = Vector3.ZERO
		await step()
		var navigation_map := town.navigation.get_navigation_map()
		var begin := plan.center + City.Plan.ARRIVAL
		await until(func() -> bool:
			return NavigationServer3D.map_get_iteration_id(navigation_map) > 0 and NavigationServer3D.map_get_closest_point_owner(navigation_map, begin) == town.navigation.get_rid())
		for index in plan.lots.size():
			var kind: String = plan.lots[index].kind
			genres[kind] = true
			lots_count += 1
			var approach := plan.doorstep(index, 1.03)
			var path := NavigationServer3D.map_get_path(navigation_map, begin, approach, true)
			var connected := path.size() > 1 and path[0].distance_to(begin) < .75 and path[-1].distance_to(approach) < .75
			check(connected, "rota de NPC no lote " + plan.lots[index].name)
			linked += int(connected)
			actor.position = approach
			actor.velocity = Vector3.ZERO
			if plan.has_interior(index):
				interiors += 1
				var entered := session.exp_action(City.DOOR, index)
				check(entered and plan.room_at(actor.position) == index, "porta de " + plan.lots[index].name)
				if not entered:
					continue
				await step(2)
				check(absf(actor.position.y - plan.interior_origin(index).y) < .12, "piso do interior " + plan.lots[index].name)
				check(await walk(Vector2(plan.station(index).x, plan.station(index).z), 110),
					"corredor do interior " + plan.lots[index].name)
				check(session.exp_action(City.READ, index), "bancada de " + plan.lots[index].name)
				check(await walk(Vector2(plan.exit_point(index).x, plan.exit_point(index).z), 110) and session.exp_action(City.DOOR, index),
					"retorno pela porta de " + plan.lots[index].name)
			else:
				check(session.exp_action(City.READ, index), "atividade ao ar livre de " + plan.lots[index].name)
		if plan != hub:
			actor.position = plan.center + City.Plan.DEPOT
			check(session.exp_action(City.TRANSIT, 0) and City.Catalog.region_at(actor.position).city == hub,
				"bilhete de volta de " + plan.title)
			await step()
			check(session.region_runtime.get_scene(plan.id) == null, "cidade vazia foi descarregada")
		if plan == hub:
			for destination in destinations:
				var index := destinations.find(destination)
				actor.position = hub.center + City.Plan.DEPOT
				check(session.exp_action(City.TRANSIT, index) and City.Catalog.region_at(actor.position).city == destination,
					"ida pela Estação Cívica até " + destination.title)
				actor.position = destination.center + City.Plan.DEPOT
				session.exp_action(City.TRANSIT, 0)
				await step(2)
	print("Catálogo percorrido: %d lotes, %d interiores, %d rotas completas, %d tipologias" % [lots_count, interiors, linked, genres.size()])
	check(genres.size() == 22, "as 22 tipologias foram instanciadas")
	check(failures == failures_before, "todos os destinos, percursos e interiores passaram")
	var market := 4
	game.hud.close_overlay()
	actor.position = hub.doorstep(market)
	game._unhandled_input(interaction_key())
	await step()
	check(hub.room_at(actor.position) == market, "E usa a porta pela entrada de jogo")
	actor.position = hub.station(market)
	game._physics_process(0)
	game._unhandled_input(interaction_key())
	check(game.hud.city_activity.visible and game.hud.city_lot == market, "E abre atividade na HUD")
	check(not session.exp_action(City.ANSWER, 999), "recusa alvos inválidos")
	var market_exercise: Array = City.Lessons.ACTIVITIES.market
	check(session.exp_action(City.ANSWER, market * City.OPTIONS + 1) and not record.mastered("city_market"),
		"resposta incorreta registra tentativa e não concede evidência")
	await wait_for_station()
	game.hud.city_buttons[market_exercise[4]].pressed.emit()
	check(record.mastered("city_market") and actor.experience == 0 and game.hud.city_buttons[0].disabled,
		"resposta da HUD gera evidência e preserva XP de combate")
	session.flush_progress()
	var stored := session.progress.repository.load_progress(session.solo_slot)
	check(stored.get("learning", {}).get("city_market", {}).get("attempt_count") == 2 and Store.validate(stored) == stored,
		"duas tentativas e evidência são persistidas")
	check(await ray_blocks_house(hub), "parede da casa bloqueia o corpo do jogador")
	await check_services(hub, game)
	await check_structures(hub)

func interaction_key() -> InputEventAction:
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = true
	return event

func ray_blocks_house(plan: City.Plan) -> bool:
	var actor := session.own_player()
	var door := plan.doorstep(0, 1.0)
	actor.position = door
	actor.velocity = Vector3.ZERO
	session.region_runtime.prepare_position(door)
	await step()
	var wall := plan.center + plan.lot_origin(0) + Vector3.UP * .86
	var cast := PhysicsRayQueryParameters3D.create(door + Vector3.UP * .81, wall)
	cast.exclude = [actor.get_rid()]
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(cast)
	return hit.get("collider") is StaticBody3D

func check_network(lead: bool, reconnect: bool) -> void:
	var alias := "Ana do Canal" if lead else "Bia do Canal"
	var game := start(alias, true)
	if not await until(func() -> bool: return session.own_player() != null and session.cities_available()):
		check(false, "negociação da capacidade urbana")
		return
	var actor := session.own_player()
	var hub := City.Catalog.find(City.Plan.HUB).city
	var city := City.list_travel(hub)[0]
	var lead_evidence := "city_" + String(city.lots[0].kind)
	if reconnect:
		check(await until(func() -> bool:
			return session.owner_combat_view.get("learning", {}).get(lead_evidence, {}).get("attempt_count") == 1),
			"evidência do estabelecimento reaparece ao reconectar")
		return
	var lot := 0 if lead else 3
	check(await until(func() -> bool: return session.players.size() == 2), "dois clientes admitidos")
	check(await walk_from_vale(), "cliente percorre a conexão física")
	var embark_x := hub.center.x + City.Plan.DEPOT.x + .79
	check(await walk(Vector2(embark_x, hub.center.z))
		and await walk(Vector2(embark_x, hub.center.z + City.Plan.DEPOT.z)), "alcança o balcão da Estação Cívica")
	session.exp_action(City.TRANSIT, 0)
	check(await until(func() -> bool: return City.Catalog.region_at(actor.position).city == city), "servidor autoriza o embarque")
	session.exp_action(City.DOOR, lot)
	await create_timer(.32).timeout
	check(city.room_at(actor.position) == -1, "servidor rejeita porta distante")
	var north := city.center + Vector3(-23.4 if lead else 23.4, 0, -20.1)
	var side_street := north + Vector3(0, 0, 17.40)
	var crossing := city.center + Vector3(City.Plan.ARRIVAL.x, 0, -2.70)
	var approach := city.doorstep(lot, 1.11)
	for point in [crossing, side_street, north, approach]:
		check(await walk(Vector2(point.x, point.z)), "cliente percorre rua da capital")
	session.exp_action(City.DOOR, lot)
	check(await until(func() -> bool: return city.room_at(actor.position) == lot), "interior autorizado exclusivamente ao dono")
	var station := city.station(lot)
	check(await walk(Vector2(station.x, station.z)), "cliente percorre corredor do interior")
	check(await until(func() -> bool:
		for peer in session.players.values():
			if actor != peer and city.room_at(peer.replica_position) == (3 if lead else 0):
				return true
		return false, 12.0), "ocupação simultânea de duas salas aparece nas réplicas")
	var responses: Array[Dictionary] = []
	session.exploration_feedback.connect(func(result: Dictionary) -> void: responses.append(result))
	session.exp_action(City.ANSWER, (3 if lead else 0) * City.OPTIONS + 1)
	await create_timer(.38).timeout
	check(responses.is_empty(), "servidor rejeita atividade da outra sala")
	session.exp_action(City.READ, lot)
	check(await until(func() -> bool: return not responses.is_empty()), "recebe atividade privada")
	if lead:
		var kind: String = city.lots[lot].kind
		session.exp_action(City.ANSWER, lot * City.OPTIONS + City.Lessons.ACTIVITIES[kind][4])
		check(await until(func() -> bool: return game.hud.city_result.text.contains("Evidência")), "resposta chega à HUD do proprietário")
		await create_timer(2.12).timeout
	else:
		await create_timer(2.75).timeout
		check(not session.owner_combat_view.get("learning", {}).has(lead_evidence), "outro cliente não recebe a evidência")

func check_services(hub: City.Plan, game: Node) -> void:
	var actor := session.own_player()
	var market := 4
	check(not session.exp_action(City.SERVICE, market), "troca à distância é recusada")
	actor.position = hub.station(market)
	session.region_runtime.prepare_position(actor.position)
	actor.bag.give("mist_leaf", 2)
	var previous := actor.bag.count("mist_dye")
	session.exp_action(City.READ, market)
	check(game.hud.city_service.visible, "comerciante oferece troca na atividade")
	game.hud.city_service.pressed.emit()
	check(actor.bag.count("mist_leaf") == 0 and actor.bag.count("mist_dye") == previous + 1,
		"troca confirmada por botão consome dois ingredientes e entrega o item")
	await wait_for_station()
	check(session.exp_action(City.SERVICE, market) and actor.bag.count("mist_dye") == previous + 1,
		"estoque insuficiente conserva a bolsa")
	await wait_for_station()
	actor.position = hub.station(1)
	actor.health = 13
	actor.energy = 18
	session.exp_action(City.SERVICE, 1)
	check(actor.health == actor.max_health() and actor.energy == actor.max_energy(), "pousada recupera os recursos")
	await wait_for_station()
	actor.position = hub.station(7)
	actor.health = 13
	session.exp_action(City.SERVICE, 7)
	check(actor.health == actor.max_health(), "enfermaria presta atendimento")

func check_structures(hub: City.Plan) -> void:
	var actor := session.own_player()
	actor.position = hub.center + Vector3(-2.30, .04, 8.7)
	session.region_runtime.prepare_position(actor.position)
	await step()
	check(await walk(Vector2(hub.center.x + 2.4, hub.center.z + 8.7)), "atravessa uma das pontes do canal")
	var port := City.Catalog.find("porto_estuario").city
	actor.position = port.center + Vector3(-9, .05, 21.1)
	session.region_runtime.prepare_position(actor.position)
	await step()
	check(await walk(Vector2(port.center.x - 9, port.center.z + 28.0)), "passarela chega ao fim do cais")
	var library := 2
	actor.position = hub.doorstep(library)
	session.region_runtime.prepare_position(actor.position)
	await step()
	session.exp_action(City.DOOR, library)
	var room := hub.interior_origin(library)
	var edge := -hub.dimensions(library).z * .31
	await walk(Vector2(room.x, room.z + edge + .31), 105)
	await step(6)
	check(actor.position.y > room.y + .18, "rampa sob os degraus eleva o personagem no interior")
