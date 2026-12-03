extends SceneTree

const Main = preload("res://client/main.tscn")
const Session = preload("res://networking/session.gd")

var assertions := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, reason: String) -> void:
	assertions += 1
	if not value:
		failures += 1
		printerr("FAIL: " + reason)

func run() -> void:
	var game: Node = Main.instantiate()
	root.add_child(game)
	var session: Session = game.session
	check(session.has_method("perform_advanced"), "a sessão tem uma fronteira de comando para o combate de classes")
	if session.has_method("perform_advanced"):
		await verify_session(session)
	game.free()
	print("Integração Etapa 02: %d/%d verificações" % [assertions - failures, assertions])
	quit(int(failures > 0))

func verify_session(session: Session) -> void:
	var actor := session.own_player()
	check(actor != null, "explorador inicial existe na cena normal")
	if actor == null:
		return
	actor.position = session.dummy.position + Vector3(0, 0, 1.7)
	actor.heading = Vector3.FORWARD
	check(session.call("perform_advanced", 1, 120), "a seleção de Guardião funciona pela sessão")
	check(actor.progression.definition.id == "guardian", "classe escolhida equipa a progressão do personagem")
	check(not session.call("perform_advanced", 1, 121), "troca inválida preserva a classe do personagem")
	check(not session.call("perform_advanced", 404, 100), "peer inexistente não usa habilidade")
	var before := session.dummy.health
	check(session.call("perform_advanced", 1, 100), "Corte Ascendente é aceito com recursos e personagem válidos")
	check(not session.call("perform_advanced", 1, 100), "servidor rejeita recarga imediata")
	await create_timer(0.35).timeout
	check(session.dummy.health < before, "Corte Ascendente causa dano ao alvo real")
	var snapshot: Dictionary = session.call("advanced_view", 1)
	check(snapshot.get("abilities", []).size() == 6, "o jogador recebe as seis habilidades para a interface")
	check(session.call("perform_advanced", 1, 170), "o treino de física inicia no pátio")
	check(session.call("perform_advanced", 1, 173), "o treino pode disparar um projétil real")
	await create_timer(0.45).timeout
	var record := session.quests.lessons[1].learning
	check("near_hit" in record.status("combat_flight").evidence, "o voo real produz evidência educacional")
	check(actor.experience == 0, "experimento do pátio não concede XP")
	var combo_cues: Array[bool] = []
	session.combat_visual.connect(func(event: Dictionary) -> void:
		if event.get("kind") == "swing" and event.get("mechanic") == "basic":
			combo_cues.append(true))
	actor.attack_cooldown = 0.0
	session.request_attack()
	await create_timer(0.10).timeout
	check(not combo_cues.is_empty(), "ataque primário normal usa o caminho avançado")
	actor.attack_cooldown = 0.0
	check(session.call("perform_advanced", 1, 106), "ação de carga fica ativa antes da derrota")
	actor.health = 0
	await create_timer(0.10).timeout
	check(actor.health > 0 and not session.call("perform_advanced", 1, 107), "renascimento cancela carga anterior")
