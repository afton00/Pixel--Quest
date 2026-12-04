extends SceneTree

const Main = preload("res://client/main.tscn")
const Session = preload("res://networking/session.gd")
const Work = preload("res://world/professions/catalog.gd")

var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func expect(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		printerr("FAIL: " + label)

func wait_for(predicate: Callable, seconds: float = 8.0) -> bool:
	var until := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() <= until:
		if predicate.call():
			return true
		await process_frame
	return false

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var server := "--server" in args
	var front := "--front" in args
	var restore := "--restored" in args
	var class_id := "sentinel" if front else "artificer"
	if not server:
		var alias := "Ari do Compasso" if front else "Nara da Oficina"
		set_meta("nexoria_profile", {"alias": alias, "kit": 0, "credential": alias.sha256_text()})
		set_meta("nexoria_join", true)
	var world := Main.instantiate()
	root.add_child(world)
	var session: Session = world.session
	if server:
		session.player_count_changed.connect(func(_count: int) -> void: _place.call_deferred(session, restore))
		return
	if not await wait_for(func() -> bool: return session.own_player() != null and session.owner_combat_view.get("available", false)):
		expect(false, "admissão")
		quit(1)
		return
	var actor := session.own_player()
	var remote_cut: Array[Dictionary] = []
	session.combat_visual.connect(func(event: Dictionary) -> void:
		if event.kind == "actor_pose" and event.get("variant") == &"cut" and session.players.get(event.get("peer")) != actor:
			remote_cut.append(event))
	if restore:
		expect(await wait_for(func() -> bool: return session.owner_combat_view.get("class") == class_id),
			"classe reaparece após reinício")
		expect(await wait_for(func() -> bool: return actor.equipped_weapon() == "sword" and actor.bag.count("work_ore") == 1),
			"arma e materiais persistem")
		expect(await wait_for(func() -> bool: return actor.exploration.has(Work.refinement_key("weapon_sword"))),
			"arma aperfeiçoada reaparece após reinício")
	else:
		expect(await wait_for(func() -> bool:
			return session.players.size() == 2 and actor.position.distance_squared_to(Work.STATION) < 4.0),
			"dois clientes na bancada real")
		session.request_advanced(128 if front else 125)
		expect(await wait_for(func() -> bool: return session.owner_combat_view.get("class") == class_id),
			"seleção nova aprovada pelo servidor")
		var partner := "artificer" if front else "sentinel"
		expect(await wait_for(func() -> bool:
			for other in session.players.values():
				if other != actor and other.visual_class == partner:
					return true
			return false), "classe e modelo do companheiro replicados")
		session.exp_action(Work.BEGIN, 0)
		expect(await wait_for(func() -> bool: return actor.actions.current_animation == &"oficio"),
			"pose de mineração recebida pelo cliente")
		expect(await wait_for(func() -> bool: return actor.bag.count("work_ore") == 1),
			"coleta entregue depois da produção")
		session.exp_action(Work.FORGE, 0)
		expect(await wait_for(func() -> bool: return actor.bag.count("weapon_sword") == 1),
			"receita validada na autoridade")
		expect(await wait_for(func() -> bool: return actor.exploration.get("recipe_weapon_sword", 0) == 1),
			"primeira forja registra a receita no cliente proprietário")
		session.exp_action(Work.REFINE_WEAPON, 0)
		expect(await wait_for(func() -> bool:
			return actor.exploration.has(Work.refinement_key("weapon_sword")) \
				and actor.bag.count("work_ironbark") == 0 and actor.bag.count("work_ingot") == 0),
			"cliente recebe o aperfeiçoamento e o débito decidido pelo servidor")
		session.exp_action(Work.EQUIP, 0)
		expect(await wait_for(func() -> bool: return actor.equipped_weapon() == "sword"),
			"espada equipada pelo estado proprietário")
		expect(await wait_for(func() -> bool:
			for other in session.players.values():
				if other != actor and other.weapon_family() == "sword":
					return true
			return false), "equipamento novo aparece no companheiro")
		session.request_advanced(0)
		expect(await wait_for(func() -> bool: return remote_cut.size() >= 2), "o outro cliente recebe preparação e contato da espada")
		expect(remote_cut.size() == 2 and is_equal_approx(float(remote_cut[0].phase), 0.0)
			and is_equal_approx(float(remote_cut[1].phase), .45) and remote_cut[0].has("tempo") and remote_cut[1].has("tempo"),
			"a ordem e as velocidades da janela são replicadas")
	await session.leave_server()
	print("Repertórios em rede (%s): %d/%d" % [class_id, checks - failures, checks])
	quit(int(failures > 0))

func _place(session: Session, restore: bool) -> void:
	var i := 0
	for actor in session.players.values():
		if not restore and actor.position.distance_squared_to(Work.STATION) > 6.0:
			actor.position = Work.STATION + Vector3(-.46 if i == 0 else .46,.06,1.14)
			actor.heading = Vector3.FORWARD
			if actor.bag.count("work_ingot") == 0:
				actor.bag.give("work_ingot", 3)
				actor.bag.give("work_wood")
				actor.bag.give("work_ironbark")
		i += 1
