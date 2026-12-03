extends SceneTree

const Game = preload("res://client/main.tscn")
const Campaign = preload("res://quests/campaign/runtime.gd")
const Evidence = preload("res://education/campaign_evidence.gd")
const Legacy = preload("res://quests/expedition.gd")
const Valley = preload("res://world/awakening_valley.gd")
const Coast = preload("res://world/cistern.gd")
const Build = preload("res://persistence/progress_document.gd")
const Cities = preload("res://world/cities/city_commands.gd")

var game: Node3D
var actor: CharacterBody3D
var last: Dictionary
var checks := 0
var failed := 0
var name_text := "Ensaio da Fragmentação"
var public_copy := false
var final_choice := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, detail: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		printerr("FAIL: ", detail)

func start() -> void:
	set_meta("nexoria_profile", {"alias": "Vigia da Margem", "kit": 0, "credential": name_text.sha256_text()})
	game = Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	game.session.set_physics_process(false)
	actor = game.session.own_player()
	game.session.campaign_page.connect(func(page: Dictionary) -> void: last = page)

func place(at: Vector3) -> void:
	game.session.region_runtime.prepare_position(at)
	game.session.region_runtime.refresh([at])
	actor.position = at
	actor.velocity = Vector3.ZERO

func index_of(id: String) -> int:
	return Campaign.Catalog.definitions.find(Campaign.Catalog.find(id))

func play(id: String, options: Dictionary = {}) -> void:
	var index := index_of(id)
	var mission := Campaign.episode(index)
	for stage in range(actor.missions.stage(id), mission.steps.size()):
		var step: Dictionary = mission.steps[stage]
		place(Campaign.point(mission, stage))
		var target := Campaign.code(index, stage)
		check(game.session.exp_action(Campaign.OPEN, target), "%s abre %d" % [id, stage])
		if stage == 2 and mission.chapter in [1, 2, 3]:
			var wrong: int = (int(step.answer) + 1) % step.options.size()
			check(game.session.exp_action(Campaign.CHOOSE, target + wrong) and actor.missions.stage(id) == stage
				and not String(last.hint).is_empty(), "%s sugere revisão sem avançar" % id)
		var answer: int = options.get(stage, step.get("answer", 0))
		check(game.session.exp_action(Campaign.CHOOSE, target + answer) and actor.missions.stage(id) == stage + 1,
			"%s resolve %d. Resposta: %s" % [id, stage, last.get("blocked", "")])
		check(not game.session.exp_action(Campaign.CHOOSE, target + answer), "%s protege contra repetição" % id)
		game.hud.close_overlay()
	check(Campaign.finished(actor, id), "%s concluída" % id)
	if mission.chapter > 0:
		check(game.irrigation.learning.mastered(Evidence.key(id)), "%s registra três evidências" % id)

func prologue() -> void:
	var first := Campaign.episode(index_of("field_01"))
	var start_code := Campaign.code(index_of("field_01"), 0)
	place(Campaign.point(first, 0))
	check(not game.session.exp_action(Campaign.CHOOSE, start_code), "sem diálogo aberto, sem avanço")
	check(game.session.exp_action(Campaign.OPEN, start_code) and not String(last.blocked).is_empty(),
		"o capítulo ensina como completar a irrigação antes do início")
	check(game.hud.saga_panel.visible and game.saga_cinematic.active(), "câmera e diálogo nativos em cena")
	game.hud.close_overlay()
	check(not game.saga_cinematic.active() and game.camera.current, "Esc restaura a câmera")
	place(Valley.GUIDE)
	game.advance_quest(0)
	game.irrigation.adjust(0, 4)
	game.irrigation.adjust(1, 8)
	game.test_irrigation()
	game.irrigation.adjust(0, 6)
	game.irrigation.adjust(1, 12)
	game.test_irrigation()
	game.advance_quest(1)
	check(Campaign.finished(actor, "archive_water"), "Iara registra as duas calibrações")
	check(not game.session.exp_action(Campaign.OPEN, Campaign.code(index_of("field_02"), 0)), "pré-requisito obrigatório")
	place(Campaign.point(first, 0))
	var event := InputEventAction.new()
	event.action = "interact"
	event.pressed = true
	game._unhandled_input(event)
	check(game.hud.saga_panel.visible and game.hud.saga_dialogue.heading.text.contains("Iara"), "E abre o capítulo no mundo")
	game.hud.close_overlay()
	play("field_01", {5: 0 if public_copy else 1})
	var testimony := "publicar" if public_copy else "velar"
	check(actor.campaign_choices.get("testemunho") == testimony and actor.bag.count("ochre_sample" if public_copy else "mist_dye") == 1,
		"escolha privada e recompensa pelo testemunho")
	check(Campaign.available(actor, Campaign.episode(index_of("field_noemi" if public_copy else "field_celina")))
		and not Campaign.available(actor, Campaign.episode(index_of("field_celina" if public_copy else "field_noemi"))), "ramo muda a missão secundária")
	place(Coast.MIRO)
	check(game.session.exp_action(Legacy.MIRO, 0), "Miro abre a cartografia")
	for mark in Coast.MARKS.size():
		place(Coast.MARKS[mark])
		check(game.session.exp_action(Legacy.MARK, mark), "marco %d" % mark)
	place(Coast.MIRO)
	check(game.session.exp_action(Legacy.MIRO, 0) and actor.bag.map_stage == 5, "Carta do Vale")
	play("field_02")
	place(Coast.PORTAL)
	check(game.session.exp_action(Legacy.TRAVEL, 0) and Coast.in_cistern(actor.position), "portal original da Cisterna")
	var expedition: Node3D = game.session.expedition
	for guard in expedition.guards:
		expedition.damage_target(1, guard, 1000)
	expedition.tick(game.session.players, .1)
	for index in Coast.SWITCHES.size():
		place(Coast.SWITCHES[index])
		check(game.session.exp_action(Legacy.SWITCH, index), "válvula %d da Cisterna" % index)
	expedition.tick(game.session.players, .1)
	expedition.damage_target(1, expedition.boss, 1000)
	expedition.tick(game.session.players, .1)
	place(Coast.CHEST)
	check(game.session.exp_action(Legacy.CLAIM, 0) and actor.bag.cleared, "baú e sinete do encontro original")
	play("field_03")
	var coop_index := index_of("field_duet")
	place(Campaign.point(Campaign.episode(coop_index), 0))
	check(not game.session.exp_action(Campaign.OPEN, Campaign.code(coop_index, 0)), "solo preserva a rota principal sem iniciar missão de dois postos")
	check(not game.session.exp_action(Campaign.OPEN, Campaign.code(index_of("field_01"), 0)), "capítulo concluído é idempotente")

