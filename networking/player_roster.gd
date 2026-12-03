extends RefCounted

signal respawning(actor: CharacterBody3D)

const Explorer = preload("res://characters/explorer.gd")
const Regions = preload("res://world/regions/catalog.tres")
const INPUT_TIMEOUT_MS := 300
const SNAPSHOT_SIZE := 16

var respawn_at: Callable
var players: Dictionary[int, Explorer] = {}
var aliases: Dictionary[int, String] = {}
var _peers_by_actor: Dictionary[int, int] = {}
var inputs: Dictionary[int, Vector2] = {}
var input_times: Dictionary[int, int] = {}
var guards: Dictionary[int, bool] = {}
var running: Dictionary[int, bool] = {}

func add(id: int, actor: Explorer) -> void:
	players[id] = actor
	_peers_by_actor[actor.get_instance_id()] = id

func peer_for(actor: Explorer) -> int:
	return _peers_by_actor.get(actor.get_instance_id(), 0)

func remove(id: int) -> void:
	var actor := players[id]
	_peers_by_actor.erase(actor.get_instance_id())
	players.erase(id)
	aliases.erase(id)
	inputs.erase(id)
	input_times.erase(id)
	guards.erase(id)
	running.erase(id)

static func spawn_position(index: int) -> Vector3:
	return Regions.find(Regions.fallback_id).spawn + Vector3(0.85 * (index % 3), 0, 1.0 * floori(index / 3.0))

func set_input(id: int, direction: Vector2, guard: bool = false, run: bool = false) -> void:
	if players.has(id) and direction.is_finite():
		inputs[id] = direction.limit_length()
		guards[id] = guard
		running[id] = run
		input_times[id] = Time.get_ticks_msec()

func simulate(delta: float, solo: bool) -> void:
	var now := Time.get_ticks_msec()
	for id: int in players:
		var direction: Vector2 = inputs.get(id, Vector2.ZERO)
		var has_input: bool = solo or now - input_times.get(id, 0) <= INPUT_TIMEOUT_MS
		var actor := players[id]
		actor.guarding = has_input and guards.get(id, false)
		actor.sprinting = has_input and running.get(id, false)
		if actor.health == 0:
			respawning.emit(actor)
			actor.position = respawn_at.call(id) if respawn_at.is_valid() else Regions.find(Regions.fallback_id).spawn
			actor.velocity = Vector3.ZERO
			actor.dash_left = 0.0
			actor.combat_dash_speed = 0.0
			actor.reset_physics_interpolation()
			actor.health = actor.max_health()
			actor.guard_weight = 0.0
		actor.simulate(direction if has_input else Vector2.ZERO, delta)

func interpolate(delta: float) -> void:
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

func validate_snapshot(snapshot: Dictionary, limit: int) -> bool:
	if snapshot.size() > limit:
		return false
	for id: Variant in snapshot:
		if id is not int or id <= 0:
			return false
		var frame: Variant = snapshot[id]
		if frame is not PackedFloat32Array or frame.size() != SNAPSHOT_SIZE:
			return false
		for field: float in frame:
			if not is_finite(field):
				return false
	return true

static func encode(actor: Explorer) -> PackedFloat32Array:
	var flags := int(actor.guarding) | (int(actor.trail_step) << 1) | (int(actor.bells_completed) << 2) | (int(actor.mounted) << 3)
	return PackedFloat32Array([
		actor.position.x, actor.position.y, actor.position.z, actor.heading.x, actor.heading.z,
		actor.motion, actor.dash_cooldown, actor.attack_cooldown, actor.magic_cooldown,
		actor.health, actor.mana, actor.energy, actor.kit, actor.quest_stage, actor.experience, flags,
	])

static func apply(actor: Explorer, state: PackedFloat32Array, position_at: Vector3) -> bool:
	actor.replica_position = position_at
	actor.replica_heading = Vector3(state[3], 0, state[4])
	actor.motion = state[5]
	actor.dash_cooldown = state[6]
	actor.attack_cooldown = state[7]
	actor.magic_cooldown = state[8]
	var next_health := int(state[9])
	if actor.health > next_health and not actor.react_pose_active():
		actor.play_pose(&"derrota" if next_health == 0 else &"dano")
	actor.health = next_health
	actor.mana = state[10]
	actor.energy = state[11]
	actor.imprint(int(state[12]))
	actor.experience = int(state[14])
	var flags := int(state[15])
	actor.guarding = (flags & 1) != 0
	actor.trail_step = (flags & 2) != 0
	actor.bells_completed = (flags & 4) != 0
	actor.set_mounted((flags & 8) != 0)
	var next_stage := int(state[13])
	if actor.quest_stage == next_stage:
		return false
	actor.quest_stage = next_stage
	return true
