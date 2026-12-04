extends SceneTree

const Game = preload("res://client/main.tscn")
const Weapons = preload("res://characters/equipment/weapon_families.gd")
const Valley = preload("res://world/awakening_valley.gd")
const Motif = preload("res://world/campaign/scene_motifs.gd")
const Gesture = preload("res://world/campaign/scene_gesture.gd")
const Props = preload("res://world/campaign/stations.gd")
const Enemy = preload("res://combat/creatures/enemy.gd")
const Creatures = preload("res://combat/creatures/catalog.tres")
const CreatureMotion = preload("res://combat/creatures/motion_library.gd")
const RANGED := ["bow", "crossbow", "throwing", "staff", "vial", "focus", "device"]

var checks := 0
var failures := 0
var output := ""

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	for option in OS.get_cmdline_user_args():
		if option.begins_with("--capturas="):
			output = option.trim_prefix("--capturas=")
	if not output.is_empty() and (DisplayServer.get_name() == "headless" or DirAccess.make_dir_recursive_absolute(output) != OK):
		quit(2)
		return
	set_meta("nexoria_animation_demo", true)
	var game := Game.instantiate()
	root.add_child(game)
	game.animation_demo.panel.hide()
	game.set_physics_process(false)
	game.session.set_physics_process(false)
	game.pixel_render.apply_profile(1, false)
	game.hud.visible = false
	var actor: CharacterBody3D = game.session.own_player()
	actor.position = Valley.DUMMY + Vector3(-.57, .05, 1.64)
	actor.heading = Vector3(.24, 0, -.96).normalized()
	actor.set_class_appearance("explorer")
	game.camera.zoom_target = 5.2
	game.camera.size = 5.2
	game.camera.focus(actor.position, 1.0)
	for family: String in RANGED:
		actor.apply_weapon_style(family)
		var mechanism: Weapons.RangedMotion = actor._ranged_motion
		check(is_instance_valid(mechanism) and is_instance_valid(mechanism.muzzle), family + " tem mecanismo e ponto de saída")
		if not is_instance_valid(mechanism):
			continue
		actor.play_pose(&"carga", .8, 1, false, StringName(Weapons.pattern(family)))
		actor._process(.03)
		var at: Vector3 = actor.projectile_origin(actor.position + Vector3.UP * .8)
		check(at.is_equal_approx(mechanism.muzzle.global_position), family + " dispara a partir do mecanismo")
		if family in ["bow", "crossbow"]:
			var bent: float = absf(mechanism._limbs[0].rotation.x)
			check(bent > .1 and mechanism._payload.visible, family + " tensiona a corda com munição posicionada")
			mechanism.animate(&"arco", .58, 1.0, 0.0)
			check(absf(mechanism._limbs[0].rotation.x) < bent and not mechanism._payload.visible, family + " libera corda e munição")
			mechanism.animate(&"arco", .84, 1.0, 0.0)
			check(mechanism._payload.visible, family + " anima a reposição")
		if not output.is_empty():
			await capture("arma-" + family)
	var motifs := {}
	for chapter in range(1, 21):
		var art := Motif.art_for(chapter, "experiment")
		var scene := Motif.new()
		game.add_child(scene)
		scene.position = actor.position + Vector3(.0, .0, -1.10)
		scene.build(art, 2, false, Vector3.BACK)
		scene._move.advance(.51)
		motifs[art[0]] = true
		check(scene._piece.position.y > .18 and scene._piece.get_child_count() > 0 and scene._light.light_energy > .10,
			"capítulo %02d usa objeto e animação próprios" % chapter)
		if not output.is_empty() and chapter in [3, 6, 10, 14, 17, 19, 20]:
			await capture("cena-%02d" % chapter)
		scene.free()
	check(motifs.size() == 20, "vinte objetos de estudo sem repetição")
	var witness := Props.figurine(game, Color.SEA_GREEN)
	var gesture := Gesture.new()
	game.add_child(gesture)
	gesture.perform(witness, "rescue", 2, 1.0)
	gesture.advance(.50)
	check(witness.get_node("MaoD").rotation.length() > .40, "a testemunha anima os braços durante o resgate")
	gesture.clear()
	check(witness.get_node("MaoD").rotation.is_zero_approx(), "pular cena restaura gesto")
	gesture.free()
	witness.free()
	var gallery := Node3D.new()
	game.add_child(gallery)
	var ranged: Enemy
	for species in Creatures.definitions:
		if ranged != null:
			break
		for index in species.attacks.size():
			if species.attacks[index].get("aimed", false):
				ranged = Enemy.new()
				gallery.add_child(ranged)
				ranged.setup(species, actor.position + Vector3(.8, 0, -.90), 103, true)
				ranged._strike_index = index
				break
	check(ranged != null, "catálogo fornece criatura com mira")
	if ranged != null:
		ranged._engage(actor, .01)
		ranged._visual(.01)
		check(ranged._rig.active_pose == "mira", "preparo à distância segue ataque de dados")
		ranged.update(ranged.timer + .05, {1: actor}, {1: true})
		check(ranged._rig.active_pose == "distancia", "acento usa a liberação real")
	check(CreatureMotion.ANATOMIES.size() == 19 and CreatureMotion.CLIPS.size() == 20, "dezenove anatomias em vinte clipes")
	game.queue_free()
	await process_frame
	print("Animações finais do Prompt 23 · %d/%d verificações" % [checks - failures, checks])
	quit(int(failures > 0))

func capture(name_text: String) -> void:
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(output.path_join(name_text + ".png")) == OK, "captura de " + name_text)

func check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", note)
