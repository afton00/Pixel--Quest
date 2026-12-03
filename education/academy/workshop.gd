extends RefCounted

const Map = preload("res://world/academy/layout.gd")
const Curriculum = preload("res://education/academy/curriculum.tres")
const Simulator = preload("res://education/academy/simulator.gd")
const Town = preload("res://world/cities/plans/vale_bairro.tres")

const HELLO := 196
const OPEN := 24
const RUN := 26
const PRACTICE := 27
const TRAVEL := 28
const COOPERATE := 29
const ACTIONS := [OPEN, RUN, PRACTICE, TRAVEL, COOPERATE]
const STRIDE := 32
const INPUT_BITS := 20
const INPUT_MASK := (1 << INPUT_BITS) - 1
const MAX_COMMAND := 80 << INPUT_BITS
const PRACTICE_CASE := 3
const FIELD := Map.FIELD
const CREW_WINDOW := 38.0

var drafts: Dictionary[int, Dictionary] = {}
var contribution: Dictionary[int, Dictionary] = {}
var bridge_open := false

static func at_station(code: int, at: Vector3, repaired: bool, chart_stage: int) -> bool:
	if Curriculum.find(code) == null:
		return false
	if Map.close(at, Map.station(code)):
		return true
	return code == 0 and repaired and Map.close(at, FIELD[0]) or code == 1 and chart_stage >= 1 and Map.close(at, FIELD[1])

static func entry_available(at: Vector3) -> bool:
	return Map.close(at, Town.center + Town.DEPOT)

static func nearby(at: Vector3, repaired: bool, chart_stage: int) -> int:
	var selected := -1
	var best := 100000000.0
	for code in Map.STATIONS.size():
		if at_station(code, at, repaired, chart_stage):
			var point: Vector3 = FIELD[code] if code < FIELD.size() and at.x < 20.0 else Map.station(code)
			var distance := point.distance_squared_to(at)
			if distance < best:
				best = distance
				selected = code
	return selected

func close(peer: int) -> void:
	drafts.erase(peer)
	for role in contribution.keys():
		if contribution[role].peer == peer:
			contribution.erase(role)

func open(peer: int, code: int, record: RefCounted) -> Dictionary:
	var activity := Curriculum.find(code)
	var stage := Curriculum.stage(record.status(Curriculum.key(activity)))
	drafts[peer] = {"code": code, "case": mini(stage, PRACTICE_CASE), "values": starter(activity), "text": "", "tested": false}
	return page(peer, record)

func current(peer: int) -> int:
	return drafts.get(peer, {}).get("code", -1)

func practice(peer: int, record: RefCounted) -> Dictionary:
	var draft := drafts[peer]
	var activity := Curriculum.find(draft.code)
	var stage := Curriculum.stage(record.status(Curriculum.key(activity)))
	draft.case = mini(stage, PRACTICE_CASE) if draft.case == PRACTICE_CASE and stage < PRACTICE_CASE else PRACTICE_CASE
	draft.values = starter(activity)
	draft.tested = false
	draft.text = ""
	return page(peer, record)

func perform(peer: int, encoded: int, record: RefCounted) -> Dictionary:
	var draft := drafts[peer]
	var activity := Curriculum.find(draft.code)
	var key := Curriculum.key(activity)
	var stage := Curriculum.stage(record.status(key))
	var practice_run: bool = draft.case == PRACTICE_CASE
	if command_case(encoded) != draft.case:
		return {}
	var input := unpack(encoded, activity.labels.size(), activity.limit)
	if input.is_empty():
		return {}
	if not practice_run and draft.case != stage:
		return open(peer, draft.code, record)
	if draft.tested and input == draft.values:
		return page(peer, record)
	draft.values = input
	var result := Simulator.evaluate(activity, draft.case, draft.values)
	var task: String = Curriculum.STAGES[mini(stage, Curriculum.STAGES.size() - 1)]
	record.attempt(key, task, result.passed, result.text, not practice_run)
	draft.text = result.text
	draft.tested = true
	draft.passed = result.passed
	if result.passed and not practice_run:
		draft.text += " Evidência registrada: %s." % Curriculum.STAGE_NAMES[stage]
		if stage == 2:
			draft.text += " Domínio demonstrado no projeto."
		else:
			draft.text += " Reabra a próxima situação para continuar."
	var reply := page(peer, record)
	reply.changed = true
	return reply

