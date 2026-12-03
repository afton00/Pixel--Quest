extends Node3D

signal relocate(peer: int, at: Vector3)
signal impact(peer: int, source: Node3D, damage: int)
signal observe(peer: int, key: String)
signal award(peer: int, loot: PackedStringArray, experience: int, achievement: String)
signal studied(peer: int, weights: Vector2i, expected: Vector3i, grounding: bool)

const Wildlife = preload("res://world/dungeons/wildlife.gd")
const Plan = preload("res://world/dungeons/layout.gd")
const Run = preload("res://world/dungeons/run.gd")
const Enemy = preload("res://combat/creatures/enemy.gd")
const Catalog = preload("res://combat/creatures/catalog.tres")
const Geo = preload("res://world/geometry.gd")
const HELLO := 198
const LOBBY := 32
const CREATE := 33
const JOIN := 34
const INTERACT := 35
const TRAIN := 36
const EQUIP := 37
const ACTIONS := [LOBBY, CREATE, JOIN, INTERACT, TRAIN]
const GEAR := ["ressonancia_lamina", "ressonancia_couraca", "ressonancia_condutor"]
const DELAY_MS := 125

var _rooms: Dictionary[int, Run] = {}
var _by_peer: Dictionary[int, int] = {}
var _by_slot: Dictionary[int, int] = {}
var _requests: Dictionary[Vector2i, int] = {}
var _fresh_id := 0
var draw := false
var online := false
var replica: Run
var wildlife := Wildlife.new()

func configure(visible_models: bool, multiplayer_active: bool) -> void:
	draw = visible_models
	online = multiplayer_active
	add_child(wildlife)
	wildlife.draw = draw
	wildlife.impact.connect(impact.emit)
	wildlife.observe.connect(observe.emit)
	wildlife.award.connect(award.emit)
	if draw:
		const WARM := Color("#fbd296")
		for portal in [Plan.GALLERY, Plan.CISTERN, Plan.TRIAL]:
			var at := Plan.entry(portal)
			var signs := Geo.new()
			signs.cylinder(self, at + Vector3.UP * .10, .41, .25, Color("#587d80"))
			signs.rock(self, at + Vector3.UP * .43, Vector3(.46, .61, .46), WARM)
			var marker := Geo.marker(self, at + Vector3.UP * 1.34, Plan.TITLES[portal], WARM)
			marker.visibility_range_end = 12.0

func run_for(peer: int) -> Run:
	return _rooms.get(_by_peer.get(peer, 0))

func has_active_runs() -> bool:
	return not _rooms.is_empty()

func same_space(a: int, b: int) -> bool:
	return _by_peer.get(a, 0) == _by_peer.get(b, 0)

func run_at(at: Vector3) -> Run:
	return _rooms.get(_by_slot.get(Plan.slot_at(at), 0))

func targets(at: Vector3) -> Array[Node3D]:
	var matches: Array[Node3D] = []
	var run := run_at(at)
	if run == null:
		return wildlife.targets(at)
	if not run.active():
		return matches
	for unit: Enemy in run.enemies.values():
		if unit.health > 0:
			matches.append(unit)
	return matches

func hit(peer: int, actor: CharacterBody3D, enemy: Enemy, amount: int) -> int:
	var run := run_for(peer)
	if run == null:
		return enemy.hit_by(peer, actor, amount) if wildlife.can_hit(peer, actor, enemy) else 0
	if not run.active() or run != run_at(actor.global_position) or enemy.get_parent() != run:
		return 0
	var augmented: int = amount + actor.bag.equipment_attribute("expedition_damage")
	return enemy.hit_by(peer, actor, augmented)

func support(peer: int, actor: CharacterBody3D, ally: CharacterBody3D, credit: int) -> void:
	var run := run_for(peer)
	if run != null:
		run.support(peer, actor, ally, credit)

