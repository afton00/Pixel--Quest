extends Node3D

const Regions = preload("res://world/regions/catalog.tres")
const RegionRuntime = preload("res://world/region_runtime.gd")
const Campaign = preload("res://world/cistern.gd")
const Expansion = preload("res://quests/expedition.gd")
const Quest = preload("res://quests/valley_quest.gd")
const Geo = preload("res://world/geometry.gd")
const Valley = preload("res://world/awakening_valley.gd")
const Session = preload("res://networking/session.gd")
const CameraRig = preload("res://client/follow_camera.gd")
const Irrigation = preload("res://education/irrigation.gd")
const PixelRender = preload("res://art/pixel_render.gd")
const AdvancedFX = preload("res://art/advanced_combat_fx.gd")
const StageCombat = preload("res://networking/stage_combat.gd")
const World = preload("res://world/exploration.gd")
const Appearance = preload("res://characters/appearance.gd")
const Weather = preload("res://world/regional_weather.gd")
const PixelFX = preload("res://art/combat_fx.gd")
const HUD = preload("res://ui/hud.gd")

var world: Valley
var campaign: Campaign
var session: Session
var camera: CameraRig
var hud: HUD
var pixel_render: PixelRender
var last_health: int = 100
var last_guard: bool = false
var irrigation: Irrigation
var quest_stage: int = 0
var departing: bool = false
var save_dir_override: String = ""
var regional_weather: Weather
var _forest_wind: float = -1.0

func _ready() -> void:
	var from_menu := get_tree().has_meta("nexoria_profile")
	var mode := Session.Mode.CLIENT if get_tree().get_meta("nexoria_join", false) else Session.Mode.SOLO
	var port := Session.DEFAULT_PORT
	var remote_url := ""
	var tls_certificate := ""
	var tls_key := ""
	var tls_ca := ""
	var bind_address := "127.0.0.1"
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--server" and not from_menu:
			mode = Session.Mode.SERVER
		elif argument == "--join" and not from_menu:
			mode = Session.Mode.CLIENT
		elif argument.begins_with("--save-dir="):
			save_dir_override = argument.trim_prefix("--save-dir=")
		elif argument.begins_with("--remote="):
			remote_url = argument.trim_prefix("--remote=")
		elif argument.begins_with("--tls-cert="):
			tls_certificate = argument.trim_prefix("--tls-cert=")
		elif argument.begins_with("--tls-key="):
			tls_key = argument.trim_prefix("--tls-key=")
		elif argument.begins_with("--tls-ca="):
			tls_ca = argument.trim_prefix("--tls-ca=")
		elif argument.begins_with("--bind="):
			bind_address = argument.trim_prefix("--bind=")
		elif argument.begins_with("--port="):
			var value := argument.get_slice("=", 1)
			if not value.is_valid_int() or value.to_int() < 1024 or value.to_int() > 65535:
				printerr("Porta inválida. Use --port=1024 a --port=65535.")
				get_tree().quit(2)
				return
			port = value.to_int()
	if get_tree().has_meta("nexoria_remote"):
		remote_url = get_tree().get_meta("nexoria_remote")
		get_tree().remove_meta("nexoria_remote")
	var dedicated := mode == Session.Mode.SERVER
	var region_runtime := RegionRuntime.new(Regions, self, not dedicated)
	if region_runtime.mount_initial() != OK:
		printerr("Nexoria: não foi possível preparar as regiões iniciais.")
		get_tree().quit(2)
		return
	world = region_runtime.get_scene("awakening_valley") as Valley
	campaign = region_runtime.get_scene("tide_cistern") as Campaign

	session = Session.new()
	session.region_runtime = region_runtime
	session.name = "Session"
	session.save_dir_override = save_dir_override
	session.remote_url = remote_url
	session.tls_certificate = tls_certificate
	session.tls_key = tls_key
	session.tls_ca = tls_ca
	session.bind_address = bind_address
	if get_tree().has_meta("nexoria_profile"):
		session.profile = get_tree().get_meta("nexoria_profile")
		get_tree().remove_meta("nexoria_profile")
	if get_tree().has_meta("nexoria_join"):
		get_tree().remove_meta("nexoria_join")
	add_child(session)
	session.expedition_changed.connect(campaign.show_encounter)
	session.archive_opened.connect(update_world_irrigation)
	if not dedicated:
		configure_input()
		regional_weather = Weather.new()
		regional_weather.configure(world.valley_light, world.key_light)
		add_child(regional_weather)
		camera = CameraRig.new()
		add_child(camera)
		pixel_render = PixelRender.new()
		pixel_render.name = "MundoPixel3D"
		add_child(pixel_render)
		hud = HUD.new()
		add_child(hud)
		hud.set_visual_settings(pixel_render.profile, pixel_render.dithering)
		hud.visual_requested.connect(pixel_render.store_profile)
		irrigation = Irrigation.new()
		irrigation.name = "Irrigacao"
		session.solo_lesson = irrigation
		add_child(irrigation)
		irrigation.changed.connect(update_irrigation)
		session.irrigation_progress.connect(irrigation.receive_state)
		hud.adjust_requested.connect(adjust_irrigation)
		hud.test_requested.connect(test_irrigation)
		hud.close_requested.connect(close_valve)
		session.status_changed.connect(hud.set_status)
		session.player_count_changed.connect(hud.set_player_count)
		session.own_player_changed.connect(camera.track)
		session.own_player_changed.connect(on_player_change)
		session.combat_view_changed.connect(hud.set_advanced_combat)
		session.combat_visual.connect(show_advanced_effect)
		hud.advanced_command.connect(session.request_advanced)
		session.attack_fx.connect(show_strike)
		session.combat_pose.connect(show_pose_effect)
		session.quest_changed.connect(update_quest)
		session.vigil_changed.connect(world.show_vigil)
		session.saved_status.connect(hud.show_toast)
		session.expedition_note.connect(hud.show_toast)
		session.exploration_feedback.connect(hud.show_exploration_feedback)
		hud.exp_requested.connect(session.exp_action)
		session.phrase_received.connect(hud.add_phrase)
		hud.quest_requested.connect(advance_quest)
		hud.overlay_requested.connect(toggle_overlay)
		hud.equip_requested.connect(session.equip)
		hud.appearance_requested.connect(session.request_appearance)
		session.appearance_changed.connect(hud.set_appearance)
		hud.phrase_requested.connect(chat)
		hud.talent_requested.connect(session.learn_trail)
	else:
		set_physics_process(false)
		set_process_unhandled_input(false)
	var result := session.start(mode, port, not dedicated)
	if result != OK:
		printerr("Nexoria: falha ao iniciar modo %s na porta %d (%s)" % [mode, port, error_string(result)])
		if dedicated:
			get_tree().quit(2)
		else:
			hud.set_status("FALHA AO ABRIR A CONEXÃO")

