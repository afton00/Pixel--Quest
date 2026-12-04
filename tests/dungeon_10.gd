extends SceneTree

const Game = preload("res://client/main.tscn")
const Region = preload("res://world/dungeons/layout.gd")
const Dungeons = preload("res://world/dungeons/director.gd")
const Enemy = preload("res://combat/creatures/enemy.gd")
const Cue = preload("res://combat/creatures/telegraph.gd")
const Campaign = preload("res://quests/campaign/runtime.gd")
const Balance = preload("res://education/expedition_balance.gd")

var game: Node3D
var session: Node
var actor: CharacterBody3D
var run: Dungeons.Run
var checks := 0
var failures := 0
var profile := ""

func _initialize() -> void:
	exercise.call_deferred()

func check(ok: bool, text: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + text)

func start() -> void:
	set_meta("nexoria_profile", {"alias": "Vigia das Lajes", "kit": 0, "credential": profile.sha256_text()})
	game = Game.instantiate()
	root.add_child(game)
	session = game.session
	actor = session.own_player()
	game.set_physics_process(false)
	session.set_physics_process(false)

func place(at: Vector3) -> void:
	actor.position = at
	actor.velocity = Vector3.ZERO

func touch(target: int, local: Vector3) -> bool:
	place(run.position + local)
	return session.exp_action(Dungeons.INTERACT, target)

func hit(unit: Enemy, amount: int = 400) -> int:
	place(unit.global_position + Vector3(0, 0, 1.1))
	return session.dungeons.hit(1, actor, unit, amount)

