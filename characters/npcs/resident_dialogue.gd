extends RefCounted

const Catalog = preload("res://characters/npcs/residents.tres")
const Graph = preload("res://characters/npcs/conversation_graph.tres")
const Experiments = preload("res://education/residents/bench_experiments.gd")
const Lessons = preload("res://education/residents/resident_lessons.gd")
const Routine = preload("res://characters/npcs/resident_routine.gd")
const Regions = preload("res://world/regions/catalog.tres")
const LineMotion = preload("res://characters/npcs/resident_performance.gd")

const HELLO := 195
const OPEN := 19
const CHOOSE := 20
const OBSERVE := 21
const CLOSE := 22
const TRIAL := 23
const COMMANDS := [OPEN, CHOOSE, OBSERVE, CLOSE, TRIAL]
const CHOICES := 16
const WINDOW := 75.0
const REWARD := "community_seal"

enum Quest { OFFER, FIELD, REVIEW, DONE }

var conversations: Dictionary[int, Dictionary] = {}

func close(peer: int) -> void:
	conversations.erase(peer)

func current(peer: int) -> int:
	return conversations.get(peer, {}).get("code", 0)

func is_open(peer: int, now: float) -> bool:
	return conversations.get(peer, {}).get("expires", 0.0) > now

func open(peer: int, citizen: Dictionary, actor: Node, hour: float, climate: Dictionary, archive: bool, now: float) -> Dictionary:
	var line: String = citizen.night if hour >= 20.0 or hour < 6.0 else citizen.day
	var state := {"code": citizen.code, "node": "greeting", "expires": now + WINDOW, "history": PackedStringArray()}
	conversations[peer] = state
	var notes := PackedStringArray()
	if climate.get("shelter", 0.0) >= .76:
		notes.append("A chuva apertou. Fico no abrigo até baixar.")
	if trust(actor, citizen) <= 0:
		notes.append("Ainda tenho dúvidas sobre sua palavra. Quero conferir os dados juntos.")
	elif trust(actor, citizen) >= 4:
		notes.append("Que bom que voltou. Guardei nossas últimas notas.")
	var rival := Catalog.named(citizen.rival)
	if not rival.is_empty() and trust(actor, rival) >= 4 and trust(actor, citizen) < 4:
		notes.append("Soube que você andou trabalhando com %s. Aqui vamos conferir as medidas por conta própria." % rival.name)
	if not notes.is_empty():
		line = "%s\n\n%s" % [" ".join(notes), line]
	state.performance = LineMotion.line("ponder" if trust(actor, citizen) <= 0 else "greet", line)
	return page(peer, citizen, actor, line, archive)

func options(peer: int, citizen: Dictionary, actor: Node, archive: bool) -> Array[Dictionary]:
	var step: int = actor.missions.stage(Catalog.mission_id(citizen))
	var node: String = conversations.get(peer, {}).get("node", "")
	var clauses: Array[String] = []
	match node:
		"greeting", "bio", "conclusion":
			clauses.append("greeting")
			if citizen.unlock == "archive" and not archive and step == Quest.OFFER:
				clauses.append("archive_closed")
			else:
				clauses.append(["offer", "field", "review", "done"][step])
			if step >= Quest.REVIEW and not actor.exploration.has(opinion_key(citizen)):
				clauses.append("opinion")
			if step == Quest.DONE and friendship(actor, citizen) and not citizen.special.is_empty() and favor(actor, citizen) == 0:
				clauses.append("friend")
			if not wanted_delivery(actor, citizen).is_empty():
				clauses.append("receiving")
		"briefing":
			clauses.append("briefing" if step == Quest.OFFER else "greeting")
		"question":
			if step == Quest.REVIEW:
				clauses.append("answer")
		"results":
			clauses.append("results")
		"confidence":
			clauses.append("confidence")
	var list: Array[Dictionary] = []
	for option: Dictionary in Graph.choices:
		if option.when not in clauses:
			continue
		var label: String = option.label
		if option.effect in ["first", "second", "third"]:
			label = citizen.choices[option.code - 13]
		if option.effect == "favor_finish":
			var messenger := wanted_delivery(actor, citizen)
			label = label.replace("{from}", messenger.name)
		list.append({"code": option.code, "label": label})
	return list

