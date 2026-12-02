extends Node3D

signal own_player_changed(body: CharacterBody3D)
signal status_changed(text: String)
signal player_count_changed(count: int)
signal attack_fx(peer_id: int, hit: bool)
signal irrigation_progress(stage: int, flow: Vector2i, completed: bool, feedback: String)
signal archive_opened
signal quest_changed(stage: int)
signal combat_pose(peer_id: int, action: StringName)
signal phrase_received(alias: String, line: String)

const Explorer = preload("res://characters/explorer.gd")
const Sentinel = preload("res://combat/stone_sentinel.gd")
const Quest = preload("res://quests/valley_quest.gd")
const Profiles = preload("res://characters/profiles.gd")
const PHRASES: Array[String] = ["Olá!", "Vamos à comporta.", "Boa partida!", "Preciso de ajuda no pátio."]
const Dummy = preload("res://combat/training_dummy.gd")
const Valley = preload("res://world/awakening_valley.gd")
const Irrigation = preload("res://education/irrigation.gd")
const DEFAULT_PORT: int = 7450
const LIMIT: int = 8
const INPUT_TIMEOUT_MS: int = 300
const VALVE_STEP_MS: int = 50
const DIRECTION_MIN_DOT: float = 0.40
const ATTACK_RANGE: float = 2.05

enum Mode { SOLO, SERVER, CLIENT }

var mode: Mode = Mode.SOLO
var players: Dictionary[int, Explorer] = {}
var inputs: Dictionary[int, Vector2] = {}
var input_times: Dictionary[int, int] = {}
var dummy: Dummy
var sentinel: Sentinel
var profile: Dictionary = {"alias": Profiles.FALLBACK, "kit": 0}
var registered: Dictionary[int, bool] = {}
var phrase_at: Dictionary[int, int] = {}
var guards: Dictionary[int, bool] = {}
var running: Dictionary[int, bool] = {}
var outgoing_guard: bool = false
var outgoing_run: bool = false
var lessons: Dictionary[int, Irrigation] = {}
var valve_action_times: Dictionary[int, int] = {}
var archive_open: bool = false
var draw: bool = true
var connected: bool = false
var outgoing_direction := Vector2.ZERO
var to_send: float = 0.0
var to_snapshot: float = 0.0

func start(requested_mode: Mode, port: int, render_models: bool) -> Error:
	mode = requested_mode
	draw = render_models and mode != Mode.SERVER
	dummy = Dummy.new()
	dummy.position = Valley.DUMMY
	add_child(dummy)
	dummy.setup(draw)
	sentinel = Sentinel.new()
	sentinel.position = Valley.SENTINEL
	add_child(sentinel)
	sentinel.build(draw)
	match mode:
		Mode.SOLO:
			spawn(1, spawn_position(0))
			status_changed.emit("EXPLORAÇÃO LOCAL")
			return OK
		Mode.SERVER:
			return start_server(port)
		Mode.CLIENT:
			return start_client(port)
	return ERR_INVALID_PARAMETER

func start_server(port: int) -> Error:
	var peer := ENetMultiplayerPeer.new()
	peer.set_bind_ip("127.0.0.1")
	var result := peer.create_server(port, LIMIT)
	if result != OK:
		return result
	multiplayer.peer_connected.connect(joined)
	multiplayer.peer_disconnected.connect(left)
	multiplayer.multiplayer_peer = peer
	print("Nexoria: servidor ENet ouvindo em 127.0.0.1:%d" % port)
	return OK

func start_client(port: int) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var result := peer.create_client("127.0.0.1", port)
	if result != OK:
		return result
	multiplayer.connected_to_server.connect(on_connected)
	multiplayer.connection_failed.connect(on_connection_failed)
	multiplayer.server_disconnected.connect(on_connection_lost)
	multiplayer.multiplayer_peer = peer
	status_changed.emit("CONECTANDO À SESSÃO LOCAL…")
	return OK

func on_connected() -> void:
	connected = true
	status_changed.emit("SESSÃO MULTIPLAYER LOCAL")
	register_explorer.rpc_id(1, String(profile.alias), int(profile.kit))

func on_connection_failed() -> void:
	disconnected("O SERVIDOR LOCAL NÃO RESPONDEU")

func on_connection_lost() -> void:
	disconnected("CONEXÃO COM O SERVIDOR ENCERRADA")

func disconnected(message: String) -> void:
	connected = false
	multiplayer.multiplayer_peer = null
	for peer_id: int in players.keys():
		despawn(peer_id)
	status_changed.emit(message)
	own_player_changed.emit(null)
	player_count_changed.emit(0)