func configure_input() -> void:
	bind_keys("move_up", [KEY_W, KEY_UP])
	bind_keys("move_down", [KEY_S, KEY_DOWN])
	bind_keys("move_left", [KEY_A, KEY_LEFT])
	bind_keys("move_right", [KEY_D, KEY_RIGHT])
	bind_keys("interact", [KEY_E])
	bind_keys("dash", [KEY_SPACE])
	bind_keys("attack", [KEY_J])
	bind_keys("guard", [KEY_K])
	bind_keys("sprint", [KEY_SHIFT])
	bind_keys("magic", [KEY_F])
	bind_keys("journal", [KEY_L])
	bind_keys("gear", [KEY_I])
	bind_keys("visual", [KEY_V])
	bind_keys("bag", [KEY_B])
	bind_keys("talent", [KEY_T])
	bind_keys("chat", [KEY_C])
	bind_keys("combat_book", [KEY_P])
	bind_keys("charged_attack", [KEY_G])
	bind_keys("parry", [KEY_H])
	bind_keys("practice_projectile", [KEY_X])
	bind_keys("trail_mount", [KEY_M])
	bind_keys("character_appearance", [KEY_U])
	bind_keys("player_gesture", [KEY_Y])
	for index in range(6):
		bind_keys("class_skill_%d" % index, [KEY_1 + index])
	if InputMap.action_get_events("guard").size() == 1:
		var input := InputEventMouseButton.new()
		input.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("guard", input)
	bind_keys("zoom_in", [KEY_EQUAL, KEY_KP_ADD])
	bind_keys("zoom_out", [KEY_MINUS, KEY_KP_SUBTRACT])
	if InputMap.action_get_events("attack").size() == 1:
		var input := InputEventMouseButton.new()
		input.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("attack", input)

func bind_keys(action: StringName, keys: Array[int]) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key in keys:
		var input := InputEventKey.new()
		input.physical_keycode = key as Key
		InputMap.action_add_event(action, input)

