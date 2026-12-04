extends Node3D

signal effect(event: Dictionary)
signal training_sample(peer: int, event: String, first: float, second: float)
signal training_event(peer: int, event: String, measure: float)

const InstanceEnemy = preload("res://combat/creatures/enemy.gd")
const Explorer = preload("res://characters/explorer.gd")
const Work = preload("res://world/professions/catalog.gd")
const WeaponMotion = preload("res://characters/animation/weapon_poses.gd")
const SpellMotion = preload("res://characters/animation/spell_motion.gd")
const HeroMotion = preload("res://characters/animation/hero_motion.gd")
const Poses = preload("res://characters/animation/ability_poses.gd")
const Ability = preload("res://characters/progression/ability.gd")
const Weapons = preload("res://characters/equipment/weapon_families.gd")
const Dummy = preload("res://combat/training_dummy.gd")
const Sentinel = preload("res://combat/stone_sentinel.gd")
const Warden = preload("res://combat/tide_warden.gd")
const Expedition = preload("res://quests/expedition.gd")
const Coast = preload("res://world/cistern.gd")

const PRACTICE_RANGE := 12.0
const PRACTICE_SPEED := 14.0
const PRACTICE_COOLDOWN := .55
const DUMMY_RADIUS := 2.55
const DUMMY_WINDUP := 1.05
const MAX_CHARGE := 1.40
const IMPACT_HEIGHT := .86
const PROJECTILE_RADIUS := .075
const CONTACT_PHASE := .45
const SKILL_WINDOWS := {
	"projectile": Vector2(.125, .14), "pierce": Vector2(.155, .17), "bolt": Vector2(.13, .13),
	"quake": Vector2(.19, .20), "burst": Vector2(.15, .15), "wall": Vector2(.18, .18),
	"chain": Vector2(.16, .14), "trap": Vector2(.15, .15), "stasis": Vector2(.19, .16),
	"turret": Vector2(.18, .16), "flurry": Vector2(.11, .14), "volley": Vector2(.19, .15),
	"heal": Vector2(.16, .17), "haste": Vector2(.13, .15),
}
const GUARD_RECOVERY := {"shield": .34, "greatsword": .53, "hammer": .56, "halberd": .50}

class Fighter:
	var cooldowns: Dictionary[String, float] = {}
	var combo: int = 0
	var elemental_index: int = 0
	var combo_until: float = 0.0
	var charge_start: float = -1.0
	var parry_until: float = 0.0
	var riposte_until: float = 0.0
	var counter_until: float = 0.0
	var counter: Strike
	var evade_until: float = 0.0
	var protected_until: float = 0.0
	var protection: float = 0.0
	var protector: Explorer
	var protection_peer: int = 0
	var shield_until: float = 0.0
	var guard_broken_until: float = 0.0
	var haste_until: float = 0.0
	var haste: float = 0.0
	var dash_attack: Strike
	var dash_origin: Vector3
	var queued: AttackWindow
	var recovery_until := 0.0
	var evade_cancel_at := 0.0

class Strike:
	var actor: Explorer
	var peer: int
	var mechanic: String
	var element: String = "physical"
	var status: String
	var damage: int
	var healing: int
	var reach: float
	var radius: float
	var duration: float
	var strength: float
	var speed: float
	var count: int = 1
	var guaranteed_crit: bool
	var ultimate := ""
	var combo := 1
	var direction := Vector3.ZERO

class AttackWindow:
	var strike: Strike
	var opens: float
	var recovery: float
	var heading: Vector3
	var pose: String
	var variant: StringName
	var combo: int
	var weapon: String
	var dot: float
	var limit: int
	var skill: bool

class Projectile:
	var serial: int
	var strike: Strike
	var position: Vector3
	var direction: Vector3
	var remaining: float
	var launched_at: float
	var traveled: float = 0.0
	var contacts: Array[Node3D] = []
	var practice: bool

class Field:
	var strike: Strike
	var origin: Vector3
	var heading: Vector3
	var expires: float
	var next_pulse: float
	var interval: float
	var pulses: int

class Burn:
	var strike: Strike
	var target: Node3D
	var expires: float
	var next_pulse: float

var dummy: Dummy
var sentinel: Sentinel
var expedition: Expedition
var instances: Node3D
var _players: Dictionary
var _fighters: Dictionary[Explorer, Fighter] = {}
var _training_candidates: Dictionary[Explorer, bool] = {}
var _projectiles: Array[Projectile] = []
var _fields: Array[Field] = []
var _burns: Array[Burn] = []
var _clock: float = 0.0
var _flight_serial := 0
var _dummy_windup: bool = false
var _dummy_ready: float = 0.0

func setup(training_dummy: Dummy, valley_sentinel: Sentinel, instance: Expedition) -> void:
	dummy = training_dummy
	sentinel = valley_sentinel
	expedition = instance
	sentinel.strike_actor = _incoming
	for guard in expedition.guards:
		guard.strike_actor = _incoming
	expedition.boss.strike_actor = _incoming

func tick(players: Dictionary, delta: float) -> void:
	_clock += delta
	_players = players
	for actor in _fighters.keys():
		if not is_instance_valid(actor) or actor.health <= 0:
			forget(actor)
			continue
		var state: Fighter = _fighters[actor]
		if state.charge_start >= 0.0 and _clock - state.charge_start > MAX_CHARGE + 1.6:
			state.charge_start = -1.0
		var haste := 1.0 + state.haste if state.haste_until > _clock else 1.0
		actor.combat_move_factor = haste * (.6 if state.charge_start >= 0.0 else 1.0)
		_update_dash(actor, state)
		_resolve_window(actor, state)
	for shot in _projectiles.duplicate():
		if not _advance_projectile(shot, delta):
			_projectiles.erase(shot)
	for field in _fields.duplicate():
		if not _update_field(field):
			_fields.erase(field)
	for burn in _burns.duplicate():
		if not _update_burn(burn):
			_burns.erase(burn)
	_tick_dummy()

func forget(actor: Explorer) -> void:
	cancel_owned(actor)
	_fighters.erase(actor)

func set_training(actor: Explorer, active: bool) -> void:
	if active:
		_training_candidates[actor] = true
	else:
		_training_candidates.erase(actor)

func cancel_owned(actor: Explorer) -> void:
	_training_candidates.erase(actor)
	var state: Fighter = _fighters.get(actor)
	if state != null:
		state.charge_start = -1.0
		state.dash_attack = null
		state.queued = null
		state.recovery_until = 0.0
		state.evade_cancel_at = 0.0
		state.combo = 0
		state.combo_until = 0.0
		state.parry_until = 0.0
		state.riposte_until = 0.0
		state.counter_until = 0.0
		state.counter = null
		state.evade_until = 0.0
		state.shield_until = 0.0
		state.haste_until = 0.0
		actor.combat_move_factor = 1.0
		state.protected_until = 0.0
	for shot in _projectiles.duplicate():
		if shot.strike.actor == actor:
			_stop_projectile(shot, shot.position)
			_projectiles.erase(shot)
	for field in _fields.duplicate():
		if field.strike.actor == actor:
			_fields.erase(field)
	for burn in _burns.duplicate():
		if burn.strike.actor == actor:
			_burns.erase(burn)
	if is_instance_valid(actor):
		actor.combat_move_factor = 1.0

