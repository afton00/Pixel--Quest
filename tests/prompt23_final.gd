extends SceneTree

const Game = preload("res://client/main.tscn")
const Simulation = preload("res://education/academy/phenomena.gd")
const Academy = preload("res://world/academy/layout.gd")
const Regions = preload("res://world/regions/catalog.tres")
const Weapons = preload("res://characters/equipment/weapon_families.gd")
const Work = preload("res://world/professions/catalog.gd")
const Weather = preload("res://world/regional_weather.gd")
const Air = preload("res://world/ambience/atmosphere_particles.gd")
const Props = preload("res://world/ambience/landmarks.gd")
const QuestCatalog = preload("res://quests/catalog.tres")
const Campaign = preload("res://quests/campaign/runtime.gd")
const Episode = preload("res://quests/campaign/episode.gd")
const Cuts = preload("res://world/campaign/cut_catalog.gd")
const Motion = preload("res://characters/animation/hero_motion.gd")
const Gallery = preload("res://world/dungeons/gallery.gd")
const City = preload("res://world/cities/settlement.gd")
const CityPlan = preload("res://world/cities/city_plan.gd")

var count := 0
var failures := 0
var output := ""

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capturas="):
			output = arg.trim_prefix("--capturas=")
	if not output.is_empty():
		check(DisplayServer.get_name() != "headless" and DirAccess.make_dir_recursive_absolute(output) == OK, "diretório de capturas")
		if failures > 0:
			quit(2)
			return
	science()
	var pages := 0
	for definition in QuestCatalog.definitions:
		var episode := definition as Episode
		if episode == null:
			continue
		for step in episode.steps:
			var data := {"kind": step.kind, "label": step.label, "id": episode.id, "title": episode.title,
				"chapter": episode.chapter, "speaker": step.speaker, "code": pages * 16}
			var opening := Cuts.sequence(data, false)
			check(Cuts.SHOTS.has(opening.id) and opening.linger and not opening.subtitle.is_empty(), episode.id + " tem plano para " + step.kind)
			pages += 1
		var end := Cuts.sequence({"completed": true, "chapter": episode.chapter, "id": episode.id}, true)
		if Cuts.FINALES.has(episode.id):
			check(end.finale == Cuts.FINALES[episode.id], episode.id + " recebe enquadramento final próprio")
		check(end.id in ["chapter_end", "major_event"] and not end.linger, episode.id + " tem encerramento")
	print("%d etapas de missão com plano válido" % pages)
	var game := Game.instantiate()
	set_meta("nexoria_animation_demo", true)
	root.add_child(game)
	game.animation_demo.panel.hide()
	game.set_physics_process(false)
	game.session.set_physics_process(false)
	var actor: CharacterBody3D = game.session.own_player()
	test_workshop(game, actor)
	var forest := Regions.find("primordial_forest")
	actor.position = Work.station_for(forest)
	var previous: int = actor.bag.count("work_wood")
	check(game.campaign_interaction(actor, true).contains("Ofícios") and game.workshop_panel.visible, "bancada regional acessível no mundo")
	game.hud.close_overlay()
	check(game.session.exp_action(Work.BEGIN, 13), "autoridade usa estação da floresta")
	game.session.workshop.tick(game.session.players, Work.TIME + .01)
	check(actor.bag.count("work_wood") == previous + 2, "especialidade regional gera duas madeiras")
	actor.position += Vector3(4, 0, 0)
	check(not game.session.exp_action(Work.BEGIN, 13), "autoridade recusa produzir fora do alcance")
	var landscape := Props.new()
	root.add_child(landscape)
	landscape.build(forest)
	landscape.update(actor.position, 620.0, .8, 1, false, .1)
	check(landscape.rack != null and landscape.foliage.size() == 10 and absf(landscape.foliage[0].rotation.z) > .001, "repertório de vegetação reage ao vento")
	landscape.free()
	check(Air.selection("giants_canyon", Weather.sample_for("giants_canyon", 395.0)).has("Areia"), "tempestade de areia tem lote próprio")
	check(Air.selection("mountain_kingdom", Weather.sample_for("mountain_kingdom", 395.0, 12.0)).has("Neve"), "neve depende de altimetria")
	check(Air.selection("dungeon", Weather.sample_for("dungeon", 395.0)).has("Vapor"), "subsolo tem efeito decorativo próprio")
	check(Motion.CLIPS.has(&"pouso") and Motion.CLIPS.has(&"dano_costas") and Motion.CLIPS.has(&"guarda_quebrada"), "repertório de aterrissagem e defesa")
	actor.pause_visual(.05)
	check(actor.actions.speed_scale == 0.0 and Engine.time_scale == 1.0, "pausa limita-se à animação")
	await create_timer(.12).timeout
	check(actor.actions.speed_scale == 1.0, "animação retoma após pausa")
	var city := City.new()
	root.add_child(city)
	city.configure(Regions.find(CityPlan.HUB).city)
	city.build(true)
	var port: int = city._doors.keys()[0]
	city.animate_at(city.plan.doorstep(port), 22.0, 1, true, .25)
	check(city._doors[port].rotation.y < -.8 and city._window_glow.emission_energy_multiplier > 1.0, "porta se move e janelas respondem à noite")
	var cart_origin := city._cart.position
	city.animate_at(city.plan.doorstep(port), 22.0, 1, true, .25, 204.0)
	check(city._cart.position.distance_squared_to(cart_origin) > .03
		and absf(city._cart._wheels[0].rotation.x) > .01, "carroça segue a rua e gira as rodas pelo relógio comum")
	city.animate_at(city.plan.doorstep(port), 12.0, 1, false, .25)
	check(absf(city._doors[port].rotation.y) < .12 and city._window_glow.emission_energy_multiplier == 0.0, "movimento reduzido mantém porta em repouso e dia apaga janelas")
	if not output.is_empty():
		game.camera.track(null)
		game.hud.hide()
		game.animation_demo.hide()
		city.animate_at(city._cart.global_position, 22.0, 1, true, .0, 204.0)
		game.camera.size = 7.2
		game.camera.zoom_target = 7.2
		game.camera.focus(city._cart.global_position, 1.0)
		await save_frame("carroca-rota")
	city.free()
	var gallery := Gallery.new()
	root.add_child(gallery)
	gallery.position.x = 3700.0
	gallery.build(0, true)
	check(is_equal_approx(gallery._decks[0].position.y, gallery.DECK_STOWED), "passarela recolhida antes de liberar a ala")
	gallery.state_changed(1, Vector2i.ZERO, Vector3i(12, 6, 2), 0, false)
	await create_timer(1.3).timeout
	var deck: AnimatableBody3D = gallery._decks[0]
	var center := deck.global_position
	var ray := PhysicsRayQueryParameters3D.create(center + Vector3.UP, center, 1)
	var ground := deck.get_world_3d().direct_space_state.intersect_ray(ray)
	check(ground.get("collider") == deck and is_equal_approx(center.y, gallery.DECK_OPEN),
		"passarela concluída tem colisão física à altura da rampa")
	actor.position = center + Vector3(0, -.10, 2.65)
	actor.velocity = Vector3.ZERO
	for frame in 29:
		await physics_frame
		actor.simulate(Vector2(0, -1), 1.0 / 60.0)
	check(actor.position.z < center.z + .55 and actor.position.y > .28, "viajante sobe a rampa e caminha na passarela")
	if not output.is_empty():
		game.camera.focus(center, 1.0)
		await save_frame("passarela-alinhada")
	gallery.show_arena(2, true, true)
	var idle: float = gallery._arena_parts[0].position.y
	gallery._process(.3)
	check(gallery._arena_parts[0].position.y > idle + .4, "fase e proteção movem os condutores da arena")
	gallery.free()
	game.camera.track(actor)
	game.hud.show()
	game.animation_demo.show()
	actor.position = Academy.PHENOMENA
	game.session.region_runtime.prepare_position(actor.position)
	game.camera.focus(actor.position, 1.0)
	game._physics_process(.05)
	check(game.campaign_interaction(actor, true).contains("fenômenos") and game.hud.phenomena_panel.visible, "entrada da nova bancada por E")
	var panel: PanelContainer = game.hud.phenomena_panel
	var viewer: VBoxContainer = panel.get_node("Conteudo").get_child(1)
	for topic in Simulation.TOPICS.size():
		viewer.select(topic)
		await process_frame
		await process_frame
		var area: Rect2 = panel.get_global_rect()
		check(root.get_visible_rect().encloses(area) and viewer._choices.selected == topic and not viewer._readout.text.is_empty(),
			"leitura e controles visíveis em " + String(Simulation.TOPICS[topic][0]))
		if not output.is_empty():
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			check(frame.save_png(output.path_join("fenomeno-%02d.png" % (topic + 1))) == OK, "captura do fenômeno %d" % topic)
	game.hud.close_overlay()
	check(not panel.visible, "a bancada fecha pelo fluxo normal da interface")
	if not output.is_empty():
		await capture_endings(game, actor)
	root.remove_child(game)
	game.queue_free()
	await process_frame
	print("Fechamento do Prompt 23: %d/%d verificações" % [count - failures, count])
	quit(int(failures != 0))