func select(peer: int, code: int, citizen: Dictionary, actor: Node, record: RefCounted, archive: bool, now: float) -> Dictionary:
	var state: Dictionary = conversations.get(peer, {})
	if state.get("expires", 0.0) <= now or state.get("code") != citizen.code:
		return {}
	var picked: Dictionary = {}
	for candidate in options(peer, citizen, actor, archive):
		if candidate.code == code:
			picked = candidate
			break
	if picked.is_empty():
		return {}
	var key := Catalog.mission_id(citizen)
	var line := ""
	var changed := false
	var next := "greeting"
	var effect: String = Graph.entry(code).effect
	match effect:
		"bio":
			line = citizen.biography
			var known := PackedStringArray()
			for member: String in citizen.relations:
				var related := Catalog.named(member)
				if not related.is_empty():
					known.append(related.name)
			if not known.is_empty():
				line += "\n\nPessoas próximas · " + ", ".join(known)
			var rival := Catalog.named(citizen.rival)
			if not rival.is_empty():
				line += "\nDivergência com %s." % rival.name
			next = "bio"
		"briefing":
			line = "%s\n\nVá até %s. Examine a ficha da bancada, depois me procure para comparar os dados." % [
				citizen.measurement, station_name(citizen)]
			next = "briefing"
		"accept":
			changed = actor.missions.advance(key, "accept")
			line = "Deixei a ficha em %s. Observe as condições do ensaio antes de explicar o resultado." % station_name(citizen)
		"question":
			line = citizen.measurement + "\n\n" + citizen.question
			next = "question"
		"careful", "rash":
			var careful := code == 6
			actor.exploration[opinion_key(citizen)] = 1 if careful else 2
			adjust_trust(actor, citizen, 2 if careful else -2)
			line = "Gosto de quem verifica comigo. Se a ficha contrariar minha hipótese, anotamos isso." if careful else 				"Uma impressão pode orientar a próxima pergunta. Para sustentar a conclusão, eu ainda quero ver a medida."
			changed = true
		"archive":
			line = "A maquete segue fechada enquanto o Arquivo estiver isolado. Iara sabe o que falta para abrir a comporta."
		"first", "second", "third":
			if record == null:
				return {}
			# Award first. A full bag leaves the investigation available for another attempt.
			if code - 13 == citizen.correct and not actor.bag.give(REWARD):
				line = "O relatório está pronto. Abra um espaço na bolsa para meu selo de participação."
				next = "results"
			else:
				var success := Lessons.verify(record, citizen, code - 13)
				if success:
					actor.missions.advance(key, "conclude", PackedStringArray(["recorded"]))
					adjust_trust(actor, citizen, 2)
					line = citizen.feedback + "\n\nEvidência registrada na Biblioteca. Você recebeu um Selo da Comunidade."
					next = "conclusion"
				else:
					line = "Vamos conferir a anotação de campo. Escolha uma resposta que você consiga sustentar com aqueles dados."
					next = "results"
				changed = true
		"conclusion":
			line = citizen.feedback
			next = "conclusion"
		"confidence":
			line = citizen.special + "\n\nDestinatário · " + String(Catalog.named(citizen.relations[0]).name)
			next = "confidence"
		"favor_start":
			actor.exploration[favor_key(citizen)] = 1
			line = "O recado é seu para entregar. %s vai saber de onde veio." % Catalog.named(citizen.relations[0]).name
			changed = true
		"favor_finish":
			var sender := wanted_delivery(actor, citizen)
			actor.exploration[favor_key(sender)] = 2
			adjust_trust(actor, sender, 1)
			adjust_trust(actor, citizen, 1)
			line = "Reconheço a letra de %s. Guardei o recado comigo. Diga que o recebi." % sender.name
			changed = true
	state.history.append("Você · " + String(picked.label))
	state.expires = now + WINDOW
	state.node = next
	state.performance = LineMotion.line(LineMotion.choice(effect, next), line)
	return page(peer, citizen, actor, line, archive, changed)

func page(peer: int, citizen: Dictionary, actor: Node, line: String, archive: bool, changed: bool = false) -> Dictionary:
	var state := conversations[peer]
	state.history.append("%s · %s" % [citizen.name, line])
	if state.history.size() > 14:
		state.history = state.history.slice(-14)
	return {"npc": citizen.code, "line": line, "choices": options(peer, citizen, actor, archive),
		"history": state.history, "trust": trust(actor, citizen), "friendship": friendship(actor, citizen),
		"reputation": reputation(actor, citizen.region), "changed": changed, "performance": state.performance}