func exercise() -> void:
	profile = "Etapa 10 " + str(Time.get_ticks_usec())
	start()
	await physics_frame
	check(Dungeons.Catalog.valid(), "catálogo com atributos, ataques e itens")
	validate_shapes()
	validate_campaign_sites()
	check(not session.exp_action(Dungeons.CREATE, Region.GALLERY), "entrada remota recusada")
	place(Region.GALLERY_PORTAL)
	session.region_runtime.prepare_position(actor.position)
	check(game.campaign_interaction(actor, true).contains("Galerias") and game.hud.dungeon_panel.visible, "E abre a entrada real")
	game.hud.close_overlay()
	check(session.exp_action(Dungeons.CREATE, Region.GALLERY), "expedição criada")
	run = session.dungeons.run_for(1)
	if run == null:
		finish()
		return
	await physics_frame
	var first := run.enemies[1]
	var second := run.enemies[2]
	check(first._rig.skeleton.get_bone_count() >= 5 and first._rig.animation.get_animation_list().size() >= 20,
		"malha articulada da família com repertório de ataque e locomoção")
	check(not session.exp_action(Dungeons.INTERACT, 3), "alavanca remota rejeitada")
	place(first.global_position + Vector3(0, 0, .98))
	actor.heading = Vector3.FORWARD
	var before: int = first.health
	# Keep the opening hit below lethal so the same target can exercise its AI.
	seed(1)
	session.attack(1)
	check(first.health < before, "ataque do personagem reduz PV real do alvo")
	run.update(.04, session.players)
	check(first.state == Enemy.State.WINDUP or first.state == Enemy.State.CHASE, "criatura detecta e engaja")
	if first.state == Enemy.State.WINDUP:
		var health: int = actor.health
		run.update(float(first.pattern.duration) + .01, session.players)
		check(actor.health < health, "dano existe no quadro de contato")
	actor.health = actor.max_health()
	first.stagger_left = .24
	run.update(.03, session.players)
	check(first.state == Enemy.State.STAGGER and first._rig.active_pose == "atordoamento", "controle interrompe o alvo e anima atordoamento")
	first.stagger_left = 0.0
	first._set_state(Enemy.State.CHASE)
	place(first.global_position + Vector3(0, 0, .8))
	if first.health >= 12:
		hit(first, first.health - 9)
	run.update(.03, session.players)
	check(first.state == Enemy.State.FLEE and first._rig.active_pose == "fuga", "animal ferido recua antes de voltar ao combate")
	first.position = first.home + Vector3(-first.species.leash - 1.0, 0, 0)
	run.update(.03, session.players)
	check(first.state == Enemy.State.RETURN, "a criatura perde a perseguição fora do território")
	first.position = first.home
	run.update(.03, session.players)
	check(first.health == first.species.vitality and first.state == Enemy.State.WATCH, "retorno recompõe a patrulha")
	hit(first)
	hit(second)
	check(run.stage == 1, "os guardas abrem o corredor")
	run.update(.016, session.players)
	await physics_frame
	check(run.geometry._gates[0].collision_layer == 0 and run.geometry._gates[1].collision_layer == 1, "colisão acompanha a porta correta")
	check(touch(7, Region.SECRET) and actor.bag.count("ressonancia_segredo") == 1, "tesouro opcional na passagem lateral")
	check(touch(7, Region.SECRET) and actor.bag.count("ressonancia_segredo") == 1, "mesmo segredo só recompensa uma vez")
	check(touch(3, Region.SUM_LEVER) and run.stage == 1, "montagem incorreta conserva a porta")
	for index in 4:
		touch(1, Region.PADS[0])
	for index in 2:
		touch(2, Region.PADS[1])
	check(touch(3, Region.SUM_LEVER) and run.stage == 2, "viga com 8 e 4 N libera o miniboss")
	var mini := find_rank("mini")
	check(mini != null and mini.species.id == "mestre_dente", "Mestre Dente de Galena entra na antecâmara")
	hit(mini)
	var boss := find_rank("boss")
	check(run.stage == 3 and boss != null, "morte do miniboss abre a câmara do Arconte")
	if boss == null:
		finish()
		return
	for phase in [1, 2]:
		hit(boss)
		check(boss.phase == phase and boss.warded and hit(boss) == 0, "fase %d limita dano e invoca" % phase)
		var adds := run._adds.duplicate()
		for serial: int in adds:
			hit(run.enemies[serial])
		check(boss.warded, "vencer invocações preserva necessidade dos isoladores")
		touch(4, Region.COILS[0])
		touch(5, Region.COILS[1])
		check(not boss.warded and run.coils == 3, "isoladores liberam janela de ataque")
	hit(boss)
	check(run.stage == 4 and boss.health == 0, "arconte derrotado na fase final")
	var xp: int = actor.experience
	check(touch(6, Region.CHEST) and actor.experience > xp and actor.bag.count("ressonancia_lamina") == 1, "acervo e arma únicos")
	xp = actor.experience
	check(touch(6, Region.CHEST) and actor.experience == xp, "reenvio da interação não duplica recompensa")
	check(session.exp_action(Dungeons.EQUIP, 0) and actor.bag.equipment_attribute("expedition_damage") == 6, "arma equipável com bônus real")
	check(game.irrigation.learning.mastered(Balance.ID), "experimento e aterramento gravam evidências")
	check(actor.exploration.has("bestiary_arconte_ressonancia") and actor.exploration.has("achievement_arquivo_0"),
		"Bestiário e conquista persistentes")
	check(touch(0, Region.LOBBY_RETURN) and session.dungeons.run_for(1) == null, "saída desmonta a câmera e a instância")
	test_cistern_and_training()
	await test_wildlife()
	session.flush_progress()
	root.remove_child(game)
	game.queue_free()
	await process_frame
	start()
	check(actor.bag.count("ressonancia_lamina") == 1 and actor.bag.equipped_item("weapon") == "ressonancia_lamina",
		"arma equipada restaurada no novo processo de jogo")
	check(actor.exploration.has("achievement_arquivo_0") and game.irrigation.learning.mastered(Balance.ID),
		"conquista e aprendizagem restauradas")
	finish()

