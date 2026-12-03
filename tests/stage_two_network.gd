extends SceneTree

const Main = preload("res://client/main.tscn")
const Session = preload("res://networking/session.gd")

var failures := 0
var assertions := 0
var stage_path: String = ""
var lead := false
var reconnect := false

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, label: String) -> bool:
	assertions += 1
	if not value:
		failures += 1
		printerr("FAIL: " + label)
	return value

func until(predicate: Callable, seconds: float = 8.0) -> bool:
	var finish := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() <= finish:
		if predicate.call():
			return true
		await process_frame
	return false

func run() -> void:
	var args := OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with("--fixture="):
			stage_path = arg.trim_prefix("--fixture=")
	if stage_path.is_empty():
		quit(2)
		return
	if "--server" in args:
		var server: Node = Main.instantiate()
		root.add_child(server)
		server.session.player_count_changed.connect(func(_count: int) -> void:
			_place_players.call_deferred(server.session))
		return
	lead = "--lead" in args
	reconnect = "--reconnect" in args
	var alias := "Vigia Rubro" if lead else "Mira do Vale"
	var class_id := "guardian" if lead else "arcanist"
	set_meta("nexoria_profile", {"alias": alias, "kit": 0, "credential": alias.sha256_text()})
	set_meta("nexoria_join", true)
	var game: Node = Main.instantiate()
	root.add_child(game)
	var session: Session = game.session
	if not check(await until(func() -> bool:
		return session.own_player() != null and session.owner_combat_view.get("available", false)),
		"cliente recebe a extensão de combate de servidor real"):
		finish(session)
		return
	if reconnect:
		check(await until(func() -> bool: return session.owner_combat_view.get("class") == class_id), "classe persiste após reiniciar o servidor")
		if lead:
			check(not session.owner_combat_view.get("learned", []).is_empty(), "talento escolhido persistiu após reinício")
		finish(session)
		return
	if not check(await until(func() -> bool: return session.players.size() == 2), "dois clientes coexistem no servidor"):
		finish(session)
		return
	session.request_advanced(120 if lead else 122)
	if not check(await until(func() -> bool: return session.owner_combat_view.get("class") == class_id), "autoridade aceita a classe no pátio"):
		finish(session)
		return
	check(session.owner_combat_view.abilities.size() == 6, "recebe seis habilidades no estado privado")
	var impacts: Array[Dictionary] = []
	session.combat_visual.connect(func(event: Dictionary) -> void:
		if event.get("amount", 0) > 0 and event.get("kind") in ["impact", "critical"]:
			impacts.append(event))
	var partner := "arcanist" if lead else "guardian"
	check(await until(func() -> bool:
		for body in session.players.values():
			if body.visual_class == partner:
				return true
		return false), "classe do aliado replica o equipamento")
	if lead:
		var talents: Array = session.owner_combat_view.talents
		for index in range(talents.size()):
			if not session.owner_combat_view.talent_locked.get(talents[index], true):
				session.request_advanced(140 + index)
				break
		check(await until(func() -> bool: return not session.owner_combat_view.get("learned", []).is_empty()), "autoridade aprende talento disponível")
		var health := session.dummy.health
		session.request_advanced(100)
		check(await until(func() -> bool: return session.dummy.health < health), "Guardião fere o alvo sob autoridade do servidor")
		check(await until(func() -> bool: return session.owner_combat_view.abilities[0].get("remaining", 0.0) > 0.0), "recarga do Guardião chega pela rede")
		touch("guardian_hit")
		check(await until(func() -> bool: return marker("arcanist_hit")), "os dois jogadores acertaram no mesmo encontro")
	else:
		if check(await until(func() -> bool: return marker("guardian_hit")), "Arcanista aguarda o primeiro golpe do aliado"):
			var health := session.dummy.health
			session.request_advanced(100)
			check(await until(func() -> bool: return session.dummy.health < health), "projétil do Arcanista atinge o mesmo alvo")
			touch("arcanist_hit")
	check(not impacts.is_empty(), "efeitos de impacto autoritativos chegam ao cliente")
	finish(session)

func _place_players(session: Session) -> void:
	for actor in session.players.values():
		if actor.visual_class in ["guardian", "arcanist"]:
			continue
		var offset := 1.55 if actor.alias == "Vigia Rubro" else 4.2
		actor.position = session.dummy.position + Vector3(0.0, 0.08, offset)
		actor.heading = Vector3.FORWARD

func marker(name: String) -> bool:
	return FileAccess.file_exists(stage_path.path_join(name))

func touch(name: String) -> void:
	var file := FileAccess.open(stage_path.path_join(name), FileAccess.WRITE)
	if file != null:
		file.close()

func finish(session: Session) -> void:
	await session.leave_server()
	print("Combate rede (%s): %d/%d verificações" % ["Guardião" if lead else "Arcanista", assertions - failures, assertions])
	quit(int(failures > 0))