func cooldown_left(actor: Explorer, ability_id: String) -> float:
	var state: Fighter = _fighters.get(actor)
	return maxf(0.0, state.cooldowns.get(ability_id, 0.0) - _clock) if state != null else 0.0

func active_effects(actor: Explorer) -> Dictionary:
	var state: Fighter = _fighters.get(actor)
	if state == null:
		return {}
	var effects := {}
	for pair: Array in [["Proteção", state.protected_until], ["Escudo", state.shield_until],
			["Aceleração", state.haste_until], ["Aparo", state.parry_until], ["Resposta", state.riposte_until], ["Esquiva", state.evade_until],
			["Contra-ataque", state.counter_until]]:
		if pair[1] > _clock:
			effects[pair[0]] = pair[1] - _clock
	return effects

func cast(actor: Explorer, peer: int, slot: int) -> bool:
	if not _alive(actor) or not _can_act(actor):
		return false
	var ability := actor.progression.active_ability(slot)
	if ability == null or ability.mechanic.is_empty() or cooldown_left(actor, ability.id) > 0.0:
		return false
	var cost := actor.progression.ability_value(ability.id, "cost")
	if not _spend(actor, ability.resource, cost):
		return false
	var state := _fighter(actor)
	state.cooldowns[ability.id] = _clock + actor.progression.ability_value(ability.id, "cooldown")
	var strike := _skill_strike(actor, peer, ability)
	if slot == 5 and SpellMotion.ULTIMATES.has(actor.progression.definition.id):
		strike.ultimate = actor.progression.definition.id
		var profile: Array = SpellMotion.ULTIMATES[strike.ultimate]
		_prepare_window(strike, state, "suprema", StringName("suprema_" + strike.ultimate),
			Vector4(float(profile[3]), .38, .45, 1), true)
		_show("preparo_supremo", strike, actor.global_position)
	elif strike.mechanic in ["melee", "thrust"]:
		var variant := &"thrust" if strike.mechanic == "thrust" else _weapon_pose(actor)
		var timing: Vector4 = WeaponMotion.TIMINGS.get(String(variant), WeaponMotion.TIMINGS.cut)
		_prepare_window(strike, state, "golpe", variant, timing, true)
	elif SKILL_WINDOWS.has(strike.mechanic):
		var timing: Vector2 = SKILL_WINDOWS[strike.mechanic]
		var pose := "selo"
		match strike.mechanic:
			"projectile", "pierce", "bolt", "volley": pose = _projectile_pose(actor)
			"trap": pose = "interagir"
		var variant := SpellMotion.choose(strike.element, strike.mechanic)
		if variant == &"":
			variant = _weapon_pose(actor)
			if strike.mechanic in ["flurry", "quake"]:
				pose = "golpe"
		_prepare_window(strike, state, pose, variant, Vector4(timing.x, timing.y, .45, 1), true)
	else:
		_cast_pose(strike)
		_release_skill(strike, state)
	return true

func _release_skill(strike: Strike, state: Fighter) -> void:
	var actor := strike.actor
	var origin := actor.global_position
	var heading := strike.direction if not strike.direction.is_zero_approx() else actor.heading
	if not strike.ultimate.is_empty():
		_show("suprema", strike, origin, origin + heading * maxf(.8, strike.radius))
	match strike.mechanic:
		"melee", "thrust":
			_swing(strike, .86 if strike.mechanic == "thrust" else .30, 1 if strike.mechanic == "thrust" else 2)
		"heal":
			_protect_party(strike, origin, true)
		"haste":
			_haste(strike, origin)
		"flurry":
			_show("zone", strike, origin)
			_field(strike, origin, strike.duration / strike.count, strike.count, .03)
		"turret", "stasis":
			var placement := _aim_point(actor, strike.reach, heading)
			_show("summon" if strike.mechanic == "turret" else "zone", strike, placement)
			_field(strike, placement, strike.duration / strike.count, strike.count, .10)
		"shield":
			state.shield_until = _clock + strike.duration
			_swing(strike, .68, 1)
			_show("buff", strike, origin)
		"dash_hit":
			state.dash_attack = strike
			state.dash_origin = origin
			_dash(strike, heading)
		"counter":
			state.counter_until = _clock + strike.duration
			state.counter = strike
			_show("buff", strike, origin)
		"quake":
			_show("zone", strike, origin)
			_area(strike, origin, strike.radius)
		"fortress":
			_show("summon", strike, origin)
			_protect_party(strike, origin, true)
			_field(strike, origin, 1.0, maxi(2, strike.count), 1.0)
		"projectile", "pierce", "bolt":
			_launch(strike, heading)
		"elemental_arrow":
			match state.elemental_index:
				0:
					strike.element = "fire"
					strike.status = "burn"
				1:
					strike.element = "ice"
					strike.status = "freeze"
				2:
					strike.element = "lightning"
					strike.status = "stun"
			state.elemental_index = (state.elemental_index + 1) % 3
			_launch(strike, heading)
		"volley":
			var target := _first_target(strike, .55)
			var center := target.global_position if target != null else _aim_point(actor, strike.reach, heading)
			_show("zone", strike, center)
			_field(strike, center, strike.duration / maxi(1, strike.count), strike.count, .15)
		"trap":
			var trap_at := _aim_point(actor, strike.reach, heading)
			_show("zone", strike, trap_at)
			_field(strike, trap_at, .0, 1, .0)
		"evade":
			state.evade_until = _clock + strike.duration
			_dash(strike, -heading)
		"burst":
			var target := _first_target(strike, .55)
			var center := target.global_position if target != null else _aim_point(actor, strike.reach, heading)
			_show("zone", strike, center)
			_area(strike, center, strike.radius)
		"wall":
			var wall_at := _aim_point(actor, strike.reach, heading)
			_show("zone", strike, wall_at, wall_at + heading.cross(Vector3.UP) * strike.radius)
			_field(strike, wall_at, .7, floori(strike.duration / .7) + 1, .0)
		"chain":
			_chain(strike)
		"barrier":
			_protect_party(strike, origin, false)
			_show("buff", strike, origin)
		"storm":
			var storm_at := _aim_point(actor, strike.reach, heading)
			_show("zone", strike, storm_at)
			_field(strike, storm_at, strike.duration / maxi(1, strike.count), strike.count, .0)

