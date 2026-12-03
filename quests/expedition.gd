extends Node3D

signal changed(phase: int, mask: int)
signal journal(actor: CharacterBody3D, message: String)

const CARTOGRAPHY = preload("res://quests/catalog/valley_cartography.tres")
const CISTERN_MISSION = preload("res://quests/catalog/tide_cistern.tres")
const Coast = preload("res://world/cistern.gd")
const Bag = preload("res://items/bag.gd")
const Guard = preload("res://combat/stone_sentinel.gd")
const Warden = preload("res://combat/tide_warden.gd")

const PICK: int = 0
const USE: int = 1
const MIRO: int = 2
const MARK: int = 3
const AYLA: int = 4
const TRAVEL: int = 5
const SWITCH: int = 6
const CLAIM: int = 7

enum Phase { GUARDS, VALVES, WARDEN, TREASURE }

var guards: Array[Guard] = []
var boss: Warden
var phase: int = Phase.GUARDS
var mask: int = 0
var switch_owners := Vector2i.ZERO
var contributors: Dictionary[int, bool] = {}
var empty: float = 0.0
var online: bool = false
var replica: bool = false

func setup(draw: bool) -> void:
	for at in Coast.GUARDS:
		var guard := Guard.new()
		guard.position = at
		guard.display_name = "Vigia da Cisterna"
		guard.is_replica = replica
		add_child(guard)
		guard.build(draw)
		guards.append(guard)
	boss = Warden.new()
	boss.position = Coast.BOSS
	add_child(boss)
	boss.build(draw)

func command(id: int, actor: CharacterBody3D, action: int, target: int) -> bool:
	if actor.health <= 0:
		return false
	var here := actor.position
	match action:
		PICK:
			if target in range(Coast.HERBS.size()) and Coast.close_to(here, Coast.HERBS[target]) and actor.bag.forage(target):
				journal.emit(actor, "Folha de Bruma adicionada à bolsa.")
				return true
		USE:
			if target == Bag.HERB and actor.bag.count(target) > 0 and actor.health < actor.max_health():
				actor.bag.take(Bag.HERB)
				actor.health = mini(actor.max_health(), actor.health + actor.bag.item_definition(Bag.HERB).attributes.get("heal", 0))
				return true
			if target == Bag.CHARM and actor.bag.count(target) > 0:
				if actor.bag.charm:
					actor.bag.unequip("amulet")
				else:
					actor.bag.equip(Bag.CHARM)
				journal.emit(actor, "Amuleto equipado." if actor.bag.charm else "Amuleto guardado.")
				return true
		MIRO:
			if Coast.close_to(here, Coast.MIRO, 2.15) and actor.missions.advance(CARTOGRAPHY.id, "miro"):
				actor.bag.map_stage = actor.missions.stage(CARTOGRAPHY.id)
				if actor.bag.map_stage == 1:
					journal.emit(actor, "Percurso aceito. Comece pela ponte a oeste.")
					return true
				if actor.bag.map_stage == 5:
					actor.bag.give(Bag.MAP)
					actor.experience += CARTOGRAPHY.reward_xp
					journal.emit(actor, "Carta do Vale obtida · +%d XP." % CARTOGRAPHY.reward_xp)
					return true
		MARK:
			if target in range(Coast.MARKS.size()) and Coast.close_to(here, Coast.MARKS[target]):
				if not actor.missions.advance(CARTOGRAPHY.id, "mark_%d" % target):
					return false
				actor.bag.map_stage = actor.missions.stage(CARTOGRAPHY.id)
				journal.emit(actor, "Marco registrado: " + Coast.TITLES[target])
				return true
		SWITCH:
			if phase == Phase.VALVES and target in range(2) and Coast.close_to(here, Coast.SWITCHES[target]):
				if online and switch_owners[1 - target] == id:
					return false
				switch_owners[target] = id
				contributors[id] = true
				set_phase(Phase.VALVES, mask | (1 << target))
				return true
		CLAIM:
			if phase == Phase.TREASURE and Coast.close_to(here, Coast.CHEST) and contributors.has(id) and not actor.bag.cleared:
				if not actor.missions.advance(CISTERN_MISSION.id, "claim", ["encounter_complete", "contributed"], contributors.size()):
					return false
				actor.bag.cleared = true
				actor.bag.give(Bag.CHARM)
				actor.experience += CISTERN_MISSION.reward_xp
				journal.emit(actor, "Amuleto das Marés obtido · +%d XP." % CISTERN_MISSION.reward_xp)
				return true
	return false

static func travel_facts(actor: CharacterBody3D, archive_open: bool) -> PackedStringArray:
	var facts := PackedStringArray()
	if archive_open:
		facts.append("archive_open")
	if actor.bag.map_stage == 5:
		facts.append("valley_chart")
	return facts

