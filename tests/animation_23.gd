extends SceneTree

const Game = preload("res://client/main.tscn")
const Lab = preload("res://tools/animation_laboratory/laboratory.tscn")
const ScriptDemo = preload("res://tools/animation_laboratory/demo.gd")
const Dungeons = preload("res://world/dungeons/director.gd")
const Cue = preload("res://combat/creatures/telegraph.gd")
const Creature = preload("res://combat/creatures/rig.gd")
const Species = preload("res://combat/creatures/catalog.tres")
const Camera = preload("res://client/follow_camera.gd")
const Hero = preload("res://characters/explorer.gd")
const Enemy = preload("res://combat/creatures/enemy.gd")
const Academy = preload("res://world/academy/layout.gd")
const Curriculum = preload("res://education/academy/curriculum.tres")
const Motion = preload("res://characters/animation/ability_poses.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + note)

func run() -> void:
	var laboratory := Lab.instantiate()
	root.add_child(laboratory)
	check(laboratory.specimen.hero.visual_class == "guardian", "laboratório abre no modelo de Guardião")
	laboratory.pause.button_pressed = true
	laboratory.variants.item_selected.emit(2)
	check(laboratory.specimen.hero.appearance[4] == 2 and laboratory.specimen.age == 0.0,
		"variante de modelo mantém o tempo da pose")
	laboratory.abilities.select(4)
	laboratory.abilities.item_selected.emit(4)
	laboratory.collisions.button_pressed = true
	check(laboratory.specimen.skill != null and laboratory.specimen.cue != null,
		"hitbox usa a habilidade selecionada do catálogo")
	laboratory.collisions.button_pressed = false
	var arcanist_index: int = laboratory.names.values().find("arcanist")
	laboratory.subject_menu.item_selected.emit(arcanist_index)
	for index in range(1, laboratory.abilities.item_count):
		laboratory.abilities.item_selected.emit(index)
		if laboratory.specimen.skill.mechanic == "chain":
			break
	check(laboratory.specimen.skill.mechanic == "chain" and laboratory.target_controls.visible,
		"corrente revela a distância do alvo no laboratório")
	var jumps: PackedVector3Array = laboratory.specimen.sample_targets()
	check(jumps.size() >= 2 and jumps[0].distance_to(jumps[1]) <= laboratory.specimen.skill.radius,
		"prévia de corrente usa o raio real entre alvos")
	laboratory.target_distance.value = 1.2
	check(laboratory.specimen.sample_targets().size() == 1,
		"alvo fora do alcance inicial interrompe os saltos")
	for index in laboratory.category.item_count:
		laboratory.category.select(index)
		laboratory.category.item_selected.emit(index)
		check(laboratory.subject_menu.item_count > 0, "categoria %d acessa catálogo real" % index)
		laboratory.subject_menu.item_selected.emit(laboratory.subject_menu.item_count - 1)
		laboratory.collisions.button_pressed = true
		laboratory.skeleton_visible.button_pressed = true
		if index == 1:
			var chosen: String = laboratory.specimen.chosen
			laboratory.narrative.item_selected.emit(2)
			check(laboratory.specimen.resident.performance.mood == "alegre" and laboratory.specimen.chosen == chosen,
				"expressão narrativa é independente da pose do morador")
		var played_at: float = laboratory.specimen.age
		laboratory._advance(1.0 / 60.0)
		check(laboratory.specimen.cue != null and laboratory.specimen.age > played_at,
			"categoria %d permite inspeção e passo de 1/60 s" % index)
		laboratory.collisions.button_pressed = false
	check(laboratory.subject_menu.item_count == 3, "três chefes no laboratório")
	root.remove_child(laboratory)
	laboratory.queue_free()

	var camera := Camera.new()
	var traveller := Node3D.new()
	var group_member := Node3D.new()
	root.add_child(camera)
	root.add_child(traveller)
	root.add_child(group_member)
	camera.track(traveller)
	camera.introduce(group_member)
	camera.impact(.1)
	camera.encounter_zoom = 13.6
	camera.motion_effects = false
	traveller.position = Vector3(300, 1, 400)
	camera.height_target = 29.5
	camera._process(1.0 / 60.0)
	check(is_equal_approx(camera.size, Camera.START_SIZE) and camera.h_offset == 0.0 and camera.v_offset == 0.0 and
		camera._focus_weight == 0.0 and is_equal_approx(camera.position.y, 31.34),
		"passagem regional em grupo usa enquadramento fixo sem tremor ou zoom automático")
	camera.queue_free()
	traveller.queue_free()
	group_member.queue_free()

	var arconte := Creature.new()
	root.add_child(arconte)
	arconte.build(Species.find("arconte_ressonancia"))
	arconte.animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	arconte.animation.stop()
	arconte.pose("transformacao")
	arconte.animation.advance(.33)
	var arm := arconte.skeleton.find_bone("braco_3")
	var prism := arconte.skeleton.find_bone("prisma")
	check(arm >= 0 and prism >= 0 and
		not arconte.skeleton.get_bone_pose_position(arm).is_equal_approx(arconte.skeleton.get_bone_rest(arm).origin)
		and not arconte.skeleton.get_bone_pose_rotation(prism).is_equal_approx(Quaternion.IDENTITY),
		"Arconte anima abertura distinta do braço e rotação do prisma")
	arconte.queue_free()
	var network_stage := Node3D.new()
	root.add_child(network_stage)
	var replica := Enemy.new()
	network_stage.add_child(replica)
	replica.setup(Species.find("arconte_ressonancia"), Vector3.ZERO, 1, true, true)
	var initial := replica.snapshot()
	replica.receive_frame(initial)
	var released := {"serial": 1, "at": Vector3.ZERO, "heading": Vector3.BACK,
		"shape": "circle", "element": "arcane", "reach": 2.0}
	var recovery := initial.duplicate()
	recovery.state = Enemy.State.RECOVER
	recovery.release = released
	replica.receive_frame(recovery)
	var spawned := network_stage.get_child_count()
	replica.receive_frame(recovery)
	check(replica._seen_release == 1 and spawned > 1 and network_stage.get_child_count() == spawned,
		"réplica que perdeu o aviso toca a liberação uma vez")
	network_stage.queue_free()
	var shape := {"at": Vector3.ZERO, "heading": Vector3.BACK, "shape": "ring", "reach": 4.0, "width": 1.50}
	check(not Cue.contains(shape, Vector3.ZERO) and Cue.contains(shape, Vector3(2.0, 0.0, 0.0)),
		"anel preserva centro seguro na geometria autoritativa")

	set_meta("nexoria_animation_demo", true)
	var game := Game.instantiate()
	root.add_child(game)
	var demo: ScriptDemo = game.animation_demo
	game.hud.preferences.combat_motion = false
	for index in ScriptDemo.SCENES.size():
		demo.visit(index)
		await physics_frame
		game._physics_process(1.0 / 60.0)
		game.camera._process(1.0 / 60.0)
		var view: Camera = game.camera
		var player: CharacterBody3D = game.session.own_player()
		check(view.global_position.distance_squared_to(player.global_position) < view.far * view.far
			and is_equal_approx(view.size, view.zoom_target) and view.h_offset == 0.0 and view.v_offset == 0.0,
			"destino %d preserva enquadramento e preferência de movimento" % index)
		var run_instance: Dungeons.Run = game._player_dungeon()
		if index in [5, 6, 7]:
			check(run_instance != null and run_instance.specimen != "", "campo de observação %d tem espécime ativo" % index)
		elif index == 8:
			check(run_instance != null and run_instance.stage == 2, "miniboss é jogável na antecâmara")
		elif index == 9:
			check(game.session.expedition.boss.active and game.session.expedition.boss.health > 0, "Marés está ativo")
		elif index in [10, 11]:
			check(run_instance != null and run_instance.stage == 3 and run_instance._boss != null,
				"chefe %d jogável na própria arena" % index)
		else:
			check(game.session.own_player().position.is_finite(), "destino %d carregado" % index)
	demo.visit(12)
	var campus: Node3D = game.session.region_runtime.get_scene(Academy.ID)
	var activity := Curriculum.find(6)
	campus.preview({"academy": 6, "case": 0, "values": activity.cases[0].answer, "tested": true, "passed": true})
	campus.show_near(Academy.station(6))
	campus._process(.60)
	check(campus._mentors[6].student.performance.gesture == "affirm", "estudante reage ao resultado do instrumento")
	campus._process(1.1)
	check(campus._mentors[6].student.performance.is_empty(), "estudante volta ao ciclo de estudo após a reação")
	check(campus._scenes.has(6) and campus._scenes[6].get_child_count() > 1,
		"resultado da Academia monta as peças da simulação 3D")
	demo.visit(0)
	var hero: Hero = game.session.own_player()
	hero.play_pose(&"selo", 0.0, 1, true, &"tempestade")
	hero.play_pose(&"dano", 0.0, 1, false, &"", -1.0)
	check(hero.actions.current_animation == &"selo" and hero.pose_variant == &"tempestade",
		"dano pequeno mantém o golpe e aplica recuo em camada")
	var origin := Vector3(5.0, .86, .8)
	demo._class(1)
	hero.play_pose(&"arco", 0.0, 1, true)
	var fallback := hero.position + Vector3.UP * .86
	check(hero.projectile_origin(fallback).distance_squared_to(fallback) > .015
		and hero.projectile_origin(origin).is_finite(), "disparo visual amostra mão no acento")
	check(Motion.PAIRS.size() == 16, "dezesseis variações de habilidade têm preparação e contato próprios")
	hero.attack_cooldown = .06
	game.session.request_attack()
	game.session._run_advanced_queue()
	check(game.session._advanced_queue.has(1), "entrada de ataque próxima do fim de recarga entra no buffer")
	hero.attack_cooldown = 0.0
	game.session._run_advanced_queue()
	check(not game.session._advanced_queue.has(1) and hero.attack_cooldown > 0.0,
		"buffer consome entrada uma vez após recarga")
	var flights: Array[Dictionary] = []
	game.session.advanced.effect.connect(func(event: Dictionary) -> void:
		if event.kind in ["launch", "projectile_end"]:
			flights.append(event))
	hero.attack_cooldown = 0.0
	hero.heading = (game.session.dummy.position - hero.position).normalized()
	game.session.attack(1)
	for frame in 55:
		await physics_frame
	var linked := false
	for event in flights:
		if event.kind == "projectile_end" and flights[0].kind == "launch" and event.flight == flights[0].flight:
			linked = true
	check(linked, "disparo e contato terminal usam o mesmo identificador")
	root.remove_child(game)
	game.queue_free()
	await process_frame
	print("Prompt 23 · %d/%d verificações" % [checks - failures, checks])
	quit(int(failures > 0))