func basic(actor: Explorer, peer: int) -> bool:
	if not _alive(actor) or not _advanced(actor) or actor.attack_cooldown > 0.0 or not _can_act(actor):
		return false
	var skill := actor.progression.ability("basic_attack")
	var state := _fighter(actor)
	var strike := _skill_strike(actor, peer, skill)
	var step := state.combo % 3 + 1 if _clock < state.combo_until else 1
	var riposte := _clock < state.riposte_until
	state.riposte_until = 0.0
	var weapon := actor.equipped_weapon()
	var profile: Array = Weapons.ROWS.get(weapon, [])
	var cadence := skill.cooldown if profile.is_empty() else float(profile[4])
	actor.attack_cooldown = cadence * (1.24 if step == 3 else .92)
	strike.damage = roundi(strike.damage * (1.65 if riposte else 1.0 + (step - 1) * .16))
	strike.guaranteed_crit = riposte or step == 3
	strike.mechanic = "riposte" if riposte else "basic"
	var basic_pose := "golpe"
	strike.combo = step
	var pattern := Weapons.pattern(_combat_weapon(actor))
	if actor.airborne_strike_available() and strike.speed <= 0.0 and not riposte:
		basic_pose = "golpe_aereo"
		_prepare_window(strike, state, basic_pose, &"", Vector4(.10, .26, .63, 1), false)
		return true
	if strike.speed > 0.0:
		basic_pose = _projectile_pose(actor)
		_range_combo(strike, step)
	if not profile.is_empty() and not riposte:
		var timing: Vector4 = WeaponMotion.TIMINGS.get(pattern, WeaponMotion.TIMINGS.cut)
		if step == 3:
			timing.x *= 1.15
			timing.y *= 1.18
			if strike.speed <= 0.0:
				basic_pose = "finalizacao"
		_prepare_window(strike, state, basic_pose, _weapon_pose(actor), timing, false)
		return true
	_pose(actor, peer, "contra" if riposte else basic_pose, CONTACT_PHASE, step, _weapon_pose(actor) if not riposte else &"")
	if strike.speed > 0.0:
		state.combo = step
		state.combo_until = _clock + 1.4
		_launch(strike, actor.heading)
		return true
	var hit := _swing(strike, .81 if pattern in ["thrust", "pike"] else .40, 2 if pattern in ["heavy", "chop", "dual", "slam", "sweep"] else 1)
	if hit:
		state.combo = step
		state.combo_until = _clock + 1.4
	return hit

func _range_combo(strike: Strike, step: int) -> void:
	match step:
		2:
			strike.speed *= 1.15
			strike.reach *= .92
		3:
			strike.speed *= .93
			strike.reach *= 1.14

func _prepare_window(strike: Strike, state: Fighter, pose: String, variant: StringName, timing: Vector4, skill: bool) -> void:
	var window := AttackWindow.new()
	window.strike = strike
	window.opens = _clock + timing.x
	window.recovery = timing.y
	window.heading = strike.actor.heading
	window.pose = pose
	window.variant = variant
	window.combo = strike.combo
	window.weapon = strike.actor.equipped_weapon()
	var tempo: float = HeroMotion.CLIPS[StringName(pose)].y / timing.x
	window.dot = timing.z
	window.limit = roundi(timing.w)
	window.skill = skill
	state.queued = window
	if not skill:
		strike.actor.attack_cooldown = maxf(strike.actor.attack_cooldown, timing.x + timing.y)
	_pose(strike.actor, strike.peer, pose, .0, window.combo, variant, 1.0, tempo)

func _resolve_window(actor: Explorer, state: Fighter) -> void:
	var window := state.queued
	if window == null or _clock < window.opens:
		return
	state.queued = null
	state.recovery_until = _clock + window.recovery
	state.evade_cancel_at = _clock + window.recovery * .56
	var strike := window.strike
	if actor.mounted or actor.dash_left > .0 or actor.equipped_weapon() != window.weapon:
		_pose(actor, strike.peer, "cancelar_ataque")
		return
	strike.direction = window.heading
	var clip: Vector2 = HeroMotion.CLIPS[StringName(window.pose)]
	var tempo := (clip.x - clip.y) / window.recovery
	_pose(actor, strike.peer, window.pose, CONTACT_PHASE, window.combo, window.variant, 1.0, tempo)
	if window.skill:
		if strike.mechanic in ["melee", "thrust"] and strike.ultimate.is_empty():
			_swing(strike, window.dot, window.limit)
			return
		_release_skill(strike, state)
		return
	var hit := true
	if strike.speed > .0:
		_launch(strike, strike.direction)
	else:
		hit = _swing(strike, window.dot, window.limit)
	if hit:
		state.combo = window.combo
		state.combo_until = _clock + 1.4

func can_dash(actor: Explorer) -> bool:
	var state: Fighter = _fighters.get(actor)
	return state == null or (state.queued == null and _clock >= state.evade_cancel_at)

func next_basic_in(actor: Explorer) -> float:
	var state: Fighter = _fighters.get(actor)
	if state == null:
		return actor.attack_cooldown
	var ready := state.recovery_until
	if state.queued != null:
		ready = state.queued.opens + state.queued.recovery
	return maxf(actor.attack_cooldown, ready - _clock)

func on_dash_started(actor: Explorer, peer: int) -> void:
	var state: Fighter = _fighters.get(actor)
	if state != null:
		state.recovery_until = 0.0
		state.combo_until = 0.0
		if state.charge_start >= 0.0:
			state.charge_start = -1.0
			_pose(actor, peer, "cancelar_carga")

func begin_charge(actor: Explorer, peer: int) -> bool:
	if not _alive(actor) or not _advanced(actor) or actor.attack_cooldown > 0.0 or not _can_act(actor):
		return false
	if cooldown_left(actor, "charged_attack") > 0.0 or actor.dash_left > 0.0:
		return false
	_fighter(actor).charge_start = _clock
	actor.combat_move_factor = .60
	var strike := _skill_strike(actor, peer, actor.progression.ability("basic_attack"))
	strike.mechanic = "charged_attack"
	strike.duration = MAX_CHARGE
	_pose(actor, peer, "carga")
	_show("charge", strike, actor.global_position)
	return true