func hit(id: int, actor: CharacterBody3D, range: float, damage: int, directed: bool) -> bool:
	if not Coast.in_cistern(actor.position):
		return false
	var amount: int = damage + actor.bag.equipment_attribute("cistern_damage")
	if phase == Phase.GUARDS:
		for guard in guards:
			if guard.health > 0 and can_hit(actor, guard.position, range, directed) and damage_target(id, guard, amount):
				return true
	return phase == Phase.WARDEN and can_hit(actor, boss.position, range + .28, directed) and damage_target(id, boss, amount)

func contribute_support(id: int, caster_at: Vector3, ally_at: Vector3) -> void:
	if id <= 0 or not Coast.in_cistern(caster_at) or not Coast.in_cistern(ally_at):
		return
	if phase == Phase.GUARDS:
		for guard in guards:
			if guard.health > 0 and ally_at.distance_squared_to(guard.global_position) <= 6.0 * 6.0:
				contributors[id] = true
				return
	elif phase == Phase.WARDEN and boss.active and boss.health > 0 and ally_at.distance_squared_to(boss.global_position) <= 8.0 * 8.0:
		contributors[id] = true

func damage_target(id: int, target: Node3D, amount: int) -> bool:
	if phase == Phase.GUARDS and target in guards and target.hurt(amount):
		contributors[id] = true
		return true
	if phase == Phase.WARDEN and target == boss and boss.hurt(amount):
		contributors[id] = true
		if boss.health == 0:
			set_phase(Phase.TREASURE, mask)
		return true
	return false

func can_hit(actor: CharacterBody3D, target: Vector3, distance: float, directed: bool) -> bool:
	var offset := target - actor.position
	offset.y = 0
	if offset.length_squared() > distance * distance or (directed and actor.heading.dot(offset.normalized()) < .40):
		return false
	var ray := PhysicsRayQueryParameters3D.create(actor.position + Vector3.UP * .7, target + Vector3.UP * .7, 1)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func tick(players: Dictionary, delta: float) -> void:
	var inside: Array = []
	var arena: Array = []
	for actor: CharacterBody3D in players.values():
		if Coast.in_cistern(actor.position) and actor.health > 0:
			inside.append(actor)
			if actor.position.z < -3.7:
				arena.append(actor)
	if inside.is_empty():
		empty += delta
		if empty > 4.0 and (phase != Phase.GUARDS or not contributors.is_empty()):
			reset()
		return
	empty = 0
	if phase == Phase.GUARDS:
		var remaining := false
		for guard in guards:
			if guard.health > 0:
				guard.tick(delta, inside)
				remaining = true
		if not remaining:
			set_phase(Phase.VALVES, 0)
	elif phase == Phase.VALVES:
		if online:
			for i in range(2):
				var member: CharacterBody3D = players.get(switch_owners[i])
				if member == null or not Coast.close_to(member.position, Coast.SWITCHES[i]):
					switch_owners[i] = 0
					set_phase(Phase.VALVES, mask & ~(1 << i))
		if mask == 3:
			boss.activate()
			set_phase(Phase.WARDEN, 3)
	elif phase == Phase.WARDEN:
		boss.tick(delta, arena)

func reset() -> void:
	for guard in guards:
		guard.position = guard.home
		guard.health = Guard.MAX_HEALTH
		guard.phase = Guard.REST
		guard.clear_combat_effects()
		guard.refresh()
	boss.reset()
	contributors.clear()
	switch_owners = Vector2i.ZERO
	set_phase(Phase.GUARDS, 0)

func set_phase(next: int, active_switches: int) -> void:
	if next != phase or active_switches != mask:
		phase = next
		mask = active_switches
		changed.emit(phase, mask)

func snapshot() -> PackedFloat32Array:
	var state := PackedFloat32Array([phase, mask, boss.health, 0 if not boss.windup else (2 if boss.cross_attack else 1)])
	for guard in guards:
		state.append_array(PackedFloat32Array([guard.health, guard.phase, guard.position.x, guard.position.y, guard.position.z, guard.travel.x, guard.travel.z]))
	return state

func validate_snapshot(state: PackedFloat32Array) -> bool:
	if state.size() != 4 + guards.size() * 7:
		return false
	for field in state:
		if not is_finite(field):
			return false
	var phase_at := state[0]
	var switches := state[1]
	return phase_at == floorf(phase_at) and phase_at >= Phase.GUARDS and phase_at <= Phase.TREASURE \
		and switches == floorf(switches) and switches >= 0.0 and switches <= 3.0

func synchronize(state: PackedFloat32Array) -> void:
	set_phase(int(state[0]), int(state[1]))
	boss.synchronize(phase >= Phase.WARDEN, int(state[2]), int(state[3]))
	for i in range(guards.size()):
		var field := 4 + i * 7
		guards[i].synchronize(int(state[field]), int(state[field + 1]),
			Vector3(state[field + 2], state[field + 3], state[field + 4]),
			Vector3(state[field + 5], 0, state[field + 6]))
