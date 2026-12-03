extends RefCounted

const START_X: int = -38
const END_X: int = 38
const START_Z: int = 36
const END_Z: int = 116
const CHUNK: int = 16
const WATER_HEIGHT: float = -0.079
const LAKE := Vector2(-27, 51)
const LAKE_RADIUS := Vector2(9.7, 7.2)
const RIVER := [Vector2(-38, 48), Vector2(-23, 49), Vector2(-20, 55), Vector2(-19, 63),
	Vector2(-18, 72), Vector2(-15, 80), Vector2(-11, 85), Vector2(-2, 93), Vector2(8, 97),
	Vector2(17, 101), Vector2(22, 104), Vector2(27.5, 104), Vector2(32.25, 103.2),
	Vector2(35, 106.2), Vector2(35.2, 108.4)]
const ROAD := [Vector2(0, 36), Vector2(0, 49), Vector2(2.4, 54), Vector2(1.4, 64),
	Vector2(4.1, 73), Vector2(0, 83), Vector2(7, 90), Vector2(13, 96), Vector2(18, 99), Vector2(15, 103), Vector2(10, 108), Vector2(0, 114), Vector2(0, 116)]
const WEST_PATH := [Vector2(1, 51), Vector2(-5, 54), Vector2(-11, 61), Vector2(-19, 62),
	Vector2(-26, 62), Vector2(-29, 67), Vector2(-29, 75), Vector2(-26, 81),
	Vector2(-25, 88), Vector2(-25, 93)]
const SECRET_PATH := [Vector2(0, 83), Vector2(0, 81.1), Vector2(-5.5, 81.25), Vector2(-13, 83), Vector2(-19, 83),
	Vector2(-20, 87), Vector2(-23, 88), Vector2(-25, 91)]
const EAST_PATH := [Vector2(1, 62), Vector2(8, 64), Vector2(12, 69), Vector2(13.3, 73.8),
	Vector2(11.9, 76.5), Vector2(12, 80), Vector2(12, 85), Vector2(17, 92), Vector2(24, 92), Vector2(29.7, 93.5)]
const CLEARINGS := [Vector3(0, 2.7, 43), Vector3(-11, 2.6, 61), Vector3(12, 4.35, 69),
	Vector3(0, 4.6, 83), Vector3(-3.6, 2.9, 84), Vector3(17, 3.2, 92), Vector3(-25, 3.15, 91),
	Vector3(-19, 4.0, 62), Vector3(-27, 3.0, 58), Vector3(-15.5, 4.0, 83),
	Vector3(12, 4.25, 79), Vector3(15.0, 3.9, 83.7), Vector3(26, 5.0, 97), Vector3(27, 7.8, 108)]

static func distance_to_trail(point: Vector2, anchors: Array) -> float:
	var distance_sq := INF
	for i in range(anchors.size() - 1):
		var closest := Geometry2D.get_closest_point_to_segment(point, anchors[i], anchors[i + 1])
		distance_sq = minf(distance_sq, point.distance_squared_to(closest))
	return sqrt(distance_sq)

static func shore_distance(point: Vector2) -> float:
	var lake_distance := (((point - LAKE) / LAKE_RADIUS).length() - 1.0) * LAKE_RADIUS.y
	return minf(lake_distance, distance_to_trail(point, RIVER) - 1.58)

static func ground_height(point: Vector2) -> float:
	return height_at_shore(shore_distance(point))

static func height_at_shore(shore: float) -> float:
	if shore >= 0.76:
		return 0.0
	return -0.61 * (1.0 - smoothstep(-1.65, 0.76, shore))

static func paths_at(point: Vector2) -> Vector2:
	return Vector2(distance_to_trail(point, ROAD), minf(distance_to_trail(point, WEST_PATH),
		minf(distance_to_trail(point, SECRET_PATH), distance_to_trail(point, EAST_PATH))))

static func clearing_at(point: Vector2) -> bool:
	for glade: Vector3 in CLEARINGS:
		if Vector2(glade.x, glade.z).distance_squared_to(point) <= glade.y * glade.y:
			return true
	return false

static func can_grow(point: Vector2, clearance: float) -> bool:
	var paths := paths_at(point)
	return not clearing_at(point) and shore_distance(point) > clearance and paths.x > 1.70 + clearance and paths.y > 0.80 + clearance
