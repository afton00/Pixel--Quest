extends SceneTree

const Game = preload("res://client/main.tscn")
const Dungeons = preload("res://world/dungeons/director.gd")
const Plan = preload("res://world/dungeons/layout.gd")
const Session = preload("res://networking/session.gd")

var game: Node3D
var session: Session
var roster_menu: Dictionary = {}
var left_peer := true
var checks := 0
var failures := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, detail: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + detail)
	return ok

func until(predicate: Callable, limit: float = 9.0) -> bool:
	var deadline := Time.get_ticks_msec() + int(limit * 1000.0)
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await physics_frame
	return predicate.call()

func exercise() -> void:
	var args := OS.get_cmdline_user_args()
	left_peer = "--other" not in args
	var dedicated := "--server" in args
	var returning := "--reconnect" in args
	if not dedicated:
		var name_text := "Minerador Oeste" if left_peer else "Minerador Leste"
		set_meta("nexoria_profile", {"alias": name_text, "kit": 0, "credential": name_text.sha256_text()})
		set_meta("nexoria_join", true)
	game = Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	session = game.session
	session.dungeon_menu.connect(func(options: Dictionary) -> void: roster_menu = options)
	if dedicated:
		if not returning:
			await fixture()
		return
	if check(await until(func() -> bool: return session.own_player() != null and session.dungeons_available()), "capacidade negociada"):
		if returning:
			await verify_restored()
		else:
			await play()
	await session.leave_server()
	print("Expedições 10 rede: %d/%d verificações" % [checks - failures, checks])
	quit(int(failures > 0))

func play() -> void:
	var actor := session.own_player()
	if not check(await until(func() -> bool: return Plan.close(actor.position, Plan.GALLERY_PORTAL)), "entrada carregada"):
		return
	session.exp_action(Dungeons.CREATE, Plan.GALLERY)
	if not check(await until(func() -> bool: return session.dungeons.replica != null and session.dungeons.replica.enemies.size() == 2), "réplica de dois inimigos"):
		return
	var isolated := session.dungeons.replica
	check(await until(func() -> bool: return session.players.size() == 1), "grupo recebe somente os jogadores do próprio espaço")
	var first: Dungeons.Enemy = isolated.enemies[1]
	if left_peer:
		check(await until(func() -> bool: return first.health == 0), "morte em uma instância replicada")
	else:
		await create_timer(1.5).timeout
		check(first.health == first.species.vitality and isolated.stage == 0, "outra instância conserva guardas e portas")
	check(await walk_net(isolated.position + Plan.LOBBY_RETURN), "saída alcançada com movimento replicado")
	session.exp_action(Dungeons.INTERACT, 0)
	if not check(await until(func() -> bool: return session.dungeons.replica == null and Plan.close(actor.position, Plan.GALLERY_PORTAL)), "instância descarregada na saída"):
		return
	if left_peer:
		session.exp_action(Dungeons.CREATE, Plan.RAID)
	else:
		for attempt in 32:
			session.exp_action(Dungeons.LOBBY, Plan.GALLERY)
			await create_timer(.25).timeout
			var selected_group := 0
			for group: Dictionary in roster_menu.get("groups", []):
				if group.kind == Plan.RAID:
					selected_group = group.id
					break
			if selected_group != 0:
				session.exp_action(Dungeons.JOIN, selected_group)
				break
		check(await until(func() -> bool: return session.dungeons.replica != null), "grupo é acessível pela listagem de entrada")
	if not check(await until(func() -> bool:
		var current := session.dungeons.replica
		return current != null and current.kind == Plan.RAID and current.population_count() == 2 and current.stage == 1, 13.0),
		"Concerto inicia com dois participantes"):
		return
	var raid := session.dungeons.replica
	var role := 0 if left_peer else 1
	check(await walk_net(raid.position + Vector3(0, 0, -20.8)), "atravessa túnel com colisão real")
	check(await walk_net(raid.position + Plan.PADS[role]), "chega ao próprio apoio")
	session.exp_action(Dungeons.INTERACT, 2 if left_peer else 1)
	await create_timer(.25).timeout
	check(raid.weights[role] == 0, "operar remotamente a coluna oposta é bloqueado")
	for step in (4 if left_peer else 2):
		var wanted := (step + 1) * 2
		session.exp_action(Dungeons.INTERACT, 1 + role)
		check(await until(func() -> bool: return raid.weights[role] == wanted), "ajuste conferido no posto")
		await create_timer(.15).timeout
	if left_peer:
		check(await until(func() -> bool: return raid.weights == Vector2i(8, 4)), "duas reações independentes chegaram")
		check(await walk_net(raid.position + Plan.SUM_LEVER), "chega ao visor do momento")
		session.exp_action(Dungeons.INTERACT, 3)
	if not check(await until(func() -> bool: return raid.stage == 3 and raid._boss != null and raid._boss.warded, 14.0), "montagem permite entrada no chefe e fase blindada"):
		return
	check(await walk_net(raid.position + Vector3(0, 0, -34.6)), "atravessa a entrada da antecâmara")
	check(await walk_net(raid.position + Vector3(0, 0, -52.9)), "passa pelo vão da câmara")
	for phase in [1, 2]:
		var coil: Vector3 = raid.position + Plan.COILS[role]
		check(await until(func() -> bool: return raid._boss.phase == phase and raid._boss.warded), "fase blindada %d" % phase)
		check(await until(func() -> bool: return raid._boss._chapter_event == "ruptura" and raid._boss._scene.phase == phase),
			"capítulo da ruptura e silhueta da fase %d replicam no cliente" % phase)
		check(await walk_net(coil), "posição do isolador %d alcançada" % role)
		session.exp_action(Dungeons.INTERACT, 4 + role)
		check(await until(func() -> bool: return raid._boss.phase > phase or not raid._boss.warded),
			"ações de dois isoladores dissipam a fase %d" % phase)
	if not check(await until(func() -> bool: return raid.stage == 4), "derrota do Arconte autoriza o acervo"):
		return
	check(await walk_net(raid.position + Plan.CHEST), "chega ao acervo final")
	session.exp_action(Dungeons.INTERACT, 6)
	check(await until(func() -> bool: return actor.bag.count("ressonancia_raid") == 1), "cada jogador recebe a própria recompensa")
	await create_timer(.2).timeout
	session.exp_action(Dungeons.INTERACT, 6)
	await create_timer(.4).timeout
	check(actor.bag.count("ressonancia_raid") == 1, "pedido repetido não duplica recompensa")

