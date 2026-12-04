extends Node3D

signal dungeon_menu(options: Dictionary)
signal campaign_page(result: Dictionary)
signal campaign_learning(records: Dictionary)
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
signal combat_view_changed(state: Dictionary)
signal combat_visual(event: Dictionary)
signal exploration_feedback(result: Dictionary)
signal appearance_changed(values: PackedInt32Array, available: bool)

const Dungeons = preload("res://world/dungeons/director.gd")
const Balance = preload("res://education/expedition_balance.gd")
const Saga = preload("res://quests/campaign/runtime.gd")
const SagaEpisode = preload("res://quests/campaign/episode.gd")
const Expedition = preload("res://quests/expedition.gd")
const Advanced = preload("res://combat/advanced_combat.gd")
const StageCombat = preload("res://networking/stage_combat.gd")
const Combat = preload("res://combat/session_combat.gd")
const Roster = preload("res://networking/player_roster.gd")

const ProgressStore = preload("res://persistence/progress_store.gd")
const Transport = preload("res://networking/session_transport.gd")
const Identity = preload("res://networking/session_identity.gd")
const SessionProgress = preload("res://persistence/session_progress.gd")
const SessionQuests = preload("res://quests/session_quests.gd")
const SOLO_SAVE := ProgressStore.LOCAL_DIRECTORY
const SERVER_SAVE := "user://progresso_servidor"

const Explorer = preload("res://characters/explorer.gd")
const Sentinel = preload("res://combat/stone_sentinel.gd")
const Quest = preload("res://quests/valley_quest.gd")
const Profiles = preload("res://characters/profiles.gd")
const PHRASES: Array[String] = ["Olá!", "Vamos à comporta.", "Boa partida!", "Preciso de ajuda no pátio."]
const LEGACY_POSES: Array[StringName] = [&"esquiva", &"selo", &"gesto", &"golpe", &"dano"]
const Dummy = preload("res://combat/training_dummy.gd")
const RegionRuntime = preload("res://world/region_runtime.gd")
const Survey = preload("res://education/field/regional_survey.gd")
const World = preload("res://world/exploration.gd")
const Work = preload("res://world/professions/catalog.gd")
const Workshop = preload("res://world/professions/workshop.gd")
const Appearance = preload("res://characters/appearance.gd")
const Cistern = preload("res://world/cistern.gd")
const Academy = preload("res://education/academy/workshop.gd")
const AcademyGround = preload("res://world/academy/layout.gd")
const Campus = preload("res://world/academy/campus.gd")
const Residents = preload("res://characters/npcs/resident_dialogue.gd")
const ResidentPerformance = preload("res://characters/npcs/resident_performance.gd")
const Population = preload("res://characters/npcs/resident_population.gd")
const City = preload("res://world/cities/city_commands.gd")
const Valley = preload("res://world/awakening_valley.gd")
const Irrigation = preload("res://education/irrigation.gd")
const DEFAULT_PORT: int = 7450
const LIMIT: int = 12

enum Mode { SOLO, SERVER, CLIENT }

var mode: Mode = Mode.SOLO
var save_dir_override: String = ""
var remote_url: String = ""
var tls_certificate: String = ""
var tls_key: String = ""
var tls_ca: String = ""
var bind_address: String = "127.0.0.1"
var transport := Transport.new()
var identity := Identity.new()
var progress := SessionProgress.new()
var region_runtime: RegionRuntime
var solo_lesson: Irrigation
var solo_slot: String = ""
var next_save: float = 0.0
var dungeons := Dungeons.new()
var _dungeon_ready := false
var _dungeon_peers: Dictionary[int, bool] = {}
var _dungeon_frames: Dictionary[int, Dictionary] = {}
var _dungeon_elapsed := 0.0
var saga := Saga.new()
var _saga_ready := false
var _saga_peers: Dictionary[int, bool] = {}
var _saga_rate: Dictionary[Vector2i, int] = {}
var _saga_pending: Dictionary = {}
var quests := SessionQuests.new()
var vigil_mask: int = 0
var vigil_progress: float = 0.0
var roster := Roster.new()
var players: Dictionary[int, Explorer]:
	get:
		return roster.players
var dummy: Dummy
var sentinel: Sentinel
var expedition: Expedition
var queued_bag: Dictionary = {}
var profile: Dictionary = {"alias": Profiles.FALLBACK, "kit": 0}
var phrase_at: Dictionary[int, int] = {}
var outgoing_guard: bool = false
var outgoing_run: bool = false
var archive_open: bool = false
var draw: bool = true
var connected: bool = false
var outgoing_direction := Vector2.ZERO
var to_send: float = 0.0
var to_snapshot: float = 0.0
var advanced: Advanced
var stage_combat := StageCombat.new()
var advanced_peers: Dictionary[int, bool] = {}
var owner_combat_view: Dictionary = {}
var _sent_combat: Dictionary[int, Dictionary] = {}
var workshop := Workshop.new()
var _advanced_queue: Dictionary[int, Array] = {}
var _combat_events: Array[Dictionary] = []
var _combat_state_elapsed: float = 0.0
var _replica_classes: Dictionary = {}
var _world_command_at: Dictionary[int, int] = {}
var _frontier_peers: Dictionary[int, bool] = {}
var _frontier_ready: bool = false
var _city_peers: Dictionary[int, bool] = {}
var _city_ready := false
var population: Population
var resident_dialogue := Residents.new()
var _resident_peers: Dictionary[int, bool] = {}
var _resident_available := false
var _resident_action_at: Dictionary[int, int] = {}
var academy := Academy.new()
var _academy_peers: Dictionary[int, bool] = {}
var _academy_ready := false
var _academy_bridge := false
var _academy_rate: Dictionary[Vector2i, int] = {}
var _resident_packets: Dictionary[int, PackedFloat32Array] = {}
var _resident_performance: Dictionary[int, Dictionary] = {}
var _resident_elapsed := 0.0
var _resident_round := 0
var _resident_time := 0.0
var resident_clock: Callable
var _queued_resident_journal: Dictionary = {}
var _city_station_at: Dictionary[Vector2i, int] = {}
var _world_peers: Dictionary[int, bool] = {}
var _world_clock_origin: float = -1.0
var _world_clock_received: int
var _world_clock_elapsed: float = 0.0
const CLOCK_PROBE_BASE := 1 << 32
const CLOCK_PROBE_COUNT := 32
var _clock_probe_supported := false
var _clock_probe_number := 0
var _clock_probe_sent := -1
var _clock_probe_next := 0
var _clock_probe_best := -1
var _clock_probe_limit: Dictionary[int, int] = {}
var _world_marks: Dictionary = {}
var _hero_peers: Dictionary[int, bool] = {}
var _hero_style_at: Dictionary[int, int] = {}
var _hero_action_at: Dictionary[int, int] = {}
var _hero_styles_changed: bool
var _hero_ready: bool
var _hero_replica: Dictionary = {}

func start(requested_mode: Mode, port: int, render_models: bool) -> Error:
	mode = requested_mode
	if mode != Mode.CLIENT and progress.repository == null:
		var folder := SOLO_SAVE if mode == Mode.SOLO else SERVER_SAVE
		progress.repository = ProgressStore.new(save_dir_override if not save_dir_override.is_empty() else folder)
	draw = render_models and mode != Mode.SERVER
	dungeons.name = "ExpedicoesInstanciadas"
	add_child(dungeons)
	dungeons.configure(draw, mode != Mode.SOLO)
	dungeons.relocate.connect(_relocate_dungeon_member)
	dungeons.impact.connect(_dungeon_impact)
	dungeons.observe.connect(_dungeon_observe)
	dungeons.award.connect(_dungeon_award)
	dungeons.studied.connect(_dungeon_studied)
	population = Population.new()
	population.name = "Moradores"
	add_child(population)
	population.configure(region_runtime, mode == Mode.CLIENT, draw)
	if region_runtime != null:
		region_runtime.region_loaded.connect(_on_academy_mounted)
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
	if mode != Mode.CLIENT:
		advanced = Advanced.new()
		add_child(advanced)
		advanced.setup(dummy, sentinel, expedition)
		advanced.instances = dungeons
		roster.respawn_at = _respawn_position
		roster.respawning.connect(_on_respawn)
		advanced.effect.connect(_queue_combat_visual)
		workshop.cue.connect(_workshop_cue)
		workshop.completed.connect(_workshop_completed)
		workshop.equipped.connect(_workshop_equipped)
		advanced.training_sample.connect(_on_training_sample)
		stage_combat.runtime = advanced
		stage_combat.practice_at = dummy.position
		stage_combat.progress_changed.connect(mark_progress)
	match mode:
		Mode.SOLO:
			var actor := spawn(1, spawn_position(0))
			if solo_lesson != null:
				quests.lessons[1] = solo_lesson
			solo_slot = Identity.slot_key(String(profile.get("credential", "")))
			attach_progress(1, solo_slot, actor)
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
	var result := transport.start_server(port, bind_address, tls_certificate, tls_key, LIMIT)
	if result != OK:
		return result
	var scene_multiplayer := multiplayer as SceneMultiplayer
	scene_multiplayer.server_relay = false
	multiplayer.peer_connected.connect(joined)
	multiplayer.peer_disconnected.connect(left)
	multiplayer.multiplayer_peer = transport.peer
	print("Nexoria: servidor %s ouvindo em %s:%d" % ["WSS" if transport.peer is WebSocketMultiplayerPeer else "ENet", bind_address, port])
	return OK

