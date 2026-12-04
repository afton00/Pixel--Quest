extends SceneTree

const Main = preload("res://client/main.tscn")
const Dialogue = preload("res://characters/npcs/resident_dialogue.gd")
const Routine = preload("res://characters/npcs/resident_routine.gd")
const ResidentRig = preload("res://characters/npcs/resident_rig.gd")
const Resident = preload("res://characters/npcs/resident_actor.gd")
const Fauna = preload("res://world/fauna/ambient_rig.gd")
const Habitats = preload("res://world/fauna/habitats.gd")
const Regions = preload("res://world/regions/catalog.tres")
const Hero = preload("res://characters/explorer.gd")
const Species = preload("res://combat/creatures/catalog.tres")
const Territories = preload("res://world/dungeons/wildlife_catalog.tres")
const Plan = preload("res://world/dungeons/layout.gd")
const Run = preload("res://world/dungeons/run.gd")
const Unit = preload("res://combat/creatures/enemy.gd")
const Cue = preload("res://combat/creatures/telegraph.gd")
const Geo = preload("res://world/geometry.gd")

var game: Node3D
var session: Node
var actor: Hero
var assertions := 0
var failures := 0
var output := ""

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, detail: String) -> void:
	assertions += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + detail)

func verify() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capturas="):
			output = argument.trim_prefix("--capturas=")
	game = Main.instantiate()
	root.add_child(game)
	session = game.session
	actor = session.own_player()
	game.set_physics_process(false)
	session.set_physics_process(false)
	await physics_frame
	await residents()
	await habitat_and_mount()
	await creatures()
	await battles()
	game.queue_free()
	await process_frame
	print("NPCs, fauna e chefes · %d/%d verificações" % [assertions - failures, assertions])
	quit(int(failures > 0))

func capture(label: String, point: Vector3, zoom: float) -> void:
	if output.is_empty():
		return
	game.camera.set_process(false)
	game.camera.focus(point, 1.0)
	game.camera.size = zoom
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	check(not image.is_empty() and image.save_jpg(output.path_join(label + ".jpg"), .90) == OK, "captura " + label)

func residents() -> void:
	var city := Regions.find("vale_bairro").city
	session.region_runtime.prepare_position(city.center)
	session.region_runtime.refresh([city.center])
	session.population.tick(.01, 325.0, {city.id: [city.center]}, {}, false)
	var resident: Resident = session.population.stages[city.id][0]
	actor.position = resident.position + Vector3(0, 0, .50)
	await physics_frame
	check(session.exp_action(Dialogue.OPEN, resident.citizen.code), "abertura real no morador em alcance")
	check(resident.performance.get("gesture") in ["greet", "ponder"], "abertura executa a mesma interpretação que a fala")
	var options: Array = session.resident_dialogue.options(1, resident.citizen, actor, false)
	var first := int(options[0].code)
	check(session.exp_action(Dialogue.CHOOSE, resident.citizen.code * Dialogue.CHOICES + first), "escolha do grafo confirmada")
	var packet: PackedFloat32Array = session.population.snapshot(actor.position, city.id)
	var frame: Dictionary = session.population.performances(packet)
	var remote := Resident.new()
	remote.configure(resident.citizen, city, true)
	remote.receive_cue(frame.get(resident.citizen.code, {}))
	check(remote.performance == resident.performance and remote.cue_serial == resident.cue_serial,
		"interpretação replica sem alterar o pacote numérico original")
	remote.free()
	if not output.is_empty():
		await create_timer(.27).timeout
		check(game.hud.resident_view.portrait.texture is ViewportTexture, "a fala abre retrato 3D animado")
		await capture("dialogo-animado", resident.position, 6.6)
	check(session.exp_action(Dialogue.CLOSE, 0) and resident.performance.gesture == "farewell", "fechamento dispara despedida")
	game.hud.close_overlay()
	resident.tick_authority(.34, true, Vector3.INF)
	check(resident.state == Routine.State.GREET and resident.movement == 0.0, "despedida mantém a posição antes de retomar a rota")
	var model := ResidentRig.new()
	game.add_child(model)
	model.build(resident.citizen)
	for frame_no in 35:
		model.move_pose(.02, 0.0, Routine.State.REST, 0.0)
	check(model._seated > .96 and model._stool.visible and model.hips.position.y < -.20, "sentar apoia o corpo no assento")
	for frame_no in 25:
		model.move_pose(.02, 0.0, Routine.State.WAKE, 0.0)
	check(is_zero_approx(model._seated) and not model._stool.visible, "levantar encerra a transição da cadeira")
	model.carrying = true
	model.move_pose(.13, .16, Routine.State.WALK, 1.3)
	check(model._current_prop != null and model._current_prop.visible and model.hands[1].rotation.x < -.62, "carga altera a marcha e as mãos")
	model.queue_free()

