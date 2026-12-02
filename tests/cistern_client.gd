extends SceneTree

const C = preload("res://world/cistern.gd")
const Profiles = preload("res://characters/profiles.gd")
const Storage = preload("res://persistence/progress_store.gd")
const Camera = preload("res://client/follow_camera.gd")
const DIRECTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]

var errors: Array[String] = []
var total: int = 0
var game: Node
var actor: CharacterBody3D
var lead: bool

func _initialize() -> void:
	run.call_deferred()

func input_for(vector: Vector2) -> void:
	var values: Array[float] = [-vector.x, vector.x, -vector.y, vector.y]
	for i in range(4):
		if values[i] > .005:
			Input.action_press(DIRECTIONS[i], values[i])
		else:
			Input.action_release(DIRECTIONS[i])

func walk_to(at: Vector3) -> void:
	var step := at - actor.position
	var flat := Vector2(step.x, step.z).normalized()
	input_for(Vector2(flat.dot(Camera.map_direction(Vector2.RIGHT)), flat.dot(Camera.map_direction(Vector2.DOWN))))

func until(condition: Callable, seconds: float = 10.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while not condition.call() and Time.get_ticks_msec() < end:
		await physics_frame
	return condition.call()

func walk(at: Vector3, radius: float = .60) -> bool:
	var end := Time.get_ticks_msec() + 12000
	while actor.position.distance_to(at) > radius and Time.get_ticks_msec() < end:
		walk_to(at)
		await physics_frame
	input_for(Vector2.ZERO)
	return actor.position.distance_to(at) <= radius

func check(ok: bool, detail: String) -> bool:
	total += 1
	if not ok:
		errors.append(detail)
	return ok

func run() -> void:
	var fixture := ""
	var endpoint := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--fixture="):
			fixture = arg.trim_prefix("--fixture=")
		elif arg.begins_with("--endpoint="):
			endpoint = arg.trim_prefix("--endpoint=")
	lead = "--lead" in OS.get_cmdline_user_args()
	var identity := Profiles.new_credential()
	var scoped_key := Crypto.new().hmac_digest(HashingContext.HASH_SHA256, identity.hex_decode(),
		("nexoria-sessao:" + endpoint.trim_suffix("/")).to_utf8_buffer()).hex_encode()
	var setup := Storage.new(fixture)
	# Seed only the already tested village quests. The dungeon uses live client commands.
	var state := {"kit": 0, "quest": 3, "talent": false, "bells": false, "irrigation_stage": 1,
		"flow": Vector2i(6, 12), "repaired": true,
		"expansion": {"items": Vector3i(1, 1, 0), "foraged": 1, "cartography": 5, "cistern": false, "equipped_charm": false}}
	if setup.save_progress(scoped_key.sha256_text(), state) != OK:
		printerr("Falha ao criar dados de teste")
		quit(2)
		return
	var selected := {"alias": "Maré Um" if lead else "Maré Dois", "kit": 0, "credential": identity}
	var menu: Node = (load("res://client/entry.tscn") as PackedScene).instantiate()
	menu.profile_path = fixture.get_base_dir().path_join("perfis-%d.cfg" % int(lead))
	root.add_child(menu)
	current_scene = menu
	var selected_index: int = menu.store.recover(selected)
	menu.update_roster()
	menu.select_profile(selected_index)
	if not check(menu.connect_address(endpoint), "menu aceita a conexão por endereço seguro"):
		report()
		return
	await scene_changed
	game = current_scene
	var loaded := await until(func() -> bool: return game.session.own_player() != null and game.session.own_player().bag.map_stage == 5)
	if not check(loaded, "cliente recebeu salvamento com mapa"):
		report()
		return
	actor = game.session.own_player()
	await walk(Vector3(.04, 0, -7.1), .70)
	var arrived := await walk(C.PORTAL)
	game.session.exp_action(5, 0)
	var inside := await until(func() -> bool: return C.in_cistern(actor.position))
	if not check(arrived and inside, "portal atravessado por comando real"):
		report()
		return
	var raid: Node3D = game.session.expedition
	for g in raid.guards:
		if g.health > 0:
			await fight(g, false)
	if not check(await until(func() -> bool: return raid.phase == 1, 13), "guardiões derrotados com golpes de rede"):
		report()
		return
	var index := 0 if lead else 1
	if not lead:
		await until(func() -> bool: return raid.mask == 1, 14)
		await create_timer(1.25).timeout
		check(raid.phase == 1 and raid.mask == 1, "uma válvula não abre a câmara")
	if not check(await walk(C.SWITCHES[index]), "alcança a válvula da sua função"):
		report()
		return
	game.session.exp_action(6, index)
	if not check(await until(func() -> bool: return raid.phase == 2, 17), "dois jogadores acionam as duas válvulas"):
		report()
		return
	await walk(Vector3(46, 0, -.5), .72)
	await walk(Vector3(46, 0, -4.85), .68)
	await fight(raid.boss, true)
	if not check(await until(func() -> bool: return raid.phase == 3), "chefe da Cisterna derrotado"):
		report()
		return
	await walk(C.CHEST)
	game.session.exp_action(7, 0)
	var reward := await until(func() -> bool: return actor.bag.cleared and actor.bag.count(2) == 1 and actor.experience == 175)
	check(reward, "participante obtém XP e amuleto")
	game.session.exp_action(7, 0)
	await create_timer(.22).timeout
	check(actor.bag.count(2) == 1 and actor.experience == 175, "pedido repetido não duplica recompensa")
	game.session.exp_action(1, 2)
	check(await until(func() -> bool: return actor.bag.charm), "amuleto equipado pelo servidor")
	await create_timer(.45).timeout
	await game.session.leave_server()
	report()

func fight(target: Node3D, is_boss: bool) -> void:
	var end := Time.get_ticks_msec() + 22500
	while target.health > 0 and Time.get_ticks_msec() < end:
		var offset := target.position - actor.position
		offset.y = 0
		if offset.length() > 1.65:
			Input.action_release("guard")
			walk_to(target.position)
		else:
			input_for(Vector2.ZERO)
			Input.action_press("guard")
		if offset.length() < 2.85 and actor.magic_cooldown < .08 and actor.mana >= 20:
			game.session.request_magic()
		if offset.length() < 2.06 and actor.attack_cooldown < .04 and actor.heading.dot(offset.normalized()) > .45:
			game.session.request_attack()
		if not C.in_cistern(actor.position):
			break
		if is_boss and game.session.expedition.phase != 2:
			break
		await physics_frame
	input_for(Vector2.ZERO)
	Input.action_release("guard")

func report() -> void:
	for detail in errors:
		printerr("FAIL: ", detail)
	print("Cisterna TLS %s: %d/%d verificações" % ["oeste" if lead else "leste", total - errors.size(), total])
	quit(0 if errors.is_empty() else 1)