func test_cistern_and_training() -> void:
	place(Region.CISTERN_PORTAL)
	check(not session.exp_action(Dungeons.CREATE, Region.CISTERN), "Arquivo Profundo requer a vitória legada")
	actor.restore_bag({"cartography": 5, "cistern": true, "stacks": actor.bag.encode().stacks, "equipment": actor.bag.encode().equipment})
	check(session.exp_action(Dungeons.CREATE, Region.CISTERN), "baú da Cisterna libera o Arquivo Profundo")
	run = session.dungeons.run_for(1)
	check(run.expected == Vector3i(10, 5, 3) and run.enemies[1].species.id == "carangola_de_mare",
		"ramal submerso usa balanceamento e elenco próprios")
	hit(run.enemies[1])
	hit(run.enemies[2])
	for index in 2:
		touch(1, Region.PADS[0])
	for index in 3:
		touch(2, Region.PADS[1])
	check(touch(3, Region.SUM_LEVER) and run.stage == 2, "viga alternativa aceita 4 e 6 N")
	var mini := find_rank("mini")
	hit(mini)
	var boss := find_rank("boss")
	check(boss.species.id == "coro_das_cisternas", "Vigia Salmoural dá passagem ao Coro")
	for phase in [1, 2]:
		hit(boss)
		for serial: int in run._adds.duplicate():
			hit(run.enemies[serial])
		touch(4, Region.COILS[0])
		touch(5, Region.COILS[1])
		check(boss.phase == phase and not boss.warded, "campo salmoural liberado na fase %d" % phase)
	hit(boss)
	check(touch(6, Region.CHEST) and actor.bag.count("ressonancia_condutor") == 1, "Coro concede equipamento distinto")
	touch(0, Region.LOBBY_RETURN)
	place(Region.VALE_PORTAL)
	check(session.exp_action(Dungeons.TRAIN, Dungeons.Catalog.definitions.size() - 1), "último arquétipo disponível no campo")
	run = session.dungeons.run_for(1)
	var sample := run.enemies[1]
	check(sample.species.id == "monge_dos_astros_baixos" and sample._rig.skeleton.get_bone_count() >= 7,
		"espécime astral tem geometria, IA e atributos")
	hit(sample)
	check(actor.bag.count(sample.species.material_item) == 1, "espécime cadastrado também produz um encontro e loot")
	touch(0, Region.LOBBY_RETURN)

func test_wildlife() -> void:
	var wildlife: Dungeons.Wildlife = session.dungeons.wildlife
	for habitat: Dictionary in wildlife.Territories.habitats:
		var at: Vector3 = habitat.at
		var region := wildlife.Regions.find(habitat.region)
		if region.landscape != null:
			at.y = region.landscape.elevation(region.landscape.local_at(at))
		place(at + Vector3.UP * .13)
		session.region_runtime.prepare_position(actor.position)
		session.region_runtime.refresh([actor.position])
		await physics_frame
		await physics_frame
		wildlife.update(.75, session.players, session.players)
		var units_found := wildlife.targets(actor.position)
		var spotted := PackedStringArray()
		for unit: Enemy in units_found:
			spotted.append(unit.species.id)
		for id: String in habitat.species:
			check(id in spotted, "encontro aberto ativo em %s · %s" % [habitat.region, id])
		if not units_found.is_empty():
			var first := units_found[0] as Enemy
			var before: int = first.health
			check(wildlife.can_hit(1, actor, first) and session.dungeons.hit(1, actor, first, 12) > 0
				and first.health < before, "dano validado no habitat " + first.species.id)

func find_rank(rank_text: String) -> Enemy:
	for unit: Enemy in run.enemies.values():
		if unit.species.rank == rank_text:
			return unit
	return null

func validate_shapes() -> void:
	var spec := {"at": Vector3.ZERO, "heading": Vector3.BACK, "reach": 4.0, "width": 1.0}
	for shape: String in ["circle", "ring", "cone", "line", "rect", "cross"]:
		spec.shape = shape
		check(Cue.contains(spec, Vector3(0, 0, 2)) and not Cue.contains(spec, Vector3(5, 0, 5)), shape + " possui zona própria")
	spec.shape = "ring"
	check(not Cue.contains(spec, Vector3.ZERO), "anel preserva espaço seguro no centro")
	spec.shape = "cone"
	check(not Cue.contains(spec, Vector3(0, 0, -2)), "cone respeita o sentido do golpe")

func validate_campaign_sites() -> void:
	for portal in [Region.GALLERY, Region.CISTERN, Region.TRIAL]:
		var at := Region.entry(portal)
		var clear := true
		for entry in Campaign.Catalog.definitions:
			var episode := entry as Campaign.Episode
			if episode == null:
				continue
			for index in episode.steps.size():
				var site := Campaign.point(episode, index)
				if at.distance_to(site) < Region.REACH + Campaign.RANGE:
					clear = false
		check(clear, "entrada %d preserva interação nos postos da campanha" % portal)

func finish() -> void:
	root.remove_child(game)
	game.queue_free()
	print("Expedições 10: %d/%d verificações" % [checks - failures, checks])
	quit(int(failures > 0))
