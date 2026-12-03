extends RefCounted

signal region_loaded(id: String, scene: Node3D)
signal region_unloaded(id: String)

const Catalog = preload("res://world/region_catalog.gd")
const Region = preload("res://world/region_definition.gd")
const Portal = preload("res://world/region_portal.gd")
const PRELOAD_DISTANCE_SQUARED := 12.0 * 12.0

var catalog: Catalog
var _parent: Node
var _draw: bool
var _async: bool
var _scenes: Dictionary[String, Node3D] = {}
var _resident: Dictionary[String, bool] = {}
var _approaches: Array[Region] = []
var _pending: Dictionary[String, String] = {}
var _prepared: Dictionary[String, PackedScene] = {}

func _init(source: Catalog, parent: Node, draw: bool) -> void:
	catalog = source
	_parent = parent
	_draw = draw
	_async = draw and DisplayServer.get_name() != "headless"
	for definition in catalog.definitions:
		if definition != null and definition.approach_margin > 0:
			_approaches.append(definition)

func mount_initial() -> Error:
	if catalog.find(catalog.fallback_id) == null:
		return ERR_INVALID_DATA
	for region in catalog.definitions:
		if region != null and (region.resident or region.id == catalog.fallback_id):
			if ensure_mounted(region.id) == null:
				return ERR_CANT_CREATE
			_resident[region.id] = true
	return OK

func get_scene(id: String) -> Node3D:
	return _scenes.get(id)

func ensure_mounted(id: String) -> Node3D:
	var geometry := get_scene(id)
	if is_instance_valid(geometry):
		return geometry
	var definition := catalog.find(id)
	if definition == null:
		return null
	var packed: PackedScene = _prepared.get(id)
	_prepared.erase(id)
	if _pending.has(id):
		packed = ResourceLoader.load_threaded_get(_pending[id]) as PackedScene
		_pending.erase(id)
	geometry = definition.mount(_parent, _draw, packed)
	if geometry != null:
		_scenes[id] = geometry
		region_loaded.emit(id, geometry)
	return geometry

func prepare_travel(code: int, position: Vector3, facts: PackedStringArray) -> Portal:
	var route := catalog.travel_destination(code, position, facts)
	if route == null or ensure_mounted(route.destination_region) == null:
		return null
	stream_scene(route.destination_region, [route.arrival])
	return route

func prepare_position(position: Vector3) -> void:
	var definition := catalog.region_at(position)
	if definition != null:
		ensure_mounted(definition.id)
		stream_scene(definition.id, [position])
	for approach in _approaches:
		if approach.within_approach(position):
			try_approach(approach, [position])

func refresh(positions: Array) -> void:
	var occupied: Dictionary[String, Array] = {}
	var approaching: Dictionary[String, Array] = {}
	var warm: Dictionary[String, bool] = {}
	for position: Vector3 in positions:
		var definition := catalog.region_at(position)
		if definition != null:
			append_anchor(occupied, definition.id, position)
		for approach in _approaches:
			if approach.within_approach(position):
				append_anchor(approaching, approach.id, position)
		if _async:
			for route in catalog.portals:
				if route.frontier and position.distance_squared_to(route.entrance) <= PRELOAD_DISTANCE_SQUARED:
					var destination := catalog.find(route.destination_region)
					warm[destination.id] = true
					prefetch(destination)
	for id: String in occupied:
		ensure_mounted(id)
		stream_scene(id, approaching.get(id, occupied[id]))
	for id: String in approaching:
		if not occupied.has(id):
			try_approach(catalog.find(id), approaching[id])
	for id: String in _scenes.keys():
		if _resident.has(id) or occupied.has(id) or approaching.has(id):
			continue
		var geometry := _scenes[id]
		_scenes.erase(id)
		_parent.remove_child(geometry)
		geometry.queue_free()
		region_unloaded.emit(id)
	finish_prefetch(warm)

func stream_scene(id: String, positions: Array[Vector3]) -> void:
	var geometry := get_scene(id)
	if is_instance_valid(geometry) and geometry.has_method("stream_at"):
		geometry.call("stream_at", positions)

func append_anchor(by_region: Dictionary[String, Array], id: String, at: Vector3) -> void:
	if not by_region.has(id):
		var anchors: Array[Vector3] = [at]
		by_region[id] = anchors
	else:
		by_region[id].append(at)

func try_approach(region: Region, anchors: Array[Vector3]) -> void:
	if _async and region.landscape != null and not _scenes.has(region.id) and not _prepared.has(region.id):
		if prefetch(region) and ResourceLoader.load_threaded_get_status(_pending[region.id]) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	if ensure_mounted(region.id) != null:
		stream_scene(region.id, anchors)

func prefetch(region: Region) -> bool:
	if _scenes.has(region.id) or _prepared.has(region.id):
		return false
	if _pending.has(region.id):
		return true
	if not region.scene_path.is_empty() and ResourceLoader.load_threaded_request(region.scene_path, "PackedScene") == OK:
		_pending[region.id] = region.scene_path
		return true
	return false

func finish_prefetch(warm: Dictionary[String, bool]) -> void:
	for id: String in _pending.keys():
		var path := _pending[id]
		var status := ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var packed := ResourceLoader.load_threaded_get(path) as PackedScene if status == ResourceLoader.THREAD_LOAD_LOADED else null
		_pending.erase(id)
		if packed != null and warm.has(id):
			_prepared[id] = packed
	for id: String in _prepared.keys():
		if not warm.has(id):
			_prepared.erase(id)
