extends SceneTree

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, label: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", label)

func ticks(count: int) -> void:
	for i in range(count):
		await physics_frame

func open_world(profile: Dictionary, save_dir: String) -> Node:
	set_meta("nexoria_profile", profile)
	var scene: PackedScene = load("res://client/main.tscn")
	var game: Node = scene.instantiate()
	game.save_dir_override = save_dir
	root.add_child(game)
	return game

func run() -> void:
	if not ResourceLoader.exists("res://persistence/progress_store.gd"):
		printerr("FAIL: o progresso precisa de armazenamento por personagem")
		quit(1)
		return
	var Profiles: Script = load("res://characters/profiles.gd")
	var profile: Dictionary = {"alias": "Lume Teste", "kit": 0, "credential": Profiles.new_credential()}
	var other: Dictionary = {"alias": "Lume Teste", "kit": 0, "credential": Profiles.new_credential()}
	var storage := "user://fase3-verificacao-%s" % profile.credential.substr(0, 10)
	var game := open_world(profile, storage)
	await ticks(2)
	var actor: Node3D = game.session.own_player()
	check(actor.visuals.find_child("Rig", true, false) is Skeleton3D, "explorador usa Skeleton3D")
	var rig: Skeleton3D = actor.visuals.get_node("Rig")
	var knee := rig.find_bone("JoelhoE")
	check(knee >= 0, "rig tem joelho e encaixes reais")
	actor.skeleton.locomotion(0.0, .85, 0.0, &"", 0.0, 0.0)
	var planted := rig.get_bone_pose_rotation(knee)
	actor.skeleton.locomotion(.66, .85, 0.0, &"", 0.0, 0.0)
	check(not rig.get_bone_pose_rotation(knee).is_equal_approx(planted), "joelho muda entre apoio e balanço")
	actor.position = game.world.GUIDE + Vector3(0, 0, 0.7)
	game.talk_to_guide()
	game.hud.dialogue_action.pressed.emit()
	actor.position = game.world.VALVE + Vector3(0, 0, 1.1)
	game.interact()
	game.adjust_irrigation(0, 3)
	game.adjust_irrigation(1, 2)
	game.queue_free()
	await process_frame

	game = open_world(profile, storage)
	await ticks(3)
	actor = game.session.own_player()
	check(game.quest_stage == 1 and game.irrigation.flow == Vector2i(3, 2), "reabertura recupera missão aceita e vazão parcial")
	actor.position = game.world.VALVE + Vector3(0, 0, 1.1)
	game.interact()
	game.adjust_irrigation(0, 1)
	game.adjust_irrigation(1, 6)
	game.test_irrigation()
	game.adjust_irrigation(0, 6)
	game.adjust_irrigation(1, 12)
	game.test_irrigation()
	game.hud.close_overlay()
	actor.position = game.world.GUIDE + Vector3(0, 0, 0.7)
	game.talk_to_guide()
	game.hud.dialogue_action.pressed.emit()
	game.session.equip(1)
	game.session.learn_trail()
	await ticks(125)
	game.queue_free()
	await process_frame

	game = open_world(profile, storage)
	await ticks(3)
	actor = game.session.own_player()
	check(game.quest_stage == 3 and actor.experience == 70 and actor.kit == 1 and actor.trail_step, "missão, XP, talento e equipamento persistem")
	check(game.session.archive_open and game.irrigation.completed, "restauração recupera o resultado do protótipo")
	var sentinel: Node3D = game.session.sentinel
	var initial: Vector3 = sentinel.position
	await ticks(24)
	check(sentinel.position.distance_to(initial) > 0.20, "criatura patrulha sem jogadores próximos")
	actor.position = sentinel.position + Vector3(0, 0, -3.1)
	await ticks(8)
	check(sentinel.behavior == &"chase", "sentinela persegue jogador ao entrar no alcance")
	actor.position = Vector3(0, 0, 10)
	await ticks(35)
	check(sentinel.behavior != &"chase", "sentinela abandona perseguição quando perde o alvo")
	game.queue_free()
	await process_frame

	game = open_world(other, storage)
	await ticks(3)
	check(game.quest_stage == 0 and game.session.own_player().experience == 0, "apelido igual com credencial diferente não herda progresso")
	game.queue_free()
	await process_frame
	var old_path := "user://nexoria-legado-%s.cfg" % profile.credential.substr(0, 10)
	var old := ConfigFile.new()
	old.set_value("personagens", "nome0", "Vigia Antigo")
	old.set_value("personagens", "kit0", 1)
	old.save(old_path)
	var roster: RefCounted = Profiles.new()
	var migrated: bool = roster.load_profiles(old_path) == OK and roster.entries.size() == 1
	var key: String = roster.entries[0].credential if migrated else ""
	check(migrated and roster.entries[0].alias == "Vigia Antigo" and Profiles.valid_credential(key),
		"personagens antigos recebem chave preservando apelido e kit")
	var second_menu: RefCounted = Profiles.new()
	second_menu.load_profiles(old_path)
	roster.create("Bruma Leste", 0)
	second_menu.create("Bruma Oeste", 1)
	roster.load_profiles(old_path)
	check(roster.entries.size() == 3 and roster.entries[0].credential == key,
		"dois menus abertos preservam o personagem antigo e as duas criações sequenciais")
	DirAccess.remove_absolute(old_path)
	var dir := DirAccess.open(storage)
	for file in dir.get_files():
		dir.remove(file)
	DirAccess.remove_absolute(storage)
	print("Fase 3: %d/%d verificações passaram" % [checks - failures, checks])
	quit(1 if failures else 0)
