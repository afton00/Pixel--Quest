extends Node3D

const Actor = preload("res://characters/npcs/resident_actor.gd")
const Catalog = preload("res://characters/npcs/residents.tres")
const Routine = preload("res://characters/npcs/resident_routine.gd")
const Regions = preload("res://world/regions/catalog.tres")
const Weather = preload("res://world/regional_weather.gd")
const World = preload("res://world/region_runtime.gd")

const KEEP_RANGE := 27.0
const WEAVE_RANGE := 29.0
const REACH := 2.16
const SEND_INTERVAL := .25
const PACKET_SIZE := 7

var residents: Dictionary[int, Actor] = {}
var stages: Dictionary[String, Array] = {}
var replica := false
var drawing := false
var epoch := 0.0
var _climates: Dictionary[String, Dictionary]
var target_observer := Vector3.INF
var _clock := 0.0
var _decide_in := 0.0
var _danger: Dictionary[String, float] = {}

func configure(runtime: World, is_replica: bool, draw: bool) -> void:
	replica = is_replica
	drawing = draw and DisplayServer.get_name() != "headless"
	set_process(replica or drawing)
	if runtime == null:
		return
	runtime.region_loaded.connect(_loaded)
	runtime.region_unloaded.connect(_unloaded)

func _loaded(id: String, _scene: Node3D) -> void:
	var region: Resource = Regions.find(id)
	if region == null or region.city == null:
		return
	var actors: Array = []
	stages[id] = actors
	for citizen: Dictionary in Catalog.in_region(id):
		var resident := Actor.new()
		resident.configure(citizen, region.city, replica)
		add_child(resident)
		residents[citizen.code] = resident
		actors.append(resident)
	_decide_in = 0.0

func _unloaded(id: String) -> void:
	for resident: Actor in stages.get(id, []):
		residents.erase(resident.citizen.code)
		remove_child(resident)
		resident.queue_free()
	stages.erase(id)
	_climates.erase(id)
	_danger.erase(id)

func climate_for(plan: Resource) -> Dictionary:
	return _climates.get(plan.id, Weather.sample_urban(plan, epoch))

func report_stress(at: Vector3) -> void:
	var region := Regions.region_at(at)
	if region.city != null:
		_danger[region.id] = _clock + 5.0
		_decide_in = 0.0

func tick(delta: float, now: float, anchors: Dictionary, speakers: Dictionary, archive_open: bool) -> void:
	epoch = now
	_clock += delta
	_decide_in -= delta
	if _decide_in <= 0.0:
		_decide_in = .37
		for id in stages:
			var people: Array = stages[id]
			if people.is_empty():
				continue
			var plan: Resource = people[0].city
			var climate := Weather.sample_urban(plan, now)
			_climates[id] = climate
			for resident: Actor in people:
				var citizen := resident.citizen
				if speakers.has(citizen.code):
					continue
				var has_danger: bool = _danger.get(id, 0.0) > _clock
				var state := Routine.decision(citizen, climate.hour, climate.shelter, has_danger, archive_open)
				var neighbor := Catalog.named(citizen.relations[0])
				var meeting := Vector3.INF
				if not neighbor.is_empty() and neighbor.region == id:
					var first: Dictionary = citizen if citizen.code < neighbor.code else neighbor
					meeting = Routine.exterior_target(resident.city, -1, first, Routine.State.MEET)
					meeting.x += -.31 if citizen.code < neighbor.code else .39
				resident.decide(state, meeting)
	for id in stages:
		var travellers: Array = anchors.get(id, [])
		if travellers.is_empty():
			continue
		for resident: Actor in stages[id]:
			var code: int = resident.citizen.code
			var close := false
			for at: Vector3 in travellers:
				var across := Vector2(at.x - resident.position.x, at.z - resident.position.z)
				if across.length_squared() <= WEAVE_RANGE * WEAVE_RANGE:
					close = true
					break
			resident.tick_authority(delta, close, speakers.get(code, Vector3.INF))
			if close and resident.state in [Routine.State.TALK, Routine.State.MEET] and resident.movement < .10:
				var friend := Catalog.named(resident.citizen.relations[0])
				var partner: Actor = residents.get(friend.get("code", 0))
				if partner != null and partner.initialized and partner.state in [Routine.State.TALK, Routine.State.MEET]:
					resident.social_look(delta, partner.position)

func nearby(at: Vector3, city_id: String) -> Array[Actor]:
	var found: Array[Actor] = []
	for resident: Actor in stages.get(city_id, []):
		if resident.initialized and at.distance_squared_to(resident.position) <= REACH * REACH:
			found.append(resident)
	found.sort_custom(func(a: Actor, b: Actor) -> bool:
		return a.position.distance_squared_to(at) < b.position.distance_squared_to(at))
	return found

func can_speak(code: int, at: Vector3, city_id: String) -> bool:
	var actor: Actor = residents.get(code)
	return actor != null and actor.initialized and actor.city.id == city_id and actor.position.distance_squared_to(at) <= REACH * REACH

func perform(code: int, cue: Dictionary) -> void:
	if residents.has(code):
		residents[code].start_cue(cue)

func performances(packet: PackedFloat32Array) -> Dictionary:
	var result := {}
	for offset in range(0, packet.size(), PACKET_SIZE):
		var code := int(packet[offset])
		var resident := residents[code]
		if resident.carrying or not resident.performance.is_empty():
			result[code] = resident.cue_frame()
	return result

func receive_performances(frame: Dictionary) -> void:
	for code: int in residents:
		residents[code].receive_cue(frame.get(code, {}))

func snapshot(at: Vector3, id: String) -> PackedFloat32Array:
	var result := PackedFloat32Array()
	for resident: Actor in stages.get(id, []):
		var delta := Vector2(at.x - resident.position.x, at.z - resident.position.z)
		if resident.initialized and delta.length_squared() <= KEEP_RANGE * KEEP_RANGE:
			var spot := resident.position
			result.append_array(PackedFloat32Array([resident.citizen.code, spot.x, spot.y, spot.z,
				resident.facing, resident.state, resident.movement]))
	return result

func receive(packet: Variant) -> void:
	if not replica or packet is not PackedFloat32Array or packet.size() % PACKET_SIZE != 0 or packet.size() > 32 * PACKET_SIZE:
		return
	var present_ids: Dictionary[int, bool] = {}
	for offset in range(0, packet.size(), PACKET_SIZE):
		var at := Vector3(packet[offset + 1], packet[offset + 2], packet[offset + 3])
		var raw_code: float = packet[offset]
		if not at.is_finite() or not is_finite(raw_code) or raw_code < 0.0 or raw_code > 2048.0:
			continue
		var code := int(raw_code)
		var resident: Actor = residents.get(code)
		var activity: float = packet[offset + 5]
		var heading: float = packet[offset + 4]
		var speed: float = packet[offset + 6]
		if resident == null or not is_finite(activity) or activity < 0 or activity >= Routine.LABELS.size() 			or not is_finite(heading) or not is_finite(speed) or speed < 0 or speed > 12 			or resident.city != Regions.region_at(at).city:
			continue
		present_ids[code] = true
		resident.receive(at, heading, int(activity), speed)
	for code in residents:
		if not present_ids.has(code):
			residents[code].initialized = false

func _process(delta: float) -> void:
	for resident: Actor in residents.values():
		if replica:
			resident.tick_replica(delta)
		if drawing:
			resident.present(delta, target_observer, true)