func _physics_process(delta: float) -> void:
	if hud == null:
		return
	var actor := session.own_player()
	if actor == null:
		return
	var modal := hud.shade.visible
	var direction := Vector2.ZERO
	if not modal:
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	session.move_local(CameraRig.map_direction(direction),
		not modal and Input.is_action_pressed("guard"), not modal and Input.is_action_pressed("sprint"))
	if actor.health != last_health:
		var restored := actor.health > last_health
		PixelFX.emit_at(self, actor.position + Vector3.UP * .13, &"cura" if restored else &"terra", 1.9, .34)
		last_health = actor.health
	if actor.guarding and not last_guard:
		PixelFX.emit_at(self, actor.position + Vector3.UP * .16, &"escudo", 1.78, .36)
	last_guard = actor.guarding
	hud.show_actor(actor, camera)
	var region := Regions.region_at(actor.position)
	var in_forest := region.id == World.FOREST
	var in_cistern := Campaign.in_cistern(actor.position)
	hud.show_vigil(session.mode == Session.Mode.CLIENT and not in_cistern and not in_forest, session.archive_open, actor.bells_completed,
		session.vigil_mask, session.vigil_progress)
	var epoch := session.world_epoch()
	if in_forest:
		world.update_biome(false)
	update_regional_weather(region.id, actor.position, epoch, delta)
	world.update_biome(in_cistern)
	campaign.show_region(in_cistern)
	hud.show_campaign(actor, in_cistern, session.expedition.phase, session.expedition.mask, session.expedition.online, in_forest)
	hud.show_region_context(region.title, in_forest, Weather.sample(epoch) if in_forest else {})
	campaign.show_profile(actor.bag, session.archive_open and actor.bag.map_stage == 5)
	if actor.global_position.distance_to(Valley.GUIDE) <= Valley.INTERACTION_DISTANCE:
		hud.prompt.text = "[ E ]  Falar com Iara Vidal"
	elif actor.global_position.distance_to(Valley.VALVE) <= Valley.INTERACTION_DISTANCE:
		hud.prompt.text = "[ E ]  Ajustar comporta"
	else:
		hud.prompt.text = campaign_interaction(actor, false)

func _unhandled_input(event: InputEvent) -> void:
	if hud == null:
		return
	if event.is_action_pressed("combat_book"):
		hud.toggle_combat_book()
		return
	if event.is_action_pressed("character_appearance"):
		hud.toggle_appearance()
		return
	if event.is_action_released("charged_attack"):
		session.request_advanced(StageCombat.CHARGE_RELEASE)
		return
	for key: StringName in [&"journal", &"gear", &"bag", &"talent", &"chat", &"visual"]:
		if event.is_action_pressed(key):
			toggle_overlay(key)
			return
	if hud.shade.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
			hud.close_overlay()
		return
	for index in range(6):
		if event.is_action_pressed("class_skill_%d" % index):
			session.request_advanced(StageCombat.CAST_FIRST + index)
			return
	if event.is_action_pressed("charged_attack"):
		session.request_advanced(StageCombat.CHARGE_BEGIN)
	elif event.is_action_pressed("parry"):
		session.request_advanced(StageCombat.PARRY)
	elif event.is_action_pressed("practice_projectile"):
		session.request_advanced(StageCombat.PRACTICE)
	elif event.is_action_pressed("player_gesture"):
		session.request_hero_action(Appearance.GESTURE)
	elif event.is_action_pressed("trail_mount") and session.world_available():
		var actor := session.own_player()
		if actor == null:
			return
		if actor.bag.count(World.SADDLE) == 0:
			hud.show_toast("Obtenha a sela na Estação dos Rastros.")
		elif actor.mounted or World.in_mount_range(actor.position):
			session.exp_action(World.MOUNT, 0)
		else:
			hud.show_toast("Chame o Cedrilho no Caminho dos Marcos ou em uma trilha aberta da Floresta.")
	elif event.is_action_pressed("interact"):
		var actor := session.own_player()
		if actor != null and not talk_to_guide() and not interact():
			campaign_interaction(actor, true)
	elif event.is_action_pressed("dash"):
		session.request_dash()
	elif event.is_action_pressed("attack"):
		session.request_attack()
	elif event.is_action_pressed("magic"):
		session.request_magic()
	elif event.is_action_pressed("zoom_in"):
		camera.zoom(-1.4)
	elif event.is_action_pressed("zoom_out"):
		camera.zoom(1.4)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom(-1.4)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom(1.4)