func run() -> void:
	name_text += str(Time.get_ticks_usec())
	public_copy = "--publicar" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--final="):
			final_choice = int(arg.get_slice("=", 1))
	start()
	await physics_frame
	await prologue()
	var focus := Array(OS.get_cmdline_user_args())
	if "--primeiros" not in focus:
		if "--sem-geometria" not in focus:
			await validate_sites()
		for definition in Campaign.Catalog.definitions:
			var mission := definition as Campaign.Episode
			if mission == null or mission.category == "cooperative" or Campaign.finished(actor, mission.id):
				continue
			if Campaign.available(actor, mission):
				var options := {}
				if mission.id == "field_12":
					options[5] = int(public_copy)
				if mission.id == "field_20":
					options[5] = final_choice
				play(mission.id, options)
		var expected := ["field_epilogo_rede", "field_epilogo_custodia", "field_epilogo_reparacao"]
		check(Campaign.finished(actor, expected[final_choice]), "epílogo selecionado foi concluído")
		for id: String in expected:
			check(Campaign.available(actor, Campaign.episode(index_of(id))) == (id == expected[final_choice]), "ramificações do epílogo %s" % id)
	var stages: Dictionary = actor.missions.encode()
	var choices: Dictionary = actor.campaign_choices.duplicate()
	var xp: int = actor.experience
	game.session.flush_progress()
	var raw: Dictionary = game.session.progress.repository.load_progress(game.session.solo_slot)
	check(not raw.is_empty() and Build.decode(JSON.parse_string(JSON.stringify(Build.encode(raw)))).campaign_choices == choices,
		"decisões serializam no formato portátil")
	root.remove_child(game)
	game.queue_free()
	await process_frame
	start()
	check(actor.missions.encode() == stages and actor.campaign_choices == choices and actor.experience == xp,
		"reinício recupera objetivos, escolhas e XP")
	check(game.irrigation.learning.mastered(Evidence.key("field_01")), "reinício recupera domínio")
	print("Campanha 09: %d/%d verificações" % [checks - failed, checks])
	quit(int(failed > 0))


func validate_sites() -> void:
	var seen := {}
	var ready_regions := {}
	var capsule := CapsuleShape3D.new()
	capsule.radius = .26
	capsule.height = 1.35
	for definition in Campaign.Catalog.definitions:
		var mission := definition as Campaign.Episode
		if mission == null:
			continue
		for stage in mission.steps.size():
			var team: bool = mission.steps[stage].kind == "team"
			for role in (2 if team else 1):
				var at := Campaign.point(mission, stage, role)
				if seen.has(at):
					continue
				seen[at] = true
				place(at)
				await physics_frame
				var space := actor.get_world_3d().direct_space_state
				var floor_ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * .60, at - Vector3.UP * .80, 1)
				var floor_hit := space.intersect_ray(floor_ray)
				var query := PhysicsShapeQueryParameters3D.new()
				query.shape = capsule
				query.collision_mask = 1
				query.transform.origin = at + Vector3.UP * 1.04
				var clear := space.intersect_shape(query, 1).is_empty()
				var region := Campaign.Regions.region_at(at)
				if region.city != null:
					var origin := region.city.center + Cities.Plan.ARRIVAL
					var town: Node3D = game.session.region_runtime.get_scene(region.id)
					var map: RID = town.navigation.get_navigation_map()
					if ready_regions.get(region.id) != town.navigation.get_rid():
						for frame in range(40):
							if NavigationServer3D.map_get_closest_point_owner(map, origin) == town.navigation.get_rid():
								break
							await physics_frame
						ready_regions[region.id] = town.navigation.get_rid()
					var path := NavigationServer3D.map_get_path(map, origin, at, true)
					check(not path.is_empty() and path[-1].distance_to(at) <= Campaign.RANGE,
						"%s estação alcançável na malha urbana em %s · %s" % [mission.id, at, path])
				check(region.id == mission.region and clear and not floor_hit.is_empty(),
					"%s local livre e com piso: %s · colisão %s · piso %s" % [mission.id, at, not clear, not floor_hit.is_empty()])