func save_frame(name: String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(name + ".png")) == OK,
		"captura " + name)

func capture_endings(game: Node, actor: CharacterBody3D) -> void:
	game.hud.hide()
	game.animation_demo.hide()
	game.animation_demo.clock = 285.0
	for definition in QuestCatalog.definitions:
		var episode := definition as Episode
		if episode == null or not Cuts.FINALES.has(episode.id):
			continue
		var final_step := episode.steps.size() - 1
		var at := Campaign.point(episode, final_step)
		actor.position = at + Vector3(.30, 0, .55)
		actor.velocity = Vector3.ZERO
		game.session.region_runtime.prepare_position(at)
		game._physics_process(0.0)
		game.camera.focus(at, 1.0)
		var page := {"id": episode.id, "chapter": episode.chapter, "title": episode.title, "point": at,
			"kind": episode.steps[final_step].kind, "completed": true, "label": episode.steps[final_step].label}
		game.saga_cinematic.play_page(game.camera, page, actor, null, true)
		await create_timer(1.13).timeout
		await save_frame(episode.id + "-aproximacao")
		await create_timer(1.28).timeout
		await save_frame(episode.id + "-plano-final")
		game.saga_cinematic.stop()
		check(game.camera.current and not game.saga_cinematic.active(), "encerramento devolve a câmera em " + episode.id)