func release_charge(actor: Explorer, peer: int) -> bool:
	if not _alive(actor) or not _advanced(actor):
		return false
	var state: Fighter = _fighters.get(actor)
	if state == null or state.charge_start < 0.0:
		return false
	var fraction := clampf((_clock - state.charge_start) / MAX_CHARGE, 0.0, 1.0)
	state.charge_start = -1.0
	actor.combat_move_factor = 1.0
	var basic_skill := actor.progression.ability("basic_attack")
	if not _spend(actor, basic_skill.resource, 12.0 + fraction * 6.0):
		_pose(actor, peer, "cancelar_carga")
		return false
	state.cooldowns["charged_attack"] = _clock + .80
	actor.attack_cooldown = .55
	var strike := _skill_strike(actor, peer, basic_skill)
	strike.damage = roundi(strike.damage * lerpf(1.06, 2.15, fraction))
	strike.mechanic = "charged_attack"
	strike.strength = fraction
	_pose(actor, peer, "carregado", CONTACT_PHASE, 1, _weapon_pose(actor))
	if strike.speed > 0.0:
		strike.reach *= lerpf(.7, 1.4, fraction)
		strike.speed *= 1.15
		_launch(strike, actor.heading)
	else:
		strike.reach += fraction * .65
		_swing(strike, .45, 1 if fraction < .75 else 2)
	if _near_dummy(actor, PRACTICE_RANGE):
		training_event.emit(peer, "charge", fraction)
	return true

func parry(actor: Explorer, peer: int = 0) -> bool:
	if not _alive(actor) or not (_advanced(actor) or _near_dummy(actor, DUMMY_RADIUS + .25)) or not _can_act(actor):
		return false
	if cooldown_left(actor, "parry") > 0.0 or actor.dash_left > 0.0 or not _spend(actor, "energy", 8.0):
		return false
	var state := _fighter(actor)
	state.parry_until = _clock + .26
	state.cooldowns["parry"] = _clock + .90
	_pose(actor, peer if peer > 0 else _peer_for(actor), "aparo")
	return true

func practice_projectile(actor: Explorer, peer: int) -> bool:
	if not _alive(actor) or not _near_dummy(actor, PRACTICE_RANGE) or not _can_act(actor):
		return false
	if cooldown_left(actor, "practice_projectile") > 0.0:
		return false
	_fighter(actor).cooldowns["practice_projectile"] = _clock + PRACTICE_COOLDOWN
	var shot := Strike.new()
	shot.actor = actor
	shot.peer = peer
	shot.mechanic = "practice_projectile"
	shot.damage = 8
	shot.reach = PRACTICE_RANGE
	shot.speed = PRACTICE_SPEED
	_pose(actor, peer, "arco", CONTACT_PHASE)
	_launch(shot, actor.heading, true)
	return true

func _fighter(actor: Explorer) -> Fighter:
	if not _fighters.has(actor):
		_fighters[actor] = Fighter.new()
	return _fighters[actor]

func _advanced(actor: Explorer) -> bool:
	return actor.progression.active_ability(0) != null

func _can_act(actor: Explorer) -> bool:
	var state := _fighter(actor)
	return state.charge_start < 0.0 and state.queued == null and _clock >= state.recovery_until

func _alive(actor: Explorer) -> bool:
	return is_instance_valid(actor) and actor.health > 0

func _spend(actor: Explorer, resource: String, amount: float) -> bool:
	if resource == "mana":
		if actor.mana < amount:
			return false
		actor.mana -= amount
	else:
		if actor.energy < amount:
			return false
		actor.energy -= amount
	return true

func _skill_strike(actor: Explorer, peer: int, ability: Ability) -> Strike:
	var strike := Strike.new()
	strike.actor = actor
	strike.peer = peer
	strike.mechanic = ability.mechanic
	strike.element = ability.element if not ability.element.is_empty() else "physical"
	strike.status = ability.status
	strike.damage = roundi(actor.progression.ability_value(ability.id, "damage"))
	strike.healing = roundi(actor.progression.ability_value(ability.id, "healing"))
	strike.reach = actor.progression.ability_value(ability.id, "reach")
	strike.radius = actor.progression.ability_value(ability.id, "radius")
	strike.duration = actor.progression.ability_value(ability.id, "duration")
	strike.strength = actor.progression.ability_value(ability.id, "strength")
	strike.speed = actor.progression.ability_value(ability.id, "speed")
	strike.count = maxi(1, roundi(actor.progression.ability_value(ability.id, "count")))
	if ability.id == "basic_attack" and not actor.equipped_weapon().is_empty():
		var profile: Array = Weapons.ROWS[actor.equipped_weapon()]
		strike.reach = float(profile[3])
		strike.damage = roundi(strike.damage * float(profile[5]))
		strike.speed = float(profile[6])
		if actor.exploration.has(Work.refinement_key(actor.bag.equipped_item("weapon"))):
			strike.damage += Work.WEAPON_DAMAGE
	return strike

func _combat_weapon(actor: Explorer) -> String:
	var equipped := actor.equipped_weapon()
	return actor.progression.definition.default_weapon if equipped.is_empty() else equipped

func _projectile_pose(actor: Explorer) -> String:
	return "arco" if Weapons.base_family(_combat_weapon(actor)) in ["bow", "crossbow"] else "selo"

func _weapon_pose(actor: Explorer) -> StringName:
	if actor.equipped_weapon().is_empty() and not Weapons.COSTUMES.has(actor.progression.definition.id):
		return &""
	return StringName(Weapons.pattern(_combat_weapon(actor)))

func _cast_pose(strike: Strike) -> void:
	var pose := "selo"
	var phase := CONTACT_PHASE
	match strike.mechanic:
		"melee", "quake", "flurry", "thrust":
			pose = "golpe"
		"shield":
			pose = "bloqueio"
		"counter":
			pose = "bloqueio"
			phase = .0
		"dash_hit":
			pose = "dash"
			phase = .0
		"evade":
			pose = "esquiva"
			phase = .0
		"projectile", "pierce", "bolt", "elemental_arrow":
			pose = _projectile_pose(strike.actor)
		"volley":
			pose = "arco"
			phase = .0
		"trap":
			pose = "interagir"
			phase = .0
	var variant: StringName = Poses.BY_MECHANIC.get(strike.mechanic, &"")
	match strike.mechanic:
		"thrust": variant = &"thrust"
		"heal": variant = &"life"
		"haste", "stasis": variant = &"time"
		"turret": variant = &"deploy"
		"flurry": variant = &"dual"
		"melee", "projectile", "pierce", "bolt":
			if Weapons.COSTUMES.has(strike.actor.progression.definition.id):
				variant = _weapon_pose(strike.actor)
	var school := SpellMotion.choose(strike.element, strike.mechanic)
	if school != &"" and strike.mechanic not in ["dash_hit", "evade", "melee", "thrust", "counter"]:
		variant = school
	_pose(strike.actor, strike.peer, pose, phase, 1, variant)

func _pose(actor: Explorer, peer: int, pose: String, phase: float = .0, combo: int = 1,
		variant: StringName = &"", reaction_side: float = 1.0, tempo: float = 1.0) -> void:
	if peer > 0:
		var cue := {"kind": "actor_pose", "peer": peer, "at": actor.global_position,
			"pose": pose, "phase": phase, "combo": combo}
		if variant != &"":
			cue["variant"] = variant
		if not is_equal_approx(tempo, 1.0):
			cue["tempo"] = tempo
		if pose in ["dano", "dano_costas", "bloqueio"]:
			cue["side"] = reaction_side
		effect.emit(cue)