func habitat_and_mount() -> void:
	var habitat := Habitats.new()
	game.add_child(habitat)
	for region: String in Habitats.FRONTIERS:
		var catalog: Dictionary = Habitats.FRONTIERS[region]
		var point: Vector2 = catalog.values()[0]
		var layout = Regions.find(region).landscape
		var place := Vector3(point.x, 0, point.y)
		place.y = layout.elevation(layout.local_at(place))
		habitat.update(place, 300.0, .1, region, .10)
		check(not habitat._active.is_empty() and habitat._region == region, "fauna aparece em " + region)
		for unit: Fauna in habitat._active.values():
			check(is_finite(unit.position.y), "altura finita para " + unit.name)
		var first := str(catalog.keys()[0])
		check(habitat._active.has(first), "espécie de chegada " + first)
	if not output.is_empty():
		var trail := Vector3(12.9, .04, 74.6)
		session.region_runtime.prepare_position(trail)
		session.region_runtime.refresh([trail])
		actor.position = trail + Vector3(-1.7, 0, .9)
		for frame_no in 20:
			habitat.update(actor.position, 327.0 + frame_no * .04, .0, "primordial_forest", .04)
		await capture("fauna-na-trilha", trail + Vector3(.12, .0, .4), 5.4)
	var bird := Fauna.new()
	game.add_child(bird)
	bird.build("glider")
	for frame_no in 40:
		bird.animate(float(frame_no) / 50.0, "decolagem", .02)
	check(bird._flight > .60, "planador ganha altura progressivamente")
	for frame_no in 47:
		bird.animate(.80 + float(frame_no) / 50.0, "pouso", .02)
	check(bird._flight < .05, "pouso reduz altura e amplitude das asas")
	var pitch := Vector3(3150, 0, 25)
	var floor_collision := Geo.obstacle(game, pitch - Vector3.UP * .43, Vector3(6, .86, 6))
	floor_collision.rotation.z = .28
	actor.position = pitch + Vector3.UP * .018
	actor.heading = Vector3.FORWARD
	actor.set_process(false)
	actor.set_mounted(true)
	check(actor.mount_model.position.length() > .9 and is_zero_approx(actor._saddle_blend), "montaria aparece ao lado para se aproximar")
	await physics_frame
	for frame_no in 60:
		actor._apply_visual_pose(.017)
		actor.mount_model.sample_ground(actor.get_world_3d().direct_space_state, .017)
	check(is_equal_approx(actor._saddle_blend, 1.0) and absf(actor.mount_model.incline().z) > .03,
		"cascos atingem pisos de alturas diferentes e inclinam a sela")
	check(absf(actor.mount_model._supports[0] - actor.mount_model._supports[2]) > .04, "sondas reais distinguem os dois lados da rampa")
	actor.set_mounted(false)
	for frame_no in 24:
		actor._apply_visual_pose(.017)
	check(not actor.mount_model.visible and is_zero_approx(actor.skeleton.position.y), "desmontar devolve a altura do rig e oculta a montaria")
	floor_collision.queue_free()
	habitat.queue_free()
	bird.queue_free()

func creatures() -> void:
	var ground := Vector3(3260, .0, 23)
	var collision := Geo.obstacle(game, ground - Vector3.UP * .31, Vector3(21,.62,21))
	var partner := Hero.new()
	game.add_child(partner)
	partner.setup(false)
	await physics_frame
	var guarded := 0
	var searched := 0
	for habitat: Dictionary in Territories.habitats:
		for id: String in habitat.species:
			var animal := Unit.new()
			game.add_child(animal)
			var definition := Species.find(id)
			animal.setup(definition, ground + Vector3.UP * .02, 501, false)
			actor.position = ground + Vector3.FORWARD * minf(1.2, definition.sight * .22)
			partner.position = ground + Vector3.RIGHT * minf(2.1, definition.sight * .29)
			var party := {1: actor, 2: partner}
			check(animal._choose_target(party, party, .02) == actor, "alvo próximo em " + habitat.region + " / " + id)
			animal.alert(partner, 18.0)
			check(animal._choose_target(party, party, .02) == partner, "ameaça troca alvo de " + id)
			if definition.behavior == "armored":
				animal._strike_index = 1
				animal._engage(actor, .01)
				check(animal.state == Unit.State.GUARD, "regra de defesa entra em guarda para " + id)
				guarded += 1
			animal._set_state(Unit.State.WATCH)
			animal._last_seen = actor.position
			animal._search_left = 1.50
			animal.update(.015, {}, {})
			check(animal.state in [Unit.State.WATCH, Unit.State.CHASE] and animal._search_left < 1.50, "busca limitada em " + id)
			searched += 1
			animal.queue_free()
	check(guarded > 0 and searched == 22, "busca e troca testadas nas 22 entradas de 11 habitats")
	collision.rotation.z = .21
	var crab := Unit.new()
	game.add_child(crab)
	crab.setup(Species.find("caranguejo_calcita"), ground + Vector3.UP * .02, 601, true)
	await physics_frame
	crab._rig.ground_pose(crab.get_world_3d().direct_space_state, crab.position.y, .15)
	check(crab._rig._foot_offsets[0] < crab._rig._foot_offsets[2], "garras de apoio do caranguejo se ajustam à rampa")
	partner.queue_free()
	collision.queue_free()
	crab.queue_free()

