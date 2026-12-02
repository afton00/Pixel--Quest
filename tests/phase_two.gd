extends SceneTree

var failed: int = 0
var checks: int = 0

func _initialize() -> void:
	run.call_deferred()

func expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failed += 1
		printerr("FAIL: ", message)

func ticks(frames: int) -> void:
	for frame in range(frames):
		await physics_frame

func run() -> void:
	if not ResourceLoader.exists("res://client/entry.tscn"):
		printerr("FAIL: o fluxo normal precisa abrir o menu de personagens")
		quit(1)
		return
	var entry: PackedScene = load("res://client/entry.tscn")
	var menu: Node = entry.instantiate()
	menu.profile_path = "user://nexoria_phase2_test.cfg"
	if FileAccess.file_exists(menu.profile_path):
		DirAccess.remove_absolute(menu.profile_path)
	root.add_child(menu)
	await process_frame
	expect(menu.store.entries.is_empty(), "primeira abertura começa sem personagens")
	expect(not menu.create_profile("?", 0), "apelido inválido é rejeitado")
	expect(menu.create_profile("Vento Rubro", 0), "cria personagem com apelido e kit")
	expect(menu.create_profile("Lua Norte", 1), "cria segundo personagem")
	expect(not menu.create_profile("LUA NORTE", 0), "evita apelido duplicado")
	expect(menu.select_profile(0), "seleciona primeiro personagem salvo")
	var store: RefCounted = menu.store.get_script().new()
	store.load_profiles(menu.profile_path)
	expect(store.entries.size() == 2 and store.entries[1].alias == "Lua Norte" and store.entries[1].kit == 1, "personagens reaparecem no arquivo local")
	current_scene = menu
	menu.enter_world(false)
	await scene_changed
	var game: Node = current_scene
	await physics_frame
	var actor: Node3D = game.session.own_player()
	expect(actor.alias == "Vento Rubro" and actor.kit == 0, "seleção define personagem no mundo")
	expect(game.camera.size <= 10.2, "câmera começa próxima do protagonista")
	actor.position = Vector3(0, 0, 8)
	expect(not game.talk_to_guide(), "diálogo exige proximidade")
	actor.position = game.world.GUIDE + Vector3(0, 0, 0.70)
	expect(game.talk_to_guide(), "Iara oferece diálogo junto ao pátio")
	game.hud.dialogue_action.pressed.emit()
	expect(game.quest_stage == 1, "aceitar diálogo ativa missão")
	game.toggle_journal()
	expect(game.hud.journal_panel.visible and game.hud.journal_text.text.contains("comporta"), "diário exibe a próxima ação")
	game.hud.close_overlay()
	expect(game.session.quest_action(1) == 1, "entrega antes do reparo é bloqueada")
	actor.position = game.world.VALVE + Vector3(0, 0, 1.10)
	expect(game.interact(), "reparo é acessível junto à comporta após o aceite")
	for amounts: Vector2i in [Vector2i(4, 8), Vector2i(6, 12)]:
		game.adjust_irrigation(0, amounts.x)
		game.adjust_irrigation(1, amounts.y)
		game.test_irrigation()
	expect(game.quest_stage == 2, "reparo individual atualiza a missão para retorno")
	game.hud.close_overlay()
	actor.position = game.world.GUIDE + Vector3(0, 0, 0.70)
	game.talk_to_guide()
	game.hud.dialogue_action.pressed.emit()
	expect(game.quest_stage == 3 and actor.experience == 70, "entrega conclui missão e credita experiência")
	game.session.quest_action(1)
	expect(actor.experience == 70, "entrega repetida não duplica a recompensa")
	game.toggle_overlay(&"gear")
	var gear: VBoxContainer = game.hud.gear_panel.get_node("Conteudo")
	var second_kit: Button = gear.get_child(3)
	second_kit.pressed.emit()
	expect(actor.kit == 1 and actor.weapon.name == &"Mallet" and actor.shield.name == &"Ward", "inventário troca arma e escudo reais")
	game.hud.close_overlay()
	game.toggle_overlay(&"talent")
	game.hud.talent_button.pressed.emit()
	expect(actor.trail_step, "entrega habilita talento de esquiva")
	game.hud.close_overlay()
	game.session.request_dash()
	expect(actor.energy == 81, "talento reduz o custo real da esquiva")
	await ticks(58)
	game.session.request_magic()
	expect(actor.mana <= 60 and actor.magic_cooldown > 2.0, "selo consome mana e aplica recarga")
	await ticks(12)
	actor.position = game.world.SENTINEL + Vector3(1.50, 0, 0.5)
	await ticks(7)
	expect(game.session.sentinel.phase == 1 and game.session.sentinel.warning.visible, "sentinela telegrafa antes de acertar")
	await ticks(62)
	expect(actor.health == 74, "ficar na zona aplica 26 de dano")
	Input.action_press("guard")
	await ticks(166)
	Input.action_release("guard")
	expect(actor.health == 68, "defesa reduz o impacto seguinte")
	DirAccess.remove_absolute(menu_profile_path())
	print("Fase 2: %d/%d verificações passaram" % [checks - failed, checks])
	quit(1 if failed else 0)

func menu_profile_path() -> String:
	return "user://nexoria_phase2_test.cfg"
