extends RefCounted

const Episode = preload("res://quests/campaign/episode.gd")
const Catalog = preload("res://quests/catalog.tres")
const Campus = preload("res://world/academy/layout.gd")
const Regions = preload("res://world/regions/catalog.tres")
const Evidence = preload("res://education/campaign_evidence.gd")

const HELLO := 197
const OPEN := 30
const CHOOSE := 31
const STRIDE := 256
const STEP_CODES := 16
const ROLE_CODES := 8
const RANGE := 1.75
const TEAM_RADIUS := 38.0
const TEAM_WINDOW_MS := 45000
const KINDS := Episode.KINDS

var _offers: Dictionary[int, int] = {}
var _contributions: Dictionary[int, Dictionary] = {}

static func episode(index: int) -> Episode:
	return Catalog.definitions[index] as Episode if index in range(Catalog.definitions.size()) else null

static func finished(actor: Node3D, id: String) -> bool:
	var mission := Catalog.find(id)
	return mission != null and actor.missions.stage(id) == mission.objectives.size() - 1

static func condition_met(actor: Node3D, condition: String) -> bool:
	if condition.is_empty():
		return true
	if "=" in condition:
		return actor.campaign_choices.get(condition.get_slice("=", 0), "") == condition.get_slice("=", 1)
	return finished(actor, condition)

static func available(actor: Node3D, mission: Episode) -> bool:
	return condition_met(actor, mission.prerequisite) and condition_met(actor, mission.condition)

static func point(mission: Episode, stage: int, role: int = 0) -> Vector3:
	var step := mission.steps[stage]
	var at: Vector3 = step.get("partner", step.point) if role == 1 else step.point
	var region := Regions.find(mission.region)
	if region.landscape != null:
		at.y = region.landscape.elevation(region.landscape.local_at(at))
	return at

static func code(index: int, stage: int, role: int = 0) -> int:
	return index * STRIDE + stage * STEP_CODES + role * ROLE_CODES

static func nearby(actor: Node3D, online: bool, tracked: String = "") -> Dictionary:
	var best := RANGE * RANGE
	var interaction: Dictionary = {}
	for station: Dictionary in stations(actor, online):
		var distance := actor.position.distance_squared_to(station.point)
		if distance <= RANGE * RANGE and station.id == tracked:
			return station
		if distance <= best:
			best = distance
			interaction = station
	return interaction

static func stations(actor: Node3D, online: bool) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var region := Regions.region_at(actor.position)
	for index in range(Catalog.definitions.size()):
		var mission := episode(index)
		if mission == null or region.id != mission.region or not available(actor, mission):
			continue
		if mission.category == "cooperative" and not online:
			continue
		var stage: int = actor.missions.stage(mission.id)
		if stage >= mission.steps.size():
			continue
		var step := mission.steps[stage]
		for role in (2 if step.kind == "team" else 1):
			result.append({"id": mission.id, "code": code(index, stage, role), "point": point(mission, stage, role),
				"label": step.get("alt_label", step.label) if role == 1 else step.label,
				"kind": step.kind, "speaker": step.speaker})
	return result

static func select_main(actor: Node3D) -> String:
	for definition in Catalog.definitions:
		var mission := definition as Episode
		if mission != null and mission.chapter > 0 and available(actor, mission) and not finished(actor, mission.id):
			return mission.id
	return ""

static func reputation(choices: Dictionary) -> Dictionary:
	var result := {"Circulação": 0, "Custódia": 0, "Rede das Margens": 0, "Iara": 0, "Miro": 0}
	for key: String in choices:
		var value: String = choices[key]
		match value:
			"publicar", "rede": result["Circulação"] += 1
			"velar", "custodia": result["Custódia"] += 1
			"asilo", "anistia": result["Rede das Margens"] += 1
		if key == "testemunho":
			result["Iara"] += 1 if value == "velar" else -1
		if key == "miro":
			result["Miro"] += 1 if value == "asilo" else -1
	return result

func close(id: int) -> void:
	_offers.erase(id)
	_contributions.erase(id)

