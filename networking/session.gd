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
signal vigil_changed(mask: int, progress: float)
signal saved_status(message: String)
signal expedition_changed(phase: int, mask: int)
signal bag_changed
signal expedition_note(message: String)

const Expedition = preload("res://quests/expedition.gd")
const Coast = preload("res://world/cistern.gd")

const ProgressStore = preload("res://persistence/progress_store.gd")
const Vigil = preload("res://quests/bell_vigil.gd")
const SOLO_SAVE := ProgressStore.LOCAL_DIRECTORY
const SERVER_SAVE := "user://progresso_servidor"

const Explorer = preload("res://characters/explorer.gd")
const Sentinel = preload("res://combat/stone_sentinel.gd")
const Quest = preload("res://quests/valley_quest.gd")
const Profiles = preload("res://characters/profiles.gd")
const PHRASES: Array[String] = ["Olá!", "Vamos à comporta.", "Boa partida!", "Preciso de ajuda no pátio."]
const Dummy = preload("res://combat/training_dummy.gd")
const Valley = preload("res://world/awakening_valley.gd")
const Irrigation = preload("res://education/irrigation.gd")
const DEFAULT_PORT: int = 7450
const LIMIT: int = 12
const INPUT_TIMEOUT_MS: int = 300
const VALVE_STEP_MS: int = 50
const DIRECTION_MIN_DOT: float = 0.40
const ATTACK_RANGE: float = 2.05

enum Mode { SOLO, SERVER, CLIENT }

var mode: Mode = Mode.SOLO
var save_dir_override: String = ""
var remote_url: String = ""
var registration_scope: String = ""
var tls_certificate: String = ""
var tls_key: String = ""
var tls_ca: String = ""
var bind_address: String = "127.0.0.1"
var storage: ProgressStore
var solo_lesson: Irrigation
var slots: Dictionary[int, String] = {}
var dirty: Dictionary[int, bool] = {}
var next_save: float = 0.0
var vigil := Vigil.new()
var vigil_mask: int = 0
var vigil_progress: float = 0.0
var players: Dictionary[int, Explorer] = {}
var inputs: Dictionary[int, Vector2] = {}
var input_times: Dictionary[int, int] = {}
var dummy: Dummy
var sentinel: Sentinel
var expedition: Expedition
var queued_bag: Dictionary = {}
var profile: Dictionary = {"alias": Profiles.FALLBACK, "kit": 0}
var registered: Dictionary[int, bool] = {}
var aliases: Dictionary[int, String] = {}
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
	if mode != Mode.CLIENT:
		var folder := SOLO_SAVE if mode == Mode.SOLO else SERVER_SAVE
		storage = ProgressStore.new(save_dir_override if not save_dir_override.is_empty() else folder)
	draw = render_models and mode != Mode.SERVER
	dummy = Dummy.new()
	dummy.position = Valley.DUMMY
	add_child(dummy)
	dummy.setup(draw)
	sentinel = Sentinel.new()
	sentinel.position = Valley.SENTINEL
	sentinel.is_replica = mode == Mode.CLIENT
	add_child(sentinel)
	sentinel.build(draw)
	expedition = Expedition.new()
	expedition.online = mode != Mode.SOLO
	expedition.replica = mode == Mode.CLIENT
	add_child(expedition)
	expedition.setup(draw)
	expedition.changed.connect(expedition_changed.emit)
	expedition.journal.connect(expedition_message)
	match mode:
		Mode.SOLO:
			var actor := spawn(1, spawn_position(0))
			if solo_lesson != null:
				lessons[1] = solo_lesson
			attach_progress(1, String(profile.get("credential", "")), actor)
			if actor.quest_stage != Quest.OFFERED:
				quest_changed.emit(actor.quest_stage)
			status_changed.emit("EXPLORAÇÃO LOCAL")
			return OK
		Mode.SERVER:
			return start_server(port)
		Mode.CLIENT:
			return start_client(port)
	return ERR_INVALID_PARAMETER