func _show(kind: String, strike: Strike, at: Vector3, to: Vector3 = Vector3.INF, amount: int = 0,
		flight: int = 0, surface: String = "", target: String = "") -> void:
	var event := {"kind": kind, "at": at, "element": strike.element, "mechanic": strike.mechanic,
		"peer": strike.peer, "amount": amount, "status": strike.status, "duration": strike.duration,
		"radius": strike.radius, "speed": strike.speed}
	if not strike.ultimate.is_empty():
		event["ultimate"] = strike.ultimate
	if strike.combo > 1:
		event["combo"] = strike.combo
	if to.is_finite():
		event["to"] = to
	if flight > 0:
		event["flight"] = flight
	if not surface.is_empty():
		event["surface"] = surface
	if not target.is_empty():
		event["target"] = target
	effect.emit(event)

func _targets(at: Vector3) -> Array[Node3D]:
	var targets: Array[Node3D] = []
	if instances != null and instances.run_at(at) != null:
		return instances.targets(at)
	if expedition != null and Coast.in_cistern(at):
		if expedition.phase == Expedition.Phase.GUARDS:
			for guard in expedition.guards:
				if guard.health > 0:
					targets.append(guard)
		elif expedition.phase == Expedition.Phase.WARDEN and expedition.boss.active and expedition.boss.health > 0:
			targets.append(expedition.boss)
	else:
		if dummy.health > 0:
			targets.append(dummy)
		if sentinel.health > 0:
			targets.append(sentinel)
		if instances != null:
			targets.append_array(instances.targets(at))
	return targets

func _flat(vector: Vector3) -> Vector3:
	return Vector3(vector.x, 0, vector.z)

func _reaches(at: Vector3, target: Node3D, reach: float) -> bool:
	return absf(at.y - target.global_position.y) <= 1.25 and _flat(at - target.global_position).length_squared() <= reach * reach

func _near_dummy(actor: Explorer, reach: float) -> bool:
	return is_instance_valid(dummy) and _reaches(actor.global_position, dummy, reach) and not Coast.in_cistern(actor.global_position)

func _sight(a: Vector3, b: Vector3) -> bool:
	if a.is_equal_approx(b):
		return true
	var ray := PhysicsRayQueryParameters3D.create(a + Vector3.UP * IMPACT_HEIGHT, b + Vector3.UP * IMPACT_HEIGHT, 1)
	if dummy.body_collision != null:
		ray.exclude = [dummy.body_collision.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _cone(strike: Strike, dot: float) -> Array[Node3D]:
	var origin := strike.actor.global_position
	var heading := strike.direction if not strike.direction.is_zero_approx() else strike.actor.heading
	var targets: Array[Node3D] = []
	for target in _targets(origin):
		var offset := _flat(target.global_position - origin)
		if _reaches(origin, target, strike.reach + (.28 if target is Warden else 0.0)) \
				and (offset.is_zero_approx() or heading.dot(offset.normalized()) >= dot) and _sight(origin, target.global_position):
			targets.append(target)
	targets.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return origin.distance_squared_to(a.global_position) < origin.distance_squared_to(b.global_position))
	return targets

func _first_target(strike: Strike, dot: float) -> Node3D:
	var targets := _cone(strike, dot)
	return targets.front() if not targets.is_empty() else null

func _swing(strike: Strike, dot: float, limit: int) -> bool:
	var origin := strike.actor.global_position
	var targets := _cone(strike, dot)
	var heading := strike.direction if not strike.direction.is_zero_approx() else strike.actor.heading
	_show("riposte" if strike.mechanic == "riposte" else "swing", strike, origin, origin + heading * strike.reach)
	var hit := false
	for target: Node3D in targets.slice(0, limit):
		if _damage(strike, target) > 0:
			hit = true
			if target == dummy and strike.mechanic == "basic":
				var state := _fighter(strike.actor)
				var step := state.combo % 3 + 1 if _clock < state.combo_until else 1
				training_event.emit(strike.peer, "combo", step)
	return hit

func _area(strike: Strike, origin: Vector3, radius: float) -> bool:
	var hit := false
	for target in _targets(origin):
		if _reaches(origin, target, radius) and _sight(origin, target.global_position):
			hit = _damage(strike, target) > 0 or hit
	return hit

func _aim_point(actor: Explorer, reach: float, heading: Vector3) -> Vector3:
	var start := actor.global_position + Vector3.UP * IMPACT_HEIGHT
	var destination := start + heading * reach
	var ray := PhysicsRayQueryParameters3D.create(start, destination, 1)
	var collision := get_world_3d().direct_space_state.intersect_ray(ray)
	if not collision.is_empty():
		destination = collision.position - heading * .20
	return destination - Vector3.UP * IMPACT_HEIGHT

func _damage(strike: Strike, target: Node3D, periodic: bool = false) -> int:
	if not _alive(strike.actor) or target.health <= 0 or strike.damage <= 0:
		return 0
	var before: int = target.health
	var base := strike.damage
	if target is Warden or (target is Sentinel and target != sentinel):
		base += strike.actor.bag.equipment_attribute("cistern_damage")
	var critical := not periodic and strike.mechanic != "practice_projectile" \
		and (strike.guaranteed_crit or randf() < strike.actor.progression.attribute("crit_chance", .05))
	var base_critical := roundi(base * strike.actor.progression.attribute("crit_multiplier", 1.5)) if critical else base
	var amount := maxi(1, roundi(base_critical * _element_modifier(target, strike.element)))
	if target == dummy:
		dummy.hit(amount)
	elif target == sentinel:
		sentinel.hurt(amount)
	elif target is InstanceEnemy:
		if instances == null or instances.hit(strike.peer, strike.actor, target, amount) <= 0:
			return 0
	elif not expedition.damage_target(strike.peer, target, amount):
		return 0
	var dealt: int = before - target.health
	if target is Sentinel and target.health > 0:
		target.add_threat(strike.actor, dealt * 1.25)
	var surface := "wood" if target == dummy else "stone"
	if target is InstanceEnemy:
		surface = "metal" if target.species.body in ["mole", "automaton", "guardian"] else (
			"crystal" if target.species.body in ["resonator", "chorus", "astral", "arcane", "elemental"] else "stone")
	_show("critical" if critical else "impact", strike, target.global_position, Vector3.INF, dealt, 0, surface)
	if target.health <= 0 and target != dummy:
		_show("dissolve", strike, target.global_position, Vector3.INF, 0, 0, surface)
	if critical and target == dummy and not periodic:
		training_event.emit(strike.peer, "critical", dealt)
		training_sample.emit(strike.peer, "critical", base, base_critical)
	if target.health > 0 and not periodic:
		_apply_status(strike, target)
	return dealt

