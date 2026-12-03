extends SceneTree

const Game = preload("res://client/main.tscn")
const Session = preload("res://networking/session.gd")
const Appearance = preload("res://characters/appearance.gd")
const StageCombat = preload("res://networking/stage_combat.gd")
const Explorer = preload("res://characters/explorer.gd")
const Expedition = preload("res://quests/expedition.gd")
const Bag = preload("res://items/bag.gd")

var count: int
var failures: int

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> bool:
	count += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + label)
	return ok

func wait_for(predicate: Callable, seconds: float = 8.0) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await process_frame
	return false

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--server" in args:
		var server := Game.instantiate()
		root.add_child(server)
		server.session.player_count_changed.connect(func(_players: int) -> void:
			_place_new_actors.call_deferred(server.session))
		return
	var lead := "--lead" in args
	var alias := "Vigia Âmbar" if lead else "Névoa da Crista"
	var class_id := "guardian" if lead else "arcanist"
	var other_id := "arcanist" if lead else "guardian"
	var style := 1 if lead else 2
	set_meta("nexoria_profile", {"alias": alias, "kit": 0, "credential": alias.sha256_text()})
	set_meta("nexoria_join", true)
	var game := Game.instantiate()
	root.add_child(game)
	var session: Session = game.session
	if not check(await wait_for(func() -> bool: return session.own_player() != null and session.hero_available()),
		"cliente negocia aparências com a autoridade"):
		await finish(session, alias)
		return
	var actor := session.own_player()
	if "--reconnect" in args:
		check(await wait_for(func() -> bool: return actor.model_family() == class_id and actor.appearance.size() == 11),
			"classe e aparência restauram após reinício do servidor")
		check(actor.appearance.size() == 11 and actor.appearance[1] == style, "cabelo mantém a opção selecionada")
		await finish(session, alias)
		return
	if not check(await wait_for(func() -> bool: return session.owner_combat_view.get("available", false) and session.players.size() == 2),
		"dois atores e comandos de combate convergem"):
		await finish(session, alias)
		return
	var own_id := session.multiplayer.get_unique_id()
	var seen: Dictionary = {}
	session.combat_visual.connect(func(event: Dictionary) -> void:
		if event.get("kind") == "actor_pose":
			var source: Explorer = session.players.get(event.peer)
			if source != null and source.actions.current_animation == StringName(event.pose):
				seen[[int(event.peer), String(event.pose)]] = source.actions.current_animation_position)
	session.request_advanced(StageCombat.CLASS_FIRST if lead else StageCombat.CLASS_FIRST + 2)
	session.request_appearance(1, style)
	check(await wait_for(func() -> bool: return actor.model_family() == class_id and actor.appearance.size() == 11),
		"autoridade aceita classe e cabelo")
	check(actor.appearance.size() == 11 and actor.appearance[1] == style, "aparência confirmada pelo servidor")
	check(await wait_for(func() -> bool: return _find_partner(session, own_id, other_id, 3 - style) > 0),
		"outro cliente recebe o corpo e a variante de cabelo")
	var partner_id := _find_partner(session, own_id, other_id, 3 - style)
	var partner: Explorer = session.players.get(partner_id)
	check(partner != null and partner.skeleton.visual_slots.right_hand.has_node("HeroPiece"), "arma GLB visível na réplica")
	# Both listeners are wired before either player uses the test target.
	await create_timer(.45).timeout
	session.request_attack()
	var pose := "golpe" if lead else "selo"
	var other_pose := "selo" if lead else "golpe"
	check(await wait_for(func() -> bool: return float(seen.get([own_id, pose], 0.0)) > 0.0),
		"pose local inicia no contato autorizado")
	check(await wait_for(func() -> bool: return float(seen.get([partner_id, other_pose], 0.0)) > 0.0),
		"pose de ataque da outra classe é executada na réplica")
	check(await wait_for(func() -> bool: return session.dummy.health < 60), "o mesmo combate altera o alvo")
	await inspect_charm(session, actor, partner, lead)
	session.request_hero_action(Appearance.GESTURE)
	check(await wait_for(func() -> bool: return actor.actions.current_animation == &"gesto"),
		"servidor devolve o gesto solicitado")
	check(await wait_for(func() -> bool: return partner != null and partner.actions.current_animation == &"gesto", 2.0),
		"gesto ocorre também no corpo remoto")
	await finish(session, alias)

func inspect_charm(session: Session, actor: Explorer, partner: Explorer, lead: bool) -> void:
	var wearer := actor if lead else partner
	if lead:
		check(await wait_for(func() -> bool: return actor.bag.count(Bag.CHARM) == 1), "o item está na bolsa do personagem")
		session.exp_action(Expedition.USE, Bag.CHARM)
	check(await wait_for(func() -> bool: return charm_visible(wearer)), "o amuleto equipado aparece no modelo")
	if lead:
		await create_timer(.45).timeout
		session.exp_action(Expedition.USE, Bag.CHARM)
	check(await wait_for(func() -> bool: return not charm_visible(wearer)), "guardar o amuleto remove a peça do modelo")

func charm_visible(actor: Explorer) -> bool:
	return actor != null and actor.skeleton.visual_slots.torso.has_node("TideCharm")

func _find_partner(session: Session, own_id: int, class_id: String, style: int) -> int:
	for id: int in session.players:
		var body := session.players[id]
		if id != own_id and body.model_family() == class_id and body.appearance.size() == 11 and body.appearance[1] == style:
			return id
	return 0

func _place_new_actors(session: Session) -> void:
	for actor in session.players.values():
		if actor.has_meta("placed_hero_test"):
			continue
		var offset := 1.50 if actor.alias == "Vigia Âmbar" else 3.6
		actor.position = session.dummy.position + Vector3(0, .07, offset)
		actor.heading = Vector3.FORWARD
		actor.set_meta("placed_hero_test", true)
		if actor.alias == "Vigia Âmbar":
			actor.bag.map_stage = 5
			actor.bag.cleared = true
			if actor.bag.count(Bag.CHARM) == 0:
				actor.bag.give(Bag.CHARM)
			session.send_owner_state(session.roster.peer_for(actor), actor)

func finish(session: Session, alias: String) -> void:
	await session.leave_server()
	print("Arte em rede (%s): %d/%d verificações" % [alias, count - failures, count])
	quit(int(failures > 0))
