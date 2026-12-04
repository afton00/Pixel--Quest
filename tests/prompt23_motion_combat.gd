extends SceneTree

const Main = preload("res://client/main.tscn")
const Hero = preload("res://characters/explorer.gd")
const Session = preload("res://networking/session.gd")
const Classes = preload("res://characters/progression/catalog.tres")
const Presence = preload("res://characters/animation/class_presence.gd")
const Body = preload("res://characters/class_body.gd")
const Spells = preload("res://characters/animation/spell_motion.gd")
const Weapons = preload("res://characters/equipment/weapon_families.gd")
const Creature = preload("res://combat/creatures/enemy.gd")
const Beasts = preload("res://combat/creatures/catalog.tres")
const Geo = preload("res://world/geometry.gd")
const Valley = preload("res://world/awakening_valley.gd")

var game: Node3D
var session: Session
var actor: Hero
var events: Array[Dictionary] = []
var total := 0
var failed := 0
var capture_dir := ""

func _initialize() -> void:
	run.call_deferred()

func expect(pass_condition: bool, label: String) -> void:
	total += 1
	if not pass_condition:
		failed += 1
		printerr("FAIL: " + label)

func run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--capturas="):
			capture_dir = argument.trim_prefix("--capturas=")
	game = Main.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	session = game.session
	session.set_physics_process(false)
	actor = session.own_player()
	actor.set_process(false)
	session.combat_visual.connect(func(event: Dictionary) -> void: events.append(event))
	await physics_frame
	await body_and_slope()
	await attack_windows()
	await ultimates_and_conditions()
	game.queue_free()
	await process_frame
	print("Movimento, combate e supremas · %d/%d verificações" % [total - failed, total])
	quit(int(failed > 0))

func select_class(id: String) -> void:
	session.advanced.forget(actor)
	actor.progression.select_class(id)
	actor.set_class_appearance(id)
	actor.reset_vitals()
	actor.attack_cooldown = 0.0
	actor.dash_left = 0.0
	actor.actions.stop()
	actor.pose_weight = 0.0

func body_and_slope() -> void:
	var stances := {}
	for id: String in Classes.selectable_classes:
		select_class(id)
		actor._apply_visual_pose(0.0)
		var data := actor.skeleton.get_bone_pose_rotation(actor.skeleton.spine)
		stances[data] = true
		expect(actor.skeleton.visual_slots.torso.has_node(Body.NAME) and is_instance_valid(actor._pendulum), "traje e acessório de " + id)
		if Weapons.COSTUMES.has(id):
			expect(actor.skeleton.visual_slots.thigh_left.has_node(Body.NAME) and
				actor.skeleton.visual_slots.shoulder_right.has_node(Body.NAME), "segmentos individuais de " + id)
	expect(stances.size() == 10 and Presence.HABITS.size() == 10, "dez repousos diferentes por classe")
	select_class("druid")
	var origin := Vector3(3300, 0, 20)
	var slope := Geo.obstacle(game, origin - Vector3.UP * .45, Vector3(4, .90, 4))
	slope.rotation.z = .29
	Geo.obstacle(game, origin + Vector3(7, 1.7, 0), Vector3(3.1, 1.0, 4))
	Geo.obstacle(game, origin + Vector3(7, -1.0, 0), Vector3(15, 1.0, 4))
	actor.position = origin + Vector3.UP * .37
	actor.velocity = Vector3.ZERO
	actor.heading = Vector3.FORWARD
	for frame in 32:
		await physics_frame
		actor.simulate(Vector2.ZERO, 1.0 / 60.0)
		actor._process(1.0 / 60.0)
	expect(actor.is_on_floor() and absf(actor._ground_heights.x - actor._ground_heights.y) > .06 and absf(actor._off_balance) > .12,
		"apoios reais em alturas diferentes acionam contrapeso")
	actor.position = origin + Vector3(7, 2.28, 0)
	actor.velocity = Vector3.ZERO
	actor.heading = Vector3.FORWARD
	for frame in 22:
		await physics_frame
		actor.simulate(Vector2.ZERO, 1.0 / 60.0)
		actor._process(1.0 / 60.0)
	actor.guarding = true
	var from := actor.position
	var old_charm := actor._pendulum.rotation
	for frame in 22:
		await physics_frame
		actor.simulate(Vector2.DOWN, 1.0 / 60.0)
		actor._process(1.0 / 60.0)
	expect(actor.heading == Vector3.FORWARD and actor.position.z > from.z + .42 and actor._gait_direction.z < -.72,
		"recuo sustentado preserva a frente e inverte a passada")
	expect(actor._pendulum.rotation.distance_to(old_charm) > .04, "acessório reage à marcha")
	actor.guarding = false
	var air := false
	for frame in 92:
		await physics_frame
		actor.simulate(Vector2.RIGHT, 1.0 / 60.0)
		if actor.airborne_strike_available():
			air = true
			break
	expect(air and not actor.is_on_floor(), "descida física a partir de uma borda habilita golpe aéreo")
	actor.experience = 200
	actor.bag.give("weapon_sword")
	actor.bag.equip("weapon_sword")
	events.clear()
	if air:
		expect(session.advanced.basic(actor, 1) and events[0].pose == "golpe_aereo", "autoridade escolhe golpe aéreo durante a queda")
	for frame in 40:
		await physics_frame
		actor.simulate(Vector2.ZERO, 1.0 / 60.0)
	expect(actor.is_on_floor() and not actor.airborne_strike_available(), "pouso encerra a janela aérea")
	slope.queue_free()

