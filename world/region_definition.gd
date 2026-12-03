extends Resource

@export var id: String
@export var title: String
@export var node_name: String
@export var scene: PackedScene
@export_file("*.gd") var geometry_path: String
@export var spawn: Vector3
@export var min_xz := Vector2(-INF, -INF)
@export var max_xz := Vector2(INF, INF)
@export var priority: int = 0
@export var resident: bool = false

func contains(point: Vector3) -> bool:
	return point.x > min_xz.x and point.x <= max_xz.x and point.z > min_xz.y and point.z <= max_xz.y

func mount(parent: Node, draw: bool) -> Node3D:
	var source: Resource = scene if scene != null else load(geometry_path)
	var geometry: Node3D
	if source is PackedScene:
		geometry = source.instantiate() as Node3D
	elif source is Script and source.can_instantiate():
		geometry = source.new() as Node3D
	if geometry == null:
		push_error("Geometria inválida para região %s." % id)
		return null
	geometry.name = node_name
	parent.add_child(geometry)
	if geometry.has_method("build"):
		geometry.call("build", draw)
	return geometry
