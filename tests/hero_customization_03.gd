extends SceneTree

const Game = preload("res://client/main.tscn")
const Session = preload("res://networking/session.gd")
const Appearance = preload("res://characters/appearance.gd")
const Build = preload("res://networking/stage_combat.gd")
const Document = preload("res://persistence/progress_document.gd")

var total: int
var failures: int

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, title: String) -> void:
	total += 1
	if not value:
		failures += 1
		printerr("FAIL: " + title)

func run() -> void:
	set_meta("nexoria_profile", {"alias": "Vigia dos Marcos", "kit": 0, "credential": "hero-tests".sha256_text()})
	var game := Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var session: Session = game.session
	var actor := session.own_player()
	check(actor.appearance.is_empty(), "salvamento legado usa a arte dos kits")
	game.hud.toggle_appearance()
	var first_option: Button = game.hud.appearance_panel.choice_buttons[0][0]
	check(not first_option.disabled, "painel instalado aceita editar personagem legado")
	first_option.pressed.emit()
	check(actor.appearance == Appearance.defaults() and actor.model_family() == "guardian", "a primeira escolha padrão monta o kit personalizado")
	actor.imprint(1)
	game.hud.appearance_panel.show_actor(actor, .016)
	check(game.hud.appearance_panel.choice_buttons[1][0].text == "Cachos presos", "cabelo indica a malha do kit legado personalizado")
	actor.imprint(0)
	game.hud.close_overlay()
	check(not session.request_appearance(-1, 0) and not session.request_appearance(0, 3), "recusa índices fora do catálogo")
	for slot in Appearance.SLOT_COUNT:
		check(session.request_appearance(slot, (slot % 2) + 1), "edita opção visual " + str(slot))
	var selected := actor.appearance.duplicate()
	check(Appearance.valid(selected) and selected.size() == 11, "guarda onze opções validadas")
	check(actor.max_health() == 100 and actor.experience == 0, "apenas aparência foi alterada")
	check(actor.skeleton.visual_slots.size() >= 15, "personagem possui pontos modulares no Skeleton3D")
	actor.position = game.session.dummy.position + Vector3(0, 0, 1.3)
	actor.heading = Vector3.FORWARD
	check(session.perform_advanced(1, Build.CLASS_FIRST), "classe pode continuar sendo escolhida")
	check(actor.model_family() == "guardian" and actor.appearance == selected, "classe e aparência são independentes")
	session.attack(1)
	check(actor.actions.current_animation == &"golpe", "dano simples escolhe animação física da classe")
	check(actor.actions.current_animation_position > 0.0, "ataque imediato entra na janela de contato")
	actor.attack_cooldown = 0.0
	actor.energy = 0.0
	check(session.perform_advanced(1, Build.CHARGE_BEGIN) and actor.actions.current_animation == &"carga", "começo da carga entra na pose")
	check(not session.perform_advanced(1, Build.CHARGE_RELEASE) and actor.actions.current_animation != &"carga",
		"liberação sem energia encerra a pose, junto com a carga simulada")
	actor.position = Vector3(0, 0.1, 8.0)
	check(not session.request_hero_action(Appearance.CRAFT), "receita recusa fabricação fora da banca")
	actor.position = Appearance.WORKBENCH
	check(not session.request_hero_action(Appearance.CRAFT), "receita requer ingrediente")
	actor.bag.give("mist_leaf")
	check(session.request_hero_action(Appearance.CRAFT) and actor.bag.count(Appearance.DYE) == 1, "banca conclui uma receita")
	check(actor.actions.current_animation == &"fabricar" and actor.bag.count("mist_leaf") == 0, "fabricação toca a pose e consome ingrediente")
	check(session.request_hero_action(Appearance.GESTURE) and actor.actions.current_animation == &"gesto", "gesto social toca no ator")
	session.flush_progress()
	var stored := session.progress.repository.load_progress(session.solo_slot)
	check(stored.get("appearance") == selected, "salvamento grava aparência")
	check(Document.decode(JSON.parse_string(JSON.stringify(Document.encode(stored)))).get("appearance") == selected, "JSON restaura opções sem perder tipos")
	var invalid := stored.duplicate(true)
	invalid.appearance[0] = 9
	check(Document.validate(invalid).is_empty(), "salvamento inválido é rejeitado")
	stored.erase("appearance")
	check(not Document.validate(stored).is_empty(), "ausência da chave preserva saves antigos")
	print("Personalização Etapa 03: %d/%d verificações" % [total - failures, total])
	quit(int(failures > 0))