func combat_position(distance := 1.36) -> void:
	actor.position = session.dummy.position + Vector3(0, .05, -distance)
	actor.heading = Vector3.BACK
	actor.velocity = Vector3.ZERO
	session.dummy.assign_health(session.dummy.MAX_HEALTH)

func attack_windows() -> void:
	select_class("guardian")
	combat_position()
	actor.bag.give("weapon_sunblade")
	expect(actor.bag.equip("weapon_sunblade") and actor.equipped_weapon() == "sunblade", "espada lendária equipada pelo inventário")
	actor.apply_weapon_style(actor.equipped_weapon())
	await physics_frame
	var full := session.dummy.health
	var runtime := session.advanced
	events.clear()
	expect(runtime.basic(actor, 1) and session.dummy.health == full and not runtime.can_dash(actor),
		"dano e esquiva bloqueados na preparação")
	runtime.tick(session.players, .12)
	expect(session.dummy.health == full and not runtime.basic(actor, 1), "ausência de dano antecipado e de ataque duplicado")
	runtime.tick(session.players, .28)
	var hit_health := session.dummy.health
	expect(hit_health < full and not runtime.can_dash(actor), "contato resolve antes da recuperação liberada")
	runtime.tick(session.players, .32)
	expect(session.dummy.health == hit_health and runtime.can_dash(actor), "janela de cancelamento abre sem reaplicar dano")
	runtime.on_dash_started(actor, 1)
	expect(actor.attack_cooldown > 0.0 and not runtime.basic(actor, 1), "esquiva não devolve recarga")
	actor.attack_cooldown = 0.0
	combat_position()
	expect(runtime.basic(actor, 1), "segundo ataque inicia para teste de interrupção")
	runtime.dungeon_receive_attack(actor, session.dummy, 29, false)
	runtime.tick(session.players, .36)
	expect(session.dummy.health == full and not runtime.can_dash(actor) and actor.attack_cooldown > 0,
		"golpe pesado cancela contato sem apagar recarga")
	runtime.tick(session.players, .48)
	expect(runtime.can_dash(actor), "recuperação após a interrupção termina")
	select_class("guardian")
	for step in range(1, 4):
		combat_position()
		actor.attack_cooldown = 0.0
		events.clear()
		expect(runtime.basic(actor, 1) and events[0].pose == ("finalizacao" if step == 3 else "golpe"),
			"arma de contato usa a pose do passo %d" % step)
		runtime.tick(session.players, .34)
		expect(session.dummy.health < full, "contato da sequência corpo a corpo %d" % step)
		runtime.tick(session.players, .42)
	select_class("explorer")
	combat_position(6.0)
	actor.bag.give("weapon_stellar_bow")
	expect(actor.bag.equip("weapon_stellar_bow"), "arco lendário equipado")
	actor.apply_weapon_style(actor.equipped_weapon())
	var velocities: Array[float] = []
	for step in range(1, 4):
		events.clear()
		actor.attack_cooldown = 0.0
		expect(runtime.basic(actor, 1), "ataque à distância encadeado %d" % step)
		expect(events[0].pose == "arco" and events[0].combo == step and not events[0].has("flight"), "pose de preparo do arco %d" % step)
		runtime.tick(session.players, .26)
		var launches := events.filter(func(event: Dictionary) -> bool: return event.kind == "launch")
		expect(launches.size() == 1 and launches[0].get("combo", 1) == step, "um projétil autoritativo no passo %d" % step)
		if launches.size() == 1:
			velocities.append(launches[0].speed)
		runtime.tick(session.players, .30)
	expect(velocities.size() == 3 and velocities[1] > velocities[0] and velocities[2] < velocities[0], "cadências de flecha distintas")

