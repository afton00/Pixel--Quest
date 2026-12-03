extends SceneTree

const Game = preload("res://client/main.tscn")
const Session = preload("res://networking/session.gd")
const World = preload("res://world/exploration.gd")
const Expedition = preload("res://quests/expedition.gd")

var checks: int
var failures: int

func _initialize() -> void:
	run.call_deferred()

func expect(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + label)
	return ok

func until(predicate: Callable, seconds: float = 7.0) -> bool:
	var expires := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < expires:
		if predicate.call():
			return true
		await process_frame
	return false

func walk(session: Session, to: Vector2, seconds: float = 12.0) -> bool:
	var expires := Time.get_ticks_msec() + int(seconds * 1000)
	var actor := session.own_player()
	while Time.get_ticks_msec() < expires:
		var at := Vector2(actor.replica_position.x, actor.replica_position.z)
		if at.distance_to(to) < 0.65:
			break
		session.move_local((to - at).normalized(), false, true)
		await process_frame
	session.move_local(Vector2.ZERO)
	return Vector2(actor.replica_position.x, actor.replica_position.z).distance_to(to) < 1.0

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--server" in args:
		var game := Game.instantiate()
		root.add_child(game)
		game.session.region_runtime.region_loaded.connect(func(id: String, _scene: Node3D) -> void:
			if id == World.FOREST:
				print("Servidor montou a Floresta"))
		game.session.region_runtime.region_unloaded.connect(func(id: String) -> void:
			if id == World.FOREST:
				print("Servidor descarregou a Floresta"))
		return
	var lead := "--lead" in args
	var reconnect := "--reconnect" in args
	var alias := "Vigia do Sul" if lead else "Cartógrafa Rita"
	set_meta("nexoria_profile", {"alias": alias, "kit": 0, "credential": alias.sha256_text()})
	set_meta("nexoria_join", true)
	var game := Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var session: Session = game.session
	if not expect(await until(func() -> bool: return session.own_player() != null and session.world_available()),
		"admissão recebe relógio da autoridade"):
		finish(session, alias)
		return
	var actor := session.own_player()
	if reconnect:
		expect(World.waystones_known(actor), "os dois marcos persistem após reiniciar o servidor")
		expect(await until(func() -> bool: return actor.bag.count(World.SADDLE) == 1), "sela também persiste após reiniciar")
		expect(session.region_runtime.get_scene(World.FOREST) == null, "reconectar no Vale mantém região descarregada")
		finish(session, alias)
		return
	expect(await until(func() -> bool: return session.players.size() == 2), "dupla converge no Vale")
	expect(await walk(session, Vector2(0, 28)), "chega ao marco do Vale por movimento autenticado")
	session.exp_action(World.INTERACT, World.STONE_VALE)
	expect(await until(func() -> bool: return actor.exploration.has(World.WAYSTONES[0])), "sintonia do Vale replica para o dono")
	session.exp_action(Expedition.TRAVEL, 20)
	await create_timer(.38).timeout
	expect(absf(actor.replica_position.z - 28.0) < 1.0, "não viaja antes de descobrir o destino")
	expect(await walk(session, Vector2(0, 43)), "cruza a estrada e chega ao marco da Floresta")
	expect(session.region_runtime.get_scene(World.FOREST) != null, "cliente carrega a cena na transição")
	expect(await until(func() -> bool:
		for id: int in session.players:
			var partner := session.players[id]
			if partner != actor and partner.replica_position.z > 40.0:
				return true
		return false), "vê o outro jogador atravessar em tempo real")
	session.exp_action(World.INTERACT, World.STONE_FOREST)
	expect(await until(func() -> bool: return World.waystones_known(actor)), "marco da Floresta replica ao dono")
	await create_timer(.25).timeout
	session.exp_action(World.INTERACT, World.CACHE)
	await create_timer(.4).timeout
	expect(actor.bag.count(World.AMBER) == 0, "inventário não recebe o tesouro distante")
	if lead:
		await ride(session)
	session.exp_action(Expedition.TRAVEL, 21)
	expect(await until(func() -> bool: return absf(actor.replica_position.z - 30.0) < 0.6), "viagem de retorno chega ao Vale")
	expect(await until(func() -> bool: return session.region_runtime.get_scene(World.FOREST) == null),
		"cliente descarrega a geografia distante")
	finish(session, alias)

func ride(session: Session) -> void:
	var actor := session.own_player()
	var route := [Vector2(0, 49), Vector2(2.4, 54), Vector2(1.4, 64), Vector2(4.1, 73), Vector2(0, 83)]
	for waypoint: Vector2 in route:
		if not await walk(session, waypoint, 5.0):
			expect(false, "estrada central leva à Estação dos Rastros")
			return
	expect(true, "estrada central leva à Estação dos Rastros")
	session.exp_action(World.INTERACT, World.STATION)
	expect(await until(func() -> bool: return actor.bag.count(World.SADDLE) == 1), "estação envia a sela ao dono")
	await create_timer(.25).timeout
	session.exp_action(World.MOUNT, 0)
	expect(await until(func() -> bool: return actor.mounted), "estado de montaria replica pelo snapshot")
	route.reverse()
	route.append(Vector2(0, 43))
	for waypoint: Vector2 in route:
		if not await walk(session, waypoint, 5.0):
			expect(false, "Cedrilho percorre a estrada de retorno")
			return
	expect(true, "Cedrilho percorre a estrada de retorno")

func finish(session: Session, alias: String) -> void:
	await session.leave_server()
	print("Exploração em rede (%s): %d/%d verificações" % [alias, checks - failures, checks])
	quit(int(failures > 0))