func _element_modifier(target: Node3D, element: String) -> float:
	if target is InstanceEnemy:
		return target.species.modifier(element)
	if target is Warden:
		if element == "lightning":
			return 1.4
		if element == "ice":
			return .65
	elif target is Sentinel:
		if element == "fire":
			return 1.3
		if element == "physical":
			return .80
	return 1.0

func _apply_status(strike: Strike, target: Node3D) -> void:
	if strike.status.is_empty():
		return
	var duration := maxf(.2, strike.duration)
	if target is InstanceEnemy:
		target.apply_condition_view(strike.status, duration)
	if strike.status == "burn":
		for old in _burns.duplicate():
			if old.target == target and old.strike.actor == strike.actor:
				_burns.erase(old)
		var burn := Burn.new()
		burn.strike = Strike.new()
		burn.strike.actor = strike.actor
		burn.strike.peer = strike.peer
		burn.strike.element = strike.element
		burn.strike.mechanic = "burn"
		burn.strike.damage = maxi(2, roundi(strike.damage * .16))
		burn.target = target
		burn.expires = _clock + duration
		burn.next_pulse = _clock + minf(.75, duration)
		_burns.append(burn)
	elif target != dummy:
		if strike.status == "freeze" or strike.status == "stun":
			target.stagger_left = maxf(target.stagger_left, duration * (.42 if target is Warden else 1.0))
		elif strike.status == "slow":
			target.slow_strength = clampf(strike.strength, .2, .65)
			target.slow_left = maxf(target.slow_left, duration)
	else:
		if strike.status == "freeze" or strike.status == "stun":
			_dummy_windup = false
			_dummy_ready = _clock + duration
	if target == dummy:
		training_event.emit(strike.peer, "status", 1.0)
	var receiver := ""
	if target == dummy:
		receiver = "dummy"
	elif target == sentinel:
		receiver = "sentinel"
	elif target == expedition.boss:
		receiver = "warden"
	else:
		var guard := expedition.guards.find(target)
		if guard >= 0:
			receiver = "guard_%d" % guard
	_show("status", strike, target.global_position, Vector3.INF, 0, 0, "", receiver)

func _update_burn(burn: Burn) -> bool:
	if not is_instance_valid(burn.target) or burn.target.health <= 0 or not _alive(burn.strike.actor):
		return false
	while burn.next_pulse <= minf(_clock, burn.expires):
		if _damage(burn.strike, burn.target, true) <= 0 or burn.target.health <= 0:
			return false
		burn.next_pulse += .75
	return burn.expires > _clock

func _launch(strike: Strike, direction: Vector3, practice: bool = false) -> void:
	var shot := Projectile.new()
	_flight_serial += 1
	shot.serial = _flight_serial
	shot.strike = strike
	shot.position = strike.actor.global_position
	shot.direction = _flat(direction).normalized()
	shot.remaining = strike.reach
	shot.launched_at = _clock
	shot.practice = practice
	_projectiles.append(shot)
	var drawn_at := shot.position + Vector3.UP * IMPACT_HEIGHT
	_show("launch", strike, drawn_at, drawn_at + shot.direction * shot.remaining, 0, shot.serial)

func _advance_projectile(shot: Projectile, delta: float) -> bool:
	var strike := shot.strike
	if not _alive(strike.actor):
		_stop_projectile(shot, shot.position)
		return false
	var flight_time := minf(delta, _clock - shot.launched_at)
	if flight_time <= 0.0:
		return true
	var distance := minf(shot.remaining, strike.speed * flight_time)
	var world_limit := _world_sweep(shot.position, shot.direction * distance)
	var step_limit := world_limit * distance
	var contacts: Array[Dictionary] = []
	var targets: Array[Node3D] = []
	if shot.practice:
		if dummy.health > 0:
			targets.append(dummy)
	else:
		targets = _targets(shot.position)
	for target in targets:
		if (shot.practice and target != dummy) or target in shot.contacts:
			continue
		var radius := minf(.94, target.species.size * .52) if target is InstanceEnemy else (.60 if target is Warden else (.33 if target == dummy else .36))
		var at := _contact_distance(shot.position, shot.direction, target.global_position, radius + PROJECTILE_RADIUS)
		if at <= step_limit:
			contacts.append({"target": target, "distance": at})
	contacts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.distance < b.distance)
	for contact in contacts:
		var target: Node3D = contact.target
		var flown := shot.traveled + float(contact.distance)
		var dealt := _damage(strike, target)
		if dealt <= 0:
			continue
		shot.contacts.append(target)
		if target == dummy:
			training_event.emit(strike.peer, "projectile", dealt)
			training_event.emit(strike.peer, "flight_time", flown / strike.speed)
			if shot.practice:
				training_sample.emit(strike.peer, "projectile_hit", flown, flown / strike.speed)
		if strike.mechanic != "pierce" or shot.contacts.size() >= strike.count:
			_stop_projectile(shot, shot.position + shot.direction * float(contact.distance))
			return false
	shot.position += shot.direction * step_limit
	shot.traveled += step_limit
	shot.remaining -= step_limit
	if world_limit < 1.0 or shot.remaining <= .001:
		_show("impact", strike, shot.position)
		_stop_projectile(shot, shot.position)
		if shot.practice:
			training_sample.emit(strike.peer, "projectile_miss", shot.traveled, shot.traveled / strike.speed)
		return false
	return true

func _stop_projectile(shot: Projectile, point: Vector3) -> void:
	_show("projectile_end", shot.strike, point + Vector3.UP * IMPACT_HEIGHT, Vector3.INF, 0, shot.serial)

func _world_sweep(start: Vector3, displacement: Vector3) -> float:
	var shape := SphereShape3D.new()
	shape.radius = PROJECTILE_RADIUS
	var cast_shape := PhysicsShapeQueryParameters3D.new()
	cast_shape.shape = shape
	cast_shape.transform = Transform3D(Basis.IDENTITY, start + Vector3.UP * IMPACT_HEIGHT)
	cast_shape.motion = displacement
	cast_shape.collision_mask = 1
	if dummy.body_collision != null:
		cast_shape.exclude = [dummy.body_collision.get_rid()]
	var space := get_world_3d().direct_space_state
	if not space.intersect_shape(cast_shape, 1).is_empty():
		return 0.0
	var limits := space.cast_motion(cast_shape)
	return limits[0] if not limits.is_empty() else 1.0

