extends RefCounted

const Catalog = preload("res://characters/npcs/residents.tres")

enum State { SLEEP, WAKE, WALK, WORK, MARKET, TALK, STUDY, REST, MEET, HOME, SHELTER, RUN, GREET, GUARD }
const LABELS := ["Dormindo", "Acordando", "A caminho", "Trabalhando", "No mercado", "Conversando",
	"Estudando", "Descansando", "Encontrando moradores", "Voltando para casa", "Em abrigo", "Procurando abrigo",
	"Cumprimentando", "De vigília"]
const CIVIC := Vector3(-1.65, .04, -2.75)

static func day_hour(schedule: String, hour: float) -> float:
	var offset := -10.0 if schedule == "night" else (1.0 if schedule == "early" else 0.0)
	return fposmod(hour + offset, 24.0)

static func decision(citizen: Dictionary, hour: float, shelter: float, danger: bool, archive_open: bool) -> int:
	var adjusted := day_hour(citizen.schedule, hour)
	if danger:
		return State.RUN
	if adjusted < 6.0 or adjusted >= 23.0:
		return State.SLEEP
	if shelter >= .76:
		return State.SHELTER
	if adjusted < 6.55:
		return State.WAKE
	if adjusted < 8.10:
		return State.WALK
	if adjusted < 11.50:
		return State.GUARD if citizen.motion == "guard" else State.WORK
	if adjusted < 13.1:
		return State.MARKET
	if adjusted < 14.35:
		return State.TALK
	if adjusted < 16.20:
		return State.STUDY
	if adjusted < 18.20:
		return State.WORK
	if adjusted < 19.55:
		return State.REST
	if adjusted < 21.10:
		return State.MEET if archive_open or citizen.unlock != "archive" else State.STUDY
	return State.HOME

static func lot_for(plan: Resource, citizen: Dictionary, intent: int) -> int:
	match intent:
		State.SLEEP, State.WAKE, State.HOME, State.SHELTER, State.RUN:
			return Catalog.lot(plan, citizen.home)
		State.MARKET:
			return first_kind(plan, ["market"])
		State.STUDY:
			return first_kind(plan, ["library", "school", "research", "academy"])
		State.TALK, State.MEET, State.REST:
			return -1
		_:
			return Catalog.lot(plan, citizen.work)

static func first_kind(plan: Resource, kinds: Array) -> int:
	for kind in kinds:
		for index in plan.lots.size():
			if plan.lots[index].kind == kind:
				return index
	return -1

static func indoor(plan: Resource, lot: int, intent: int) -> bool:
	return lot >= 0 and plan.has_interior(lot) and intent in [
		State.SLEEP, State.WAKE, State.HOME, State.SHELTER, State.RUN, State.WORK, State.STUDY]

static func exterior_target(plan: Resource, lot: int, citizen: Dictionary, intent: int) -> Vector3:
	var variant: int = citizen.code % 7
	if lot < 0:
		var seat: int = citizen.code % 15
		return plan.center + CIVIC + Vector3((seat % 5 - 2) * .84, 0, (seat / 5 - 1) * .61)
	var dose := .96 + .20 * (variant % 3)
	var base: Vector3 = plan.doorstep(lot, dose)
	var side := (variant - 3) * .49
	if intent == State.WALK:
		side = 0
	return base + Vector3(side, 0, 0)

static func indoor_target(plan: Resource, lot: int, citizen: Dictionary, intent: int) -> Vector3:
	var point: Vector3 = plan.exit_point(lot)
	var aisle: float = (citizen.code % 4 - 1.5) * .48
	if intent in [State.SLEEP, State.REST]:
		return point + Vector3(aisle, -.02, -.54 - (citizen.code % 2) * .44)
	return point + Vector3(aisle, -.02, -.85 - (citizen.code % 3) * .34)