func ultimates_and_conditions() -> void:
	actor.bag.unequip("weapon")
	actor.apply_weapon_style("")
	if not capture_dir.is_empty():
		game.hud.hide()
		game.camera.set_process(false)
		game.camera.size = 5.3
	var signatures := {}
	for school: StringName in Spells.SCHOOLS:
		var preparation := Spells.pose(school, false)
		var contact := Spells.pose(school, true)
		signatures[contact.spine] = true
		expect(preparation != contact, "preparação difere da soltura em " + String(school))
	expect(signatures.size() == Spells.SCHOOLS.size(), "escolas têm encenação própria")
	for id: String in Classes.selectable_classes:
		select_class(id)
		combat_position()
		if not capture_dir.is_empty():
			for effect in game.get_children():
				if effect.name.begins_with("CombatEffect"):
					effect.queue_free()
			await process_frame
		var runtime := session.advanced
		var ability := actor.progression.active_ability(5)
		var resource := actor.mana if ability.resource == "mana" else actor.energy
		events.clear()
		expect(runtime.cast(actor, 1, 5), "suprema aceita para " + id)
		expect(events.any(func(event: Dictionary) -> bool: return event.kind == "preparo_supremo" and event.ultimate == id)
			and not events.any(func(event: Dictionary) -> bool: return event.kind == "suprema"), "aviso antecede a soltura de " + id)
		var remaining := actor.mana if ability.resource == "mana" else actor.energy
		expect(remaining < resource and runtime.cooldown_left(actor, ability.id) > 0, "custo e recarga de " + id)
		runtime.tick(session.players, float(Spells.ULTIMATES[id][3]) + .03)
		var accepted := events.filter(func(event: Dictionary) -> bool: return event.kind == "suprema" and event.ultimate == id)
		var form := actor.get_node_or_null("FormaSuprema")
		expect(accepted.size() == 1 and form != null and form._shape == Spells.ULTIMATES[id][4], "forma temporária própria de " + id)
		if form != null and not capture_dir.is_empty() and id in ["guardian", "druid", "astral_weaver"]:
			actor.visuals.rotation.y = atan2(-actor.heading.x, -actor.heading.z)
			await create_timer(.14).timeout
			form.age = .24
			form._animate()
			actor._apply_visual_pose(0.0)
			game.camera.focus(actor.position, 1.0)
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			expect(not frame.is_empty() and frame.save_jpg(capture_dir.path_join("suprema-" + id + ".jpg"), .92) == OK, "captura de " + id)
		if form != null:
			form._process(form.duration + .01)
			await process_frame
			expect(not actor.has_node("FormaSuprema"), "forma de " + id + " expira")
	var species = Beasts.definitions[0]
	var creature := Creature.new()
	var replica := Creature.new()
	game.add_child(creature)
	game.add_child(replica)
	creature.setup(species, Valley.SPAWN, 501, true)
	replica.setup(species, Valley.SPAWN, 501, true, true)
	for key: String in ["freeze", "burn", "slow"]:
		creature.apply_condition_view(key, 1.2)
	creature.update(.10, {}, {})
	replica.receive_frame(creature.snapshot())
	replica._process(.18)
	expect(creature._condition_visuals.size() == 3 and replica._condition_visuals.size() == 3,
		"as três reações prolongadas coexistem e aparecem na réplica")
	expect(is_equal_approx(replica._rig.animation.speed_scale, .12), "congelamento altera cadência da pose")
	creature.update(1.4, {}, {})
	replica.receive_frame(creature.snapshot())
	replica._process(.04)
	expect(replica._condition_visuals.is_empty() and replica._rig.animation.speed_scale == 1.0,
		"expiração restaura a pose da criatura e a da réplica")
