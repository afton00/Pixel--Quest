extends Resource

enum Biome { LOWLAND, WOODLAND, ALPINE, WETLAND, CANYON }

@export var id: String
@export var title: String
@export var topic: String
@export var quest: String
@export_multiline var introduction: String
@export_multiline var instruction: String
@export_multiline var conclusion: String
@export var reward: String
@export var origin: Vector2
@export var extent: Vector2i
@export var biome: Biome
@export var seed_value: int
@export var pattern: Texture2D
@export var ground_color: Color
@export var path_color: Color
@export var leaf_color: Color
@export var rock_color: Color
@export var water_color: Color
@export var main_road: PackedVector2Array
@export var trails: Array[PackedVector2Array]
@export var watercourse: PackedVector2Array
@export var pool := Vector2(-100, -100)
@export var pool_radius := Vector2.ONE
@export var waterline: float = -0.18
@export var stations: PackedVector2Array
@export var station_names: PackedStringArray
@export var structures: Array[Dictionary]
# Boundary gaps use local coordinates measured along the named edge.
@export var openings: Dictionary[String, Vector2]

func world_at(point: Vector2, lift: float = 0.0) -> Vector3:
	return Vector3(origin.x + point.x, elevation(point) + lift, origin.y + point.y)

func local_at(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z) - origin

func contains(point: Vector3) -> bool:
	return Rect2(Vector2.ZERO, Vector2(extent)).has_point(local_at(point))

func road_distance(at: Vector2) -> float:
	var distance := distance_to_line(at, main_road)
	for trail in trails:
		distance = minf(distance, distance_to_line(at, trail))
	return distance

func shore(at: Vector2) -> float:
	var channel := distance_to_line(at, watercourse)
	var lake := (((at - pool) / pool_radius).length() - 1.0) * minf(pool_radius.x, pool_radius.y)
	return minf(channel - 3.1, lake)

func elevation(at: Vector2) -> float:
	var lane := road_distance(at)
	var off_path := smoothstep(1.1, 9.0, lane)
	var roughness := sin(at.x * .078 + at.y * .042) * cos(at.y * .099 + at.x * .016)
	var damp := shore(at)
	match biome:
		Biome.LOWLAND:
			var approach := smoothstep(0.0, 17.0, extent.x - at.x)
			return approach * (.82 * roughness * off_path + .48 * sin(at.y * .044) - .82 * (1.0 - smoothstep(-3.2, 2.2, damp)))
		Biome.WOODLAND:
			var approach := smoothstep(0.0, 14.0, at.y)
			return approach * (1.3 * roughness * off_path + .25 + .53 * sin(at.y * .054) - 1.86 * (1.0 - smoothstep(-3.0, 2.7, damp)))
		Biome.ALPINE:
			var shoulders := 10.6 * exp(-Vector2((at.x - 105.0) / 33.0, (at.y - 89.0) / 53.0).length_squared())
			var ledges := 5.8 * exp(-Vector2((at.x - 26.0) / 26.0, (at.y - 111.0) / 31.0).length_squared())
			return at.y * .105 + (shoulders + ledges + roughness * 2.1) * (.4 + .6 * off_path)
		Biome.WETLAND:
			var hummocks := .46 * roughness + .45 * cos(at.x * .085 - at.y * .115)
			var floodplain := 1.0 - smoothstep(-4.2, 3.0, damp)
			return lerpf(.52 + hummocks - 1.15 * floodplain, .50 + .18 * roughness, 1.0 - smoothstep(.6, 3.3, lane))
		Biome.CANYON:
			var outcrop := smoothstep(11.0, 35.0, absf(at.x - 67.0 + 14.0 * sin(at.y * .031)))
			return .025 * at.y + 19.0 * pow(outcrop, 1.65) * (.57 + .43 * off_path) + roughness * (.50 + off_path * 2.60)
	return 0.0

static func distance_to_line(at: Vector2, line: PackedVector2Array) -> float:
	var closest := INF
	for index in range(1, line.size()):
		var projection := Geometry2D.get_closest_point_to_segment(at, line[index - 1], line[index])
		closest = minf(closest, at.distance_squared_to(projection))
	return sqrt(closest)
