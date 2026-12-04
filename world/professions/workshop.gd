extends RefCounted

signal cue(peer: int, variant: StringName)
signal completed(peer: int, message: String)
signal equipped(peer: int)

const Catalog = preload("res://world/professions/catalog.gd")
const Weapons = preload("res://characters/equipment/weapon_families.gd")
const Explorer = preload("res://characters/explorer.gd")

# Prepared work is transient. Only a completed transaction updates inventory and mastery.
var _active: Dictionary[int, Dictionary] = {}

func request(peer: int, actor: Explorer, action: int, index: int, at := Catalog.STATION, specialty: int = -1) -> bool:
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
	if action == Catalog.BEGIN and index in range(Catalog.JOBS.size()):
		job = Catalog.JOBS[index].duplicate()
		if index == specialty:
			job.append(2)
	elif action == Catalog.FORGE and index in range(families.size()):
		var family: String = families[index]
		var ranged := float(Weapons.ROWS[family][6]) > 0.0
		var materials := {"work_frame": 1, "work_cloth": 1} if ranged else {"work_ingot": 1, "work_wood": 1}
		job = ["smithing", Weapons.ROWS[family][0], "martelo", materials, Weapons.item(family)]
	else:
		return false
	if not _can_complete(actor, job):
		return false
	var facing := (at - actor.global_position).slide(Vector3.UP)
	actor.heading = facing.normalized() if facing.length_squared() > .03 else Vector3.FORWARD
	_active[peer] = {"job": job, "left": Catalog.TIME, "origin": actor.global_position, "hp": actor.health, "station": at}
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
		if not _can_complete(actor, job):
			cue.emit(peer, &"")
			continue
		# The authority runs this block to completion in a single tick.
		for id: String in job[3]:
			actor.bag.take(id, job[3][id])
		actor.bag.give(job[4], int(job[5]) if job.size() > 5 else 1)
		var mastery := "work_" + String(job[0])
		actor.exploration[mastery] = mini(999999, int(actor.exploration.get(mastery, 0)) + 1)
		cue.emit(peer, &"")
		completed.emit(peer, actor.bag.item_definition(job[4]).title + " · Produção concluída")

static func _can_complete(actor: Explorer, job: Array) -> bool:
	var item := actor.bag.item_definition(job[4])
	var amount := int(job[5]) if job.size() > 5 else 1
	if item == null or actor.bag.count(item.id) > item.stack_limit - amount:
		return false
	for id: String in job[3]:
		if actor.bag.count(id) < int(job[3][id]):
			return false
	return true