func start_client(port: int) -> Error:
	if not remote_url.is_empty() and not Profiles.valid_credential(String(profile.get("credential", ""))):
		return ERR_INVALID_PARAMETER
	var result := transport.start_client(port, remote_url, tls_ca)
	if result != OK:
		return result
	multiplayer.connected_to_server.connect(on_connected)
	multiplayer.connection_failed.connect(on_connection_failed)
	multiplayer.server_disconnected.connect(on_connection_lost)
	multiplayer.multiplayer_peer = transport.peer
	status_changed.emit("CONECTANDO À SESSÃO…")
	return OK

func on_connected() -> void:
	connected = true
	status_changed.emit("SESSÃO MULTIPLAYER LOCAL" if remote_url.is_empty() else "SESSÃO PRIVADA TLS")
	var credential := String(profile.get("credential", ""))
	var scoped_key := Identity.scoped_credential(credential, transport.registration_scope)
	register_explorer.rpc_id(1, String(profile.alias), int(profile.kit), scoped_key)
	receive_action.rpc_id(1, StageCombat.HELLO)
	receive_action.rpc_id(1, World.HELLO)
	receive_action.rpc_id(1, Survey.HELLO)
	receive_action.rpc_id(1, Appearance.HELLO)
	receive_action.rpc_id(1, City.HELLO)
	receive_action.rpc_id(1, Residents.HELLO)
	receive_action.rpc_id(1, Academy.HELLO)
	receive_action.rpc_id(1, Saga.HELLO)
	receive_action.rpc_id(1, Dungeons.HELLO)

func on_connection_failed() -> void:
	disconnected("NÃO FOI POSSÍVEL CONECTAR AO SERVIDOR")

func on_connection_lost() -> void:
	disconnected("CONEXÃO COM O SERVIDOR ENCERRADA")

func disconnected(message: String) -> void:
	connected = false
	multiplayer.multiplayer_peer = null
	owner_combat_view = {}
	_world_clock_origin = -1.0
	_clock_probe_supported = false
	_clock_probe_sent = -1
	_clock_probe_next = 0
	_clock_probe_best = -1
	_frontier_ready = false
	_city_ready = false
	_resident_available = false
	_academy_ready = false
	_saga_ready = false
	_dungeon_ready = false
	dungeons.clear_replica()
	dungeons.wildlife.apply_frame([])
	_saga_pending.clear()
	campaign_learning.emit({})
	_academy_bridge = false
	_queued_resident_journal.clear()
	_world_marks = {}
	_hero_replica.clear()
	_hero_ready = false
	appearance_changed.emit(PackedInt32Array(), false)
	_replica_classes = {}
	combat_view_changed.emit(owner_combat_view)
	for peer_id: int in players.keys():
		despawn(peer_id)
	if region_runtime != null:
		region_runtime.refresh([])
	status_changed.emit(message)
	own_player_changed.emit(null)
	player_count_changed.emit(0)

func joined(id: int) -> void:
	var token := identity.begin_admission(id, LIMIT)
	if token == 0:
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	print("Nexoria: cliente %d conectado" % id)
	await get_tree().create_timer(8.0).timeout
	if identity.is_pending(id, token) and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.disconnect_peer(id)

func left(id: int) -> void:
	flush_character(id)
	despawn(id)
	print("Nexoria: cliente %d desconectado" % id)

func spawn_position(index: int) -> Vector3:
	return Roster.spawn_position(index)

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
		actor.progression.initialize(actor.kit)
		if mode == Mode.SOLO and Profiles.valid_origin(profile.get("class_id", ""), profile.get("appearance", PackedInt32Array())):
			var initial_class := String(profile.get("class_id", ""))
			if not initial_class.is_empty():
				actor.progression.select_class(initial_class)
				actor.set_class_appearance(initial_class)
				actor.restore_appearance(profile.get("appearance", PackedInt32Array()))
	elif mode == Mode.SERVER:
		actor.alias = "Explorador %s" % str(id).right(4)
	actor.setup(draw)
	if mode == Mode.CLIENT:
		actor.collision_layer = 0
		actor.collision_mask = 0
	add_child(actor)
	roster.add(id, actor)
	actor.set_tag(actor.alias, own)
	if own:
		if not _saga_pending.is_empty():
			_apply_campaign_packet(actor, _saga_pending)
			_saga_pending = {}
		if not _queued_resident_journal.is_empty():
			_apply_resident_journal(actor, _queued_resident_journal)
			_queued_resident_journal.clear()
		own_player_changed.emit(actor)
	player_count_changed.emit(players.size())
	return actor

func despawn(id: int) -> void:
	dungeons.detach(id)
	_dungeon_peers.erase(id)
	_dungeon_frames.erase(id)
	identity.release(id)
	advanced_peers.erase(id)
	_world_peers.erase(id)
	_clock_probe_limit.erase(id)
	_frontier_peers.erase(id)
	_city_peers.erase(id)
	_resident_peers.erase(id)
	_academy_peers.erase(id)
	_saga_peers.erase(id)
	_saga_rate.erase(Vector2i(id, Saga.OPEN))
	_saga_rate.erase(Vector2i(id, Saga.CHOOSE))
	saga.close(id)
	for command in Academy.ACTIONS:
		_academy_rate.erase(Vector2i(id, command))
	academy.close(id)
	_resident_packets.erase(id)
	_resident_performance.erase(id)
	_resident_action_at.erase(id)
	resident_dialogue.close(id)
	_city_station_at.erase(Vector2i(id, City.ANSWER))
	_city_station_at.erase(Vector2i(id, City.SERVICE))
	_world_command_at.erase(id)
	_hero_peers.erase(id)
	_hero_style_at.erase(id)
	_hero_action_at.erase(id)
	_hero_styles_changed = true
	_sent_combat.erase(id)
	_advanced_queue.erase(id)
	workshop.cancel(id)
	stage_combat.detach(id)
	var actor: Explorer = players.get(id)
	if actor == null:
		return
	roster.remove(id)
	if advanced != null:
		advanced.forget(actor)
	phrase_at.erase(id)
	quests.detach(id)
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
	roster.set_input(id, direction, guard, run)

func request_attack() -> void:
	if mode == Mode.SOLO:
		var actor := own_player()
		if actor != null and actor.progression.definition.id in StageCombat.Catalog.selectable_classes:
			_enqueue_advanced(1, 0)
		else:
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
	if actor != null and actor.health > 0 and advanced.can_dash(actor):
		actor.set_mounted(false)
		if actor.dash():
			advanced.on_dash_started(actor, id)
			workshop.cancel(id)
			var advanced_model := actor.progression.definition.id in StageCombat.Catalog.selectable_classes
			broadcast_pose(id, &"dash" if advanced_model else &"esquiva")

func request_magic() -> void:
	if mode == Mode.SOLO:
		cast_seal(1)
	elif connected:
		receive_action.rpc_id(1, 2)

func cast_seal(id: int) -> void:
	var actor: Explorer = players.get(id)
	if actor != null:
		actor.set_mounted(false)
	var in_expedition := dungeons.run_for(id) != null or (actor != null and dungeons.wildlife.near(actor.position, 5.7) != null)
	if (advanced.legacy_expedition_attack(actor, id, true) if in_expedition else Combat.cast_seal(id, actor, dummy, sentinel, expedition)):
		broadcast_pose(id, &"selo")

func broadcast_pose(id: int, action: StringName) -> void:
	present_pose(id, action)
	if mode != Mode.SERVER:
		return
	if action in LEGACY_POSES:
		present_pose.rpc(id, action)
		return
	for recipient: int in identity.registered:
		if not Transport.connected_peer(multiplayer.multiplayer_peer, recipient):
			continue
		if _hero_peers.has(recipient):
			present_pose.rpc_id(recipient, id, action)
		elif action == &"dash":
			present_pose.rpc_id(recipient, id, &"esquiva")

@rpc("authority", "call_remote", "reliable", 2)
func present_pose(id: int, action: StringName) -> void:
	if players.has(id):
		players[id].play_pose(action, 0.0, 1, action == &"selo")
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
	if quests.offer_or_report(actor, action, repaired):
		broadcast_pose(roster.peer_for(actor), &"interagir")
		mark_progress(actor)
		if mode == Mode.SOLO:
			quest_changed.emit(actor.quest_stage)
	return actor.quest_stage

func inform_repair(actor: Explorer) -> void:
	if quests.inform_repair(actor):
		mark_progress(actor)
		if mode == Mode.SOLO:
			quest_changed.emit(actor.quest_stage)