func page(peer: int, record: RefCounted) -> Dictionary:
	var draft := drafts[peer]
	var activity := Curriculum.find(draft.code)
	var status: Dictionary = record.status(Curriculum.key(activity))
	var stage := Curriculum.stage(status)
	var failures := 0
	var observation: Array = status.recent
	var practice_run: bool = draft.case == PRACTICE_CASE
	if stage < PRACTICE_CASE and not practice_run:
		for index in range(observation.size() - 1, -1, -1):
			var entry: Dictionary = observation[index]
			if entry.task != Curriculum.STAGES[stage]:
				break
			if not entry.get("practice", false):
				failures += int(not entry.passed)
	var data: Dictionary = activity.cases[draft.case]
	var guidance := ""
	if failures > 0:
		guidance = data.hint
	if failures > 1:
		guidance += "\nExemplo resolvido · " + data.example
	if failures > 2:
		guidance += "\nVocê pode usar o ensaio equivalente e voltar a esta situação."
	return {"academy": draft.code, "case": draft.case, "values": draft.values.duplicate(),
		"text": draft.text, "tested": draft.tested, "passed": draft.get("passed", false),
		"guide": guidance, "stage": stage, "attempts": status.attempt_count, "errors": failures}

static func starter(activity: Resource) -> PackedInt32Array:
	var values := PackedInt32Array()
	values.resize(activity.labels.size())
	return values

func contribute(peer: int, role: int, at: Vector3, value: int, now: float, present: Dictionary, solo: bool) -> Dictionary:
	if role not in [0, 1] or not Map.close(at, [Map.CREW_NORTH, Map.CREW_SOUTH][role]) or value < 0 or value > 16:
		return {}
	for key in contribution.keys():
		var claim: Dictionary = contribution[key]
		var location: Vector3 = present.get(claim.peer, Vector3.INF)
		if claim.expires < now or not Map.close(location, [Map.CREW_NORTH, Map.CREW_SOUTH][key]):
			contribution.erase(key)
	if solo:
		return {"crew": true, "text": "A ponte cooperativa requer dois exploradores. O ensaio individual fica na Oficina de Engenharia."}
	if contribution.get(1 - role, {}).get("peer", -1) == peer:
		return {"crew": true, "text": "Outra pessoa precisa controlar o apoio oposto."}
	contribution[role] = {"peer": peer, "value": value, "expires": now + CREW_WINDOW}
	if contribution.size() < 2:
		return {"crew": true, "text": "Seu apoio foi fixado por 38 s. Aguarde o explorador da outra margem."}
	var north: int = contribution[0].value
	var south: int = contribution[1].value
	if north + south != 12 or south * 6 != 24:
		return {"crew": true, "text": "Apoios somam %d N. Momento ao sul: %d N·m. Ajustem para 12 N e 24 N·m." % [north + south, south * 6]}
	bridge_open = true
	var participants := PackedInt32Array([contribution[0].peer, contribution[1].peer])
	contribution.clear()
	return {"crew": true, "text": "Ponte erguida. Os dois apoios ficaram em equilíbrio.", "team": participants}


static func encode(code: int, case_id: int, values: PackedInt32Array) -> int:
	var target := (code * 4 + case_id) << INPUT_BITS
	for index in values.size():
		target |= values[index] << (index * 5)
	return target

static func command_code(target: int) -> int:
	return (target >> INPUT_BITS) / 4

static func command_case(target: int) -> int:
	return (target >> INPUT_BITS) % 4

static func unpack(target: int, count: int, maximum: int) -> PackedInt32Array:
	var remainder := target & INPUT_MASK
	var values := PackedInt32Array()
	for index in count:
		var value := remainder & 31
		if value > maximum:
			return PackedInt32Array()
		values.append(value)
		remainder >>= 5
	return values if remainder == 0 else PackedInt32Array()
