extends SceneTree

const Game = preload("res://client/main.tscn")
const Campaign = preload("res://quests/campaign/runtime.gd")
const Academy = preload("res://world/academy/layout.gd")
const Session = preload("res://networking/session.gd")

var session: Session
var game: Node3D
var last: Dictionary = {}
var checks := 0
var failures := 0
var cooperative_id := "field_academia_dupla"
var cooperative_item := "canopy_amber"

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + detail)

func until(predicate: Callable, seconds: float = 8.0) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000)
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await physics_frame
	return predicate.call()

func send(action: int, code: int) -> void:
	session.exp_action(action, code)
	await create_timer(.24).timeout

func index_of(id: String) -> int:
	return Campaign.Catalog.definitions.find(Campaign.Catalog.find(id))

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--cisterna" in args:
		cooperative_id = "field_duet"
		cooperative_item = "mica_sample"
	var dedicated := "--server" in args
	var west := "--other" not in args
	var returning := "--reconnect" in args
	if not dedicated:
		var alias := "Vigia Oeste" if west else "Vigia Leste"
		set_meta("nexoria_profile", {"alias": alias, "kit": 0, "credential": alias.sha256_text()})
		set_meta("nexoria_join", true)
	game = Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	session = game.session
	session.campaign_page.connect(func(result: Dictionary) -> void: last = result)
	if dedicated:
		if not returning:
			await fixture()
		return
	# Capability and state can arrive ahead of the first snapshot.
	var admitted := await until(func() -> bool: return session.own_player() != null and session.campaign_available())
	check(admitted, "admissão e capacidade da campanha")
	if admitted:
		if returning:
			reconnect_check(west)
		else:
			await play(west)
	await session.leave_server()
	print("Campanha 09 rede: %d/%d verificações" % [checks - failures, checks])
	quit(int(failures > 0))

func reconnect_check(west: bool) -> void:
	var actor := session.own_player()
	check(actor.campaign_choices.get("arquivo_final") == ("rede" if west else "anistia"),
		"reinício restaura a decisão do proprietário")
	check(Campaign.finished(actor, cooperative_id) and Campaign.finished(actor, "field_20"),
		"reinício restaura capítulos e missão em dupla")

func play(west: bool) -> void:
	var actor := session.own_player()
	var index := index_of("field_20")
	var point := Campaign.point(Campaign.episode(index), 5)
	check(await until(func() -> bool: return actor.position.distance_to(point) < .80), "servidor preparou o último ato")
	var command := Campaign.code(index, 5)
	await send(Campaign.CHOOSE, command)
	check(actor.missions.stage("field_20") == 5, "sem abertura prévia, decisão bloqueada")
	await send(Campaign.OPEN, command)
	check(last.get("id") == "field_20", "fala da audiência recebida")
	await send(Campaign.CHOOSE, command + (0 if west else 2))
	check(actor.campaign_choices.get("arquivo_final") == ("rede" if west else "anistia"), "a escolha de cada personagem permanece privada")
	var branch := "field_epilogo_rede" if west else "field_epilogo_reparacao"
	var incompatible := "field_epilogo_rede" if not west else "field_epilogo_reparacao"
	check(Campaign.available(actor, Campaign.episode(index_of(branch))) and
		not Campaign.available(actor, Campaign.episode(index_of(incompatible))), "libera apenas o epílogo correspondente")
	check(actor.bag.count("seed_capsule" if west else "ochre_sample") == 1, "a recompensa respeita a decisão")
	var team_index := index_of(cooperative_id)
	var team_mission := Campaign.episode(team_index)
	var entry := Campaign.point(team_mission, 0)
	check(await until(func() -> bool: return actor.position.distance_to(entry) < .80), "dupla chega ao ensaio de campo")
	command = Campaign.code(team_index, 0)
	await send(Campaign.OPEN, command)
	check(await until(func() -> bool: return last.get("code") == command), "introdução em dupla recebida")
	await send(Campaign.CHOOSE, command)
	check(await until(func() -> bool: return actor.missions.stage(team_mission.id) == 1), "cada participante aceita a missão")
	var role := 0 if west else 1
	var station := Campaign.point(team_mission, 1, role)
	check(await walk_net(station), "personagem caminha ao posto de sua função")
	last = {}
	await send(Campaign.OPEN, Campaign.code(team_index, 1, 1 - role))
	check(last.is_empty(), "o posto remoto rejeita pedidos")
	if not west:
		await create_timer(2.2).timeout
	command = Campaign.code(team_index, 1, role)
	await send(Campaign.OPEN, command)
	check(await until(func() -> bool: return last.get("code") == command), "dados do posto correto recebidos")
	await send(Campaign.CHOOSE, command + role)
	if west:
		check(await until(func() -> bool: return String(last.get("notice", "")).contains("45"))
			and actor.missions.stage(team_mission.id) == 1, "um sinal permanece pendente")
	check(await until(func() -> bool: return actor.missions.stage(team_mission.id) == 2),
		"duas origens distintas concluem a etapa para seus contribuintes")
	check(await walk_net(Campaign.point(team_mission, 2)), "os termos ficam acessíveis no átrio")
	command = Campaign.code(team_index, 2)
	await send(Campaign.OPEN, command)
	check(await until(func() -> bool: return last.get("code") == command), "página do relatório entregue")
	await send(Campaign.CHOOSE, command)
	check(await until(func() -> bool: return Campaign.finished(actor, team_mission.id) and actor.bag.count(cooperative_item) == 1),
		"relatório individual e prêmio único")
	await send(Campaign.CHOOSE, command)
	check(actor.bag.count(cooperative_item) == 1, "reenvio não duplica prêmio")

func walk_net(goal: Vector3) -> bool:
	var actor := session.own_player()
	var arrived := await until(func() -> bool:
		var delta := Vector2(goal.x - actor.replica_position.x, goal.z - actor.replica_position.z)
		if delta.length() <= .47:
			return true
		session.move_local(delta.normalized())
		return false)
	session.move_local(Vector2.ZERO)
	return arrived

func fixture() -> void:
	if not await until(func() -> bool: return session.players.size() == 2, 15):
		return
	for peer: int in session.players:
		var player := session.players[peer]
		player.missions.set_stage("field_19", Campaign.Catalog.find("field_19").objectives.size() - 1)
		player.missions.set_stage("field_03", Campaign.Catalog.find("field_03").objectives.size() - 1)
		player.missions.set_stage("field_20", 5)
		player.position = Campaign.point(Campaign.episode(index_of("field_20")), 5)
		session._send_campaign(peer, player)
	var ready := await until(func() -> bool:
		if session.players.size() != 2:
			return false
		for player in session.players.values():
			if not Campaign.finished(player, "field_20"):
				return false
		return true)
	if not ready:
		return
	await create_timer(1.0).timeout
	var destination := Campaign.point(Campaign.episode(index_of(cooperative_id)), 0)
	if cooperative_id == "field_duet":
		session.expedition.set_phase(3, 3)
	else:
		session.region_runtime.ensure_mounted(Academy.ID)
	for player in session.players.values():
		player.position = destination