func start_server(port: int) -> Error:
	var peer: MultiplayerPeer
	var result: Error
	if not tls_certificate.is_empty() or not tls_key.is_empty():
		if tls_certificate.is_empty() or tls_key.is_empty() or not bind_address.is_valid_ip_address():
			return ERR_INVALID_PARAMETER
		var certificate := X509Certificate.new()
		var secret := CryptoKey.new()
		if certificate.load(tls_certificate) != OK or secret.load(tls_key) != OK:
			return ERR_CANT_OPEN
		var websocket := WebSocketMultiplayerPeer.new()
		result = websocket.create_server(port, bind_address, TLSOptions.server(secret, certificate))
		peer = websocket
	else:
		if bind_address != "127.0.0.1":
			return ERR_INVALID_PARAMETER
		var enet := ENetMultiplayerPeer.new()
		enet.set_bind_ip(bind_address)
		result = enet.create_server(port, LIMIT)
		peer = enet
	if result != OK:
		return result
	var scene_multiplayer := multiplayer as SceneMultiplayer
	scene_multiplayer.server_relay = false
	multiplayer.peer_connected.connect(joined)
	multiplayer.peer_disconnected.connect(left)
	multiplayer.multiplayer_peer = peer
	print("Nexoria: servidor %s ouvindo em %s:%d" % ["WSS" if peer is WebSocketMultiplayerPeer else "ENet", bind_address, port])
	return OK

func start_client(port: int) -> Error:
	var peer: MultiplayerPeer
	var result: Error
	if remote_url.is_empty():
		registration_scope = "enet:127.0.0.1:%d" % port
		var enet := ENetMultiplayerPeer.new()
		result = enet.create_client("127.0.0.1", port)
		peer = enet
	else:
		if not remote_url.begins_with("wss://") or not Profiles.valid_credential(String(profile.get("credential", ""))):
			return ERR_INVALID_PARAMETER
		var ca: X509Certificate
		if not tls_ca.is_empty():
			ca = X509Certificate.new()
			if ca.load(tls_ca) != OK:
				return ERR_CANT_OPEN
		registration_scope = remote_url.trim_suffix("/")
		var websocket := WebSocketMultiplayerPeer.new()
		result = websocket.create_client(remote_url, TLSOptions.client(ca))
		peer = websocket
	if result != OK:
		return result
	multiplayer.connected_to_server.connect(on_connected)
	multiplayer.connection_failed.connect(on_connection_failed)
	multiplayer.server_disconnected.connect(on_connection_lost)
	multiplayer.multiplayer_peer = peer
	status_changed.emit("CONECTANDO À SESSÃO…")
	return OK

func on_connected() -> void:
	connected = true
	status_changed.emit("SESSÃO MULTIPLAYER LOCAL" if remote_url.is_empty() else "SESSÃO PRIVADA TLS")
	var credential := String(profile.get("credential", ""))
	var scoped_key := ""
	if Profiles.valid_credential(credential):
		scoped_key = Crypto.new().hmac_digest(HashingContext.HASH_SHA256, credential.hex_decode(),
			("nexoria-sessao:" + registration_scope).to_utf8_buffer()).hex_encode()
	register_explorer.rpc_id(1, String(profile.alias), int(profile.kit), scoped_key)

func on_connection_failed() -> void:
	disconnected("NÃO FOI POSSÍVEL CONECTAR AO SERVIDOR")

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
	if players.size() >= LIMIT:
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	spawn(id, spawn_position(players.size()))
	lessons[id] = Irrigation.new()
	add_child(lessons[id])
	print("Nexoria: cliente %d conectado" % id)
	await get_tree().create_timer(8.0).timeout
	if players.has(id) and not registered.has(id):
		multiplayer.multiplayer_peer.disconnect_peer(id)