func interact() -> bool:
	var actor := session.own_player()
	if actor == null or actor.global_position.distance_to(Valley.VALVE) > Valley.INTERACTION_DISTANCE:
		return false
	session.request_hero_action(Appearance.INSPECT)
	hud.show_irrigation(irrigation)
	hud.set_valve_open(true)
	return true

func adjust_irrigation(channel: int, quantity: int) -> void:
	if session.mode == Session.Mode.SOLO:
		irrigation.adjust(channel, quantity)
	else:
		session.request_valve(channel, quantity)

func test_irrigation() -> void:
	if session.mode == Session.Mode.SOLO:
		irrigation.try_flow()
	else:
		session.request_valve(-1, 0)

func update_irrigation() -> void:
	if session.mode == Session.Mode.SOLO:
		var current := session.own_player()
		if current != null:
			session.mark_progress(current)
	if irrigation.completed and session.mode == Session.Mode.SOLO:
		session.open_archive()
		var actor := session.own_player()
		if actor != null:
			session.inform_repair(actor)
	update_world_irrigation()
	hud.show_irrigation(irrigation)
	if irrigation.completed:
		hud.show_toast("IRRIGAÇÃO RESTAURADA  ·  PROPORCIONALIDADE DIRETA")

func update_world_irrigation() -> void:
	var flow := irrigation.flow if irrigation != null else Vector2i.ZERO
	world.update_irrigation(flow, session.archive_open)
	world.set_bells_visible(session.mode == Session.Mode.CLIENT and session.archive_open)

func on_player_change(body: CharacterBody3D) -> void:
	if body == null:
		hud.close_overlay()
		hud.prompt.text = ""
		hud.set_appearance(PackedInt32Array(), false)
		update_regional_weather("", Vector3.ZERO, session.world_epoch(), 0.0)
	else:
		hud.set_appearance(body.appearance, session.hero_available())

func update_regional_weather(region_id: String, focus: Vector3, epoch: float, delta: float) -> void:
	regional_weather.update_view(region_id, focus, epoch, delta)
	var forest := session.region_runtime.get_scene(World.FOREST)
	if region_id != World.FOREST or forest == null:
		_forest_wind = -1.0
	elif not is_equal_approx(_forest_wind, regional_weather.wind_strength) and forest.has_method("set_wind"):
		_forest_wind = regional_weather.wind_strength
		forest.call("set_wind", _forest_wind)

func close_valve() -> void:
	hud.set_valve_open(false)

func show_strike(id: int, hit: bool) -> void:
	var actor := session.own_player()
	var attacker: Node3D = session.players.get(id)
	if attacker != null:
		var facing := atan2(attacker.heading.x, attacker.heading.z)
		PixelFX.emit_at(self, attacker.position + attacker.heading * .68 + Vector3.UP * .17, &"espada", 2.45, .24, -facing - PI * .5)
		if hit:
			PixelFX.emit_at(self, attacker.position + attacker.heading * 1.25 + Vector3.UP * .19, &"explosao", 1.52, .30)
	if actor != null and attacker == actor and hit:
		hud.show_toast("ACERTO  ·  20 DE DANO")

func talk_to_guide() -> bool:
	var actor := session.own_player()
	if actor == null or actor.global_position.distance_to(Valley.GUIDE) > Valley.INTERACTION_DISTANCE:
		return false
	if not session.request_hero_action(Appearance.INSPECT):
		actor.play_pose(&"gesto")
	world.greet()
	hud.open_dialogue(quest_stage)
	return true

func advance_quest(action: int) -> void:
	session.quest_action(action, irrigation.completed)

func update_quest(stage: int) -> void:
	quest_stage = stage
	hud.show_quest(stage)
	if stage == Quest.DONE:
		hud.show_toast("MISSÃO CONCLUÍDA · +70 XP")
	elif stage == Quest.ACCEPTED:
		hud.show_toast("MISSÃO ACEITA · ÁGUA PARA O ARQUIVO")

func toggle_journal() -> void:
	toggle_overlay(&"journal")