static func observe(actor: Node, record: RefCounted, citizen: Dictionary, trial: int = -1) -> Dictionary:
	var region := Regions.find(citizen.region)
	var plan := region.city
	var lot := Catalog.lot(plan, citizen.station)
	if record == null or lot < 0 or actor.position.distance_squared_to(plan.station(lot)) > 2.0 * 2.0:
		return {}
	if plan.has_interior(lot) and plan.room_at(actor.position) != lot:
		return {}
	var mission := Catalog.mission_id(citizen)
	if Experiments.PROTOCOLS.has(citizen.id):
		if actor.missions.stage(mission) != Quest.FIELD:
			return {}
		return bench(actor, record, citizen, mission, trial)
	if trial >= 0 or not actor.missions.advance(mission, "observe"):
		return {}
	record.attempt(mission, Lessons.FIELD, true, citizen.measurement)
	return {"sample": citizen.measurement, "notice": citizen.title, "npc": citizen.code, "changed": true}

static func bench(actor: Node, record: RefCounted, citizen: Dictionary, mission: String, trial: int) -> Dictionary:
	var key := Experiments.progress_key(citizen.id)
	var mask: int = actor.exploration.get(key, 0)
	var data: Array = Experiments.PROTOCOLS[citizen.id]
	var updated := false
	if trial in [0, 1] and not (mask & (1 << trial)):
		mask |= 1 << trial
		actor.exploration[key] = mask
		updated = true
	var text: String = data[0]
	var controls: Array[Dictionary] = []
	for index in 2:
		if mask & (1 << index):
			text += "\n\n" + Experiments.read(citizen.id, index)
		else:
			controls.append({"code": index, "label": data[1][index]})
	if mask == 3 and actor.missions.advance(mission, "observe"):
		record.attempt(mission, Lessons.FIELD, true, text)
		text += "\n\nCaderno atualizado. Compare os resultados com " + citizen.name + "."
	return {"sample": text, "notice": citizen.title, "npc": citizen.code, "trials": controls, "changed": updated}

static func station_point(citizen: Dictionary) -> Vector3:
	var plan := Regions.find(citizen.region).city
	var lot := Catalog.lot(plan, citizen.station)
	return plan.station(lot) if lot >= 0 else Vector3.INF

static func station_name(citizen: Dictionary) -> String:
	var plan := Regions.find(citizen.region).city
	var lot := Catalog.lot(plan, citizen.station)
	return plan.lots[lot].name if lot >= 0 else plan.title

static func opinion_key(citizen: Dictionary) -> String:
	return "npc_opinion_" + String(citizen.id)

static func trust_key(citizen: Dictionary) -> String:
	return "npc_trust_" + String(citizen.id)

static func favor_key(citizen: Dictionary) -> String:
	return "npc_favor_" + String(citizen.id)

static func trust(actor: Node, citizen: Dictionary) -> int:
	return clampi(actor.exploration.get(trust_key(citizen), 3) - 1, 0, 6)

static func adjust_trust(actor: Node, citizen: Dictionary, amount: int) -> void:
	actor.exploration[trust_key(citizen)] = clampi(trust(actor, citizen) + amount, 0, 6) + 1

static func favor(actor: Node, citizen: Dictionary) -> int:
	return actor.exploration.get(favor_key(citizen), 0)

static func wanted_delivery(actor: Node, receiver: Dictionary) -> Dictionary:
	for resident: Dictionary in Catalog.in_region(receiver.region):
		if not resident.special.is_empty() and receiver.id == resident.relations[0] and favor(actor, resident) == 1:
			return resident
	return {}

static func reputation(actor: Node, region: String) -> int:
	var steps := 0
	for citizen: Dictionary in Catalog.in_region(region):
		if actor.missions.stage(Catalog.mission_id(citizen)) == Quest.DONE:
			steps += 1
		if favor(actor, citizen) == 2:
			steps += 1
	return steps


static func friendship(actor: Node, citizen: Dictionary) -> bool:
	var rival := Catalog.named(citizen.rival)
	var divided := not rival.is_empty() and trust(actor, rival) >= 4
	return trust(actor, citizen) >= (5 if divided else 4)
