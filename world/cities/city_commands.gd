extends RefCounted

const Plan = preload("res://world/cities/city_plan.gd")
const Catalog = preload("res://world/regions/catalog.tres")
const Lessons = preload("res://education/civics/establishments.gd")
const HELLO := 194
const DOOR := 14
const READ := 15
const ANSWER := 16
const TRANSIT := 17
const SERVICE := 18
const ACTIONS := [DOOR, READ, ANSWER, TRANSIT, SERVICE]
const SERVICES := {
	"inn": "Descansar e recuperar vida, mana e energia",
	"infirmary": "Receber cuidados e recuperar vida",
	"workshop": "Preparar 1 Tinta de Bruma · 1 folha",
	"market": "Trocar 2 Folhas de Bruma por 1 Tinta",
}
const OPTIONS := 3

static func list_travel(source: Plan) -> Array[Plan]:
	var destinations: Array[Plan] = []
	for region in Catalog.definitions:
		if region.city == null or region.city == source:
			continue
		if source.id == Plan.HUB or region.city.id == Plan.HUB:
			destinations.append(region.city)
	return destinations

static func transit_destination(plan: Plan, at: Vector3, index: int) -> Plan:
	if not near(at, plan.center + Plan.DEPOT):
		return null
	var destinations := list_travel(plan)
	return destinations[index] if index in range(destinations.size()) else null

static func near(at: Vector3, target: Vector3) -> bool:
	return at.distance_squared_to(target) <= Plan.REACH * Plan.REACH

static func interaction(plan: Plan, at: Vector3) -> Dictionary:
	var room := plan.room_at(at)
	if room >= 0:
		if near(at, plan.exit_point(room)) and at.distance_squared_to(plan.exit_point(room)) < at.distance_squared_to(plan.station(room)):
			return {"action": DOOR, "lot": room, "label": "Sair para a rua"}
		if near(at, plan.station(room)):
			return {"action": READ, "lot": room, "label": "Usar bancada · " + plan.lots[room].name}
		return {}
	if near(at, plan.center + Plan.DEPOT):
		return {"action": TRANSIT, "label": "Consultar a Estação Cívica"}
	for index in plan.lots.size():
		if near_front(plan, at, index):
			var indoor := plan.has_interior(index)
			return {"action": DOOR if indoor else READ, "lot": index,
				"label": ("Entrar · " if indoor else "Examinar · ") + plan.lots[index].name}
	return {}

static func near_front(plan: Plan, at: Vector3, index: int) -> bool:
	var relative := (at - plan.center - plan.lot_origin(index)).rotated(Vector3.UP, -plan.turn(index))
	return relative.z >= plan.dimensions(index).z * .5 - .13 and near(at, plan.doorstep(index))

static func door_destination(plan: Plan, at: Vector3, index: int) -> Vector3:
	if index not in range(plan.lots.size()) or not plan.has_interior(index):
		return Vector3.INF
	if plan.room_at(at) == index and near(at, plan.exit_point(index)):
		return plan.doorstep(index, 1.10)
	if plan.room_at(at) < 0 and near_front(plan, at, index):
		return plan.entrance_arrival(index)
	return Vector3.INF

static func activity_at(plan: Plan, at: Vector3, index: int) -> bool:
	if index not in range(plan.lots.size()):
		return false
	if plan.has_interior(index):
		return plan.room_at(at) == index and near(at, plan.station(index))
	return near_front(plan, at, index)