func toggle_overlay(key: StringName) -> void:
	if key == &"menu":
		if departing:
			return
		departing = true
		if session.mode == Session.Mode.CLIENT and session.connected:
			await session.leave_server()
		get_tree().set_meta("nexoria_returning", true)
		get_tree().change_scene_to_file("res://client/entry.tscn")
		return
	var panel: PanelContainer
	match key:
		&"journal": panel = hud.journal_panel
		&"gear": panel = hud.gear_panel
		&"bag": panel = hud.bag_panel
		&"visual": panel = hud.visual_panel
		&"talent": panel = hud.talent_panel
		&"chat": panel = hud.chat_panel
	if panel != null:
		if panel.visible:
			hud.close_overlay()
		else:
			hud.open_overlay(panel)

func chat(index: int) -> void:
	var actor := session.own_player()
	if actor != null:
		if session.mode == Session.Mode.SOLO:
			hud.add_phrase(actor.alias, Session.PHRASES[index])
			session.request_hero_action(Appearance.GESTURE)
		else:
			session.quick_phrase(index)

func show_advanced_effect(event: Dictionary) -> void:
	if event.get("kind") == "actor_pose":
		return
	AdvancedFX.show(self, event)
	if session.hero_available():
		return
	var actor: CharacterBody3D = session.players.get(event.get("peer", 0))
	if actor == null:
		return
	match event.get("kind"):
		"swing", "riposte":
			actor.play_pose(&"golpe")
		"dash":
			actor.play_pose(&"esquiva")
		"launch":
			if event.get("mechanic") != "volley":
				actor.play_pose(&"selo")
		"buff", "summon":
			actor.play_pose(&"selo")

func show_pose_effect(id: int, action: StringName) -> void:
	var actor: Node3D = session.players.get(id)
	if actor == null:
		return
	var at := actor.position + Vector3.UP * .13
	if action == &"selo":
		PixelFX.emit_at(self, at, &"arcano", 5.9, .48)
		PixelFX.emit_at(self, at + Vector3.UP * .04, &"projetil", .86, .32, 0.0, actor.heading * 2.55)
	elif action == &"esquiva" or action == &"dash":
		PixelFX.emit_at(self, at, &"vento", 2.25, .34, 0.0, -actor.heading * .66)

func campaign_interaction(actor: CharacterBody3D, activate: bool) -> String:
	var at := actor.position
	if Campaign.close_to(at, Campaign.MIRO, 2.15):
		if activate:
			session.request_hero_action(Appearance.INSPECT)
			hud.open_cartographer(actor.bag.map_stage)
		return "[ E ] Falar com Miro"
	if Campaign.close_to(at, Campaign.AYLA, 1.85):
		if activate:
			session.request_hero_action(Appearance.INSPECT)
			hud.open_herbalist()
		return "[ E ] Falar com Ayla"
	if session.hero_available() and Campaign.close_to(at, Appearance.WORKBENCH, 1.55):
		if activate:
			session.request_hero_action(Appearance.CRAFT)
		return "[ E ] Preparar Tinta de Bruma · 1 folha"
	for point in range(Campaign.HERBS.size()):
		if (actor.bag.collected & (1 << point)) == 0 and Campaign.close_to(at, Campaign.HERBS[point]):
			return exp_prompt(activate, Expansion.PICK, point, "Colher Folha de Bruma")
	var mark: int = actor.bag.map_stage - 1
	if mark in range(Campaign.MARKS.size()) and Campaign.close_to(at, Campaign.MARKS[mark]):
		return exp_prompt(activate, Expansion.MARK, mark, "Registrar " + Campaign.TITLES[mark])
	var route := Regions.nearby_portal(at)
	if route != null:
		if Regions.can_travel(route.id, at, World.facts(actor, Expansion.travel_facts(actor, session.archive_open))):
			return exp_prompt(activate, Expansion.TRAVEL, route.travel_code, route.prompt)
		if not route.blocked_prompt.is_empty() and (route.id != "enter_cistern" or session.archive_open):
			return route.blocked_prompt
	if session.world_available():
		var point := World.nearby(actor)
		if point >= 0:
			return exp_prompt(activate, World.INTERACT, point, World.title(actor, point))
	if session.expedition.phase == 1:
		for index in range(2):
			if Campaign.close_to(at, Campaign.SWITCHES[index]):
				return exp_prompt(activate, Expansion.SWITCH, index, "Abrir válvula")
	if session.expedition.phase == 3 and not actor.bag.cleared and Campaign.close_to(at, Campaign.CHEST):
		return exp_prompt(activate, Expansion.CLAIM, 0, "Abrir o tesouro")
	return ""

func exp_prompt(activate: bool, action: int, target: int, label: String) -> String:
	if activate:
		session.exp_action(action, target)
	return "[ E ] " + label