func _contact_distance(origin: Vector3, heading: Vector3, target: Vector3, radius: float) -> float:
	if absf(target.y - origin.y) > 1.25:
		return INF
	var offset := _flat(target - origin)
	var forward := offset.dot(heading)
	var side_squared := offset.length_squared() - forward * forward
	if side_squared > radius * radius:
		return INF
	var half_chord := sqrt(maxf(0.0, radius * radius - side_squared))
	return maxf(0.0, forward - half_chord) if forward + half_chord >= 0.0 else INF

func _dash(strike: Strike, direction: Vector3) -> void:
	var actor := strike.actor
	actor.dash_direction = direction
	actor.dash_left = strike.duration
	actor.combat_dash_speed = strike.speed
	_show("dash", strike, actor.global_position, actor.global_position + direction * strike.speed * strike.duration)

func _update_dash(actor: Explorer, state: Fighter) -> void:
	if state.dash_attack == null:
		return
	var strike := state.dash_attack
	var from := state.dash_origin
	var motion := _flat(actor.global_position - from)
	var direction := motion.normalized() if not motion.is_zero_approx() else actor.heading
	for target in _targets(from):
		var at := _contact_distance(from, direction, target.global_position, maxf(.40, strike.radius))
		if at <= motion.length() + .16 and _sight(from, target.global_position) and _damage(strike, target) > 0:
			state.dash_attack = null
			return
	state.dash_origin = actor.global_position
	if actor.dash_left <= 0.0:
		state.dash_attack = null

func _field(strike: Strike, center: Vector3, interval: float, pulses: int, delay: float) -> void:
	var field := Field.new()
	field.strike = strike
	field.origin = center
	field.heading = strike.direction if not strike.direction.is_zero_approx() else strike.actor.heading
	field.expires = _clock + strike.duration
	field.next_pulse = _clock + delay
	field.interval = interval
	field.pulses = pulses
	_fields.append(field)

func _update_field(field: Field) -> bool:
	if not _alive(field.strike.actor):
		return false
	var strike := field.strike
	if strike.mechanic == "trap":
		if _clock < field.expires and _area(strike, field.origin, strike.radius):
			_show("impact", strike, field.origin)
			return false
		return _clock < field.expires
	while field.next_pulse <= minf(_clock, field.expires) and field.pulses > 0:
		match strike.mechanic:
			"fortress":
				_protect_party(strike, field.origin, true)
			"wall":
				_wall_pulse(field)
			"storm", "stasis", "flurry":
				var center := strike.actor.global_position if strike.mechanic == "flurry" else field.origin
				_show("impact", strike, center)
				_area(strike, center, strike.radius)
			"turret":
				_turret_pulse(field)
			"volley":
				var across := field.heading.cross(Vector3.UP)
				for row in range(-1, 2):
					var point := field.origin + across * float(row) * strike.radius * .45
					_show("launch", strike, point + Vector3.UP * 4.0, point)
				_area(strike, field.origin, strike.radius)
		field.next_pulse += field.interval
		field.pulses -= 1
	return _clock < field.expires and field.pulses > 0

func _turret_pulse(field: Field) -> void:
	var nearest: Node3D
	var best := field.strike.radius * field.strike.radius
	for target in _targets(field.origin):
		var distance := target.global_position.distance_squared_to(field.origin)
		if distance <= best and _sight(field.origin, target.global_position):
			best = distance
			nearest = target
	if nearest == null:
		return
	_show("launch", field.strike, field.origin + Vector3.UP * .59, nearest.global_position + Vector3.UP * .76)
	_damage(field.strike, nearest)

func _haste(strike: Strike, center: Vector3) -> void:
	var candidates := _players.values()
	if strike.actor not in candidates:
		candidates.append(strike.actor)
	for actor: Explorer in candidates:
		if _alive(actor) and _reaches(center, actor, strike.radius) and _sight(center, actor.global_position):
			var state := _fighter(actor)
			if state.haste_until <= _clock or strike.strength >= state.haste:
				state.haste = clampf(strike.strength, 0.0, .30)
				state.haste_until = _clock + strike.duration
				_show("buff", strike, actor.global_position)

func _wall_pulse(field: Field) -> void:
	var edge := field.heading.cross(Vector3.UP)
	for target in _targets(field.origin):
		var offset := _flat(target.global_position - field.origin)
		if absf(offset.dot(edge)) <= field.strike.radius and absf(offset.dot(field.heading)) <= .70 \
				and _sight(field.origin, target.global_position):
			_damage(field.strike, target)

func _chain(strike: Strike) -> void:
	var target := _first_target(strike, .45)
	var origin := strike.actor.global_position
	var hit: Array[Node3D] = []
	for index in range(strike.count):
		if target == null:
			break
		_show("launch", strike, origin + Vector3.UP * IMPACT_HEIGHT, target.global_position + Vector3.UP * IMPACT_HEIGHT)
		_damage(strike, target)
		hit.append(target)
		origin = target.global_position
		target = null
		var nearest := strike.radius * strike.radius
		for candidate in _targets(origin):
			var distance := origin.distance_squared_to(candidate.global_position)
			if candidate not in hit and distance <= nearest and _sight(origin, candidate.global_position):
				nearest = distance
				target = candidate

func _protect_party(strike: Strike, from: Vector3, heal: bool) -> void:
	var party := _players.values()
	if strike.actor not in party:
		party.append(strike.actor)
	var assisted := 0
	for actor: Explorer in party:
		if not _alive(actor) or not _reaches(from, actor, strike.radius) or not _sight(from, actor.global_position):
			continue
		var state := _fighter(actor)
		if _clock >= state.protected_until or state.protection <= strike.strength:
			state.protection = clampf(strike.strength, 0.0, .8)
			state.protector = strike.actor
			state.protection_peer = strike.peer
			state.protected_until = _clock + (1.25 if heal else strike.duration)
		if heal:
			var restored := mini(strike.healing, actor.max_health() - actor.health)
			if restored > 0:
				actor.health += restored
				_show("heal", strike, actor.global_position, Vector3.INF, restored)
				if actor != strike.actor:
					assisted += restored
					expedition.contribute_support(strike.peer, strike.actor.global_position, actor.global_position)
					if instances != null:
						instances.support(strike.peer, strike.actor, actor, restored)
	if assisted > 0 and _near_dummy(strike.actor, PRACTICE_RANGE):
		training_event.emit(strike.peer, "assist", assisted)
	for target in _targets(from):
		if target is Sentinel and _reaches(from, target, strike.radius + 1.0):
			target.add_threat(strike.actor, float(assisted) + (16.0 if heal else 6.0))

