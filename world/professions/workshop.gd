extends RefCounted

signal cue(peer: int, variant: StringName)
signal completed(peer: int, message: String, result: Dictionary)
signal equipped(peer: int)

const Catalog = preload("res://world/professions/catalog.gd")
const Weapons = preload("res://characters/equipment/weapon_families.gd")
const Explorer = preload("res://characters/explorer.gd")

# Prepared work is transient. Only a completed transaction updates inventory and mastery.
var _active: Dictionary[int, Dictionary] = {}

func request(peer: int, actor: Explorer, action: int, index: int, at := Catalog.STATION, region_id: String = "") -> bool:
	if not at.is_finite() or actor.global_position.distance_squared_to(at) > Catalog.REACH * Catalog.REACH or actor.health <= 0 or actor.mounted or _active.has(peer):
		return false
	var families := Weapons.ROWS.keys()
	if action == Catalog.EQUIP:
		if index not in range(families.size()):
			return false
		var id := Weapons.item(families[index])
		if actor.bag.equipped_item("weapon") == id:
			actor.bag.unequip("weapon")
		elif not actor.bag.equip(id):
			return false
		actor.refresh_equipment()
		equipped.emit(peer)
		return true
	var job: Array
	var regional := ""
	var refinement := action in [Catalog.REFINE_WEAPON, Catalog.REFINE_ARMOR]
	if action == Catalog.BEGIN and index in range(Catalog.JOBS.size()):
		job = Catalog.JOBS[index].duplicate()
		if index == Catalog.specialty_index(region_id):
			job.append(2)
			regional = Catalog.REGIONAL_MATERIALS.get(region_id, "")
	elif action == Catalog.FORGE and index in range(families.size()):
		var family: String = families[index]
		var materials := Weapons.materials_for(family)
		job = ["smithing", Weapons.ROWS[family][0], "martelo", materials, Weapons.item(family)]
	elif refinement:
		var armor := action == Catalog.REFINE_ARMOR
		if (armor and index != 0) or (not armor and index not in range(families.size())):
			return false
		var item_id: String = Catalog.ARMOR if armor else Weapons.item(families[index])
		var inputs := {"work_ingot": 2}
		for material: String in Catalog.refinement_materials(armor):
			if actor.bag.count(material) > 0:
				inputs[material] = 1
				break
		if inputs.size() == 1:
			return false
		job = ["smithing", "", "martelo", inputs, item_id]
	else:
		return false
	if not _can_complete(actor, job, regional, refinement):
		return false
	var facing := (at - actor.global_position).slide(Vector3.UP)
	actor.heading = facing.normalized() if facing.length_squared() > .03 else Vector3.FORWARD
	_active[peer] = {"job": job, "left": Catalog.TIME, "origin": actor.global_position, "hp": actor.health, "station": at,
		"regional": regional, "refinement": refinement}
	cue.emit(peer, StringName(job[2]))
	return true

func busy(peer: int) -> bool:
	return _active.has(peer)

func cancel(peer: int) -> void:
	if _active.erase(peer):
		cue.emit(peer, &"")

func tick(players: Dictionary, delta: float) -> void:
	for peer: int in _active.keys():
		var actor: Explorer = players.get(peer)
		var state: Dictionary = _active[peer]
		if actor == null or actor.health <= 0 or actor.health < int(state.hp) or actor.mounted or actor.dash_left > 0.0 \
				or actor.global_position.distance_squared_to(state.origin) > .43 \
				or actor.global_position.distance_squared_to(state.station) > Catalog.REACH * Catalog.REACH:
			cancel(peer)
			continue
		state.left = float(state.left) - delta
		if state.left > 0.0:
			continue
		_active.erase(peer)
		var job: Array = state.job
		var regional: String = state.regional
		var refinement: bool = state.refinement
		if not _can_complete(actor, job, regional, refinement):
			cue.emit(peer, &"")
			continue
		# The authority runs this block to completion in a single tick.
		for id: String in job[3]:
			actor.bag.take(id, job[3][id])
		var item_id: String = job[4]
		var title := actor.bag.item_definition(item_id).title
		var result := {}
		if refinement:
			actor.exploration[Catalog.refinement_key(item_id)] = 1
			result = {"refinement": item_id, "message": "Aperfeiçoado · " + title}
		else:
			actor.bag.give(item_id, int(job[5]) if job.size() > 5 else 1)
			if not regional.is_empty():
				actor.bag.give(regional)
				title += " + " + actor.bag.item_definition(regional).title
			if not Weapons.family_for_item(item_id).is_empty() and not actor.exploration.has("recipe_" + item_id):
				actor.exploration["recipe_" + item_id] = 1
				result = {"recipe": item_id, "message": "Receita registrada · " + title}
		var mastery := "work_" + String(job[0])
		actor.exploration[mastery] = mini(999999, int(actor.exploration.get(mastery, 0)) + 1)
		cue.emit(peer, &"")
		completed.emit(peer, title + " · Produção concluída", result)

static func _can_complete(actor: Explorer, job: Array, regional: String, refinement: bool) -> bool:
	var item := actor.bag.item_definition(job[4])
	if item == null:
		return false
	if refinement:
		if actor.bag.count(item.id) == 0 or actor.exploration.has(Catalog.refinement_key(item.id)):
			return false
	else:
		var amount := int(job[5]) if job.size() > 5 else 1
		if actor.bag.count(item.id) > item.stack_limit - amount:
			return false
		if not regional.is_empty():
			var material := actor.bag.item_definition(regional)
			if material == null or actor.bag.count(regional) >= material.stack_limit:
				return false
	for id: String in job[3]:
		if actor.bag.count(id) < int(job[3][id]):
			return false
	return true
