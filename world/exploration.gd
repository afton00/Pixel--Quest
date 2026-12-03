extends RefCounted

const Regions = preload("res://world/regions/catalog.tres")
const Explorer = preload("res://characters/explorer.gd")
const Site = preload("res://world/exploration_site.gd")
const Learning = preload("res://education/learning_record.gd")

const HELLO := 191
const INTERACT := 10
const ANSWER := 11
const MOUNT := 12

const FOREST := "primordial_forest"
const STONE_VALE := 0
const STONE_FOREST := 1
const STATION := 2
const CACHE := 3
const SITE_FIRST := 4
const VALE_STONE := Vector3(0, 0, 28)
const FOREST_STONE := Vector3(0, 0, 43)
const STATION_AT := Vector3(0, 0, 83)
const CACHE_AT := Vector3(-25, 0, 91)
const REACH := 1.9
const SADDLE := "cedar_trail_saddle"
const AMBER := "canopy_amber"
const WAYSTONES := ["vale_waystone", "forest_waystone"]
const OBJECTIVE = preload("res://education/objectives/forest_fieldwork.tres")
const SITES: Array[Site] = [
	preload("res://world/sites/stream.tres"),
	preload("res://world/sites/clearing.tres"),
	preload("res://world/sites/ridge.tres"),
]

static func facts(actor: Explorer, legacy_facts: PackedStringArray) -> PackedStringArray:
	var combined := legacy_facts.duplicate()
	for id: String in WAYSTONES:
		if actor.exploration.has(id):
			combined.append(id)
	for id: String in actor.exploration:
		if id.begins_with("visit_"):
			combined.append(id)
	return combined

static func waystones_known(actor: Explorer) -> bool:
	return actor.exploration.has(WAYSTONES[0]) and actor.exploration.has(WAYSTONES[1])

static func in_mount_range(at: Vector3) -> bool:
	var region := Regions.region_at(at)
	if region.landscape != null:
		return region.landscape.elevation(region.landscape.local_at(at)) >= region.landscape.waterline - .16
	return at.x > -38.0 and at.x <= 38.0 and at.z > 13.0 and at.z <= 116.0 \
		and (at.z > 36.0 or absf(at.x) < 15.0) and (at.x >= -21.0 or at.z < 84.0)

static func at_point(point: Vector3, actor: Explorer) -> bool:
	return point.distance_squared_to(actor.position) <= REACH * REACH

static func nearby(actor: Explorer) -> int:
	for index in SITES.size():
		if at_point(SITES[index].position, actor):
			return SITE_FIRST + index
	if at_point(VALE_STONE, actor):
		return STONE_VALE
	if at_point(FOREST_STONE, actor):
		return STONE_FOREST
	if at_point(STATION_AT, actor):
		return STATION
	if at_point(CACHE_AT, actor) and actor.bag.count(AMBER) == 0:
		return CACHE
	return -1

static func title(actor: Explorer, point: int) -> String:
	match point:
		STONE_VALE, STONE_FOREST:
			return "Consultar marco de viagem" if actor.exploration.has(WAYSTONES[point]) else "Sintonizar marco"
		STATION:
			return "Consultar a Estação dos Rastros"
		CACHE:
			return "Abrir o baú do rochedo"
	return "Examinar " + SITES[point - SITE_FIRST].title

static func answer_target(site: int, option: int) -> int:
	return site * 4 + option

static func perform(actor: Explorer, learning: Learning, action: int, target: int) -> Dictionary:
	if action == MOUNT:
		if target != 0 or (not actor.mounted and (not in_mount_range(actor.position) or actor.bag.count(SADDLE) == 0)):
			return {}
		actor.set_mounted(not actor.mounted)
		return {"message": "Cedrilho de Trilha · montado" if actor.mounted else "Cedrilho de Trilha · desmontado"}
	if action == ANSWER:
		return _answer(actor, learning, target)
	if action != INTERACT or target < 0 or nearby(actor) != target:
		return {}
	if target >= SITE_FIRST:
		var site := target - SITE_FIRST
		return {"site": site, "message": "", "passed": false}
	match target:
		STONE_VALE, STONE_FOREST:
			var id: String = WAYSTONES[target]
			if actor.exploration.has(id):
				return {"message": "Visite o outro marco a pé para ligar os dois destinos."}
			actor.exploration[id] = 1
			return {"changed": true, "message": "Viagem rápida disponível." if waystones_known(actor) else "Marco sintonizado. Visite o outro pela estrada."}
		STATION:
			if actor.bag.give(SADDLE):
				return {"changed": true, "message": "Sela recebida · Pressione M na trilha para montar o Cedrilho."}
			return {"message": "A patrulha se abriga quando chove. Procure os marcos junto às trilhas."}
		CACHE:
			if actor.bag.give(AMBER):
				return {"changed": true, "message": "Tesouro encontrado · Âmbar do Dossel"}
	return {}

static func _answer(actor: Explorer, learning: Learning, target: int) -> Dictionary:
	if target < 0 or target >= SITES.size() * 4 or learning == null:
		return {}
	var index := target >> 2
	var choice := target % 4
	var site := SITES[index]
	if choice >= site.answers.size() or not at_point(site.position, actor):
		return {}
	var passed := choice == site.correct
	var message := site.explanation if passed else "Observe os detalhes do lugar e tente outra hipótese."
	learning.attempt(OBJECTIVE.id, site.id, passed, message)
	return {"site": index, "message": message, "passed": passed, "changed": true, "mastered": learning.mastered(OBJECTIVE.id)}
