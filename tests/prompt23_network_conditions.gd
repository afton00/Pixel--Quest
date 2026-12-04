extends SceneTree
## A real server and clients. Fixture markers order the experiment without changing RPC payloads.

const Game = preload("res://client/main.tscn")
const Session = preload("res://networking/session.gd")
const Dungeons = preload("res://world/dungeons/director.gd")
const Plan = preload("res://world/dungeons/layout.gd")
const Cue = preload("res://combat/creatures/telegraph.gd")
const Weather = preload("res://world/regional_weather.gd")

var session: Session
var fixture := ""
var role := "principal"
var events: Dictionary = {}
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", detail)
	return ok

func wait_until(predicate: Callable, seconds := 13.0) -> bool:
	var deadline := Time.get_ticks_msec() + roundi(1000.0 * seconds)
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await process_frame
	return predicate.call()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--fixture="):
			fixture = arg.trim_prefix("--fixture=")
		elif arg.begins_with("--role="):
			role = arg.trim_prefix("--role=")
	if fixture.is_empty():
		quit(2)
		return
	var host := "--server" in args
	var principal := role == "principal"
	if not host:
		var alias := "Nexoria Principal" if principal else "Nexoria Observador"
		set_meta("nexoria_profile", {"alias": alias, "kit": 0, "credential": alias.sha256_text()})
		set_meta("nexoria_join", true)
	var game := Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	session = game.session
	if host:
		await arrange()
		return
	session.combat_visual.connect(observe)
	if check(await wait_until(func() -> bool:
		return session.own_player() != null and session.owner_combat_view.get("available", false) and session.world_available()), "admissão e relógio pela rede"):
		if principal:
			await primary()
		elif role == "retorno":
			await returning()
		else:
			await secondary()
	await session.leave_server()
	print("Rede prioritária · %s · %d/%d verificações" % [role, checks - failures, checks])
	quit(int(failures > 0))

func primary() -> void:
	if not check(await wait_until(func() -> bool: return session.own_player().replica_position.z > session.dummy.position.z + 3.0), "posição de ensaio replicada"):
		return
	session.request_advanced(122)
	if not check(await wait_until(func() -> bool: return session.owner_combat_view.get("class") == "arcanist"), "seleção de classe validada"):
		return
	session.request_advanced(100)
	if not check(await wait_until(func() -> bool: return events.has("projectile_end")), "disparo termina antes da entrada do observador"):
		return
	var first := int(events.projectile_end.flight)
	write("primeiro", {"flight": first})
	if not check(await wait_until(func() -> bool: return exists("observador-pronto"), 20.0), "entrada tardia aceita"):
		return
	events.clear()
	await create_timer(.7).timeout
	var previous := session.dummy.health
	session.request_advanced(100)
	if not check(await wait_until(func() -> bool:
		return events.has("projectile_end") and events.has("launch") and int(events.projectile_end.flight) != first), "segundo lançamento e término têm identificador novo"):
		return
	check(await wait_until(func() -> bool: return session.dummy.health < previous), "dano do projétil chega no estado autoritativo")
	save_observation("principal-disparo")
	await hazard()
	check(await wait_until(func() -> bool: return session.players.size() == 1, 25.0), "saída do observador aparece no cliente que ficou")
	write("principal-isolado", {})
	check(await wait_until(func() -> bool: return session.players.size() == 2 and exists("retorno-arranjado"), 25.0), "reconexão aparece no cliente que ficou")
	check(await wait_until(func() -> bool: return exists("retorno-visto"), 15.0), "observador reconectado recebe estado atual")

func secondary() -> void:
	if not check(await wait_until(func() -> bool: return session.players.size() == 2), "entrada tardia recebe o primeiro jogador"):
		return
	check(exists("primeiro") and not events.has("launch") and not events.has("projectile_end"), "disparo anterior não é reapresentado")
	write("observador-pronto", {})
	if check(await wait_until(func() -> bool: return events.has("launch") and events.has("projectile_end")), "observador recebe o novo disparo completo"):
		save_observation("observador-disparo")
	await hazard()

func returning() -> void:
	check(await wait_until(func() -> bool:
		return exists("retorno-arranjado") and shared_arena()), "após reconectar, mesma arena e dois membros")
	check(session.world_available() and absf(session.world_epoch() - Time.get_unix_time_from_system()) < 1.5, "relógio do mundo volta a sincronizar")
	write("retorno-visto", {})

