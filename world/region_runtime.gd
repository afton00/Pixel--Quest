extends RefCounted

signal region_loaded(id: String, scene: Node3D)
signal region_unloaded(id: String)

const Catalog = preload("res://world/region_catalog.gd")
const Region = preload("res://world/region_definition.gd")
const Portal = preload("res://world/region_portal.gd")

var catalog: Catalog
var _parent: Node
var _draw: bool
var _scenes: Dictionary[String, Node3D] = {}
var _resident: Dictionary[String, bool] = {}
var _approaches: Array[Region] = []

func _init(source: Catalog, parent: Node, draw: bool) -> void:
	catalog = source
	_parent = parent
	_draw = draw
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
	var scene := get_scene(id)
	if is_instance_valid(scene):
		return scene
	var definition := catalog.find(id)
	if definition == null:
		return null
	scene = definition.mount(_parent, _draw)
	if scene != null:
		_scenes[id] = scene
		region_loaded.emit(id, scene)
	return scene

func prepare_travel(code: int, position: Vector3, facts: PackedStringArray) -> Portal:
	var route := catalog.travel_destination(code, position, facts)
	if route == null or ensure_mounted(route.destination_region) == null:
		return null
	return route

func prepare_position(position: Vector3) -> void:
	var definition := catalog.region_at(position)
	if definition != null:
		ensure_mounted(definition.id)
	for approach in _approaches:
		if approach.within_approach(position):
			ensure_mounted(approach.id)

func refresh(positions: Array) -> void:
	var occupied: Dictionary[String, bool] = {}
	for position: Vector3 in positions:
		var definition := catalog.region_at(position)
		if definition != null and not occupied.has(definition.id):
			occupied[definition.id] = true
			ensure_mounted(definition.id)
		for approach in _approaches:
			if not occupied.has(approach.id) and approach.within_approach(position):
				occupied[approach.id] = true
				ensure_mounted(approach.id)
	for id: String in _scenes.keys():
		if _resident.has(id) or occupied.has(id):
			continue
		var scene := _scenes[id]
		_scenes.erase(id)
		_parent.remove_child(scene)
		scene.queue_free()
		region_unloaded.emit(id)