func command(peer: int, actor: CharacterBody3D, action: int, target: int) -> Dictionary:
	if actor == null or actor.health <= 0 or target < 0:
		return {}
	var run := run_for(peer)
	if run != null:
		if action != INTERACT:
			return {}
		return _interact(peer, run, target, actor.global_position)
	var portal := Plan.portal(actor.global_position)
	if portal < 0:
		return {}
	if portal == Plan.CISTERN and not actor.bag.cleared:
		return {"message": "Vença o Guardião das Marés e abra o tesouro para acessar o Arquivo Profundo."} if action == LOBBY else {}
	var rate_key := Vector2i(peer, action)
	var now := Time.get_ticks_msec()
	if online and now - _requests.get(rate_key, -DELAY_MS) < DELAY_MS:
		return {}
	_requests[rate_key] = now
	match action:
		LOBBY:
			return _options(portal)
		CREATE:
			if (target == Plan.RAID and portal == Plan.GALLERY and online) or (target == portal and target != Plan.TRIAL):
				return _create(peer, target, actor.global_position)
		TRAIN:
			if portal == Plan.TRIAL and target in range(Catalog.definitions.size()):
				return _create(peer, Plan.TRIAL, actor.global_position, Catalog.definitions[target].id)
		JOIN:
			if not online or portal == Plan.TRIAL:
				return {}
			run = _rooms.get(target)
			if run != null and _accessible(portal, run) and run.members.size() < run.capacity() and run.stage < 4:
				_enter(peer, run, actor.global_position)
				return {"message": "Você entrou em " + Plan.TITLES[run.kind] + "."}
	return {}

func _options(portal: int) -> Dictionary:
	var listings: Array[Dictionary] = []
	for run: Run in _rooms.values():
		if _accessible(portal, run) and run.members.size() < run.capacity() and run.stage < 4:
			listings.append({"id": run.id, "kind": run.kind, "size": run.members.size(), "stage": run.stage})
	return {"portal": portal, "groups": listings, "online": online}

static func _accessible(portal: int, run: Run) -> bool:
	return run.kind == portal or (portal == Plan.GALLERY and run.kind == Plan.RAID)

func _create(peer: int, mode: int, arrival: Vector3, specimen: String = "") -> Dictionary:
	if run_for(peer) != null:
		return {}
	for slot in Plan.MAX_CELLS:
		if _by_slot.has(slot):
			continue
		_fresh_id += 1
		var run := Run.new()
		run.name = "Expedicao%d" % _fresh_id
		add_child(run)
		run.setup(_fresh_id, slot, mode, draw, false, specimen)
		run.impact.connect(impact.emit)
		run.observe.connect(observe.emit)
		run.award.connect(award.emit)
		run.studied.connect(studied.emit)
		_by_slot[slot] = run.id
		_rooms[run.id] = run
		_enter(peer, run, arrival)
		return {"message": "Aguarde a entrada de outro explorador para iniciar o Concerto." if not run.active() else Plan.TITLES[mode]}
	return {"message": "As expedições desta sessão estão ocupadas."}

func _enter(peer: int, run: Run, arrival: Vector3) -> void:
	run.add_member(peer, arrival)
	_by_peer[peer] = run.id
	relocate.emit(peer, run.checkpoint() + Vector3(.46 * (run.members.size() - 1), 0, 0))

func _interact(peer: int, run: Run, target: int, at: Vector3) -> Dictionary:
	var rate_key := Vector2i(peer, INTERACT)
	var now := Time.get_ticks_msec()
	if online and now - _requests.get(rate_key, -DELAY_MS) < DELAY_MS:
		return {}
	var result := run.interact(peer, target, at)
	if result.is_empty():
		return {}
	_requests[rate_key] = now
	if result.get("leave", false):
		var return_to: Vector3 = run.members[peer] + Vector3(.15, .06, .36)
		detach(peer)
		relocate.emit(peer, return_to)
		return {"message": "Você retornou à entrada."}
	return result

func detach(peer: int) -> void:
	for action in ACTIONS:
		_requests.erase(Vector2i(peer, action))
	var run := run_for(peer)
	if run == null:
		return
	_by_peer.erase(peer)
	run.remove_member(peer)
	if run.members.is_empty():
		_rooms.erase(run.id)
		_by_slot.erase(run.slot)
		run.queue_free()

func update(delta: float, actors: Dictionary, eligible: Dictionary) -> void:
	wildlife.update(delta, actors, eligible)
	for run: Run in _rooms.values():
		run.update(delta, actors)

func packet(peer: int) -> Dictionary:
	var run := run_for(peer)
	return run.packet() if run != null else {}

func receive_frame(frame: Dictionary) -> void:
	if frame.is_empty():
		clear_replica()
		return
	if replica == null or replica.id != frame.id:
		clear_replica()
		replica = Run.new()
		add_child(replica)
		replica.setup(frame.id, frame.slot, frame.kind, true, true, frame.specimen)
	replica.receive_frame(frame)

func clear_replica() -> void:
	if is_instance_valid(replica):
		replica.queue_free()
	replica = null
