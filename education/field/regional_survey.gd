extends RefCounted

const Layout = preload("res://world/frontier/layout.gd")
const Learning = preload("res://education/learning_record.gd")
const Objective = preload("res://education/learning_objective.gd")
const Explorer = preload("res://characters/explorer.gd")
const Regions = preload("res://world/regions/catalog.tres")
const HELLO := 193
const OBSERVE := 13
const BASE := 100
const STATIONS := 3
const TASKS := ["field_baseline", "field_comparison", "field_conclusion"]
const IDS := ["vale_mill_basin", "forest_deep_wood", "mountain_kingdom", "ancestral_marsh", "giants_canyon"]

static func layout_for(id: String) -> Layout:
	var region := Regions.find(id)
	return region.landscape if region != null else null

static func objective_for(layout: Layout) -> Objective:
	var objective := Objective.new()
	objective.id = "survey_" + layout.id
	objective.title = layout.quest
	objective.description = layout.conclusion
	objective.required_evidence = PackedStringArray(TASKS)
	return objective

static func register(record: Learning) -> void:
	for id: String in IDS:
		record.register(objective_for(layout_for(id)))

static func progress_key(id: String) -> String:
	return "survey_" + id

static func discovery_key(id: String) -> String:
	return "visit_" + id

static func stage(actor: Explorer, id: String) -> int:
	return clampi(int(actor.exploration.get(progress_key(id), 0)), 0, STATIONS)

static func nearby(actor: Explorer, layout: Layout) -> int:
	var area := IDS.find(layout.id)
	for index in layout.stations.size():
		if actor.position.distance_squared_to(layout.world_at(layout.stations[index])) <= 2.65 * 2.65:
			return BASE + area * STATIONS + index
	return -1

static func prompt(actor: Explorer, layout: Layout, code: int) -> String:
	var point := (code - BASE) % STATIONS
	var current := stage(actor, layout.id)
	if point == 2 and current == 2:
		return "Concluir relatório e recolher amostra"
	if point > current:
		return "Consultar " + layout.station_names[point]
	return "Registrar " + layout.station_names[point] if point == current else "Rever " + layout.station_names[point]

static func mark_discovery(actor: Explorer) -> bool:
	var region := Regions.region_at(actor.position)
	if region.landscape == null:
		return false
	var key := discovery_key(region.id)
	if actor.exploration.has(key):
		return false
	actor.exploration[key] = 1
	return true

static func perform(actor: Explorer, learning: Learning, code: int) -> Dictionary:
	if learning == null or code < BASE or code >= BASE + IDS.size() * STATIONS:
		return {}
	var area: int = (code - BASE) / STATIONS
	var point := (code - BASE) % STATIONS
	var layout := layout_for(IDS[area])
	if not layout.contains(actor.position) or nearby(actor, layout) != code:
		return {}
	var current := stage(actor, layout.id)
	var objective_id := progress_key(layout.id)
	if point > current:
		return {"survey": layout.id, "message": "Falta registrar " + layout.station_names[current] + ".", "stage": current}
	var note := observation(layout, point)
	if point < current:
		return {"survey": layout.id, "message": note, "stage": current}
	if point == 2 and not actor.bag.give(layout.reward):
		return {"survey": layout.id, "message": "A pilha desta amostra está cheia.", "stage": current}
	learning.attempt(objective_id, TASKS[point], true, note)
	actor.exploration[objective_id] = current + 1
	actor.exploration[discovery_key(layout.id)] = 1
	return {"survey": layout.id, "message": note, "stage": current + 1,
		"changed": true, "sample": layout.reward if point == 2 else ""}

static func observation(layout: Layout, point: int) -> String:
	if point == 0:
		return layout.introduction
	if point == 2:
		return layout.conclusion
	var lower := layout.stations[0]
	var upper := layout.stations[1]
	var first := layout.elevation(lower)
	var second := layout.elevation(upper)
	match layout.biome:
		Layout.Biome.LOWLAND:
			return "%s A tomada está %s m acima do ponto junto à roda." % [layout.instruction, decimal(absf(first - second))]
		Layout.Biome.ALPINE:
			var rise := absf(second - first)
			var span := lower.distance_to(upper)
			return "%s As balizas diferem %s m em %s m horizontais, cerca de %s%%." % [
				layout.instruction, decimal(rise), decimal(span), decimal(rise * 100.0 / span)]
		Layout.Biome.WETLAND:
			var basin := layout.elevation(layout.pool)
			return "%s A base da aldeia está %s m acima do fundo da bacia." % [layout.instruction, decimal(second - basin)]
		Layout.Biome.CANYON:
			return layout.instruction + " No modelo do paredão, a faixa ocre repousa sobre a camada escura e sustenta a faixa clara."
		_:
			return layout.instruction + " Na margem protegida, folhas, ramos e húmus cobrem o solo sob a copa."

static func decimal(value: float) -> String:
	return ("%.1f" % value).replace(".", ",")
