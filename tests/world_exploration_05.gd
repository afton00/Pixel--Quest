extends SceneTree

const Game = preload("res://client/main.tscn")
const Session = preload("res://networking/session.gd")
const World = preload("res://world/exploration.gd")
const Regions = preload("res://world/regions/catalog.tres")
const Expedition = preload("res://quests/expedition.gd")
const Document = preload("res://persistence/progress_document.gd")

var checked: int
var failed: int

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		printerr("FAIL: " + label)

func run() -> void:
	set_meta("nexoria_profile", {"alias": "Cartógrafa", "kit": 0, "credential": "world-05-test".sha256_text()})
	var game := Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var session: Session = game.session
	var actor := session.own_player()
	var runtime := session.region_runtime
	var lesson := session.solo_lesson
	check(runtime.get_scene(World.FOREST) == null, "floresta inicia descarregada")
	check(not session.apply_expedition(1, World.INTERACT, World.CACHE), "tesouro recusa ação distante")
	check(not session.apply_expedition(1, World.ANSWER, 10000), "questão recusa código desconhecido")
	check(not session.apply_expedition(1, World.MOUNT, 0), "jogador sem sela não monta")
	actor.position = Vector3(0, 0.06, 11.5)
	var deadline := Time.get_ticks_msec() + 9000
	while actor.position.z < 38.5 and Time.get_ticks_msec() < deadline:
		await physics_frame
		session.set_input(1, Vector2.DOWN, false, true)
	await physics_frame
	session.set_input(1, Vector2.ZERO)
	check(actor.position.z >= 38.5 and absf(actor.position.y) < 0.25, "caminha do Vale à Floresta pela passagem física")
	check(runtime.get_scene(World.FOREST) != null, "a floresta é montada antes da passagem")
	check(Regions.region_at(actor.position).id == World.FOREST, "catálogo reconhece a entrada física")
	actor.position = World.FOREST_STONE
	check(not session.exp_action(Expedition.TRAVEL, 21), "viagem é bloqueada antes de sintonizar")
	check(session.apply_expedition(1, World.INTERACT, World.STONE_FOREST), "sintoniza marco da Floresta")
	check(not session.exp_action(Expedition.TRAVEL, 21), "viajar requer sintonizar os dois lados")
	actor.position = World.VALE_STONE
	check(session.apply_expedition(1, World.INTERACT, World.STONE_VALE), "sintoniza marco do Vale")
	check(session.exp_action(Expedition.TRAVEL, 20) and actor.position.is_equal_approx(Vector3(0, 0.06, 45)), "marco leva para a Floresta")
	var experience := actor.experience
	for index in World.SITES.size():
		var site = World.SITES[index]
		actor.position = site.position
		check(session.apply_expedition(1, World.INTERACT, World.SITE_FIRST + index), "encontra " + site.title)
		check(session.apply_expedition(1, World.ANSWER, World.answer_target(index, (site.correct + 1) % site.answers.size())), "registra hipótese incorreta")
		check(session.apply_expedition(1, World.ANSWER, World.answer_target(index, site.correct)), "registra conclusão a partir do lugar")
	check(lesson.learning.mastered(World.OBJECTIVE.id) and lesson.learning.encode()[World.OBJECTIVE.id].attempt_count == 6, "domínio requer as três atividades e preserva tentativas")
	check(actor.experience == experience, "descobertas preservam XP de combate")
	actor.position = World.CACHE_AT
	check(session.apply_expedition(1, World.INTERACT, World.CACHE), "abre tesouro escondido")
	check(not session.apply_expedition(1, World.INTERACT, World.CACHE) and actor.bag.count(World.AMBER) == 1, "tesouro não duplica")
	actor.position = World.STATION_AT
	check(session.apply_expedition(1, World.INTERACT, World.STATION) and actor.bag.count(World.SADDLE) == 1, "estação libera montaria")
	check(session.apply_expedition(1, World.MOUNT, 0) and actor.mounted, "monta Cedrilho na trilha")
	session.request_dash()
	check(not actor.mounted, "esquiva desmonta")
	actor.position = World.FOREST_STONE
	check(session.exp_action(Expedition.TRAVEL, 21), "retorna ao marco do Vale")
	await physics_frame
	await physics_frame
	check(runtime.get_scene(World.FOREST) == null, "saída solta região vazia")
	check(runtime.get_scene("tide_cistern") != null, "Cisterna preserva residência")
	session.flush_progress()
	var data := session.progress.repository.load_progress(session.solo_slot)
	check(not data.is_empty() and data.get("exploration", {}).size() >= 2, "salva os marcos por ID")
	check(Document.decode(JSON.parse_string(JSON.stringify(Document.encode(data)))) == data, "progressão da Floresta é portável")
	var legacy := data.duplicate(true)
	legacy.erase("exploration")
	check(not Document.validate(legacy).is_empty(), "continua lendo salvamentos anteriores")
	print("Mundo Etapa 05: %d/%d verificações" % [checked - failed, checked])
	quit(int(failed > 0))
