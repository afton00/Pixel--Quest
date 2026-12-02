extends Resource

const Region = preload("res://world/region_definition.gd")
const Portal = preload("res://world/region_portal.gd")

@export var fallback_id: String
@export var definitions: Array[Region] = []
@export var portals: Array[Portal] = []

var _indexed: bool = false
var _regions: Dictionary[String, Region] = {}
var _portals: Dictionary[String, Portal] = {}
var _travel: Dictionary[int, Portal] = {}
var _ordered: Array[Region] = []

func _index() -> void:
	if _indexed:
		return
	_indexed = true
	for region in definitions:
		if region == null or region.id.is_empty() or _regions.has(region.id):
			push_error("Definição de região inválida ou duplicada.")
			continue
		_regions[region.id] = region
		_ordered.append(region)
	_ordered.sort_custom(func(a: Region, b: Region) -> bool:
		return a.id < b.id if a.priority == b.priority else a.priority > b.priority)
	for route in portals:
		if route == null or route.id.is_empty() or _portals.has(route.id) or _travel.has(route.travel_code) or not _regions.has(route.source_region) or not _regions.has(route.destination_region):
			push_error("Portal inválido ou duplicado.")
			continue
		_portals[route.id] = route
		_travel[route.travel_code] = route

func find(id: String) -> Region:
	_index()
	return _regions.get(id)

func region_at(point: Vector3) -> Region:
	_index()
	for region in _ordered:
		if region.id != fallback_id and region.contains(point):
			return region
	return _regions.get(fallback_id)

func portal(id: String) -> Portal:
	_index()
	return _portals.get(id)

func travel_destination(code: int, position: Vector3, facts: PackedStringArray = []) -> Portal:
	_index()
	var route: Portal = _travel.get(code)
	return route if route != null and can_travel(route.id, position, facts) else null

func nearby_portal(position: Vector3) -> Portal:
	var region := region_at(position)
	if region == null:
		return null
	for route: Portal in _travel.values():
		var radius := route.prompt_radius if route.prompt_radius > 0.0 else route.radius
		if route.source_region == region.id and position.distance_squared_to(route.entrance) <= radius * radius:
			return route
	return null

func can_travel(id: String, position: Vector3, facts: PackedStringArray = []) -> bool:
	var route := portal(id)
	var region := region_at(position)
	return route != null and region != null and region.id == route.source_region and route.allows(position, facts)

func mount_regions(parent: Node, draw: bool) -> Dictionary[String, Node3D]:
	_index()
	var scenes: Dictionary[String, Node3D] = {}
	for region in definitions:
		if region != null and _regions.get(region.id) == region and not scenes.has(region.id):
			scenes[region.id] = region.mount(parent, draw)
	return scenes