func walk_net(goal: Vector3) -> bool:
	var actor := session.own_player()
	var arrived := await until(func() -> bool:
		var offset := Vector2(goal.x - actor.replica_position.x, goal.z - actor.replica_position.z)
		if offset.length() <= .52:
			return true
		session.move_local(offset.normalized(), false, offset.length() > 2.0)
		return false, 15.0)
	session.move_local(Vector2.ZERO)
	return arrived

func verify_restored() -> void:
	var actor := session.own_player()
	check(await until(func() -> bool:
		return actor.bag.count("ressonancia_raid") == 1 and "raid_ressonancia" in session.owner_combat_view.get("achievements", []), 8.0),
		"item e conquista sobrevivem à reconexão")
	var record: Dictionary = session.owner_combat_view.get("learning", {}).get("dungeon_balance", {})
	check(record.get("evidence", []).size() == 2, "equilíbrio e aterramento reaparecem")

func fixture() -> void:
	if not await until(func() -> bool: return session.players.size() == 2, 19.0):
		return
	var west := -1
	var east := -1
	for peer: int in session.players:
		var actor := session.players[peer]
		if actor.alias == "Minerador Oeste":
			west = peer
		else:
			east = peer
	actor_at(west, Plan.GALLERY_PORTAL)
	actor_at(east, Plan.GALLERY_PORTAL + Vector3(.22, 0, .27))
	if not await until(func() -> bool: return session.dungeons.run_for(west) != null and session.dungeons.run_for(east) != null):
		return
	var left_run := session.dungeons.run_for(west)
	var right_run := session.dungeons.run_for(east)
	if left_run == right_run:
		printerr("FAIL: instâncias independentes compartilham o mesmo identificador")
		return
	await create_timer(.65).timeout
	session.dungeons.hit(west, session.players[west], left_run.enemies[1], 300)
	if session.dungeons.hit(west, session.players[west], right_run.enemies[1], 300) != 0:
		printerr("FAIL: ataque cruzado entre instâncias")
	if not await until(func() -> bool:
		var candidate := session.dungeons.run_for(west)
		return candidate != null and candidate.kind == Plan.RAID and candidate.members.size() == 2, 25.0):
		return
	var raid := session.dungeons.run_for(west)
	for count in [1, 2]:
		if session.dungeons.hit(west, session.players[west], raid.enemies[count], 500) <= 0:
			printerr("FAIL: guarda de teste recusou contato com grupo ativo")
			return
	if not await until(func() -> bool:
		var current := session.dungeons.run_for(west)
		return current != null and current.stage == 2, 30.0):
		return
	for unit: Dungeons.Enemy in raid.enemies.values():
		if unit.species.rank == "mini":
			session.dungeons.hit(west, session.players[west], unit, 500)
	for phase in [1, 2]:
		session.dungeons.hit(west, session.players[west], raid._boss, 500)
		for serial: int in raid._adds.duplicate():
			session.dungeons.hit(west, session.players[west], raid.enemies[serial], 500)
		if not await until(func() -> bool:
			var current := session.dungeons.run_for(west)
			return current != null and current._boss != null and not current._boss.warded, 30.0):
			return
		await create_timer(.8).timeout
	session.dungeons.hit(west, session.players[west], raid._boss, 500)

func actor_at(peer: int, at: Vector3) -> void:
	var actor := session.players[peer]
	session.region_runtime.prepare_position(at)
	actor.position = at
	actor.velocity = Vector3.ZERO