func test_workshop(game: Node, actor: CharacterBody3D) -> void:
	for id: String in Work.REGIONAL_MATERIALS:
		var region := Regions.find(id)
		var material: String = Work.REGIONAL_MATERIALS[id]
		actor.position = Work.station_for(region)
		for entry: String in Work.JOBS[Work.specialty_index(id)][3]:
			if actor.bag.count(entry) < Work.JOBS[Work.specialty_index(id)][3][entry]:
				actor.bag.give(entry, Work.JOBS[Work.specialty_index(id)][3][entry])
		check(game.session.exp_action(Work.BEGIN, Work.specialty_index(id)), "insumo regional disponível em " + id)
		game.session.workshop.tick(game.session.players, Work.TIME + .01)
		check(actor.bag.count(material) == 1, "insumo entregue pela especialidade de " + id)
	actor.position = Work.STATION
	var sword := Weapons.item("sword")
	actor.bag.give("work_ingot", 4)
	check(not game.session.exp_action(Work.REFINE_WEAPON, 0), "aperfeiçoamento exige a arma")
	actor.bag.give(sword)
	actor.bag.equip(sword)
	var skill = actor.progression.ability("basic_attack")
	var base: int = game.session.advanced._skill_strike(actor, 1, skill).damage
	check(game.session.exp_action(Work.REFINE_WEAPON, 0), "inicia aperfeiçoamento de arma")
	game.session.workshop.tick(game.session.players, Work.TIME + .01)
	check(game.session.advanced._skill_strike(actor, 1, skill).damage == base + Work.WEAPON_DAMAGE,
		"aperfeiçoar arma aplica o bônus real no ataque básico")
	check(actor.bag.count("work_ironbark") == 0 and actor.bag.count("work_ingot") == 2
		and not game.session.exp_action(Work.REFINE_WEAPON, 0), "aperfeiçoamento consome os materiais uma só vez")
	actor.bag.give(Work.ARMOR)
	check(game.session.exp_action(Work.REFINE_ARMOR, 0), "inicia aperfeiçoamento de armadura")
	game.session.workshop.tick(game.session.players, Work.TIME + .01)
	check(actor.exploration.has(Work.refinement_key(Work.ARMOR)), "armadura aperfeiçoada é registrada no progresso")

func science() -> void:
	var effort := Simulation.read(0, 8.0, 4.0, 2.0)
	check(effort.acc == 2.0 and effort.x == 4.0 and effort.energy == 32.0, "segunda lei e energia cinética")
	var end := Simulation.duration(1, 10.0, 9.8)
	check(is_zero_approx(Simulation.read(1, 10.0, 9.8, end).y), "lançamento termina no nível inicial")
	check(Simulation.read(2, 40.0, 20.0, 0.0).pressure == 20000.0, "pressão usa metros quadrados")
	var series := Simulation.read(3, 8.0, 4.0, 0.0, false)
	var parallel := Simulation.read(3, 8.0, 4.0, 0.0, true)
	check(series.current == 1.0 and parallel.current == 4.0, "circuitos em série e paralelo")
	check(is_equal_approx(Simulation.read(4, 16.0, 24.0, 1.0).driven, -TAU * 16.0 / 24.0), "relação e sentido das engrenagens")
	check(Simulation.read(5, 4, 4, 20).position.length() < .0001, "algoritmo completa o quadrado")
	check(Simulation.read(6, 1.0, 0.0, 5.0).period == 1.0, "órbita a uma unidade astronômica")
	check(Simulation.read(7, 24.0, 5.0, 28.0).prey > 0, "modelo de ecossistema preserva população positiva")
	check(Simulation.read(8, 3, 18, 9).volume == 18.0, "volume não passa da capacidade")
	check(Simulation.read(9, 80, 100, 0).floats and not Simulation.read(9, 130, 100, 0).floats, "flutuação reflete densidade")
	var melting := Simulation.read(10, 200, 1, 3)
	var boiling := Simulation.read(10, 1700, 2, 3)
	check(melting.temperature == 0 and melting.solid > 0 and boiling.temperature == 100 and boiling.steam > .3
		and boiling.energy == 3400, "calor latente preserva os patamares de fusão e ebulição")

func check(ok: bool, note: String) -> void:
	count += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + note)