func _tick_dummy() -> void:
	if dummy.health <= 0:
		_dummy_windup = false
		_dummy_ready = _clock + 1.75
		return
	if _clock < _dummy_ready:
		return
	var candidates: Array[Explorer] = []
	for actor: Explorer in _players.values():
		if _training_candidates.has(actor) and _alive(actor) and _near_dummy(actor, DUMMY_RADIUS) and _sight(actor.global_position, dummy.global_position):
			candidates.append(actor)
	if _dummy_windup:
		_dummy_windup = false
		_dummy_ready = _clock + 2.65
		for actor in candidates:
			_incoming(actor, dummy, 20)
	elif not candidates.is_empty():
		_dummy_windup = true
		_dummy_ready = _clock + DUMMY_WINDUP
		var strike := Strike.new()
		strike.mechanic = "dummy"
		strike.radius = DUMMY_RADIUS
		strike.duration = DUMMY_WINDUP
		_show("telegraph", strike, dummy.global_position)

func _incoming(actor: Explorer, source: Node3D, raw_damage: int) -> void:
	if not _alive(actor):
		return
	var state := _fighter(actor)
	var before := actor.health
	var peer := _peer_for(actor)
	if source != dummy and not _advanced(actor):
		var legacy_amount := raw_damage
		if _clock < state.protected_until:
			legacy_amount = maxi(1, roundi(raw_damage * (1.0 - state.protection)))
			if legacy_amount < raw_damage:
				_credit_protection(actor, state)
		actor.take_damage(legacy_amount)
		_hit_pose(actor, peer, before, source)
		return
	var attack := Strike.new()
	attack.actor = actor
	attack.peer = peer
	attack.mechanic = "incoming"
	var offset := _flat(source.global_position - actor.global_position)
	var arc := actor.progression.attribute("block_arc", 100.0)
	var front := offset.is_zero_approx() or actor.heading.dot(offset.normalized()) >= cos(deg_to_rad(arc * .5))
	if _clock < state.evade_until:
		return
	if front and _clock < state.parry_until:
		state.parry_until = 0.0
		state.riposte_until = _clock + 1.15
		_pose(actor, attack.peer, "aparo", CONTACT_PHASE)
		_show("parry", attack, actor.global_position, source.global_position)
		if source == dummy:
			training_event.emit(attack.peer, "parry", 1.0)
			training_sample.emit(attack.peer, "parry", raw_damage, 0.0)
		return
	var damage := float(raw_damage)
	if _clock < state.protected_until:
		damage *= 1.0 - state.protection
		if source != dummy and damage < float(raw_damage):
			_credit_protection(actor, state)
	var countered := front and _clock < state.counter_until and state.counter != null and (source == dummy or source is Sentinel or source is Warden or source is InstanceEnemy)
	if countered:
		var counter := state.counter
		state.counter = null
		state.counter_until = 0.0
		damage *= 1.0 - clampf(counter.strength, 0.0, .8)
		_show("riposte", counter, actor.global_position, source.global_position)
		_damage(counter, source)
	var shield := front and _clock < state.shield_until
	var attempted := front and (actor.guarding or shield) and _clock >= state.guard_broken_until
	var guarded := attempted and _spend(actor, "energy", 6.0 if shield else 10.0)
	var broken := attempted and not guarded
	var guard_recovery: float = GUARD_RECOVERY.get(Weapons.base_family(_combat_weapon(actor)), .46)
	if broken:
		state.guard_broken_until = _clock + guard_recovery
		state.recovery_until = maxf(state.recovery_until, state.guard_broken_until)
		state.evade_cancel_at = maxf(state.evade_cancel_at, state.guard_broken_until)
		_show("guard_break", attack, actor.global_position, source.global_position)
	if guarded:
		damage *= (1.0 - clampf(actor.progression.attribute("block_strength", .70), 0.0, .95)) * (.7 if shield else 1.0)
		_show("block", attack, actor.global_position, source.global_position)
	var applied := maxi(1, floori(damage))
	actor.take_damage(applied, false)
	if state.queued != null and (applied >= 26 or broken or actor.health <= 0):
		state.queued = null
		state.recovery_until = _clock + (guard_recovery if broken else .46)
		state.evade_cancel_at = state.recovery_until
		_pose(actor, peer, "cancelar_ataque")
	if actor.health <= 0:
		_pose(actor, peer, "derrota")
	elif countered:
		_pose(actor, peer, "contra", CONTACT_PHASE)
	elif guarded:
		var side := actor.heading.cross(Vector3.UP).dot(offset.normalized())
		_pose(actor, peer, "bloqueio", CONTACT_PHASE, 1, &"", side, .46 / guard_recovery)
	elif broken:
		_pose(actor, peer, "guarda_quebrada", CONTACT_PHASE, 1, &"", 0, .46 / guard_recovery)
	else:
		_hit_pose(actor, peer, before, source)
	if source == dummy:
		training_sample.emit(attack.peer, "guard" if guarded else "telegraph_hit", raw_damage, applied)

func _hit_pose(actor: Explorer, peer: int, before: int, source: Node3D) -> void:
	if actor.health <= 0:
		_pose(actor, peer, "derrota")
	elif before - actor.health >= 26:
		_pose(actor, peer, "atordoado")
	else:
		var direction := _flat(source.global_position - actor.global_position).normalized()
		var pose := "dano_costas" if actor.heading.dot(direction) < -.55 else "dano"
		_pose(actor, peer, pose, .0, 1, &"", actor.heading.cross(Vector3.UP).dot(direction))

func _credit_protection(actor: Explorer, state: Fighter) -> void:
	if _alive(state.protector) and state.protector != actor:
		expedition.contribute_support(state.protection_peer, state.protector.global_position, actor.global_position)
		if instances != null:
			instances.support(state.protection_peer, state.protector, actor, 5)

func _peer_for(actor: Explorer) -> int:
	for peer: int in _players:
		if _players[peer] == actor:
			return peer
	return 0

func dungeon_receive_attack(actor: Explorer, source: Node3D, amount: int, in_instance: bool) -> void:
	if _alive(actor):
		var protection := actor.bag.equipment_attribute("expedition_armor") if in_instance else 0
		if in_instance and actor.bag.equipped_item("armor") == Work.ARMOR and actor.exploration.has(Work.refinement_key(Work.ARMOR)):
			protection += Work.ARMOR_GUARD
		_incoming(actor, source, maxi(1, amount - protection))

func legacy_expedition_attack(actor: Explorer, peer: int, seal: bool) -> bool:
	if not _alive(actor):
		return false
	var ability := actor.progression.ability("area_seal" if seal else "basic_attack")
	if ability == null:
		return false
	var attack := _skill_strike(actor, peer, ability)
	if seal:
		if actor.magic_cooldown > 0 or not _spend(actor, "mana", ability.cost):
			return false
		actor.magic_cooldown = ability.cooldown
		_area(attack, actor.global_position, attack.reach)
		return true
	if actor.attack_cooldown > 0:
		return false
	actor.attack_cooldown = ability.cooldown
	return _swing(attack, .40, 1)