func command(id: int, actor: Node3D, action: int, target: int, record: RefCounted, online: bool, players: Dictionary) -> Dictionary:
	if target < 0 or target >= Catalog.definitions.size() * STRIDE:
		return {}
	var mission := episode(target / STRIDE)
	if mission == null or not available(actor, mission) or Regions.region_at(actor.position).id != mission.region:
		return {}
	if mission.category == "cooperative" and not online:
		return {}
	var stage := (target % STRIDE) / STEP_CODES
	var role := (target % STEP_CODES) / ROLE_CODES
	var option := target % ROLE_CODES
	if stage != actor.missions.stage(mission.id) or stage >= mission.steps.size():
		return {}
	var step := mission.steps[stage]
	var team: bool = step.kind == "team"
	if (team and not online) or (not team and role != 0) or actor.position.distance_to(point(mission, stage, role)) > RANGE:
		return {}
	var base := target - option
	if action == OPEN and option == 0:
		_offers[id] = base
		return _page(actor, mission, step, base, role, record)
	if action != CHOOSE or _offers.get(id, -1) != base:
		return {}
	var page := _page(actor, mission, step, base, role, record)
	if option >= page.options.size() or not page.blocked.is_empty():
		return {}
	if team:
		return _contribute(id, actor, mission, stage, role, option, point(mission, stage, role), players)
	if step.has("answer"):
		var grade := Evidence.evaluate(mission, step, option, record)
		if step.has("model"):
			page.model = step.model
			page.readings = grade.model.readings
			page.passed = grade.passed
		if not grade.passed:
			page.feedback = grade.text
			page.hint = Evidence.guidance(mission, step, record)
			page.changed = not String(step.get("evidence", "")).is_empty()
			return page
		page.feedback = grade.text
	else:
		page.feedback = step.get("success", "")
	if step.kind == "choice":
		var branch: Dictionary = step.branches[option]
		actor.campaign_choices[step.key] = branch.id
		page.feedback = branch.text
		if branch.has("item"):
			actor.bag.give(branch.item)
	_advance(id, actor, mission, page)
	return page

func _page(actor: Node3D, mission: Episode, step: Dictionary, base: int, role: int, record: RefCounted) -> Dictionary:
	var gate: String = step.get("requires", "")
	var line: String = step.get("alt_line", step.line) if role == 1 else step.line
	for key: String in step.get("reactions", {}):
		var value: String = actor.campaign_choices.get(key, "")
		line += "\n\n" + String(step.reactions[key].get(value, ""))
	return {"code": base, "id": mission.id, "title": mission.title, "speaker": step.speaker,
		"line": line, "kind": step.kind, "chapter": mission.chapter,
		"label": step.get("alt_label", step.label) if role == 1 else step.label, "options": step.get("alt_options", step.options) if role == 1 else step.options,
		"point": point(mission, (base % STRIDE) / STEP_CODES, role),
		"blocked": "" if condition_met(actor, gate) else step.get("blocked", "Conclua o requisito no diário."),
		"hint": Evidence.guidance(mission, step, record),
		"scene": step.get("scene", false), "feedback": ""}

func _advance(id: int, actor: Node3D, mission: Episode, reply: Dictionary, participants: int = 1) -> void:
	if not actor.missions.advance(mission.id, "campaign_step", [], participants):
		return
	_offers.erase(id)
	reply.changed = true
	reply.advanced = true
	reply.options = []
	if finished(actor, mission.id):
		actor.experience += mission.reward_xp
		if not mission.reward_item.is_empty():
			actor.bag.give(mission.reward_item)
		reply.completed = true
		reply.reward = mission.reward_xp
	else:
		reply.next = mission.objectives[actor.missions.stage(mission.id)]

func _contribute(id: int, actor: Node3D, mission: Episode, stage: int, role: int, answer: int, at: Vector3, players: Dictionary) -> Dictionary:
	var step := mission.steps[stage]
	var correct: int = step.answer if role == 0 else step.alt_answer
	if answer != correct:
		_contributions.erase(id)
		return {"notice": step.retry}
	var now := Time.get_ticks_msec()
	prune_contributions(players, now)
	_contributions[id] = {"mission": mission.id, "stage": stage, "role": role, "at": at, "until": now + TEAM_WINDOW_MS}
	for peer: int in _contributions.keys():
		var claim := _contributions[peer]
		var ally: Node3D = players.get(peer)
		if peer == id or claim.mission != mission.id or claim.stage != stage or claim.role == role:
			continue
		if ally.missions.stage(mission.id) != stage or not available(ally, mission) or actor.position.distance_to(ally.position) > TEAM_RADIUS:
			continue
		_contributions.erase(peer)
		_contributions.erase(id)
		var reply := {"notice": step.success}
		var partner_reply := reply.duplicate()
		_advance(id, actor, mission, reply, 2)
		_advance(peer, ally, mission, partner_reply, 2)
		reply.partner = peer
		reply.partner_reply = partner_reply
		return reply
	return {"notice": "Seu sinal foi registrado por 45 segundos. Permaneça no posto até a resposta do outro explorador."}