func joined(id: int) -> void:
	spawn(id, spawn_position(players.size()))
	lessons[id] = Irrigation.new()
	add_child(lessons[id])
	print("Nexoria: cliente %d conectado" % id)

func left(id: int) -> void:
	despawn(id)
	print("Nexoria: cliente %d desconectado" % id)

func spawn_position(index: int) -> Vector3:
	return Valley.SPAWN + Vector3(0.85 * (index % 3), 0, 1.0 * floori(index / 3.0))

func spawn(id: int, at: Vector3) -> Explorer:
	var own := mode == Mode.SOLO or (mode == Mode.CLIENT and id == multiplayer.get_unique_id())
	var actor := Explorer.new()
	actor.name = "Explorer_%d" % id
	actor.position = at
	actor.replica_position = at
	actor.heading = Vector3(0.58, 0, 0.81).normalized()
	actor.replica_heading = actor.heading
	if own:
		actor.alias = profile.alias
		actor.kit = profile.kit
	elif mode == Mode.SERVER:
		actor.alias = "Explorador %s" % str(id).right(4)
	actor.setup(draw)
	if mode == Mode.CLIENT:
		actor.collision_layer = 0
		actor.collision_mask = 0
	add_child(actor)
	players[id] = actor
	actor.set_tag(actor.alias, own)
	if own:
		own_player_changed.emit(actor)
	player_count_changed.emit(players.size())
	return actor

func despawn(id: int) -> void:
	var actor: Explorer = players.get(id)
	if actor == null:
		return
	players.erase(id)
	inputs.erase(id)
	guards.erase(id)
	running.erase(id)
	registered.erase(id)
	phrase_at.erase(id)
	input_times.erase(id)
	valve_action_times.erase(id)
	if lessons.has(id):
		lessons[id].queue_free()
		lessons.erase(id)
	actor.queue_free()
	player_count_changed.emit(players.size())

func own_player() -> Explorer:
	if mode == Mode.SOLO:
		return players.get(1)
	if connected:
		return players.get(multiplayer.get_unique_id())
	return null

func move_local(direction: Vector2, guard: bool = false, run: bool = false) -> void:
	if mode == Mode.SOLO:
		set_input(1, direction, guard, run)
	else:
		outgoing_direction = direction
		outgoing_guard = guard
		outgoing_run = run

func set_input(id: int, direction: Vector2, guard: bool = false, run: bool = false) -> void:
	if players.has(id) and direction.is_finite():
		inputs[id] = direction.limit_length()
		guards[id] = guard
		running[id] = run
		input_times[id] = Time.get_ticks_msec()

func request_attack() -> void:
	if mode == Mode.SOLO:
		attack(1)
	elif connected:
		receive_action.rpc_id(1, 0)

func request_dash() -> void:
	if mode == Mode.SOLO:
		dash(1)
	elif connected:
		receive_action.rpc_id(1, 1)

func dash(id: int) -> void:
	var actor: Explorer = players.get(id)
	if actor != null and actor.health > 0 and actor.dash():
		broadcast_pose(id, &"esquiva")

func request_magic() -> void:
	if mode == Mode.SOLO:
		cast_seal(1)
	elif connected:
		receive_action.rpc_id(1, 2)

func cast_seal(id: int) -> void:
	var actor: Explorer = players.get(id)
	if actor == null or actor.health <= 0 or actor.mana < 20.0 or actor.magic_cooldown > 0.0:
		return
	actor.mana -= 20.0
	actor.magic_cooldown = 2.8
	if actor.position.distance_to(sentinel.position) <= 3.0:
		sentinel.hurt(32)
	if dummy.health > 0 and actor.position.distance_to(dummy.position) <= 3.0:
		dummy.hit(32)
	broadcast_pose(id, &"selo")

func broadcast_pose(id: int, action: StringName) -> void:
	present_pose(id, action)
	if mode == Mode.SERVER:
		present_pose.rpc(id, action)

@rpc("authority", "call_remote", "reliable", 2)
func present_pose(id: int, action: StringName) -> void:
	if players.has(id):
		players[id].play_pose(action)
		combat_pose.emit(id, action)

func quest_action(action: int, repaired: bool = false) -> int:
	var actor := own_player()
	if actor == null:
		return Quest.OFFERED
	if mode == Mode.SOLO:
		return apply_quest(actor, action, repaired)
	if connected:
		receive_quest.rpc_id(1, action)
	return actor.quest_stage

func apply_quest(actor: Explorer, action: int, repaired: bool) -> int:
	if actor.position.distance_to(Valley.GUIDE) > Valley.INTERACTION_DISTANCE:
		return actor.quest_stage
	var stage := Quest.command(actor.quest_stage, action, repaired)
	if stage != actor.quest_stage:
		actor.quest_stage = stage
		if stage == Quest.DONE:
			actor.experience += Quest.EXPERIENCE
		if mode == Mode.SOLO:
			quest_changed.emit(stage)
	return stage

