extends SceneTree

const Game = preload("res://client/main.tscn")
const Session = preload("res://networking/session.gd")
const Survey = preload("res://education/field/regional_survey.gd")
const Landscape = preload("res://world/frontier/landscape.gd")
const Regions = preload("res://world/regions/catalog.tres")
const Weather = preload("res://world/regional_weather.gd")
const Expedition = preload("res://quests/expedition.gd")
const Document = preload("res://persistence/progress_document.gd")
const Audit = preload("res://tools/content_audit.gd")
const World = preload("res://world/exploration.gd")

var checks := 0
var failures := 0
var session: Session
var profile: Dictionary

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + note)

func ticks(count: int = 2) -> void:
	for index in count:
		await physics_frame

func walk(to: Vector2, ticks_limit: int = 300) -> bool:
	var actor := session.own_player()
	for frame in ticks_limit:
		var offset := to - Vector2(actor.position.x, actor.position.z)
		if offset.length() <= .52:
			session.set_input(1, Vector2.ZERO)
			return true
		session.set_input(1, offset.normalized(), false, true)
		await physics_frame
	session.set_input(1, Vector2.ZERO)
	printerr("Trajeto interrompido em %s até %s" % [actor.position, to])
	return false

func place(at: Vector3) -> void:
	var actor := session.own_player()
	actor.position = at
	actor.velocity = Vector3.ZERO
	session.region_runtime.prepare_position(at)
	session.set_input(1, Vector2.ZERO)
	await ticks()

func run() -> void:
	Engine.time_scale = 2.5
	profile = {"alias": "Trilha de Ensaio", "kit": 0, "credential": Crypto.new().generate_random_bytes(32).hex_encode()}
	set_meta("nexoria_profile", profile)
	var game: Node = Game.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	session = game.session
	var actor := session.own_player()
	var record := session.solo_lesson.learning
	check(Audit.new().check_project().is_empty(), "catálogos e portais consistentes")
	check(session.region_runtime.get_scene("mountain_kingdom") == null, "regiões remotas começam desmontadas")
	check(not session.exp_action(Survey.OBSERVE, Survey.BASE), "atividade remota não altera evidências")
	await place(Vector3(-6.7, .05, 3.96))
	check(await walk(Vector2(-21, 4)), "travessia real do Vale à Várzea pela ponte oeste")
	check(Regions.region_at(actor.position).id == "vale_mill_basin" and
		actor.exploration.has(Survey.discovery_key("vale_mill_basin")), "Várzea tem chão e descoberta autoritativa")
	check(await walk(Vector2(-8, 4)), "retorno real da Várzea ao povoado")
	await place(Vector3(0, .05, 111))
	check(await walk(Vector2(0, 123)) and Regions.region_at(actor.position).id == "forest_deep_wood",
		"Bosque das Nascentes tem passagem física na borda sul da Floresta")
	check(await walk(Vector2(0, 111)), "retorno físico do Bosque das Nascentes")
	for area_index in Survey.IDS.size():
		var id: String = Survey.IDS[area_index]
		var terrain := Survey.layout_for(id)
		var spawn := Regions.find(id).spawn
		await place(spawn)
		var scene := session.region_runtime.get_scene(id) as Landscape
		check(scene != null and not scene.chunks.is_empty(), "parcela de chegada pronta em " + id)
		check(scene.chunks.size() < ceili(terrain.extent.x / 16.0) * ceili(terrain.extent.y / 16.0),
			"residência limitada por vizinhança em " + id)
		var near_road := terrain.world_at(terrain.main_road[1])
		check(await walk(Vector2(near_road.x, near_road.z)), "estrada inicial caminhável em " + id)
		var nav_map := scene.get_world_3d().navigation_map
		var itinerary := NavigationServer3D.map_get_path(nav_map, spawn, near_road, true)
		check(itinerary.size() > 1 and itinerary[-1].distance_to(near_road) < 2.4, "navegação nativa liga o começo da estrada em " + id)
		var code := Survey.BASE + area_index * Survey.STATIONS
		check(not session.exp_action(Survey.OBSERVE, code + 2), "recusa recompensa pedida fora do alcance em " + id)
		await place(terrain.world_at(terrain.stations[2], .10))
		check(session.exp_action(Survey.OBSERVE, code + 2) and actor.bag.count(terrain.reward) == 0,
			"baú de campo exige observações anteriores em " + id)
		for station in Survey.STATIONS:
			await place(terrain.world_at(terrain.stations[station], .10))
			check(session.exp_action(Survey.OBSERVE, code + station), "registra estação %d em %s" % [station + 1, id])
		check(record.mastered(Survey.progress_key(id)), "registro pedagógico independente em " + id)
		check(session.exp_action(Survey.OBSERVE, code + 2) and actor.bag.count(terrain.reward) == 1,
			"repetição da última estação não duplica amostra em " + id)
		check(actor.experience == 0, "estudo de campo preserva XP de combate em " + id)
	for code in range(30, 38):
		var route = null
		for candidate in Regions.portals:
			if candidate.travel_code == code:
				route = candidate
				break
		if route == null:
			check(false, "rota %d registrada" % code)
			continue
		await place(route.entrance + Vector3.UP * .07)
		check(session.exp_action(Expedition.TRAVEL, code) and Regions.region_at(actor.position).id == route.destination_region,
			"viagem validada até " + route.destination_region)
		await ticks()
		check(absf(actor.position.y - route.arrival.y) < 1.0, "piso preparado antes de concluir a viagem %d" % code)
	var snowy := Weather.sample_for("mountain_kingdom", 400, 15.0)
	var storm := Weather.sample_for("ancestral_marsh", 400, .5)
	check(snowy.weather == "snow" and not Weather.sample_for("mountain_kingdom", 400, 5.0).snow,
		"neve alta depende da cota")
	check(storm.weather == "storm" and storm.wind > .8 and Weather.sample_for("giants_canyon", 400).rain == 0.0,
		"tempestade da bacia e poeira seca derivam do mesmo relógio")
	await place(Vector3(0, .05, 4))
	await ticks(6)
	check(session.region_runtime.get_scene("giants_canyon") == null and session.region_runtime.get_scene("tide_cistern") != null,
		"descarrega regiões vazias e preserva a Cisterna residente")
	session.flush_progress()
	var stored := session.progress.repository.load_progress(session.solo_slot)
	check(not stored.is_empty() and Document.validate(stored) == stored, "relatório cabe no contrato de persistência legado")
	if not stored.is_empty():
		for id: String in Survey.IDS:
			check(stored.exploration.get(Survey.progress_key(id)) == 3, "caderno durável em " + id)
		check(Document.decode(JSON.parse_string(JSON.stringify(Document.encode(stored)))) == stored,
			"recarrega terreno, amostras e evidências pelo documento portátil")
	print("Fronteiras 05: %d/%d verificações" % [checks - failures, checks])
	quit(int(failures > 0))