static func escort_speaker(actor: Node3D) -> String:
	for definition in Catalog.definitions:
		var mission := definition as Episode
		if mission == null or not available(actor, mission):
			continue
		var stage: int = actor.missions.stage(mission.id)
		if stage > 0 and stage < mission.steps.size() and mission.steps[stage].kind == "escort":
			if Regions.region_at(actor.position).id == mission.region:
				return mission.steps[stage].speaker
	return ""


func prune_contributions(players: Dictionary, now: int) -> void:
	for peer: int in _contributions.keys():
		var claim := _contributions[peer]
		var actor: Node3D = players.get(peer)
		if actor == null or actor.health <= 0 or claim.until < now or actor.position.distance_to(claim.at) > RANGE:
			_contributions.erase(peer)

static func guidance_to(actor: Node3D, mission: Episode, stage: int) -> Dictionary:
	var here := Regions.region_at(actor.position)
	var goal := Regions.find(mission.region)
	if here == goal:
		var text: String = mission.objectives[stage]
		var step := mission.steps[stage]
		if not condition_met(actor, step.get("requires", "")):
			text = step.get("blocked", text)
		return {"marker": point(mission, stage), "text": text}
	if here.id == "tide_cistern":
		return _portal_guidance("leave_cistern")
	if goal.id == "tide_cistern" and here.id == "awakening_valley":
		return _portal_guidance("enter_cistern")
	if here.id == Campus.ID:
		return {"marker": Campus.RETURN_POST, "text": "Use a Estação de Retorno da Academia."}
	var outdoors := ["primordial_forest", "forest_deep_wood", "mountain_kingdom", "ancestral_marsh", "giants_canyon"]
	var returning: bool = goal.id not in outdoors
	if here.id in outdoors:
		match here.id:
			"giants_canyon": return _portal_guidance("desfiladeiro_lajes")
			"mountain_kingdom":
				return _portal_guidance("lajes_desfiladeiro" if goal.id == "giants_canyon" else "sete_lajes_bosque")
			"ancestral_marsh": return _portal_guidance("palafitas_bosque")
			"forest_deep_wood":
				if returning:
					return {"marker": Vector3(0, 0, 116), "text": "Siga o caminho norte do Bosque de volta à Floresta e ao Vale."}
				return _portal_guidance("bosque_palafitas" if goal.id == "ancestral_marsh" else "bosque_sete_lajes")
			"primordial_forest":
				return {"marker": Vector3(0, 0, 37 if returning else 117),
					"text": "Siga a trilha dos marcos até o Vale." if returning else "Siga a trilha até a entrada do Bosque das Nascentes."}
	if here.city != null:
		if here.id == "vale_bairro" and goal.city == null and goal.id != Campus.ID:
			return {"marker": Vector3(26, 0, -43), "text": "Saia do Bairro pelo portão oeste e volte ao Vale."}
		var station: Vector3 = here.city.center + here.city.DEPOT
		if here.id != "vale_bairro":
			return {"marker": station, "text": "Na Estação Cívica, embarque de volta ao Bairro do Canal."}
		return {"marker": station, "text": "Na Estação Cívica, selecione " + goal.title + "."}
	if goal.id in outdoors:
		return {"marker": Vector3(0, 0, 15), "text": "Siga pela estrada sul do Vale até a Floresta Primordial."}
	var toward_city := Vector3(16, 0, 6) if actor.position.x < 16 else Vector3(24, 0, -42.8)
	return {"marker": toward_city, "text": "Pelo portão leste do Vale, siga a passagem até o Bairro do Canal."}

static func _portal_guidance(id: String) -> Dictionary:
	var portal := Regions.portal(id)
	return {"marker": portal.entrance, "text": portal.prompt + " · E"}