func inform_repair(actor: Explorer) -> void:
	if actor.quest_stage == Quest.ACCEPTED:
		actor.quest_stage = Quest.RETURN
		if mode == Mode.SOLO:
			quest_changed.emit(Quest.RETURN)

@rpc("any_peer", "call_remote", "reliable", 2)
func receive_quest(action: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.SERVER and players.has(id):
		apply_quest(players[id], action, lessons[id].completed)

@rpc("any_peer", "call_remote", "reliable", 2)
func register_explorer(alias: String, kit: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != Mode.SERVER or not players.has(id) or registered.has(id):
		return
	registered[id] = true
	if Profiles.valid_name(alias) and Profiles.valid_kit(kit):
		players[id].alias = alias
		players[id].imprint(kit)

func equip(kit: int) -> void:
	var actor := own_player()
	if actor == null:
		return
	if mode == Mode.SOLO:
		actor.imprint(kit)
	elif connected:
		receive_equip.rpc_id(1, kit)

@rpc("any_peer", "call_remote", "reliable", 2)
func receive_equip(kit: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.SERVER and players.has(id):
		players[id].imprint(kit)

func learn_trail() -> void:
	if mode == Mode.SOLO:
		apply_talent(1)
	elif connected:
		receive_talent.rpc_id(1)

func apply_talent(id: int) -> void:
	if players.has(id) and players[id].quest_stage == Quest.DONE:
		players[id].trail_step = true

@rpc("any_peer", "call_remote", "reliable", 2)
func receive_talent() -> void:
	if mode == Mode.SERVER:
		apply_talent(multiplayer.get_remote_sender_id())

func quick_phrase(index: int) -> void:
	if connected:
		receive_phrase.rpc_id(1, index)

@rpc("any_peer", "call_remote", "reliable", 2)
func receive_phrase(index: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	var now := Time.get_ticks_msec()
	if mode != Mode.SERVER or not players.has(id) or index < 0 or index >= PHRASES.size():
		return
	if now - phrase_at.get(id, -1800) < 1800:
		return
	phrase_at[id] = now
	show_phrase.rpc(players[id].alias, index)

@rpc("authority", "call_remote", "reliable", 2)
func show_phrase(alias: String, index: int) -> void:
	if mode == Mode.CLIENT:
		phrase_received.emit(alias, PHRASES[index])

func request_valve(channel: int, step: int) -> void:
	if mode == Mode.CLIENT and connected:
		receive_valve.rpc_id(1, channel, step)

func open_archive() -> void:
	if not archive_open:
		archive_open = true
		archive_opened.emit()

@rpc("any_peer", "call_remote", "reliable", 2)
func receive_valve(channel: int, step: int) -> void:
	if mode != Mode.SERVER:
		return
	var id := multiplayer.get_remote_sender_id()
	var actor: Explorer = players.get(id)
	if actor == null or actor.global_position.distance_to(Valley.VALVE) > Valley.INTERACTION_DISTANCE:
		return
	var is_test := channel == -1 and step == 0
	if not is_test and (channel < 0 or channel > 1 or absi(step) != 1):
		return
	var now := Time.get_ticks_msec()
	if now - valve_action_times.get(id, -VALVE_STEP_MS) < VALVE_STEP_MS:
		return
	valve_action_times[id] = now
	var lesson: Irrigation = lessons[id]
	if is_test:
		lesson.try_flow()
	else:
		lesson.adjust(channel, step)
	if lesson.completed:
		inform_repair(actor)
		open_archive()
	apply_lesson.rpc_id(id, lesson.stage, lesson.flow, lesson.completed, lesson.feedback)

@rpc("authority", "call_remote", "reliable", 2)
func apply_lesson(stage: int, flow: Vector2i, completed: bool, feedback: String) -> void:
	if mode == Mode.CLIENT:
		irrigation_progress.emit(stage, flow, completed, feedback)

func attack(id: int) -> bool:
	var actor: Explorer = players.get(id)
	if actor == null or actor.health <= 0 or actor.attack_cooldown > 0:
		return false
	actor.attack_cooldown = Explorer.ATTACK_COOLDOWN
	var toward := dummy.position - actor.position
	toward.y = 0
	var hit := dummy.health > 0 and toward.length() <= ATTACK_RANGE and actor.heading.dot(toward.normalized()) >= DIRECTION_MIN_DOT
	if hit:
		dummy.hit(20)
	else:
		var toward_sentinel := sentinel.position - actor.position
		toward_sentinel.y = 0.0
		if toward_sentinel.length() <= ATTACK_RANGE and actor.heading.dot(toward_sentinel.normalized()) >= DIRECTION_MIN_DOT:
			hit = sentinel.hurt(20)
	show_attack(id, hit)
	if mode == Mode.SERVER:
		show_attack.rpc(id, hit)
	return hit

func _physics_process(delta: float) -> void:
	if dummy == null:
		return
	if mode == Mode.CLIENT:
		update_client(delta)
		return
	var now := Time.get_ticks_msec()
	for id: int in players:
		var direction: Vector2 = inputs.get(id, Vector2.ZERO)
		var has_input: bool = mode == Mode.SOLO or now - input_times.get(id, 0) <= INPUT_TIMEOUT_MS
		var actor := players[id]
		actor.guarding = has_input and guards.get(id, false)
		actor.sprinting = has_input and running.get(id, false)
		if actor.health == 0:
			actor.position = Valley.SPAWN
			actor.health = 100
			actor.guard_weight = 0.0
		actor.simulate(direction if has_input else Vector2.ZERO, delta)
	dummy.tick(delta)
	sentinel.tick(delta, players.values())
	if mode == Mode.SERVER and not players.is_empty():
		to_snapshot += delta
		if to_snapshot >= 0.065:
			to_snapshot = 0.0
			broadcast_snapshot()

func update_client(delta: float) -> void:
	if not connected:
		return
	to_send += delta
	if to_send >= 0.032:
		to_send = 0.0
		receive_direction.rpc_id(1, outgoing_direction, outgoing_guard, outgoing_run)
	var interpolation := 1.0 - exp(-18.0 * delta)
	for actor: Explorer in players.values():
		actor.position = actor.position.lerp(actor.replica_position, interpolation)
		actor.heading = actor.replica_heading
		actor.dash_cooldown = maxf(0, actor.dash_cooldown - delta)
		actor.attack_cooldown = maxf(0, actor.attack_cooldown - delta)

func broadcast_snapshot() -> void:
	var snapshot: Dictionary = {}
	for id: int in players:
		var actor: Explorer = players[id]
		snapshot[id] = [actor.position, actor.heading, actor.motion, actor.dash_cooldown, actor.attack_cooldown,
			actor.alias, actor.kit, actor.quest_stage, actor.experience, actor.health,
			actor.mana, actor.energy, actor.magic_cooldown, actor.guarding, actor.trail_step]
	apply_snapshot.rpc(snapshot, dummy.health, archive_open, sentinel.health, sentinel.phase)

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func receive_direction(direction: Vector2, guard: bool, run: bool) -> void:
	if mode == Mode.SERVER:
		set_input(multiplayer.get_remote_sender_id(), direction, guard, run)

@rpc("any_peer", "call_remote", "reliable", 2)
func receive_action(action: int) -> void:
	if mode != Mode.SERVER:
		return
	var id := multiplayer.get_remote_sender_id()
	if not players.has(id):
		return
	match action:
		0: attack(id)
		1: dash(id)
		2: cast_seal(id)

@rpc("authority", "call_remote", "unreliable_ordered", 1)
func apply_snapshot(snapshot: Dictionary, dummy_health: int, shared_repair: bool, sentinel_hp: int, sentinel_phase: int) -> void:
	if mode != Mode.CLIENT:
		return
	for id: int in players.keys():
		if not snapshot.has(id):
			despawn(id)
	for id: int in snapshot:
		var state: Array = snapshot[id]
		var actor: Explorer = players.get(id)
		if actor == null:
			actor = spawn(id, state[0])
		actor.replica_position = state[0]
		actor.replica_heading = state[1]
		actor.motion = state[2]
		actor.dash_cooldown = state[3]
		actor.attack_cooldown = state[4]
		if actor.alias != state[5]:
			actor.alias = state[5]
			actor.set_tag(actor.alias, actor == own_player())
		actor.imprint(state[6])
		actor.experience = state[8]
		if actor.health > state[9]:
			actor.play_pose(&"dano")
		actor.health = state[9]
		actor.mana = state[10]
		actor.energy = state[11]
		actor.magic_cooldown = state[12]
		actor.guarding = state[13]
		actor.trail_step = state[14]
		if actor.quest_stage != state[7]:
			actor.quest_stage = state[7]
			if actor == own_player():
				quest_changed.emit(actor.quest_stage)
	dummy.assign_health(dummy_health)
	sentinel.synchronize(sentinel_hp, sentinel_phase)
	if shared_repair:
		open_archive()

@rpc("authority", "call_remote", "reliable", 2)
func show_attack(id: int, hit: bool) -> void:
	var actor: Explorer = players.get(id)
	if actor != null:
		actor.pose_attack()
		attack_fx.emit(id, hit)