func left(id: int) -> void:
	flush_character(id)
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
	slots.erase(id)
	dirty.erase(id)
	inputs.erase(id)
	guards.erase(id)
	running.erase(id)
	registered.erase(id)
	aliases.erase(id)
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
	if Coast.in_cistern(actor.position):
		expedition.hit(id, actor, 3.0, 32, false)
	else:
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
		mark_progress(actor)
		if mode == Mode.SOLO:
			quest_changed.emit(stage)
	return stage

func inform_repair(actor: Explorer) -> void:
	if actor.quest_stage == Quest.ACCEPTED:
		actor.quest_stage = Quest.RETURN
		mark_progress(actor)
		if mode == Mode.SOLO:
			quest_changed.emit(Quest.RETURN)

@rpc("any_peer", "call_remote", "reliable", 2)
func receive_quest(action: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.SERVER and registered.has(id):
		apply_quest(players[id], action, lessons[id].completed)

@rpc("any_peer", "call_remote", "reliable", 2)
func register_explorer(alias: String, kit: int, credential: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != Mode.SERVER or not players.has(id) or registered.has(id):
		return
	var requires_key := multiplayer.multiplayer_peer is WebSocketMultiplayerPeer
	var valid_key := Profiles.valid_credential(credential)
	if not Profiles.valid_name(alias) or not Profiles.valid_kit(kit) or ((requires_key or not credential.is_empty()) and not valid_key):
		reject_profile(id, "O perfil não pôde ser validado.")
		return
	if not credential.is_empty() and slots.values().has(credential.sha256_text()):
		reject_profile(id, "Este personagem já está conectado.")
		return
	registered[id] = true
	var actor := players[id]
	actor.alias = alias
	actor.imprint(kit)
	attach_progress(id, credential, actor)
	for known: int in registered:
		receive_alias.rpc_id(id, known, players[known].alias)
		if known != id:
			receive_alias.rpc_id(known, id, actor.alias)
	send_lesson(id)
	apply_bag.rpc_id(id, actor.bag.encode())

func reject_profile(id: int, message: String) -> void:
	profile_rejected.rpc_id(id, message)
	await get_tree().create_timer(0.3).timeout
	if mode == Mode.SERVER and multiplayer.multiplayer_peer != null and players.has(id):
		multiplayer.multiplayer_peer.disconnect_peer(id)

@rpc("authority", "call_remote", "reliable", 2)
func profile_rejected(message: String) -> void:
	if mode == Mode.CLIENT:
		multiplayer.multiplayer_peer.close()
		disconnected(message)

func attach_progress(id: int, credential: String, actor: Explorer) -> void:
	if not Profiles.valid_credential(credential):
		return
	var slot := credential.sha256_text()
	slots[id] = slot
	var data := storage.load_progress(slot)
	if data.is_empty():
		return
	actor.imprint(data.kit)
	actor.quest_stage = data.quest
	actor.trail_step = data.talent
	actor.bells_completed = data.bells
	var expansion: Variant = data.get("expansion", {})
	if expansion is Dictionary:
		actor.bag.restore(expansion)
	actor.experience = actor.bag.xp() + (Quest.EXPERIENCE if actor.quest_stage == Quest.DONE else 0) + (Vigil.EXPERIENCE if actor.bells_completed else 0)
	if lessons.has(id):
		var lesson := lessons[id]
		lesson.receive_state(data.irrigation_stage, data.flow, data.repaired,
			"Calibração restaurada." if data.repaired else "")
		if lesson.completed or actor.bells_completed:
			open_archive()

func mark_progress(actor: Explorer) -> void:
	for id: int in players:
		if players[id] == actor:
			if slots.has(id):
				dirty[id] = true
			return

func flush_character(id: int) -> void:
	if storage == null or not dirty.has(id) or not slots.has(id) or not lessons.has(id):
		return
	var actor := players[id]
	var state := lessons[id]
	var data := {"kit": actor.kit, "quest": actor.quest_stage, "talent": actor.trail_step,
		"bells": actor.bells_completed, "expansion": actor.bag.encode(), "irrigation_stage": state.stage, "flow": state.flow, "repaired": state.completed}
	if storage.save_progress(slots[id], data) == OK:
		dirty.erase(id)
	else:
		saved_status.emit("Não foi possível salvar o progresso.")

func flush_progress() -> void:
	for id: int in dirty.keys():
		flush_character(id)

func send_lesson(id: int) -> void:
	var lesson := lessons[id]
	apply_lesson.rpc_id(id, lesson.stage, lesson.flow, lesson.completed, lesson.feedback)

func _exit_tree() -> void:
	flush_progress()

func equip(kit: int) -> void:
	var actor := own_player()
	if actor == null:
		return
	if mode == Mode.SOLO:
		change_kit(actor, kit)
	elif connected:
		receive_equip.rpc_id(1, kit)

@rpc("any_peer", "call_remote", "reliable", 2)
func receive_equip(kit: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.SERVER and registered.has(id):
		change_kit(players[id], kit)

func change_kit(actor: Explorer, kit: int) -> void:
	if actor.kit != kit and actor.imprint(kit):
		mark_progress(actor)

func learn_trail() -> void:
	if mode == Mode.SOLO:
		apply_talent(1)
	elif connected:
		receive_talent.rpc_id(1)

func apply_talent(id: int) -> void:
	if players.has(id) and players[id].quest_stage == Quest.DONE and not players[id].trail_step:
		players[id].trail_step = true
		mark_progress(players[id])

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
	if mode != Mode.SERVER or not registered.has(id) or index < 0 or index >= PHRASES.size():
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
	if not registered.has(id) or actor == null or actor.global_position.distance_to(Valley.VALVE) > Valley.INTERACTION_DISTANCE:
		return
	var is_test := channel == -1 and step == 0
	if not is_test and (channel < 0 or channel > 1 or absi(step) != 1):
		return
	var now := Time.get_ticks_msec()
	if now - valve_action_times.get(id, -VALVE_STEP_MS) < VALVE_STEP_MS:
		return
	valve_action_times[id] = now
	var lesson: Irrigation = lessons[id]
	var changed := lesson.try_flow() if is_test else lesson.adjust(channel, step)
	if changed:
		mark_progress(actor)
	if lesson.completed:
		inform_repair(actor)
		open_archive()
	send_lesson(id)

@rpc("authority", "call_remote", "reliable", 2)
func apply_lesson(stage: int, flow: Vector2i, completed: bool, feedback: String) -> void:
	if mode == Mode.CLIENT:
		irrigation_progress.emit(stage, flow, completed, feedback)

func attack(id: int) -> bool:
	var actor: Explorer = players.get(id)
	if actor == null or actor.health <= 0 or actor.attack_cooldown > 0:
		return false
	actor.attack_cooldown = Explorer.ATTACK_COOLDOWN
	var hit := false
	if Coast.in_cistern(actor.position):
		hit = expedition.hit(id, actor, ATTACK_RANGE, 20, true)
	else:
		var toward := dummy.position - actor.position
		toward.y = 0
		hit = dummy.health > 0 and toward.length() <= ATTACK_RANGE and actor.heading.dot(toward.normalized()) >= DIRECTION_MIN_DOT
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
	next_save += delta
	if next_save >= 2.0:
		next_save = 0.0
		flush_progress()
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
	expedition.tick(players, delta)
	if mode == Mode.SERVER and archive_open:
		update_vigil(delta)
	if mode == Mode.SERVER and not players.is_empty():
		to_snapshot += delta
		if to_snapshot >= 0.065:
			to_snapshot = 0.0
			broadcast_snapshot()

func update_vigil(delta: float) -> void:
	var participants: Dictionary = {}
	for id: int in registered:
		participants[id] = players[id]
	var completed := vigil.update(participants, delta)
	for id in completed:
		var actor := players[id]
		if not actor.bells_completed:
			actor.bells_completed = true
			actor.experience += Vigil.EXPERIENCE
			mark_progress(actor)
	var mask := (1 if vigil.first != 0 else 0) | (2 if vigil.second != 0 else 0)
	set_vigil_state(mask, vigil.held / Vigil.HOLD_SECONDS)

func set_vigil_state(mask: int, amount: float) -> void:
	if vigil_mask != mask or not is_equal_approx(vigil_progress, amount):
		vigil_mask = mask
		vigil_progress = amount
		vigil_changed.emit(mask, amount)

func update_client(delta: float) -> void:
	if not connected:
		return
	to_send += delta
	if to_send >= 0.032:
		to_send = 0.0
		receive_direction.rpc_id(1, outgoing_direction, outgoing_guard, outgoing_run)
	var interpolation := 1.0 - exp(-18.0 * delta)
	for actor: Explorer in players.values():
		if actor.position.distance_squared_to(actor.replica_position) > 64.0:
			actor.position = actor.replica_position
			actor.reset_physics_interpolation()
		else:
			actor.position = actor.position.lerp(actor.replica_position, interpolation)
		actor.heading = actor.replica_heading
		actor.dash_cooldown = maxf(0, actor.dash_cooldown - delta)
		actor.attack_cooldown = maxf(0, actor.attack_cooldown - delta)

func broadcast_snapshot() -> void:
	var snapshot: Dictionary = {}
	for id: int in registered:
		var actor := players[id]
		var flags := int(actor.guarding) | (int(actor.trail_step) << 1) | (int(actor.bells_completed) << 2)
		snapshot[id] = PackedFloat32Array([
			actor.position.x, actor.position.y, actor.position.z, actor.heading.x, actor.heading.z,
			actor.motion, actor.dash_cooldown, actor.attack_cooldown, actor.magic_cooldown,
			actor.health, actor.mana, actor.energy, actor.kit, actor.quest_stage, actor.experience, flags,
		])
	var transport := multiplayer.multiplayer_peer
	for id: int in registered:
		# ENet can start closing before MultiplayerAPI delivers the disconnect signal.
		if transport is ENetMultiplayerPeer:
			var connection: ENetPacketPeer = transport.get_peer(id)
			if connection == null or connection.get_state() != ENetPacketPeer.STATE_CONNECTED:
				continue
		elif transport is WebSocketMultiplayerPeer:
			var socket: WebSocketPeer = transport.get_peer(id)
			if socket == null or socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
				continue
		apply_snapshot.rpc_id(id, snapshot, dummy.health, archive_open, sentinel.health, sentinel.phase,
			sentinel.position, sentinel.travel, vigil_mask, vigil_progress, expedition.snapshot())

@rpc("authority", "call_remote", "reliable", 2)
func receive_alias(id: int, alias: String) -> void:
	if mode != Mode.CLIENT:
		return
	aliases[id] = alias
	if players.has(id):
		var actor := players[id]
		actor.alias = alias
		actor.set_tag(alias, actor == own_player())

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func receive_direction(direction: Vector2, guard: bool, run: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.SERVER and registered.has(id):
		set_input(id, direction, guard, run)

@rpc("any_peer", "call_remote", "reliable", 2)
func receive_action(action: int) -> void:
	if mode != Mode.SERVER:
		return
	var id := multiplayer.get_remote_sender_id()
	if not registered.has(id):
		return
	match action:
		0: attack(id)
		1: dash(id)
		2: cast_seal(id)

@rpc("authority", "call_remote", "unreliable_ordered", 1)
func apply_snapshot(snapshot: Dictionary, dummy_health: int, shared_repair: bool, sentinel_hp: int, sentinel_phase: int, sentinel_at: Vector3, sentinel_direction: Vector3, pad_mask: int, pad_progress: float, raid: PackedFloat32Array) -> void:
	if mode != Mode.CLIENT:
		return
	for id: int in players.keys():
		if not snapshot.has(id):
			despawn(id)
	for id: int in snapshot:
		var state: PackedFloat32Array = snapshot[id]
		var position_at := Vector3(state[0], state[1], state[2])
		var actor: Explorer = players.get(id)
		if actor == null:
			actor = spawn(id, position_at)
			if aliases.has(id):
				actor.alias = aliases[id]
				actor.set_tag(actor.alias, actor == own_player())
		actor.replica_position = position_at
		actor.replica_heading = Vector3(state[3], 0, state[4])
		actor.motion = state[5]
		actor.dash_cooldown = state[6]
		actor.attack_cooldown = state[7]
		actor.magic_cooldown = state[8]
		var next_health := int(state[9])
		if actor.health > next_health:
			actor.play_pose(&"dano")
		actor.health = next_health
		actor.mana = state[10]
		actor.energy = state[11]
		actor.imprint(int(state[12]))
		actor.experience = int(state[14])
		var flags := int(state[15])
		actor.guarding = (flags & 1) != 0
		actor.trail_step = (flags & 2) != 0
		actor.bells_completed = (flags & 4) != 0
		var next_stage := int(state[13])
		if actor.quest_stage != next_stage:
			actor.quest_stage = next_stage
			if actor == own_player():
				quest_changed.emit(actor.quest_stage)
	dummy.assign_health(dummy_health)
	sentinel.synchronize(sentinel_hp, sentinel_phase, sentinel_at, sentinel_direction)
	set_vigil_state(pad_mask, pad_progress)
	expedition.synchronize(raid)
	if not queued_bag.is_empty() and own_player() != null:
		apply_bag(queued_bag)
	if shared_repair:
		open_archive()

@rpc("authority", "call_remote", "reliable", 2)
func show_attack(id: int, hit: bool) -> void:
	var actor: Explorer = players.get(id)
	if actor != null:
		actor.pose_attack()
		attack_fx.emit(id, hit)

func exp_action(action: int, target: int) -> bool:
	if mode == Mode.SOLO:
		return apply_expedition(1, action, target)
	if connected:
		request_expedition.rpc_id(1, action, target)
		return true
	return false

func apply_expedition(id: int, action: int, target: int) -> bool:
	var actor: Explorer = players.get(id)
	if actor == null or not expedition.command(id, actor, action, target, archive_open):
		return false
	mark_progress(actor)
	if mode == Mode.SERVER:
		apply_bag.rpc_id(id, actor.bag.encode())
	else:
		bag_changed.emit()
	return true

@rpc("any_peer", "call_remote", "reliable", 2)
func request_expedition(action: int, target: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.SERVER and registered.has(id):
		apply_expedition(id, action, target)

@rpc("authority", "call_remote", "reliable", 2)
func apply_bag(state: Dictionary) -> void:
	if mode != Mode.CLIENT:
		return
	var actor := own_player()
	if actor == null:
		queued_bag = state
		return
	queued_bag = {}
	actor.bag.restore(state)
	bag_changed.emit()

func expedition_message(actor: CharacterBody3D, message: String) -> void:
	if mode == Mode.SOLO:
		expedition_note.emit(message)
	elif mode == Mode.SERVER:
		for id in registered:
			if players[id] == actor:
				client_expedition_note.rpc_id(id, message)
				break

@rpc("authority", "call_remote", "reliable", 2)
func client_expedition_note(message: String) -> void:
	if mode == Mode.CLIENT:
		expedition_note.emit(message)

func leave_server() -> void:
	var transport := multiplayer.multiplayer_peer
	if mode != Mode.CLIENT or transport == null:
		return
	connected = false
	if transport is WebSocketMultiplayerPeer:
		var socket: WebSocketPeer = transport.get_peer(1)
		if socket != null and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
			socket.close(1000, "Saída da sessão")
			var deadline := Time.get_ticks_msec() + 600
			while socket.get_ready_state() != WebSocketPeer.STATE_CLOSED and Time.get_ticks_msec() < deadline:
				await get_tree().process_frame
	if multiplayer.multiplayer_peer == transport:
		transport.close()
		multiplayer.multiplayer_peer = null
