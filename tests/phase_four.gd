extends SceneTree

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	run.call_deferred()

func expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", message)

func tick(count: int = 1) -> void:
	for step in range(count):
		await physics_frame

func run() -> void:
	if not ResourceLoader.exists("res://items/bag.gd"):
		printerr("FAIL: a bolsa precisa de contagem e itens equipáveis")
		quit(1)
		return
	var menu: Script = load("res://client/entry.gd")
	expect(menu.valid_address("wss://nexoria.exemplo:7450") and menu.valid_address("wss://[::1]:7450"),
		"menu aceita endereço WSS com domínio ou IPv6")
	expect(not menu.valid_address("ws://nexoria.exemplo") and not menu.valid_address("wss://nexoria.exemplo:69420"),
		"menu recusa transporte aberto e porta inválida")
	var Profiles: Script = load("res://characters/profiles.gd")
	var Recovery: Script = load("res://persistence/recovery.gd")
	var Progress: Script = load("res://persistence/progress_store.gd")
	var profile: Dictionary = {"alias": "Vigia da Maré", "kit": 0, "credential": Profiles.new_credential()}
	var fixture := "user://fase4-" + String(profile.credential).substr(0, 9)
	var main: PackedScene = load("res://client/main.tscn")
	set_meta("nexoria_profile", profile)
	var game: Node = main.instantiate()
	game.save_dir_override = fixture
	root.add_child(game)
	await tick()
	var actor: CharacterBody3D = game.session.own_player()
	expect(actor.bag.count(0) == 0, "bolsa começa vazia")
	expect(not game.session.exp_action(0, 0), "coleta à distância é rejeitada")
	actor.position = game.campaign.HERBS[0]
	expect(game.session.exp_action(0, 0) and actor.bag.count(0) == 1, "coleta erva real próxima")
	expect(not game.session.exp_action(0, 0) and actor.bag.count(0) == 1, "ponto individual não duplica item")
	actor.health = 65
	expect(game.session.exp_action(1, 0) and actor.health == 85 and actor.bag.count(0) == 0, "usar erva consome e cura")
	actor.position = game.campaign.PORTAL
	expect(not game.session.exp_action(5, 0), "portal exige missão de cartografia")
	actor.position = game.campaign.MIRO
	expect(game.session.exp_action(2, 0), "Miro inicia cartografia")
	actor.position = game.campaign.MARKS[1]
	expect(not game.session.exp_action(3, 1), "marcos exigem o percurso da carta")
	for mark in range(3):
		actor.position = game.campaign.MARKS[mark]
		expect(game.session.exp_action(3, mark), "registra marco %d" % mark)
	actor.position = game.campaign.MIRO
	expect(game.session.exp_action(2, 0) and actor.bag.count(1) == 1, "cartógrafo entrega a carta")
	actor.position = game.campaign.PORTAL
	expect(not game.session.exp_action(5, 0), "a entrada física depende também do reparo existente")
	actor.position = game.world.VALVE + Vector3(0, 0, 1)
	for correct: Vector2i in [Vector2i(4, 8), Vector2i(6, 12)]:
		game.adjust_irrigation(0, correct.x)
		game.adjust_irrigation(1, correct.y)
		game.test_irrigation()
	actor.position = game.campaign.PORTAL
	expect(game.session.exp_action(5, 0) and actor.position.x >= 37, "portal abre após os dois pré-requisitos")
	expect(not game.session.exp_action(6, 0), "alavancas exigem eliminar guardiões e proximidade")
	for guard in game.session.expedition.guards:
		actor.position = guard.position + Vector3(0, 0, 1)
		for strike in range(3):
			actor.heading = Vector3.FORWARD
			actor.attack_cooldown = 0
			game.session.attack(1)
		await tick()
	expect(game.session.expedition.phase == 1, "derrotar os guardiões libera circuito")
	for switch in range(2):
		actor.position = game.campaign.SWITCHES[switch] + Vector3(0, 0, .6)
		expect(game.session.exp_action(6, switch), "aciona mecanismo %d" % switch)
	var boss: Node3D = game.session.expedition.boss
	await tick(2)
	expect(game.session.expedition.phase == 2 and boss.active, "circuito desperta o chefe")
	actor.position = boss.position + Vector3(0, 0, 1.15)
	await tick(38)
	expect(boss.windup, "chefe prepara um ataque telegrafado")
	for strike in range(8):
		actor.heading = Vector3.FORWARD
		actor.attack_cooldown = 0
		game.session.attack(1)
	expect(game.session.expedition.phase == 3, "golpes reais concluem o encontro")
	actor.position = game.campaign.CHEST
	expect(game.session.exp_action(7, 0) and actor.bag.count(2) == 1 and actor.experience == 105, "tesouro entrega amuleto e XP")
	expect(not game.session.exp_action(7, 0) and actor.bag.count(2) == 1, "tesouro só concede recompensa uma vez")
	expect(game.session.exp_action(1, 2) and actor.bag.charm, "amuleto pode ser equipado")
	actor.position = game.campaign.EXIT
	expect(game.session.exp_action(5, 1) and actor.position.x < 15, "saída retorna à vila")
	game.queue_free()
	await process_frame
	set_meta("nexoria_profile", profile)
	game = main.instantiate()
	game.save_dir_override = fixture
	root.add_child(game)
	await tick(2)
	actor = game.session.own_player()
	expect(actor.bag.cleared and actor.bag.charm and actor.bag.count(2) == 1 and actor.experience == 105,
		"saque, XP e equipamento da expansão persistem")
	expect(actor.bag.count(0) == 0 and actor.bag.collected == 1 and game.session.archive_open, "coleta e cura consumida persistem")
	game.queue_free()
	await process_frame
	var progress_store: RefCounted = Progress.new(fixture)
	var slot := String(profile.credential).sha256_text()
	var progress: Dictionary = progress_store.load_progress(slot)
	var path := fixture.path_join("personagem.nexoria")
	var code: String = Recovery.export_profile(path, profile, progress)
	expect(code.length() == 71 and FileAccess.file_exists(path), "cópia criptografada é criada com código aleatório")
	expect(Recovery.open_profile(path, "sem codigo").is_empty(), "cópia exige código válido")
	var recovered: Dictionary = Recovery.open_profile(path, code)
	expect(not recovered.is_empty() and recovered.profile.credential == profile.credential and recovered.solo.expansion.cistern,
		"cópia recupera a identidade original e o progresso solo")
	var restored_roster: RefCounted = Profiles.new()
	restored_roster.load_profiles(fixture.path_join("perfis.cfg"))
	expect(restored_roster.recover(recovered.profile) == 0 and restored_roster.recover(recovered.profile) == 0 and restored_roster.entries.size() == 1,
		"importar o mesmo personagem novamente mantém uma única vaga")
	var folder := DirAccess.open(fixture)
	for file in folder.get_files():
		folder.remove(file)
	DirAccess.remove_absolute(fixture)
	print("Fase 4: %d/%d verificações passaram" % [checks - failures, checks])
	quit(1 if failures else 0)
