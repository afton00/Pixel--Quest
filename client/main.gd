extends Node3D

const Quest = preload("res://quests/valley_quest.gd")
const Geo = preload("res://world/geometry.gd")
const Valley = preload("res://world/awakening_valley.gd")
const Session = preload("res://networking/session.gd")
const CameraRig = preload("res://client/follow_camera.gd")
const Irrigation = preload("res://education/irrigation.gd")
const HUD = preload("res://ui/hud.gd")

var world: Valley
var session: Session
var camera: CameraRig
var hud: HUD
var irrigation: Irrigation
var quest_stage: int = 0
var departing: bool = false
var save_dir_override: String = ""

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
	var dedicated := mode == Session.Mode.SERVER
	world = Valley.new()
	world.name = "Vale"
	add_child(world)
	world.build(not dedicated)

	session = Session.new()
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
	session.archive_opened.connect(update_world_irrigation)
	if not dedicated:
		configure_input()
		camera = CameraRig.new()
		add_child(camera)
		hud = HUD.new()
		add_child(hud)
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
		session.attack_fx.connect(show_strike)
		session.combat_pose.connect(show_pose_effect)
		session.quest_changed.connect(update_quest)
		session.vigil_changed.connect(world.show_vigil)
		session.saved_status.connect(hud.show_toast)
		session.phrase_received.connect(hud.add_phrase)
		hud.quest_requested.connect(advance_quest)
		hud.overlay_requested.connect(toggle_overlay)
		hud.equip_requested.connect(session.equip)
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
	bind_keys("talent", [KEY_T])
	bind_keys("chat", [KEY_C])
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

func _physics_process(_delta: float) -> void:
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
	hud.show_actor(actor, camera)
	hud.show_vigil(session.mode == Session.Mode.CLIENT, session.archive_open, actor.bells_completed,
		session.vigil_mask, session.vigil_progress)
	if actor.global_position.distance_to(Valley.GUIDE) <= Valley.INTERACTION_DISTANCE:
		hud.prompt.text = "[ E ]  Falar com Iara Vidal"
	elif actor.global_position.distance_to(Valley.VALVE) <= Valley.INTERACTION_DISTANCE:
		hud.prompt.text = "[ E ]  Ajustar comporta"
	elif session.archive_open and actor.global_position.z < -9.4 and absf(actor.global_position.x) < 2.0:
		hud.prompt.text = "Arquivo do Vale"
	else:
		hud.prompt.text = ""

func _unhandled_input(event: InputEvent) -> void:
	if hud == null:
		return
	for key: StringName in [&"journal", &"gear", &"talent", &"chat"]:
		if event.is_action_pressed(key):
			toggle_overlay(key)
			return
	if hud.shade.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
			hud.close_overlay()
		return
	if event.is_action_pressed("interact"):
		if not talk_to_guide():
			interact()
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

func close_valve() -> void:
	hud.set_valve_open(false)

func show_strike(id: int, hit: bool) -> void:
	var actor := session.own_player()
	if actor != null and session.players.get(id) == actor and hit:
		hud.show_toast("ACERTO  ·  20 DE DANO")

func talk_to_guide() -> bool:
	var actor := session.own_player()
	if actor == null or actor.global_position.distance_to(Valley.GUIDE) > Valley.INTERACTION_DISTANCE:
		return false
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
			multiplayer.multiplayer_peer.close()
			multiplayer.multiplayer_peer = null
		get_tree().set_meta("nexoria_returning", true)
		get_tree().change_scene_to_file("res://client/entry.tscn")
		return
	var panel: PanelContainer
	match key:
		&"journal": panel = hud.journal_panel
		&"gear": panel = hud.gear_panel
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
		else:
			session.quick_phrase(index)

func show_pose_effect(id: int, action: StringName) -> void:
	if action != &"selo" or DisplayServer.get_name() == "headless":
		return
	var actor: Node3D = session.players.get(id)
	if actor == null:
		return
	var effect := Node3D.new()
	effect.position = actor.position + Vector3(0, 0.12, 0)
	add_child(effect)
	var shape := TorusMesh.new()
	shape.inner_radius = 0.46
	shape.outer_radius = 0.50
	var ring := Geo.new().put(effect, Vector3.ZERO, shape, Color("#ba8bff"))
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var luminous := StandardMaterial3D.new()
	luminous.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	luminous.albedo_color = Color("#c9a0ff")
	ring.material_override = luminous
	var duration := create_tween()
	duration.tween_property(effect, "scale", Vector3(6, 1, 6), 0.38)
	duration.tween_callback(effect.queue_free)
