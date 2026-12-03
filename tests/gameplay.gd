extends SceneTree

var failures: Array[String] = []
var checks: int = 0

func _initialize() -> void:
	run.call_deferred()

func verify(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)

func ticks(count: int) -> void:
	for step in range(count):
		await physics_frame

func run() -> void:
	if not ResourceLoader.exists("res://client/main.tscn"):
		printerr("FAIL: o projeto precisa oferecer a cena jogável em client/main.tscn")
		quit(1)
		return
	var scene: PackedScene = load("res://client/main.tscn")
	var game: Node = scene.instantiate()
	root.add_child(game)
	await ticks(8)
	var player: CharacterBody3D = game.session.players[1]
	verify(absf(player.global_position.y) < 0.04, "personagem repousa na superfície")
	verify(game.camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "câmera ortográfica")
	var start: Vector3 = player.global_position
	Input.action_press("move_up")
	await ticks(16)
	Input.action_release("move_up")
	verify(player.global_position.distance_to(start) > 0.9, "ação real movimenta o personagem")
	var before_dash: Vector3 = player.global_position
	game.session.request_dash()
	await ticks(10)
	verify(player.global_position.distance_to(before_dash) > 1.45 and player.dash_cooldown > 0.5, "esquiva desloca e inicia recarga")
	var still_cooling: float = player.dash_cooldown
	game.session.request_dash()
	verify(is_equal_approx(player.dash_cooldown, still_cooling), "recarga impede segunda esquiva")
	var zoom_before: float = game.camera.size
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	Input.parse_input_event(wheel)
	await ticks(30)
	verify(game.camera.size < zoom_before - 0.4, "roda do mouse aproxima a câmera")
	player.position = Vector3(5, 0, 12.6)
	Input.action_press("move_down")
	await ticks(25)
	verify(player.global_position.z < 13.1, "colisão preserva o limite sul fora da nova passagem")
	Input.action_release("move_down")
	var dummy: Node3D = game.session.dummy
	player.position = dummy.position + Vector3(0, 0, 5)
	player.heading = Vector3.FORWARD
	verify(not game.session.attack(1) and dummy.health == 60, "ataque fora de alcance falha")
	await ticks(30)
	player.position = dummy.position + Vector3(0, 0, 1.2)
	player.heading = Vector3.BACK
	verify(not game.session.attack(1) and dummy.health == 60, "ataque voltado para trás falha")
	await ticks(30)
	player.heading = Vector3.FORWARD
	verify(game.session.attack(1) and dummy.health == 40, "ataque em alcance e direção reduz vida")
	verify(not game.session.attack(1) and dummy.health == 40, "intervalo bloqueia ataque repetido")
	for hit in range(2):
		await ticks(30)
		game.session.attack(1)
	verify(dummy.health == 0, "alvo perde toda a vida após três golpes")
	await ticks(2)
	verify(dummy.body_collision.collision_layer == 0, "o alvo removido libera espaço no pátio")
	await ticks(245)
	verify(dummy.health == 60 and dummy.body_collision.collision_layer == 1, "alvo reaparece com colisão")
	var model: Node = game.get_node("Irrigacao")
	var first_bed: Node3D = game.world.channels[0]
	verify(not first_bed.visible, "horta começa com o canal seco")
	player.position = game.world.VALVE + Vector3(5, 0, 0)
	verify(not game.interact() and not game.hud.valve_panel.visible, "comporta fica fora de alcance")
	player.position = game.world.VALVE + Vector3(0, 0, 1.2)
	verify(game.interact() and game.hud.valve_panel.visible, "interagir perto abre o regulador")
	var step_up: Button = game.hud.adjust_buttons[0][1]
	step_up.pressed.emit()
	verify(model.flow == Vector2i(1, 0) and first_bed.visible, "o controle da UI envia água visível à horta")
	model.adjust(0, 4)
	model.adjust(1, 12)
	verify(model.flow.x + model.flow.y == 12, "orçamento limita a soma das comportas")
	verify(not model.try_flow() and model.stage == 0 and not model.feedback.is_empty(),
		"distribuição desigual explica o erro e aceita nova tentativa")
	model.adjust(0, -1)
	model.adjust(1, 1)
	verify(model.try_flow() and model.stage == 1 and model.budget() == 18,
		"(4, 8) libera a segunda calibração")
	model.adjust(0, 6)
	model.adjust(1, 12)
	verify(model.try_flow() and model.completed, "(6, 12) conclui a missão")
	verify(game.world.gate.visible == false, "reparo abre a trilha no cenário")
	await ticks(2)
	verify(game.world.gate_body.collision_layer == 0, "a passagem fica livre para explorar fisicamente")
	verify(not model.adjust(0, 1) and not model.try_flow(), "reparo fica estável após conclusão")
	for failure in failures:
		printerr("FAIL: ", failure)
	print("Gameplay: %d/%d verificações passaram" % [checks - failures.size(), checks])
	quit(0 if failures.is_empty() else 1)
