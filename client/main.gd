extends Node3D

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

func _ready() -> void:
	var mode := Session.Mode.SOLO
	var port := Session.DEFAULT_PORT
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--server":
			mode = Session.Mode.SERVER
		elif argument == "--join":
			mode = Session.Mode.CLIENT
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
	var valve_open := hud.valve_panel.visible
	var direction := Vector2.ZERO
	if not valve_open:
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	session.move_local(CameraRig.map_direction(direction))
	hud.show_actor(actor.health, actor.dash_cooldown, actor.attack_cooldown)
	if actor.global_position.distance_to(Valley.VALVE) <= Valley.INTERACTION_DISTANCE:
		hud.prompt.text = "[ E ]  Ajustar comporta"
	elif session.archive_open and actor.global_position.z < -9.4 and absf(actor.global_position.x) < 2.0:
		hud.prompt.text = "Arquivo do Vale  ·  Irrigação restaurada"
	else:
		hud.prompt.text = ""

func _unhandled_input(event: InputEvent) -> void:
	if hud == null:
		return
	if hud.valve_panel.visible:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("interact"):
			close_valve()
		return
	if event.is_action_pressed("interact"):
		interact()
	elif event.is_action_pressed("dash"):
		session.request_dash()
	elif event.is_action_pressed("attack"):
		session.request_attack()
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
	if irrigation.completed and session.mode == Session.Mode.SOLO:
		session.open_archive()
	update_world_irrigation()
	hud.show_irrigation(irrigation)
	if irrigation.completed:
		hud.show_toast("IRRIGAÇÃO RESTAURADA  ·  PROPORCIONALIDADE DIRETA")

func update_world_irrigation() -> void:
	var flow := irrigation.flow if irrigation != null else Vector2i.ZERO
	world.update_irrigation(flow, session.archive_open)

func on_player_change(body: CharacterBody3D) -> void:
	if body == null:
		close_valve()

func close_valve() -> void:
	hud.set_valve_open(false)

func show_strike(id: int, hit: bool) -> void:
	var actor := session.own_player()
	if actor != null and session.players.get(id) == actor and hit:
		hud.show_toast("ACERTO  ·  20 DE DANO")
