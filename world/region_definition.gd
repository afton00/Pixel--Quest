extends Resource

const CityPlan = preload("res://world/cities/city_plan.gd")
const Landscape = preload("res://world/frontier/layout.gd")

@export var id: String
@export var title: String
@export var node_name: String
@export var scene: PackedScene
@export var landscape: Landscape
@export var city: CityPlan
@export_file("*.tscn") var scene_path: String
@export_file("*.gd") var geometry_path: String
@export var spawn: Vector3
@export var min_xz := Vector2(-INF, -INF)
@export var max_xz := Vector2(INF, INF)
@export var priority: int = 0
@export var resident: bool = false
@export_range(0, 24) var approach_margin: float = 0.0

func contains(point: Vector3) -> bool:
	return point.x > min_xz.x and point.x <= max_xz.x and point.z > min_xz.y and point.z <= max_xz.y

func within_approach(point: Vector3) -> bool:
	return point.x > min_xz.x - approach_margin and point.x <= max_xz.x + approach_margin \
		and point.z > min_xz.y - approach_margin and point.z <= max_xz.y + approach_margin

func has_geometry() -> bool:
	if scene != null:
		return true
	if not scene_path.is_empty():
		return ResourceLoader.exists(scene_path, "PackedScene")
	return ResourceLoader.exists(geometry_path, "Script")

func mount(parent: Node, draw: bool, loaded: PackedScene = null) -> Node3D:
	var source: Resource = loaded if loaded != null else scene
	if source == null:
		source = load(scene_path if not scene_path.is_empty() else geometry_path)
	var geometry: Node3D
	if source is PackedScene:
		geometry = source.instantiate() as Node3D
	elif source is Script and source.can_instantiate():
		geometry = source.new() as Node3D
	if geometry == null:
		push_error("Geometria inválida para região %s." % id)
		return null
	geometry.name = node_name
	if city != null:
		geometry.configure(city)
	parent.add_child(geometry)
	if geometry.has_method("build"):
		geometry.call("build", draw)
	return geometry
