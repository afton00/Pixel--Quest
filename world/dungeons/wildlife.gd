extends Node3D

signal impact(peer: int, source: Node3D, damage: int)
signal observe(peer: int, key: String)
signal award(peer: int, loot: PackedStringArray, experience: int, achievement: String)

const Enemy = preload("res://combat/creatures/enemy.gd")
const Plan = preload("res://world/dungeons/layout.gd")
const Catalog = preload("res://combat/creatures/catalog.tres")
const Cue = preload("res://combat/creatures/telegraph.gd")
const Territories = preload("res://world/dungeons/wildlife_catalog.tres")
const Regions = preload("res://world/regions/catalog.tres")
const Forest = preload("res://world/forest/primordial_layout.gd")
const WAKE_DISTANCE := 17.0 * 17.0
const DESPAWN_DISTANCE := 23.0 * 23.0
const RETURN_SECONDS := 72.0

var actors: Dictionary
var peers: Dictionary
var draw := false
var units: Dictionary[int, Enemy] = {}
var _retired: Dictionary[int, float] = {}
var _clock := 0.0
var _scan_wait := 0.0
var _observers: Dictionary[int, bool] = {}

func update(delta: float, players: Dictionary, eligible: Dictionary) -> void:
	actors = players
	peers = eligible
	_clock += delta
	_scan_wait -= delta
	if _scan_wait <= 0:
		_scan_wait = .52
		_scan()
	for unit: Enemy in units.values():
		unit.update(delta, actors, _observers)

func _scan() -> void:
	_observers.clear()
	for id: int in peers:
		var actor: CharacterBody3D = actors.get(id)
		if actor != null and Plan.slot_at(actor.global_position) < 0:
			_observers[id] = true
	for cluster in Territories.habitats.size():
		var habitat: Dictionary = Territories.habitats[cluster]
		var center: Vector3 = habitat.at
		var nearest := INF
		for id: int in _observers:
			var actor: CharacterBody3D = actors[id]
			if Regions.region_at(actor.position).id == habitat.region:
				nearest = minf(nearest, _flat_distance_squared(actor.position, center))
		for ordinal in habitat.species.size():
			var serial: int = 1 + cluster * 4 + ordinal
			if units.has(serial):
				var unit := units[serial]
				if nearest > DESPAWN_DISTANCE or (unit.health == 0 and _retired.get(serial, 0.0) <= _clock):
					units.erase(serial)
					unit.queue_free()
			elif nearest <= WAKE_DISTANCE and _retired.get(serial, 0.0) <= _clock:
				_spawn(serial, habitat, ordinal)
	for unit: Enemy in units.values():
		if unit.health <= 0:
			continue
		for id: int in _observers:
			var actor: CharacterBody3D = actors[id]
			if actor.position.distance_squared_to(unit.position) <= 38.0 and unit.sight_clear(actor.position):
				observe.emit(id, unit.species.id)

func _spawn(serial: int, habitat: Dictionary, ordinal: int) -> void:
	var at: Vector3 = habitat.at + Vector3(1.9 * ordinal, 0, 1.45 * ordinal)
	var region := Regions.find(habitat.region)
	if region.landscape != null:
		at.y = region.landscape.elevation(region.landscape.local_at(at))
	elif region.id == "primordial_forest":
		at.y = Forest.ground_height(Vector2(at.x, at.z))
	var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * .48, at - Vector3.UP * .55, 1)
	var found := get_world_3d().direct_space_state.intersect_ray(ray)
	if found.is_empty() or found.normal.y < .66:
		return
	var unit := Enemy.new()
	add_child(unit)
	unit.setup(Catalog.find(habitat.species[ordinal]), found.position + Vector3.UP * .035, serial, draw)
	unit.strike.connect(_strike)
	unit.defeated.connect(_defeated)
	units[serial] = unit

func _strike(unit: Enemy, pattern: Dictionary) -> void:
	if unit.species.behavior == "pack" and is_instance_valid(unit.focus_target):
		for ally: Enemy in units.values():
			if ally != unit and ally.global_position.distance_squared_to(unit.global_position) < 34.0:
				ally.alert(unit.focus_target, 9.0)
	for id: int in _observers:
		var actor: CharacterBody3D = actors.get(id)
		if actor != null and actor.health > 0 and Cue.contains(pattern, actor.global_position) and unit.sight_clear(actor.global_position):
			impact.emit(id, unit, int(pattern.damage))

func _defeated(unit: Enemy, contributions: Dictionary) -> void:
	_retired[unit.serial] = _clock + RETURN_SECONDS
	for peer: int in contributions:
		if not _observers.has(peer) or contributions[peer] < 6:
			continue
		observe.emit(peer, unit.species.id)
		award.emit(peer, PackedStringArray([unit.species.material_item]), unit.species.experience, "victory_" + unit.species.id)

func can_hit(peer: int, actor: CharacterBody3D, target: Enemy) -> bool:
	return target.get_parent() == self and peers != null and peers.has(peer) and Plan.slot_at(actor.global_position) < 0

func targets(at: Vector3) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for unit: Enemy in units.values():
		if unit.health > 0 and unit.global_position.distance_squared_to(at) < 20.0 * 20.0:
			result.append(unit)
	return result

func near(at: Vector3, distance: float) -> Enemy:
	var result: Enemy
	var closest := distance * distance
	for unit: Enemy in units.values():
		if unit.health > 0 and unit.global_position.distance_squared_to(at) < closest:
			result = unit
			closest = unit.global_position.distance_squared_to(at)
	return result

func frame(at: Vector3) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for unit: Enemy in units.values():
		if unit.global_position.distance_squared_to(at) < 24.0 * 24.0:
			result.append(unit.snapshot())
	return result

func apply_frame(frames: Array) -> void:
	var live: Dictionary[int, bool] = {}
	for info: Dictionary in frames:
		var serial: int = info.id
		live[serial] = true
		if not units.has(serial):
			var unit := Enemy.new()
			add_child(unit)
			unit.setup(Catalog.find(info.species), info.at, serial, true, true)
			units[serial] = unit
		units[serial].receive_frame(info)
	for serial: int in units.keys():
		if not live.has(serial):
			units[serial].queue_free()
			units.erase(serial)

static func _flat_distance_squared(from: Vector3, to: Vector3) -> float:
	return Vector2(from.x - to.x, from.z - to.z).length_squared()
