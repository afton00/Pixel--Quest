extends Resource
## An authored town plan. Lot numbers are stable command targets within each city.

const HALF_WIDTH := 25.0
const HALF_DEPTH := 22.0
const INTERIOR_HEIGHT := 33.0
const REACH := 1.65
const COLUMNS := [-18.5, -7.6, 7.6, 18.5]
const ROWS := [-16.7, -6.9, 6.9, 16.7]
const DEPOT := Vector3(-3.9, 0, 1.7)
const ARRIVAL := Vector3(-2.05, .07, 1.7)
const HUB := "vale_bairro"

@export var id: String
@export var title: String
@export var culture: String
@export var style: String
@export var center: Vector3
@export var stone: Color
@export var roof: Color
@export var trim: Color
@export var earth: Color
@export var green: Color
@export var lots: Array[Dictionary] = []

func footprint() -> Rect2:
	return Rect2(Vector2(center.x - HALF_WIDTH, center.z - HALF_DEPTH), Vector2(HALF_WIDTH, HALF_DEPTH) * 2.0)

func lot_origin(index: int) -> Vector3:
	var slot := int(lots[index].slot)
	return Vector3(COLUMNS[slot % COLUMNS.size()], 0, ROWS[slot / COLUMNS.size()])

func turn(index: int) -> float:
	return PI if int(lots[index].slot) in [0, 1, 2, 3, 8, 9, 10, 11] else 0.0

func dimensions(index: int) -> Vector3:
	var kind := String(lots[index].kind)
	match kind:
		"house": return Vector3(5.0, 2.8, 4.4)
		"tower", "mill", "observatory": return Vector3(5.7, 3.1, 5.2)
		"castle", "academy", "museum": return Vector3(8.8, 4.0, 6.8)
		"market", "port", "farm", "stable": return Vector3(7.4, 3.0, 5.8)
		"square", "monument": return Vector3(5.0, 2.1, 4.4)
		_: return Vector3(7.2, 3.5, 6.0)

func has_interior(index: int) -> bool:
	return lots[index].kind not in ["square", "monument"]

func doorstep(index: int, clearance: float = .76) -> Vector3:
	var front := Vector3(0, .05, dimensions(index).z * .5 + clearance).rotated(Vector3.UP, turn(index))
	return center + lot_origin(index) + front

func interior_origin(index: int) -> Vector3:
	return center + lot_origin(index) + Vector3.UP * INTERIOR_HEIGHT

func exit_point(index: int) -> Vector3:
	return interior_origin(index) + Vector3(0, .04, dimensions(index).z * .5 - .52)

func entrance_arrival(index: int) -> Vector3:
	return exit_point(index) + Vector3(0, .02, -1.28)

func station(index: int) -> Vector3:
	if not has_interior(index):
		return doorstep(index)
	return interior_origin(index) + Vector3(0, .04, -.41)

func near_front(at: Vector3, index: int) -> bool:
	var relative := (at - center - lot_origin(index)).rotated(Vector3.UP, -turn(index))
	return relative.z >= dimensions(index).z * .5 - .13 and at.distance_squared_to(doorstep(index)) <= REACH * REACH

func room_at(at: Vector3) -> int:
	if absf(at.y - center.y - INTERIOR_HEIGHT) > 3.0:
		return -1
	for index in lots.size():
		if not has_interior(index):
			continue
		var relative := at - interior_origin(index)
		var extent := dimensions(index) * .5
		if absf(relative.x) <= extent.x + .65 and absf(relative.z) <= extent.z + .65:
			return index
	return -1