func save_observation(label: String) -> void:
	var launch: Dictionary = events.launch
	var end: Dictionary = events.projectile_end
	var clock := session.world_epoch()
	var wall_time := Time.get_unix_time_from_system()
	check(launch.flight == end.flight and launch.at.distance_to(end.at) > .5, "trajeto e contato correspondem ao mesmo projétil")
	check(absf(clock - wall_time) < 1.5, "relógio replicado próximo à referência")
	check(session._clock_probe_best >= 0, "medição ativa do relógio chegou ao cliente")
	write(label, {"flight": launch.flight, "start": str(launch.at), "end": str(end.at),
		"clock_offset": clock - wall_time, "clock": clock, "weather": Weather.sample(clock).weather,
		"rtt_ms": session._clock_probe_best})

func shared_arena() -> bool:
	return session.dungeons.replica != null and session.dungeons.replica.population_count() == 2

func hazard() -> void:
	var available := await wait_until(func() -> bool:
		return (shared_arena() and session.dungeons.replica.enemies.has(1)
			and session.dungeons.replica.enemies[1].pattern.get("label", "") == "Área do ensaio"
			and int(session.dungeons.replica.enemies[1].pattern.get("serial", 0)) == 41), 18.0)
	if not check(available, "aviso geométrico da mesma arena chega pelo servidor"):
		return
	var run := session.dungeons.replica
	var pattern: Dictionary = run.enemies[1].pattern
	var at: Vector3 = pattern.at
	check(Cue.contains(pattern, at + Vector3(1.4, 0, 0)) and not Cue.contains(pattern, at)
		and not Cue.contains(pattern, at + Vector3(4.0, 0, 0)), "anel preserva área de acerto e duas zonas seguras")
	write(role + "-area", {"portals": run.id, "serial": pattern.serial, "shape": pattern.shape,
		"at": str(at), "reach": pattern.reach, "width": pattern.width})

func observe(event: Dictionary) -> void:
	if event.get("kind") in ["launch", "projectile_end"] and int(event.get("flight", 0)) > 0:
		events[event.kind] = event

func arrange() -> void:
	if not await wait_until(func() -> bool: return session.players.size() == 1, 22.0):
		return
	var key: int = session.players.keys()[0]
	var player: CharacterBody3D = session.players[key]
	place(player, session.dummy.position + Vector3(.0, .06, 4.2))
	if not await wait_until(func() -> bool: return session.players.size() == 2, 35.0):
		return
	var second := other_player(key)
	place(session.players[second], session.dummy.position + Vector3(1.5, .06, 4.0))
	if not await wait_until(func() -> bool: return exists("principal-disparo") and exists("observador-disparo"), 18.0):
		return
	session.dungeons._create(key, Plan.RAID, player.position)
	var raid := session.dungeons.run_for(key)
	session.dungeons._enter(second, raid, session.players[second].position)
	var unit: Dungeons.Enemy = raid.enemies[1]
	unit.state = Dungeons.Enemy.State.WINDUP
	unit.timer = 8.0
	unit.pattern = {"at": unit.global_position, "heading": Vector3.BACK, "serial": 41, "shape": "ring",
		"reach": 2.2, "width": 1.1, "duration": 8.0, "left": 8.0, "label": "Área do ensaio",
		"color": "#ff9b58", "damage": 1, "element": "physical", "charge": 0.0}
	if not await wait_until(func() -> bool: return exists("principal-isolado"), 28.0):
		return
	if not await wait_until(func() -> bool: return session.players.size() == 2, 22.0):
		return
	second = other_player(key)
	session.dungeons._enter(second, raid, session.players[second].position)
	write("retorno-arranjado", {"instance": raid.id})

func other_player(first: int) -> int:
	for key: int in session.players:
		if key != first:
			return key
	return -1

func place(body: CharacterBody3D, at: Vector3) -> void:
	session.region_runtime.prepare_position(at)
	body.position = at
	body.heading = Vector3.FORWARD
	body.velocity = Vector3.ZERO

func exists(name_text: String) -> bool:
	return FileAccess.file_exists(fixture.path_join(name_text + ".json"))

func write(name_text: String, record: Dictionary) -> void:
	var path := fixture.path_join(name_text + ".json")
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(record))
		file.close()
		DirAccess.rename_absolute(path + ".tmp", path)