@rpc("any_peer", "call_remote", "reliable", 2)
func receive_quest(action: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.SERVER and identity.registered.has(id):
		apply_quest(players[id], action, quests.lessons[id].completed)

@rpc("any_peer", "call_remote", "reliable", 2)
func register_explorer(alias: String, kit: int, credential: String) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != Mode.SERVER or not identity.is_pending(id):
		return
	var requires_key := multiplayer.multiplayer_peer is WebSocketMultiplayerPeer
	var token := identity.admission_token(id)
	var rejection := identity.complete_admission(id, alias, kit, credential, requires_key)
	if not rejection.is_empty():
		reject_profile(id, token, rejection)
		return
	var actor := spawn(id, spawn_position(players.size()))
	quests.lessons[id] = Irrigation.new()
	add_child(quests.lessons[id])
	actor.alias = alias
	actor.imprint(kit)
	actor.progression.initialize(kit)
	actor.reset_vitals()
	attach_progress(id, identity.slots.get(id, ""), actor)
	_hero_styles_changed = true
	for known: int in identity.registered:
		receive_alias.rpc_id(id, known, players[known].alias)
		if known != id:
			receive_alias.rpc_id(known, id, actor.alias)
	send_lesson(id)
	send_owner_state(id, actor)

func reject_profile(id: int, token: int, message: String) -> void:
	profile_rejected.rpc_id(id, message)
	await get_tree().create_timer(0.3).timeout
	if mode == Mode.SERVER and multiplayer.multiplayer_peer != null and identity.is_rejected(id, token):
		multiplayer.multiplayer_peer.disconnect_peer(id)

@rpc("authority", "call_remote", "reliable", 2)
func profile_rejected(message: String) -> void:
	if mode == Mode.CLIENT:
		multiplayer.multiplayer_peer.close()
		disconnected(message)

func attach_progress(id: int, slot: String, actor: Explorer) -> void:
	if progress.restore(slot, actor, quests.lessons.get(id)):
		open_archive()
	actor.set_class_appearance(actor.progression.definition.id)
	if mode == Mode.SOLO:
		appearance_changed.emit(actor.appearance, true)

func mark_progress(actor: Explorer) -> void:
	var id := roster.peer_for(actor)
	if players.get(id) == actor and not progress_slot(id).is_empty():
		progress.mark(id)

func flush_character(id: int) -> void:
	progress.capture(id, progress_slot(id), players.get(id), quests.lessons.get(id))
	if progress.flush() != OK:
		saved_status.emit("Não foi possível salvar o progresso.")

func flush_progress() -> void:
	for id: int in progress.dirty_peers():
		progress.capture(id, progress_slot(id), players.get(id), quests.lessons.get(id))
	if progress.flush() != OK:
		saved_status.emit("Não foi possível salvar o progresso.")

func progress_slot(id: int) -> String:
	return solo_slot if mode == Mode.SOLO and id == 1 else identity.slots.get(id, "")

func send_lesson(id: int) -> void:
	var lesson := quests.lessons[id]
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
	if mode == Mode.SERVER and identity.registered.has(id):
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
	var actor: Explorer = players.get(id)
	if actor != null and actor.progression.learn("trail_step", actor.missions):
		mark_progress(actor)
		if mode == Mode.SERVER:
			send_owner_state(id, actor)

@rpc("any_peer", "call_remote", "reliable", 2)
func receive_talent() -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.SERVER and identity.registered.has(id):
		apply_talent(id)

func quick_phrase(index: int) -> void:
	if connected:
		receive_phrase.rpc_id(1, index)

@rpc("any_peer", "call_remote", "reliable", 2)
func receive_phrase(index: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	var now := Time.get_ticks_msec()
	if mode != Mode.SERVER or not identity.registered.has(id) or index < 0 or index >= PHRASES.size():
		return
	if now - phrase_at.get(id, -1800) < 1800:
		return
	phrase_at[id] = now
	show_phrase.rpc(players[id].alias, index)
	broadcast_pose(id, &"gesto")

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
	if not identity.registered.has(id) or not quests.can_use_valve(id, actor, channel, step):
		return
	if quests.operate_valve(id, channel, step):
		mark_progress(actor)
		if SessionQuests.is_test(channel, step):
			broadcast_pose(id, &"interagir")
	if quests.lessons[id].completed:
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
	workshop.cancel(id)
	actor.set_mounted(false)
	if advanced != null and actor.progression.definition.id in StageCombat.Catalog.selectable_classes:
		return advanced.basic(actor, id)
	var creature_near := dungeons.run_for(id) != null or dungeons.wildlife.near(actor.position, 2.6) != null
	var hit := advanced.legacy_expedition_attack(actor, id, false) if creature_near else Combat.attack(id, actor, dummy, sentinel, expedition)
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
	var legacy_edges: Dictionary[int, Vector3] = {}
	var legacy_city_edge: Dictionary[int, Vector3] = {}
	if mode == Mode.SERVER:
		for id: int in players:
			var at: Vector3 = players[id].position
			if not _city_peers.has(id) and at.x > 14.8 and at.x <= 16.0 and at.z > 4.0 and at.z < 8.0:
				legacy_city_edge[id] = at
			if not _frontier_peers.has(id):
				if (at.x < -14.0 and at.x > -17.0) or (at.z > 114.0 and at.z < 117.0):
					legacy_edges[id] = at
	roster.simulate(delta, mode == Mode.SOLO)
	for id: int in legacy_city_edge:
		if players[id].position.x > 15.7:
			players[id].position = legacy_city_edge[id]
			players[id].velocity = Vector3.ZERO
	for id: int in legacy_edges:
		var actor: Explorer = players[id]
		if region_runtime != null and region_runtime.catalog.region_at(actor.position).landscape != null:
			actor.position = legacy_edges[id]
			actor.velocity = Vector3.ZERO
	for actor: Explorer in players.values():
		if actor.mounted and (actor.guarding or not World.in_mount_range(actor.position)):
			actor.set_mounted(false)
	advanced.tick(players, delta)
	workshop.tick(players, delta)
	_run_advanced_queue()
	if region_runtime != null:
		var positions: Array[Vector3] = []
		for actor: Explorer in players.values():
			positions.append(actor.position)
			var can_discover := mode == Mode.SOLO or _frontier_peers.has(roster.peer_for(actor))
			if can_discover and Survey.mark_discovery(actor):
				mark_progress(actor)
				if mode == Mode.SERVER:
					_send_world_state(roster.peer_for(actor), actor)
		region_runtime.refresh(positions)
	if mode == Mode.SERVER:
		saga.prune_contributions(players, Time.get_ticks_msec())
	_tick_residents(delta)
	dummy.tick(delta)
	sentinel.tick(delta, players.values())
	expedition.tick(players, delta)
	dungeons.update(delta, players, players if mode == Mode.SOLO else _dungeon_peers)
	_update_dungeon_replication(delta)
	_update_combat_replication(delta)
	if mode == Mode.SERVER and archive_open:
		update_vigil(delta)
	if mode == Mode.SERVER and not players.is_empty():
		_world_clock_elapsed += delta
		if _world_clock_elapsed >= 15.0:
			_world_clock_elapsed = 0.0
			for id: int in _world_peers:
				if Transport.connected_peer(multiplayer.multiplayer_peer, id):
					_send_world_state(id, players[id])
		to_snapshot += delta
		if to_snapshot >= 0.065:
			to_snapshot = 0.0
			broadcast_snapshot()

func update_vigil(delta: float) -> void:
	for actor in quests.update_vigil(identity.registered, players, delta):
		mark_progress(actor)
	set_vigil_state(quests.vigil_mask(), quests.vigil_progress())

func set_vigil_state(mask: int, amount: float) -> void:
	if vigil_mask != mask or not is_equal_approx(vigil_progress, amount):
		vigil_mask = mask
		vigil_progress = amount
		vigil_changed.emit(mask, amount)

func update_client(delta: float) -> void:
	if not connected:
		return
	if _clock_probe_supported:
		_probe_world_clock()
	to_send += delta
	if to_send >= 0.032:
		to_send = 0.0
		receive_direction.rpc_id(1, outgoing_direction, outgoing_guard, outgoing_run)
	roster.interpolate(delta)
	if region_runtime != null:
		var actor := own_player()
		region_runtime.refresh([actor.position, actor.replica_position] if actor != null else [])

func broadcast_snapshot() -> void:
	var snapshot: Dictionary = {}
	for id: int in identity.registered:
		snapshot[id] = Roster.encode(players[id])
	var active_peer := multiplayer.multiplayer_peer
	for id: int in identity.registered:
		if not Transport.connected_peer(active_peer, id):
			continue
		var visible_snapshot := snapshot
		if dungeons.has_active_runs():
			visible_snapshot = snapshot.duplicate()
			for other: int in snapshot:
				if not dungeons.same_space(id, other):
					visible_snapshot.erase(other)
		apply_snapshot.rpc_id(id, visible_snapshot, dummy.health, archive_open, sentinel.health, sentinel.phase,
			sentinel.position, sentinel.travel, vigil_mask, vigil_progress, expedition.snapshot())

@rpc("authority", "call_remote", "reliable", 2)
func receive_alias(id: int, alias: String) -> void:
	if mode != Mode.CLIENT:
		return
	roster.aliases[id] = alias
	if players.has(id):
		var actor := players[id]
		actor.alias = alias
		actor.set_tag(alias, actor == own_player())

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func receive_direction(direction: Vector2, guard: bool, run: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.SERVER and identity.registered.has(id):
		set_input(id, direction, guard, run)

@rpc("any_peer", "call_remote", "reliable", 2)
func receive_action(action: int) -> void:
	if mode != Mode.SERVER:
		return
	var id := multiplayer.get_remote_sender_id()
	if not identity.registered.has(id):
		return
	if action >= CLOCK_PROBE_BASE and action < CLOCK_PROBE_BASE + CLOCK_PROBE_COUNT:
		var now := Time.get_ticks_msec()
		if _world_peers.has(id) and now >= _clock_probe_limit.get(id, 0):
			_clock_probe_limit[id] = now + 320
			apply_bag.rpc_id(id, {"clock_probe": action - CLOCK_PROBE_BASE, "epoch": world_epoch()})
		return
	match action:
		0:
			if players[id].progression.definition.id in StageCombat.Catalog.selectable_classes:
				_enqueue_advanced(id, action)
			else:
				attack(id)
		1: dash(id)
		2: cast_seal(id)
		StageCombat.HELLO:
			advanced_peers[id] = true
		World.HELLO:
			if not _world_peers.has(id):
				_world_peers[id] = true
				_send_world_state(id, players[id])
		Survey.HELLO:
			if _world_peers.has(id):
				_frontier_peers[id] = true
				_send_world_state(id, players[id])
		Dungeons.HELLO:
			if not _dungeon_peers.has(id):
				_dungeon_peers[id] = true
				apply_bag.rpc_id(id, {"dungeons10": true})
		Saga.HELLO:
			if not _saga_peers.has(id):
				_saga_peers[id] = true
				_send_campaign(id, players[id])
		Academy.HELLO:
			_academy_peers[id] = true
			apply_bag.rpc_id(id, {"academy_capability": true, "bridge": academy.bridge_open})
		Residents.HELLO:
			_resident_peers[id] = true
			apply_bag.rpc_id(id, {"resident_capability": true})
			_send_world_state(id, players[id])
		City.HELLO:
			_city_peers[id] = true
			_send_world_state(id, players[id])
		Appearance.HELLO:
			if not _hero_peers.has(id):
				_hero_peers[id] = true
				apply_bag.rpc_id(id, _hero_payload())
		_:
			if _hero_peers.has(id) and action >= Appearance.FIRST_STYLE:
				apply_hero_action(id, action)
			elif advanced_peers.has(id) and action >= StageCombat.CAST_FIRST and action <= StageCombat.PRACTICE:
				_enqueue_advanced(id, action)

@rpc("authority", "call_remote", "unreliable_ordered", 1)
func apply_snapshot(snapshot: Dictionary, dummy_health: int, shared_repair: bool, sentinel_hp: int, sentinel_phase: int, sentinel_at: Vector3, sentinel_direction: Vector3, pad_mask: int, pad_progress: float, raid: PackedFloat32Array) -> void:
	if mode != Mode.CLIENT or not roster.validate_snapshot(snapshot, LIMIT) or not expedition.validate_snapshot(raid):
		return
	if not sentinel_at.is_finite() or not sentinel_direction.is_finite() or not is_finite(pad_progress):
		return
	for id: int in players.keys():
		if not snapshot.has(id):
			var alias: String = roster.aliases.get(id, "")
			despawn(id)
			if not alias.is_empty():
				roster.aliases[id] = alias
	for id: int in snapshot:
		var state: PackedFloat32Array = snapshot[id]
		var position_at := Vector3(state[0], state[1], state[2])
		if region_runtime != null and id == multiplayer.get_unique_id():
			region_runtime.prepare_position(position_at)
		var actor: Explorer = players.get(id)
		if actor == null:
			actor = spawn(id, position_at)
			actor.set_class_appearance(_replica_classes.get(id, ""))
			_apply_hero_to(actor, _hero_replica.get(id, {}))
			if actor == own_player():
				_set_replica_vitals(actor, owner_combat_view.get("vitals"))
				actor.restore_exploration(_world_marks)
			if roster.aliases.has(id):
				actor.alias = roster.aliases[id]
				actor.set_tag(actor.alias, actor == own_player())
		if Roster.apply(actor, state, position_at) and actor == own_player():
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
	if actor == null or actor.health <= 0:
		return false
	if action in [Work.BEGIN, Work.EQUIP, Work.FORGE, Work.REFINE_WEAPON, Work.REFINE_ARMOR]:
		if dungeons.run_for(id) != null:
			return false
		var region := region_runtime.catalog.region_at(actor.position) if region_runtime != null else null
		var station := Work.station_for(region) if region != null else Work.STATION
		var started := workshop.request(id, actor, action, target, station, String(region.id) if region != null else "")
		if not started and mode == Mode.SOLO:
			expedition_note.emit("Confira os materiais, o espaço na bolsa e a distância da bancada.")
		return started
	if action == Dungeons.EQUIP:
		return _equip_expedition(id, actor, target)
	if action in Dungeons.ACTIONS:
		return _apply_dungeon(id, actor, action, target)
	if dungeons.run_for(id) != null and action != Expedition.USE:
		return false
	if action == Expedition.TRAVEL:
		if target >= 30 and mode == Mode.SERVER and not _frontier_peers.has(id):
			return false
		return travel(actor, target)
	if action in [Saga.OPEN, Saga.CHOOSE]:
		return _apply_campaign(id, actor, action, target)
	if action in Academy.ACTIONS:
		return _apply_academy(id, actor, action, target)
	if action in Residents.COMMANDS:
		return _apply_resident_command(id, actor, action, target)
	if action in City.ACTIONS:
		return _apply_city_command(id, actor, action, target)
	if action in [World.INTERACT, World.ANSWER, World.MOUNT, Survey.OBSERVE]:
		return apply_world_command(id, actor, action, target)
	if not expedition.command(id, actor, action, target):
		return false
	if action == Expedition.PICK:
		broadcast_pose(id, &"coletar")
	elif action in [Expedition.MIRO, Expedition.MARK, Expedition.SWITCH, Expedition.CLAIM]:
		broadcast_pose(id, &"interagir")
	if action == Expedition.USE:
		actor.set_tide_charm_appearance(actor.bag.charm)
		_hero_styles_changed = true
	mark_progress(actor)
	if mode == Mode.SERVER:
		send_owner_state(id, actor)
	else:
		bag_changed.emit()
	return true

func travel(actor: Explorer, code: int) -> bool:
	if region_runtime == null:
		return false
	var destination := region_runtime.prepare_travel(code, actor.position, World.facts(actor, Expedition.travel_facts(actor, archive_open)))
	if destination == null:
		return false
	_relocate(actor, destination.arrival)
	return true

func _relocate(actor: Explorer, at: Vector3) -> void:
	workshop.cancel(roster.peer_for(actor))
	resident_dialogue.close(roster.peer_for(actor))
	saga.close(roster.peer_for(actor))
	academy.close(roster.peer_for(actor))
	advanced.cancel_owned(actor)
	broadcast_pose(roster.peer_for(actor), &"cancelar_carga")
	stage_combat.detach(roster.peer_for(actor))
	actor.set_mounted(false)
	actor.position = at
	actor.velocity = Vector3.ZERO
	actor.dash_left = 0.0
	actor.reset_physics_interpolation()

@rpc("any_peer", "call_remote", "reliable", 2)
func request_expedition(action: int, target: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode == Mode.SERVER and identity.registered.has(id):
		apply_expedition(id, action, target)

func send_owner_state(id: int, actor: Explorer) -> void:
	var state := actor.bag.encode()
	state["vitals"] = Vector3(actor.max_health(), actor.max_mana(), actor.max_energy())
	apply_bag.rpc_id(id, state)

func frontier_available() -> bool:
	return mode == Mode.SOLO or _frontier_ready

func world_available() -> bool:
	return mode == Mode.SOLO or _world_clock_origin >= 0.0

func world_epoch() -> float:
	if mode == Mode.CLIENT and _world_clock_origin >= 0.0:
		return _world_clock_origin + float(Time.get_ticks_msec() - _world_clock_received) / 1000.0
	return Time.get_unix_time_from_system()

func _probe_world_clock() -> void:
	var now := Time.get_ticks_msec()
	if now < _clock_probe_next or (_clock_probe_sent >= 0 and now - _clock_probe_sent < 2500):
		return
	_clock_probe_number = (_clock_probe_number + 1) % CLOCK_PROBE_COUNT
	_clock_probe_sent = now
	_clock_probe_next = now + (650 if _clock_probe_best < 0 else 4000)
	receive_action.rpc_id(1, CLOCK_PROBE_BASE + _clock_probe_number)

func _accept_clock_probe(state: Dictionary) -> void:
	if _clock_probe_sent < 0 or state.clock_probe != _clock_probe_number:
		return
	var epoch: Variant = state.get("epoch")
	if epoch is not float or not is_finite(epoch) or epoch < 0.0:
		return
	var now := Time.get_ticks_msec()
	var round_trip := now - _clock_probe_sent
	_clock_probe_sent = -1
	if round_trip > 2500:
		return
	if _clock_probe_best >= 0:
		# A retransmission adds queue time. Keep a previous better sample and allow it to age.
		_clock_probe_best = mini(2500, _clock_probe_best + 35)
		if round_trip > _clock_probe_best + 60:
			return
	_clock_probe_best = round_trip
	_world_clock_origin = epoch + round_trip / 2000.0
	_world_clock_received = now

func apply_world_command(id: int, actor: Explorer, action: int, target: int) -> bool:
	if mode == Mode.SERVER:
		var now := Time.get_ticks_msec()
		if not _world_peers.has(id) or now - _world_command_at.get(id, -1000) < 220:
			return false
		_world_command_at[id] = now
	var lesson: Irrigation = quests.lessons.get(id)
	var record: Variant = lesson.learning if lesson != null else null
	var result: Dictionary
	if action == Survey.OBSERVE:
		if mode == Mode.SERVER and not _frontier_peers.has(id):
			return false
		result = Survey.perform(actor, record, target)
	else:
		result = World.perform(actor, record, action, target)
	if result.is_empty():
		return false
	if action == World.INTERACT or action == Survey.OBSERVE:
		broadcast_pose(id, &"coletar" if (action == World.INTERACT and target == World.CACHE) or
			not String(result.get("sample", "")).is_empty() else &"interagir")
	if result.get("changed", false):
		mark_progress(actor)
		if mode == Mode.SERVER:
			send_owner_state(id, actor)
		else:
			bag_changed.emit()
	if mode == Mode.SERVER:
		_send_world_state(id, actor, result)
	else:
		exploration_feedback.emit(result)
	return true

func _send_world_state(id: int, actor: Explorer, result: Dictionary = {}) -> void:
	var payload := {"world_clock": world_epoch(), "world_marks": actor.exploration, "world_result": result,
		"frontier_ready": _frontier_peers.has(id), "city_ready": _city_peers.has(id), "world_clock_probe": true}
	if _resident_peers.has(id):
		var journal := {}
		for key: String in actor.missions.encode():
			if key.begins_with("resident_"):
				journal[key] = actor.missions.stage(key)
		payload["resident_journal"] = journal
	apply_bag.rpc_id(id, payload)

func hero_available() -> bool:
	return mode == Mode.SOLO or _hero_ready

func request_appearance(slot: int, value: int) -> bool:
	var code := Appearance.code(slot, value)
	return code >= 0 and request_hero_action(code)

func request_hero_action(code: int) -> bool:
	if mode == Mode.SOLO:
		return apply_hero_action(1, code)
	if mode == Mode.CLIENT and connected and _hero_ready:
		receive_action.rpc_id(1, code)
		return true
	return false

func apply_hero_action(id: int, code: int) -> bool:
	var actor: Explorer = players.get(id)
	if actor == null or actor.health <= 0:
		return false
	if code >= Appearance.FIRST_STYLE and code < Appearance.END_STYLE:
		return _apply_style_choice(id, actor, code)
	if code not in [Appearance.INSPECT, Appearance.GESTURE, Appearance.CRAFT] or actor.mounted:
		return false
	var now := Time.get_ticks_msec()
	if mode == Mode.SERVER and now - _hero_action_at.get(id, -750) < 650:
		return false
	_hero_action_at[id] = now
	match code:
		Appearance.INSPECT:
			if not _can_inspect(actor.position):
				return false
			broadcast_pose(id, &"interagir")
		Appearance.GESTURE:
			broadcast_pose(id, &"gesto")
		Appearance.CRAFT:
			if not Cistern.close_to(actor.position, Appearance.WORKBENCH, 1.55):
				return false
			var bottle := _brew_dye(id, actor, 1)
			expedition_message(actor, bottle.message)
			return bottle.changed
	return true

func _apply_style_choice(id: int, actor: Explorer, code: int) -> bool:
	var now := Time.get_ticks_msec()
	if mode == Mode.SERVER and now - _hero_style_at.get(id, -100) < 55:
		return false
	_hero_style_at[id] = now
	var offset := code - Appearance.FIRST_STYLE
	var values := actor.appearance.duplicate() if not actor.appearance.is_empty() else Appearance.defaults()
	var slot := floori(float(offset) / Appearance.VARIANTS)
	values[slot] = offset % Appearance.VARIANTS
	if values == actor.appearance:
		return false
	actor.restore_appearance(values)
	mark_progress(actor)
	if mode == Mode.SERVER:
		_hero_styles_changed = true
	else:
		appearance_changed.emit(values, true)
	return true

static func _can_inspect(position: Vector3) -> bool:
	return Cistern.close_to(position, Valley.GUIDE, Valley.INTERACTION_DISTANCE) \
		or Cistern.close_to(position, Valley.VALVE, Valley.INTERACTION_DISTANCE) \
		or Cistern.close_to(position, Cistern.MIRO, 2.15) \
		or Cistern.close_to(position, Cistern.AYLA, 1.85)

func _hero_payload() -> Dictionary:
	var styles: Dictionary = {}
	for id: int in identity.registered:
		var actor := players[id]
		if not actor.appearance.is_empty() or actor.bag.charm or not actor.equipped_weapon().is_empty():
			styles[id] = {"options": actor.appearance, "charm": actor.bag.charm, "weapon": actor.equipped_weapon()}
	return {"hero_styles": styles}

func _receive_hero_styles(styles: Variant) -> void:
	if styles is not Dictionary or styles.size() > LIMIT:
		return
	for id: Variant in styles:
		if id is not int or id <= 0 or styles[id] is not Dictionary:
			return
		var look: Dictionary = styles[id]
		if not Appearance.valid(look.get("options")) or look.get("charm") is not bool:
			return
	_hero_ready = true
	_hero_replica = styles
	for id: int in players:
		_apply_hero_to(players[id], styles.get(id, {}))
	var actor := own_player()
	if actor != null:
		appearance_changed.emit(actor.appearance, true)

func _apply_hero_to(actor: Explorer, look: Dictionary) -> void:
	actor.restore_appearance(look.get("options", PackedInt32Array()))
	actor.set_tide_charm_appearance(look.get("charm", false))
	actor.apply_weapon_style(str(look.get("weapon", "")))

func _receive_hero_pose(event: Dictionary) -> void:
	var actor: Explorer = players.get(event.get("peer", 0))
	if actor != null:
		var phase := float(event.get("phase", 0.0))
		var contact := is_equal_approx(phase, 0.45)
		actor.play_pose(StringName(event.get("pose", "")), phase, int(event.get("combo", 1)), contact,
			StringName(event.get("variant", &"")), float(event.get("side", 1.0)), float(event.get("tempo", 1.0)))

@rpc("authority", "call_remote", "reliable", 2)
func apply_bag(state: Dictionary) -> void:
	if mode != Mode.CLIENT:
		return
	if state.has("clock_probe"):
		_accept_clock_probe(state)
		return
	if state.has("dungeons10"):
		_dungeon_ready = true
		if state.has("dungeon_frame"):
			dungeons.receive_frame(state.dungeon_frame)
		if state.has("wild_frame"):
			dungeons.wildlife.apply_frame(state.wild_frame)
		if state.has("dungeon_options"):
			dungeon_menu.emit(state.dungeon_options)
		if state.has("dungeon_message"):
			expedition_note.emit(state.dungeon_message)
		return
	if state.has("campaign09"):
		_saga_ready = true
		var owner := own_player()
		if owner == null:
			_saga_pending = state.duplicate(true)
		else:
			_apply_campaign_packet(owner, state)
		return
	if state.has("academy_capability"):
		_academy_ready = state.academy_capability == true
		_academy_bridge = state.get("bridge", false) == true
		_update_academy_bridge(_academy_bridge)
		return
	if state.has("academy_bridge") and _academy_ready:
		_academy_bridge = state.academy_bridge == true
		_update_academy_bridge(_academy_bridge)
		return
	if state.has("resident_capability"):
		_resident_available = state.resident_capability == true
		return
	if state.has("residents"):
		if population != null and _resident_available:
			population.receive(state.residents)
			population.receive_performances(state.get("resident_performance", {}))
		return
	if state.has("combat_events"):
		for event: Dictionary in state.combat_events:
			if event.get("kind") == "actor_pose":
				_receive_hero_pose(event)
			combat_visual.emit(event)
		return
	if state.has("hero_styles"):
		_receive_hero_styles(state.hero_styles)
		return
	if state.has("combat_state"):
		_apply_combat_state(state.combat_state, state.get("combat_classes", {}))
		return
	if state.has("world_clock"):
		_clock_probe_supported = state.get("world_clock_probe", false) == true
		_frontier_ready = state.get("frontier_ready", false) == true
		_city_ready = state.get("city_ready", false) == true
		var clock: Variant = state.world_clock
		if _clock_probe_best < 0 and clock is float and is_finite(clock) and clock >= 0.0:
			_world_clock_origin = clock
			_world_clock_received = Time.get_ticks_msec()
		var marks: Variant = state.get("world_marks")
		if marks is Dictionary:
			_world_marks = marks
			var owner := own_player()
			if owner != null:
				owner.restore_exploration(marks)
		var owner := own_player()
		var resident_journal: Variant = state.get("resident_journal")
		if _resident_available and resident_journal is Dictionary:
			if owner == null:
				_queued_resident_journal = resident_journal.duplicate()
			else:
				_apply_resident_journal(owner, resident_journal)
		var result: Variant = state.get("world_result")
		if result is Dictionary and not result.is_empty():
			exploration_feedback.emit(result)
		return
	var actor := own_player()
	if actor == null:
		queued_bag = state
		return
	queued_bag = {}
	actor.restore_bag(state)
	_set_replica_vitals(actor, owner_combat_view.get("vitals", state.get("vitals")))
	bag_changed.emit()

func _set_replica_vitals(actor: Explorer, vitals: Variant) -> void:
	if actor != null and vitals is Vector3 and vitals.is_finite():
		actor.replica_vitals = vitals

func expedition_message(actor: CharacterBody3D, message: String) -> void:
	if mode == Mode.SOLO:
		expedition_note.emit(message)
	elif mode == Mode.SERVER:
		var id := roster.peer_for(actor as Explorer)
		if identity.registered.has(id):
			client_expedition_note.rpc_id(id, message)

@rpc("authority", "call_remote", "reliable", 2)
func client_expedition_note(message: String) -> void:
	if mode == Mode.CLIENT:
		expedition_note.emit(message)

func leave_server() -> void:
	var active_peer := multiplayer.multiplayer_peer
	if mode != Mode.CLIENT or active_peer == null:
		return
	connected = false
	if active_peer is WebSocketMultiplayerPeer:
		var socket: WebSocketPeer = active_peer.get_peer(1)
		if socket != null and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
			socket.close(1000, "Saída da sessão")
			var deadline := Time.get_ticks_msec() + 600
			while socket.get_ready_state() != WebSocketPeer.STATE_CLOSED and Time.get_ticks_msec() < deadline:
				await get_tree().process_frame
	if multiplayer.multiplayer_peer == active_peer:
		active_peer.close()
		multiplayer.multiplayer_peer = null

func request_advanced(code: int) -> void:
	if mode == Mode.SOLO:
		_enqueue_advanced(1, code)
	elif mode == Mode.CLIENT and connected and owner_combat_view.get("available", false):
		receive_action.rpc_id(1, code)

func perform_advanced(id: int, code: int) -> bool:
	if mode == Mode.CLIENT or (mode == Mode.SERVER and not identity.registered.has(id)):
		return false
	if code == 0 or code in range(StageCombat.CAST_FIRST, StageCombat.PARRY + 1):
		workshop.cancel(id)
	if code == 0:
		return attack(id)
	var actor: Explorer = players.get(id)
	if actor != null and code >= StageCombat.CAST_FIRST and code <= StageCombat.PARRY:
		actor.set_mounted(false)
	return stage_combat.run(id, actor, code, quests.lessons.get(id))

func advanced_view(id: int) -> Dictionary:
	var actor: Explorer = players.get(id)
	return stage_combat.view(id, actor, quests.lessons.get(id)) if actor != null else {}

func _enqueue_advanced(id: int, code: int) -> void:
	var pending: Array = _advanced_queue.get_or_add(id, [])
	if pending.size() < 6:
		pending.append(code)

func _run_advanced_queue() -> void:
	var commands := _advanced_queue.duplicate()
	_advanced_queue.clear()
	for id: int in commands:
		var actor: Explorer = players.get(id)
		if actor == null or actor.health <= 0:
			continue
		var buffered := false
		for code: int in commands[id]:
			if code == 0:
				var remaining := advanced.next_basic_in(actor)
				if remaining > 0.0 and remaining <= .14:
					buffered = true
					continue
				buffered = false
			perform_advanced(id, code)
		if buffered:
			_enqueue_advanced(id, 0)

func _workshop_cue(peer: int, variant: StringName) -> void:
	var worker: Explorer = players.get(peer)
	if worker != null:
		_queue_combat_visual({"kind": "actor_pose", "peer": peer, "at": worker.global_position,
			"pose": "oficio" if variant != &"" else "encerrar_oficio", "variant": variant})

func _workshop_completed(peer: int, message: String, result: Dictionary) -> void:
	_workshop_equipped(peer)
	if mode == Mode.SERVER:
		_send_world_state(peer, players[peer], result)
		if result.is_empty():
			client_expedition_note.rpc_id(peer, message)
	elif result.is_empty():
		expedition_note.emit(message)
	else:
		exploration_feedback.emit(result)

func _workshop_equipped(peer: int) -> void:
	var actor: Explorer = players.get(peer)
	if actor == null:
		return
	_hero_styles_changed = true
	mark_progress(actor)
	if mode == Mode.SERVER:
		send_owner_state(peer, actor)
	else:
		bag_changed.emit()

func _on_respawn(actor: Explorer) -> void:
	workshop.cancel(roster.peer_for(actor))
	saga.close(roster.peer_for(actor))
	advanced.cancel_owned(actor)
	stage_combat.detach(roster.peer_for(actor))
	actor.set_mounted(false)

func _on_training_sample(id: int, event: String, first: float, second: float) -> void:
	stage_combat.observe(id, players.get(id), event, first, second, quests.lessons.get(id))

func _queue_combat_visual(event: Dictionary) -> void:
	if population != null and event.get("kind") in ["swing", "launch", "telegraph", "impact"]:
		var position: Variant = event.get("at")
		if position is Vector3:
			population.report_stress(position)
	if mode == Mode.SOLO:
		if event.get("kind") == "actor_pose":
			_receive_hero_pose(event)
		combat_visual.emit(event)
	elif _combat_events.size() < 96:
		_combat_events.append(event)

func _update_combat_replication(delta: float) -> void:
	if mode == Mode.SERVER and not _combat_events.is_empty():
		for id: int in advanced_peers:
			if not Transport.connected_peer(multiplayer.multiplayer_peer, id):
				continue
			var local_events: Array[Dictionary] = []
			for event in _combat_events:
				var origin: Vector3 = event.get("at", Vector3.ZERO)
				var supported: bool = event.get("kind") != "actor_pose" or _hero_peers.has(id)
				if supported and players[id].position.distance_squared_to(origin) <= 32.0 * 32.0:
					local_events.append(event)
			if not local_events.is_empty():
				apply_bag.rpc_id(id, {"combat_events": local_events})
		_combat_events.clear()
	_combat_state_elapsed += delta
	if _combat_state_elapsed < 0.15:
		return
	_combat_state_elapsed = 0.0
	if mode == Mode.SOLO:
		record_encounters(own_player())
		var view := advanced_view(1)
		if owner_combat_view != view:
			owner_combat_view = view
			combat_view_changed.emit(view)
		return
	if _hero_styles_changed:
		_hero_styles_changed = false
		var styles := _hero_payload()
		for id: int in _hero_peers:
			if Transport.connected_peer(multiplayer.multiplayer_peer, id):
				apply_bag.rpc_id(id, styles)
	var classes: Dictionary[int, String] = {}
	for id: int in identity.registered:
		record_encounters(players[id])
		var class_id := players[id].progression.definition.id
		if class_id in StageCombat.Catalog.selectable_classes:
			classes[id] = class_id
	for id: int in advanced_peers:
		if not Transport.connected_peer(multiplayer.multiplayer_peer, id):
			continue
		var payload := {"combat_state": advanced_view(id), "combat_classes": classes}
		if _sent_combat.get(id) != payload:
			_sent_combat[id] = payload
			apply_bag.rpc_id(id, payload)

func _apply_combat_state(view: Dictionary, classes: Dictionary) -> void:
	owner_combat_view = view
	_replica_classes = classes
	for id: int in players:
		players[id].set_class_appearance(classes.get(id, ""))
	_set_replica_vitals(own_player(), view.get("vitals"))
	combat_view_changed.emit(view)


func record_encounters(actor: Explorer) -> void:
	if actor == null:
		return
	var threats: Dictionary
	if Cistern.in_cistern(actor.position):
		threats = {"warden": [expedition.boss], "cistern_guard": expedition.guards}
	else:
		threats = {"sentinel": [sentinel]}
	for id: String in threats:
		var key := "bestiary_" + id
		if actor.exploration.has(key):
			continue
		for threat: Node3D in threats[id]:
			if threat.health <= 0 or (threat == expedition.boss and not expedition.boss.active):
				continue
			if actor.position.distance_squared_to(threat.position) <= 25.0:
				actor.exploration[key] = 1
				mark_progress(actor)
				break

func cities_available() -> bool:
	return mode == Mode.SOLO or _city_ready

func _apply_city_command(id: int, actor: Explorer, action: int, target: int) -> bool:
	if region_runtime == null or target < 0 or target >= 64 or (mode == Mode.SERVER and not _city_peers.has(id)):
		return false
	var plan := region_runtime.catalog.region_at(actor.position).city
	if plan == null:
		return false
	if action == City.TRANSIT:
		var destination := City.transit_destination(plan, actor.position, target)
		if destination == null or region_runtime.ensure_mounted(destination.id) == null:
			return false
		_relocate(actor, destination.center + destination.ARRIVAL)
		return true
	if action == City.DOOR:
		var at := City.door_destination(plan, actor.position, target)
		if not at.is_finite():
			return false
		# Preserve other occupied rooms while mounting the arrival floor before movement.
		var occupied: Array[Vector3] = [at]
		for member: Explorer in players.values():
			if member != actor and region_runtime.catalog.region_at(member.position).city == plan:
				occupied.append(member.position)
		region_runtime.stream_scene(plan.id, occupied)
		_relocate(actor, at)
		return true
	var lot := target / City.OPTIONS if action == City.ANSWER else target
	if not City.activity_at(plan, actor.position, lot):
		return false
	var lesson: Irrigation = quests.lessons.get(id)
	if lesson == null:
		return false
	var kind: String = plan.lots[lot].kind
	var result := {"city": plan.id, "lot": lot, "open": action == City.READ}
	if action in [City.ANSWER, City.SERVICE]:
		var now := Time.get_ticks_msec()
		var station_command := Vector2i(id, action)
		if now - _city_station_at.get(station_command, -1000) < 200:
			return false
		_city_station_at[station_command] = now
		if action == City.ANSWER:
			result.merge(City.Lessons.answer(lesson.learning, kind, target % City.OPTIONS))
			if result.get("changed", false):
				mark_progress(actor)
		else:
			var service := _city_service(id, actor, kind)
			if service.is_empty():
				return false
			result["service"] = true
			result["message"] = service
	else:
		result["mastered"] = lesson.learning.mastered("city_" + kind)
		broadcast_pose(id, &"interagir")
	if mode == Mode.SERVER:
		_send_world_state(id, actor, result)
	else:
		exploration_feedback.emit(result)
	return true

func _brew_dye(id: int, actor: Explorer, leaves: int) -> Dictionary:
	if actor.bag.count("mist_leaf") < leaves:
		return {"changed": false, "message": "A operação requer %d Folha(s) de Bruma." % leaves}
	if not actor.bag.give(Appearance.DYE):
		return {"changed": false, "message": "A bolsa já contém o máximo de Tinta de Bruma."}
	actor.bag.take("mist_leaf", leaves)
	broadcast_pose(id, &"fabricar" if leaves == 1 else &"interagir")
	mark_progress(actor)
	if mode == Mode.SERVER:
		send_owner_state(id, actor)
	else:
		bag_changed.emit()
	return {"changed": true, "message": "Tinta de Bruma preparada." if leaves == 1 else "Troca concluída. Tinta de Bruma recebida."}

func _city_service(id: int, actor: Explorer, kind: String) -> String:
	match kind:
		"inn":
			actor.reset_vitals()
			return "Você descansou. Vida, mana e energia foram recuperadas."
		"infirmary":
			actor.health = actor.max_health()
			return "O atendimento recuperou sua vida."
		"workshop":
			return _brew_dye(id, actor, 1).message
		"market":
			return _brew_dye(id, actor, 2).message
	return ""

func residents_available() -> bool:
	return mode == Mode.SOLO or _resident_available

func _close_resident_dialogue(id: int) -> void:
	var code := resident_dialogue.current(id)
	resident_dialogue.close(id)
	if code == 0 or population == null:
		return
	for other: int in resident_dialogue.conversations:
		if resident_dialogue.current(other) == code and resident_dialogue.is_open(other, _resident_time):
			return
	population.perform(code, ResidentPerformance.farewell())

func _tick_residents(delta: float) -> void:
	if population == null or region_runtime == null:
		return
	_resident_time += delta
	var by_city: Dictionary = {}
	var speakers: Dictionary = {}
	for id in players:
		var walker: Explorer = players[id]
		var region := region_runtime.catalog.region_at(walker.position)
		if region.city == null:
			_close_resident_dialogue(id)
			continue
		var anchors: Array = by_city.get_or_add(region.id, [])
		anchors.append(walker.position)
		if not resident_dialogue.is_open(id, _resident_time):
			_close_resident_dialogue(id)
			continue
		var code := resident_dialogue.current(id)
		if population.can_speak(code, walker.position, region.id):
			if not speakers.has(code):
				speakers[code] = walker.position
		else:
			_close_resident_dialogue(id)
	var epoch := float(resident_clock.call()) if resident_clock.is_valid() else world_epoch()
	population.tick(delta, epoch, by_city, speakers, archive_open)
	if mode != Mode.SERVER:
		return
	_resident_elapsed += delta
	if _resident_elapsed < Population.SEND_INTERVAL:
		return
	_resident_elapsed = 0.0
	_resident_round = (_resident_round + 1) % 8
	for id in _resident_peers:
		if not Transport.connected_peer(multiplayer.multiplayer_peer, id) or not players.has(id):
			continue
		var walker: Explorer = players[id]
		var city := region_runtime.catalog.region_at(walker.position).id
		var frame := population.snapshot(walker.position, city)
		var performance := population.performances(frame)
		if _resident_round == 0 or _resident_packets.get(id, PackedFloat32Array()) != frame or _resident_performance.get(id, {}) != performance:
			_resident_packets[id] = frame
			_resident_performance[id] = performance
			apply_bag.rpc_id(id, {"residents": frame, "resident_performance": performance})

func _apply_resident_command(id: int, actor: Explorer, action: int, target: int) -> bool:
	if region_runtime == null or population == null or target < 0 or target > 2048 		or (mode == Mode.SERVER and not _resident_peers.has(id)):
		return false
	if action == Residents.CLOSE:
		_close_resident_dialogue(id)
		return true
	var now := Time.get_ticks_msec()
	if mode == Mode.SERVER and now - _resident_action_at.get(id, -1000) < 130:
		return false
	var code := target
	if action == Residents.CHOOSE:
		code = target / Residents.CHOICES
	elif action == Residents.TRIAL:
		code = target / 2
	var citizen := Residents.Catalog.find(code)
	var region := region_runtime.catalog.region_at(actor.position)
	if citizen.is_empty() or citizen.region != region.id:
		return false
	if action not in [Residents.OBSERVE, Residents.TRIAL] and not population.can_speak(code, actor.position, region.id):
		_close_resident_dialogue(id)
		return false
	var lesson: Irrigation = quests.lessons.get(id)
	var result: Dictionary
	match action:
		Residents.OPEN:
			var climate := population.climate_for(region.city)
			result = resident_dialogue.open(id, citizen, actor, float(climate.get("hour", 12.0)), climate,
				archive_open, _resident_time)
		Residents.CHOOSE:
			if lesson == null:
				return false
			result = resident_dialogue.select(id, target % Residents.CHOICES, citizen, actor, lesson.learning,
				archive_open, _resident_time)
		Residents.OBSERVE, Residents.TRIAL:
			if lesson == null:
				return false
			result = Residents.observe(actor, lesson.learning, citizen, target % 2 if action == Residents.TRIAL else -1)
	if result.is_empty():
		return false
	if result.has("performance"):
		population.perform(code, result.performance)
	_resident_action_at[id] = now
	if result.get("changed", false):
		mark_progress(actor)
		if mode == Mode.SERVER:
			send_owner_state(id, actor)
		else:
			bag_changed.emit()
	if mode == Mode.SERVER:
		_send_world_state(id, actor, result)
	else:
		exploration_feedback.emit(result)
	return true


func _apply_resident_journal(owner: Explorer, journal: Dictionary) -> void:
	for key: Variant in journal:
		if key is String and key.begins_with("resident_") and journal[key] is int:
			owner.missions.set_stage(key, journal[key])

func academy_available() -> bool:
	return mode == Mode.SOLO or _academy_ready

func _on_academy_mounted(id: String, geometry: Node3D) -> void:
	if id == AcademyGround.ID:
		(geometry as Campus).set_bridge(_academy_bridge if mode == Mode.CLIENT else academy.bridge_open)

func _update_academy_bridge(enabled: bool) -> void:
	if region_runtime == null:
		return
	var geometry := region_runtime.get_scene(AcademyGround.ID) as Campus
	if is_instance_valid(geometry):
		geometry.set_bridge(enabled)

func _apply_academy(id: int, actor: Explorer, action: int, target: int) -> bool:
	if region_runtime == null or target < 0 or target >= Academy.MAX_COMMAND or (mode == Mode.SERVER and not _academy_peers.has(id)):
		return false
	if action == Academy.COOPERATE:
		var role := target / Academy.STRIDE
		if role not in [0, 1] or not AcademyGround.close(actor.position,
			AcademyGround.CREW_NORTH if role == 0 else AcademyGround.CREW_SOUTH):
			return false
	var index := Vector2i(id, action)
	var now := Time.get_ticks_msec()
	var interval := 200 if action in [Academy.OPEN, Academy.RUN, Academy.COOPERATE] else 65
	if mode == Mode.SERVER and now - _academy_rate.get(index, -1000) < interval:
		return false
	_academy_rate[index] = now
	if action == Academy.TRAVEL:
		if target == AcademyGround.GATE_ROUTE and Academy.entry_available(actor.position):
			if region_runtime.ensure_mounted(AcademyGround.ID) == null:
				return false
			_relocate(actor, AcademyGround.ARRIVAL)
			return true
		if target == AcademyGround.RETURN_ROUTE and AcademyGround.close(actor.position, AcademyGround.RETURN_POST):
			if region_runtime.ensure_mounted(Academy.Town.id) == null:
				return false
			_relocate(actor, Academy.Town.center + Academy.Town.ARRIVAL)
			return true
		return false
	if action == Academy.COOPERATE:
		return _apply_academy_team(id, actor, target)
	var lesson: Irrigation = quests.lessons.get(id)
	if lesson == null:
		return false
	var code := Academy.command_code(target) if action == Academy.RUN else target
	if not Academy.at_station(code, actor.position, lesson.completed, actor.bag.map_stage):
		return false
	if action != Academy.OPEN and code != academy.current(id):
		return false
	var result: Dictionary
	match action:
		Academy.OPEN:
			result = academy.open(id, code, lesson.learning)
		Academy.RUN:
			result = academy.perform(id, target, lesson.learning)
		Academy.PRACTICE:
			result = academy.practice(id, lesson.learning)
	return _send_academy_result(id, actor, result)

func _apply_academy_team(id: int, actor: Explorer, target: int) -> bool:
	var present: Dictionary = {}
	for peer in players:
		if players[peer].health > 0:
			present[peer] = players[peer].position
	var result := academy.contribute(id, target / Academy.STRIDE, actor.position, target % Academy.STRIDE,
		float(Time.get_ticks_msec()) / 1000.0, present, mode == Mode.SOLO)
	if result.is_empty():
		return false
	if result.has("team"):
		_update_academy_bridge(true)
		for peer in _academy_peers:
			if Transport.connected_peer(multiplayer.multiplayer_peer, peer):
				apply_bag.rpc_id(peer, {"academy_bridge": true})
		for peer: int in result.team:
			var lesson: Irrigation = quests.lessons.get(peer)
			if lesson != null and not lesson.learning.mastered(Academy.Curriculum.CREW):
				lesson.learning.attempt(Academy.Curriculum.CREW, Academy.Curriculum.CREW_EVIDENCE, true,
					"Um explorador em cada margem. Forças e momentos em equilíbrio.")
				mark_progress(players[peer])
			_send_academy_result(peer, players[peer], {"crew": true, "text": result.text})
		return true
	return _send_academy_result(id, actor, result)

func _send_academy_result(id: int, actor: Explorer, result: Dictionary) -> bool:
	if result.is_empty():
		return false
	if result.get("changed", false):
		mark_progress(actor)
	if mode == Mode.SERVER:
		_send_world_state(id, actor, result)
	else:
		exploration_feedback.emit(result)
	return true

func campaign_available() -> bool:
	return mode == Mode.SOLO or _saga_ready

func _apply_campaign(id: int, actor: Explorer, action: int, target: int) -> bool:
	var lesson: Irrigation = quests.lessons.get(id)
	if lesson == null or (mode == Mode.SERVER and not _saga_peers.has(id)):
		return false
	var now := Time.get_ticks_msec()
	var rate_key := Vector2i(id, action)
	if mode == Mode.SERVER and now - _saga_rate.get(rate_key, -1000) < 100:
		return false
	_saga_rate[rate_key] = now
	var reply := saga.command(id, actor, action, target, lesson.learning, mode == Mode.SERVER, players)
	if reply.is_empty():
		return false
	if reply.has("partner"):
		var partner: int = reply.partner
		_send_campaign(partner, players[partner], reply.partner_reply)
		reply.erase("partner")
		reply.erase("partner_reply")
	_send_campaign(id, actor, reply)
	return true

func _send_campaign(id: int, actor: Explorer, reply: Dictionary = {}) -> void:
	if reply.get("changed", false):
		mark_progress(actor)
		if mode == Mode.SERVER:
			send_owner_state(id, actor)
		else:
			bag_changed.emit()
	if mode == Mode.SOLO:
		campaign_page.emit(reply)
		return
	var stages := {}
	var learning := {}
	for key: String in actor.missions.encode():
		if Saga.Catalog.find(key) is SagaEpisode:
			stages[key] = actor.missions.stage(key)
	var lesson := quests.lessons[id]
	for key: String in lesson.learning.encode():
		if key.begins_with("campaign_"):
			learning[key] = lesson.learning.status(key)
			learning[key].recent = []
	apply_bag.rpc_id(id, {"campaign09": true, "campaign_stages": stages,
		"campaign_choices": actor.campaign_choices, "campaign_learning": learning, "campaign_page": reply})

func _apply_campaign_packet(actor: Explorer, packet: Dictionary) -> void:
	var stages: Dictionary = packet.campaign_stages
	for mission in Saga.Catalog.definitions:
		if mission is SagaEpisode:
			actor.missions.set_stage(mission.id, int(stages.get(mission.id, 0)))
	actor.campaign_choices = packet.campaign_choices.duplicate()
	campaign_learning.emit(packet.campaign_learning)
	if not packet.campaign_page.is_empty():
		campaign_page.emit(packet.campaign_page)

func dungeons_available() -> bool:
	return mode == Mode.SOLO or _dungeon_ready

func _apply_dungeon(id: int, actor: Explorer, action: int, target: int) -> bool:
	if mode == Mode.SERVER and not _dungeon_peers.has(id):
		return false
	var result := dungeons.command(id, actor, action, target)
	if result.is_empty():
		return false
	if mode == Mode.SERVER:
		var payload := {"dungeons10": true}
		if result.has("message"):
			payload.dungeon_message = result.message
		if result.has("portal"):
			payload.dungeon_options = result
		apply_bag.rpc_id(id, payload)
	elif result.has("portal"):
		dungeon_menu.emit(result)
	else:
		expedition_note.emit(result.message)
	return true

func _equip_expedition(id: int, actor: Explorer, index: int) -> bool:
	if (mode == Mode.SERVER and not _dungeon_peers.has(id)) or index not in range(Dungeons.GEAR.size()):
		return false
	var key: String = Dungeons.GEAR[index]
	var item := actor.bag.item_definition(key)
	if item == null or actor.bag.count(key) == 0:
		return false
	if actor.bag.equipped_item(item.equipment_slot) == key:
		actor.bag.unequip(item.equipment_slot)
	elif not actor.bag.equip(key):
		return false
	mark_progress(actor)
	if mode == Mode.SERVER:
		send_owner_state(id, actor)
	else:
		bag_changed.emit()
	return true

func _update_dungeon_replication(delta: float) -> void:
	if mode != Mode.SERVER:
		return
	_dungeon_elapsed += delta
	if _dungeon_elapsed < .12:
		return
	_dungeon_elapsed = 0.0
	for id: int in _dungeon_peers:
		if Transport.connected_peer(multiplayer.multiplayer_peer, id):
			_send_dungeon_frame(id)

func _send_dungeon_frame(id: int) -> void:
	var frame := dungeons.packet(id)
	var actor: Explorer = players.get(id)
	var wild: Array[Dictionary] = []
	if frame.is_empty() and actor != null:
		wild = dungeons.wildlife.frame(actor.position)
	var packet := {"dungeons10": true, "dungeon_frame": frame, "wild_frame": wild}
	if _dungeon_frames.get(id, {}) != packet:
		_dungeon_frames[id] = packet.duplicate(true)
		apply_bag.rpc_id(id, packet)

func _relocate_dungeon_member(id: int, at: Vector3) -> void:
	var actor: Explorer = players.get(id)
	if actor == null:
		return
	if region_runtime != null:
		region_runtime.prepare_position(at)
	_relocate(actor, at)
	if mode == Mode.SERVER and _dungeon_peers.has(id):
		_send_dungeon_frame(id)

func _respawn_position(id: int) -> Vector3:
	var run := dungeons.run_for(id)
	return run.checkpoint() if run != null else spawn_position(0)

func _dungeon_impact(id: int, source: Node3D, damage: int) -> void:
	var actor: Explorer = players.get(id)
	if actor != null and actor.health > 0 and actor.dash_left <= .0:
		advanced.dungeon_receive_attack(actor, source, damage, dungeons.run_for(id) != null)

func _dungeon_observe(id: int, species_id: String) -> void:
	var actor: Explorer = players.get(id)
	var key := "bestiary_" + species_id
	if actor != null and not actor.exploration.has(key):
		actor.exploration[key] = 1
		mark_progress(actor)

func _dungeon_award(id: int, items: PackedStringArray, experience: int, achievement: String) -> void:
	var actor: Explorer = players.get(id)
	if actor == null:
		return
	var marker := "achievement_" + achievement
	if achievement == "margem_oculta" and actor.exploration.has(marker):
		return
	var names := PackedStringArray()
	for key: String in items:
		var item := actor.bag.item_definition(key)
		if item != null and actor.bag.give(key):
			names.append(item.title)
	actor.experience += experience
	if not achievement.is_empty():
		actor.exploration[marker] = 1
	mark_progress(actor)
	if mode == Mode.SERVER:
		send_owner_state(id, actor)
	else:
		bag_changed.emit()
	if not names.is_empty():
		expedition_message(actor, "+%d XP · %s" % [experience, ", ".join(names)])

func _dungeon_studied(id: int, weights: Vector2i, expected: Vector3i, grounding: bool) -> void:
	var actor: Explorer = players.get(id)
	var lesson: Irrigation = quests.lessons.get(id)
	if actor == null or lesson == null:
		return
	if grounding:
		lesson.learning.recognize(Balance.ID, Balance.GROUNDED)
	else:
		Balance.record_attempt(lesson.learning, weights.x, weights.y, expected)
	mark_progress(actor)