func battles() -> void:
	if not output.is_empty():
		game.hud.hide()
		game.campaign.show_region(false)
	for mode in [Plan.GALLERY, Plan.CISTERN]:
		var run := Run.new()
		game.add_child(run)
		run.setup(901 + mode, 7 + mode, mode, true)
		run.add_member(1, Vector3.ZERO)
		run.stage = 2
		var mini_id := "mestre_dente" if mode == Plan.GALLERY else "vigia_salmoural"
		var mini := run._add(mini_id, Plan.BOSS_AT + Vector3(0, 0, 9))
		mini._chapter_age = 1.20
		actor.position = mini.global_position + Vector3(0, 0, 1.02)
		await physics_frame
		mini.update(.02, session.players, run.members)
		check(mini._chapter_event == "rugido", "rugido próprio de " + mini_id)
		mini.hit_by(1, actor, ceili(mini.species.vitality * .53))
		check(mini._chapter_event == "invocacao" and run._mini_helpers.has(mini.serial) and run._mini_helpers[mini.serial].no_loot,
			"invocação real e sem saque do miniboss " + mini_id)
		var helper: Unit = run._mini_helpers.get(mini.serial)
		mini.hit_by(1, actor, mini.health + 100)
		check(mini._chapter_event == "derrota" and helper.health == 0 and run.stage == 3, "derrota do miniboss libera a câmara")
		var boss := run._boss
		check(boss._chapter_event == "entrada" and boss.snapshot().has("chapter"), "entrada de chefe segue em quadro replicado")
		var replica := Unit.new()
		run.add_child(replica)
		replica.setup(boss.species, boss.position, boss.serial, true, true)
		replica.receive_frame(boss.snapshot())
		check(replica._chapter_event == "entrada" and replica._scene.chapter == "entrada", "réplica executa a mesma entrada")
		run._present_arena()
		boss.hit_by(1, actor, boss.health)
		run._present_arena()
		check(boss.phase == 1 and boss.warded and boss._chapter_event == "ruptura" and run._adds.size() == 2,
			"ruptura de fase mantém invocação e regra do escudo")
		if mode == Plan.GALLERY:
			check(run.geometry._arena_gems[0].rotation.z > .20, "cristal do Arconte muda forma e se rompe")
		else:
			run.geometry._process(.1)
			check(run.geometry._arena_rays[0].visible, "canalização do Coro conecta condutores")
			actor.position = boss.global_position + Vector3(0, 0, 4.8)
			boss.phase = 2
			boss._strike_index = 1
			boss._set_state(Unit.State.RECOVER)
			boss._engage(actor, .02)
			var warning: Dictionary = boss.pattern
			check(warning.has("slide_to") and Cue.center(warning, 0.0).distance_to(Cue.center(warning, warning.duration)) > 3.0,
				"aviso móvel percorre o trajeto autorizado")
			if not output.is_empty():
				boss._visual(.40)
				run._present_arena()
				await capture("coro-canalizacao", boss.global_position, 11.6)
			var start := Vector3(warning.slide_from)
			boss.update(float(warning.duration) + .01, session.players, run.members)
			check(boss._release.at.is_equal_approx(warning.slide_to) and not Cue.contains(boss._release, start),
				"impacto usa o fim do aviso móvel")
		if not output.is_empty() and mode == Plan.GALLERY:
			boss._visual(.40)
			await capture("arconte-ruptura", boss.global_position, 11.6)
		run.queue_free()
		await process_frame
	var warden = session.expedition.boss
	warden.synchronize(true, 68, 2)
	var presentation = warden.body
	presentation._process(.46)
	check(presentation._chains.size() == 2 and presentation._chains[0].size() == 8 and presentation._encounter.phase == 1,
		"correntes articuladas e nova silhueta do Guardião")
	if not output.is_empty():
		game.campaign.show_region(true)
		await capture("guardiao-correntes", warden.global_position, 7.6)
	warden.synchronize(true, 0, 0)
	presentation._process(1.63)
	check(not presentation.visible and presentation._encounter.chapter == "derrota", "derrota exclusiva do Guardião termina")
