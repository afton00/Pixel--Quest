extends CharacterBody3D

signal strike(source: CharacterBody3D, pattern: Dictionary)
signal defeated(enemy: CharacterBody3D, contributors: Dictionary)
signal phase_started(enemy: CharacterBody3D, phase: int)
signal summon_requested(enemy: CharacterBody3D)

const Species = preload("res://combat/creatures/species.gd")
const Model = preload("res://combat/creatures/rig.gd")
const Cue = preload("res://combat/creatures/telegraph.gd")
const Geo = preload("res://world/geometry.gd")
const Art = preload("res://art/surfaces.gd")
const ConditionVisual = preload("res://art/condition_visual.gd")
const Effect = preload("res://combat/creatures/effect.gd")
const Encounter = preload("res://combat/creatures/encounter_presentation.gd")
const CHAPTER_POSES := {"entrada": "despertar", "rugido": "rugido", "invocacao": "especial", "ruptura": "transformacao", "derrota": "derrota"}

enum State { PATROL, WATCH, CHASE, WINDUP, STRIKE, RECOVER, GUARD, FLEE, RETURN, STAGGER, DEAD }
const PHASES := [.66, .32]
const POSES := ["patrulha", "observacao", "corrida", "preparo", "ataque", "recuperacao", "defesa", "fuga", "caminhada", "atordoamento", "derrota"]
const COLORS := {"fire": "#ff9e4e", "ice": "#79ddff", "lightning": "#f4ed7f", "arcane": "#ed93fc", "physical": "#ff875f", "nature": "#86f3ac"}

var species: Species
var serial: int
var home: Vector3
var health: int
var state := State.PATROL
var phase := 0
var warded := false
var combat_enabled := true
var no_loot := false
var is_replica := false
var stagger_left := 0.0
var _conditions: Dictionary[String, float] = {}
var _condition_visuals: Dictionary[String, ConditionVisual] = {}
var slow_left := 0.0
var slow_strength := .25
var heading := Vector3.BACK
var pattern: Dictionary = {}
var damage_by_peer: Dictionary[int, int] = {}
var threat: Dictionary[CharacterBody3D, float] = {}
var focus_target: CharacterBody3D
var timer := .4
var _strike_index := 0
var _patrol_index := 0
var _failed_steps := 0
var _lure := 0.0
var _flinch := 0.0
var _charge := 0.0
var _retreated := false
var _target_position := Vector3.ZERO
var _has_remote := false
var _rig: Model
var _cue: Cue
var _tag: Label3D
var _shield: MeshInstance3D
var _last_pose := ""
var _visual_state := -1
var _roar_left := .0
var _chapter_pose := ""
var _chapter_left := 0.0
var _release: Dictionary = {}
var _seen_release := 0
var _cue_left := 0.0
var _visual_step := 0.0
var _last_seen := Vector3.INF
var _search_left := .0
var _scene: Encounter
var _chapter_event := ""
var _chapter_seq := 0
var _chapter_age := .0
var _summoned := false
var _introduced := false

func setup(definition: Species, at: Vector3, id: int, draw: bool, replica := false) -> void:
	species = definition
	serial = id
	position = at
	_target_position = at
	home = at
	health = species.vitality
	is_replica = replica
	collision_layer = 0
	collision_mask = 0 if replica else 1
	if not replica:
		var body := CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = .34 * minf(species.size, 1.5)
		capsule.height = .86 * maxf(1.0, species.size)
		body.shape = capsule
		body.position.y = capsule.height * .5
		add_child(body)
	if draw:
		_rig = Model.new()
		add_child(_rig)
		_rig.build(definition)
		_tag = Geo.marker(self, Vector3.UP * (definition.size * (1.72 if definition.body in ["resonator", "chorus"] else 1.38)), "", Color("#fff0d4"))
		_tag.visibility_range_end = 14
		_refresh_tag()
		if Encounter.PROFILES.has(definition.id):
			_scene = Encounter.new()
			add_child(_scene)
			_scene.build(definition.id, definition.size)
	if not replica and species.rank in ["mini", "boss"]:
		announce("entrada")
	set_process(draw and replica)

func _process(delta: float) -> void:
	if not _has_remote:
		return
	position = position.lerp(_target_position, 1.0 - exp(-14.0 * delta))
	_flinch = maxf(.0, _flinch - delta)
	_decay_conditions(delta)
	_visual(delta)

func update(delta: float, players: Dictionary, peers: Dictionary) -> void:
	_decay_conditions(delta)
	if is_replica:
		return
	_chapter_age += delta
	timer -= delta
	slow_left = maxf(0.0, slow_left - delta)
	stagger_left = maxf(0.0, stagger_left - delta)
	_lure = maxf(0.0, _lure - delta)
	_flinch = maxf(0.0, _flinch - delta)
	if state == State.DEAD or not combat_enabled:
		_visual(delta)
		return
	if stagger_left > 0 and state not in [State.RETURN, State.DEAD] and not warded:
		_set_state(State.STAGGER, stagger_left)
		_visual(delta)
		return
	if state == State.STAGGER:
		_set_state(State.RECOVER, .26)
	if state == State.WINDUP:
		pattern.left = maxf(0.0, timer)
		pattern.at = Cue.center(pattern, pattern.left)
		if timer <= 0:
			var released := pattern.duplicate()
			_release = released
			_set_state(State.STRIKE, .23)
			_charge = float(released.charge)
			strike.emit(self, released)
			if _rig != null:
				Effect.strike(get_parent(), released)
		_visual(delta)
		return
	if state == State.STRIKE:
		if timer > 0 and _charge > .0:
			var distance := minf(_charge, 9.0 * delta)
			_go(position + heading * maxf(distance, .13), 9.0, delta)
			_charge -= distance
		elif timer <= 0:
			_set_state(State.RECOVER, .58 if phase < 2 else .35)
	if state in [State.STRIKE, State.RECOVER, State.GUARD] and timer > 0:
		_visual(delta)
		return
	if _flat(position - home).length_squared() > species.leash * species.leash:
		_set_state(State.RETURN)
	focus_target = _choose_target(players, peers, delta)
	if state == State.RETURN:
		if position.distance_squared_to(home) <= .35 or _failed_steps > 30:
			_reset_at_home()
		else:
			_go(home, species.speed * 1.15, delta)
	elif focus_target == null:
		if _last_seen.is_finite() and _search_left > 0.0 and species.rank == "common":
			_search(delta)
		elif _flat(position - home).length_squared() > 9.0:
			_set_state(State.RETURN)
		else:
			_patrol(delta)
	else:
		if not _introduced and phase == 0 and not warded and species.rank in ["mini", "boss"] and _chapter_age >= Encounter.CHAPTERS.entrada:
			_introduced = true
			announce("rugido")
		_last_seen = focus_target.global_position - (global_position - position)
		_search_left = 2.2 if species.behavior in ["ambush", "pack"] else 1.55
		_engage(focus_target, delta)
	_visual(delta)

func alert(actor: CharacterBody3D, weight: float) -> void:
	if actor != null and state not in [State.RETURN, State.DEAD]:
		threat[actor] = threat.get(actor, 0.0) + weight
		_lure = maxf(_lure, 5.0)

func hit_by(peer: int, actor: CharacterBody3D, amount: int) -> int:
	if amount <= 0 or state in [State.DEAD, State.RETURN] or not combat_enabled or warded:
		return 0
	var dealt := mini(health, maxi(1, roundi(amount * (.42 if state == State.GUARD  else 1.0))))
	if species.rank == "boss" and phase < 2:
		var limit := maxi(1, roundi(species.vitality * PHASES[phase]))
		dealt = mini(dealt, health - limit)
	if dealt <= 0:
		return 0
	health -= dealt
	damage_by_peer[peer] = damage_by_peer.get(peer, 0) + dealt
	alert(actor, dealt * 1.35)
	if health == 0:
		_set_state(State.DEAD)
		if species.rank in ["mini", "boss"]:
			announce("derrota")
		collision_mask = 0
		defeated.emit(self, damage_by_peer.duplicate())
	elif species.rank == "boss" and phase < 2 and health <= roundi(species.vitality * PHASES[phase]):
		phase += 1
		_set_state(State.RECOVER, .82)
		announce("ruptura")
		phase_started.emit(self, phase)
	elif species.rank == "mini" and not _summoned and health <= species.vitality * .52:
		_summoned = true
		announce("invocacao")
		summon_requested.emit(self)
	elif state not in [State.WINDUP, State.STRIKE, State.STAGGER, State.GUARD] and _rig != null:
		_flinch = .23
	_refresh_tag()
	return dealt

func apply_condition_view(key: String, duration: float) -> void:
	if key in ["freeze", "burn", "slow"] and health > 0:
		_conditions[key] = maxf(_conditions.get(key, 0.0), duration)

func _decay_conditions(delta: float) -> void:
	for key: String in _conditions.keys():
		var remaining := _conditions[key] - delta
		if remaining <= .0 or health <= 0:
			_conditions.erase(key)
		else:
			_conditions[key] = remaining

func clear_combat_effects() -> void:
	_conditions.clear()
	stagger_left = 0.0
	slow_left = 0.0

func announce(chapter: String, age: float = .0) -> void:
	_chapter_event = chapter
	_chapter_seq += 1
	_chapter_age = age
	_chapter_pose = CHAPTER_POSES[chapter]
	_chapter_left = maxf(.0, float(Encounter.CHAPTERS[chapter]) - age)
	if _scene != null:
		_scene.play(chapter, age)

func snapshot() -> Dictionary:
	var frame := {"id": serial, "species": species.id, "at": global_position, "heading": heading,
		"health": health, "state": state, "phase": phase, "ward": warded, "pattern": pattern, "strike": _strike_index}
	if not _conditions.is_empty():
		var visual := {}
		for key: String in _conditions:
			visual[key] = ceilf(_conditions[key] * 5.0) / 5.0
		frame["conditions"] = visual
	if state in [State.STRIKE, State.RECOVER] and not _release.is_empty():
		frame["release"] = _release
	if _chapter_age <= float(Encounter.CHAPTERS.get(_chapter_event, .0)) and _chapter_seq > 0:
		frame["chapter"] = [_chapter_seq, _chapter_event, snappedf(_chapter_age, .05)]
	return frame

func receive_frame(frame: Dictionary) -> void:
	_target_position = frame.at - get_parent_node_3d().global_position
	if not _has_remote or position.distance_squared_to(_target_position) > 20.0:
		position = _target_position
	var already_present := _has_remote
	_has_remote = true
	var previous_phase := phase
	var hurt: bool = frame.health < health
	health = frame.health
	heading = frame.heading
	var previous := state
	_strike_index = frame.strike
	state = frame.state
	phase = frame.phase
	warded = frame.ward
	_conditions.assign(frame.get("conditions", {}))
	var before: Dictionary = pattern
	pattern = frame.pattern
	var chapter: Array = frame.get("chapter", [])
	if chapter.size() == 3 and int(chapter[0]) != _chapter_seq and CHAPTER_POSES.has(chapter[1]):
		announce(chapter[1], float(chapter[2]))
		_chapter_seq = int(chapter[0])
	elif not already_present and state == State.DEAD and _scene != null:
		announce("derrota", float(Encounter.CHAPTERS.derrota))
	if state == State.WINDUP and not pattern.is_empty():
		_cue_left = float(pattern.left)
	if phase > previous_phase and chapter.is_empty():
		var last_confirmed := _chapter_seq
		announce("ruptura", .0 if already_present else float(Encounter.CHAPTERS.ruptura))
		_chapter_seq = last_confirmed
	if _rig != null and hurt and state not in [State.WINDUP, State.STRIKE, State.DEAD]:
		_flinch = .23
	var released: Dictionary = frame.get("release", {})
	_release = released
	if released.is_empty() and previous == State.WINDUP and state == State.STRIKE:
		released = before
	if _rig != null and not released.is_empty():
		var serial_no := int(released.serial)
		if already_present and serial_no != _seen_release:
			Effect.strike(get_parent(), released)
		_seen_release = serial_no
	_refresh_tag()
	_visual(0.0)

func _engage(target: CharacterBody3D, delta: float) -> void:
	var offset := _flat(target.global_position - global_position)
	var distance := offset.length()
	var behavior := species.behavior
	if behavior == "skittish" and not _retreated and health < species.vitality * .37:
		_retreated = true
		_set_state(State.FLEE, 1.5)
	if state == State.FLEE:
		if timer > 0:
			var escape := home if _flat(home - position).length_squared() > 1.0 else position - offset.normalized() * 2.0
			_go(escape, species.speed * 1.30, delta)
			return
		_set_state(State.RECOVER, .15)
		return
	var choice := _attack()
	var reach: float = choice.reach
	var target_reach := attack_distance(choice)
	var retreat_at := minf(2.10, target_reach * .70)
	if behavior == "marksman" and distance < retreat_at and _flat(position - home).length_squared() < 16.0 and _failed_steps < 10:
		_go(position - offset.normalized() * 2.0, species.speed * .77, delta)
		return
	if distance > target_reach and species.body not in ["resonator", "chorus"]:
		_set_state(State.CHASE)
		_go(position + offset, species.speed, delta)
		return
	if behavior == "armored"  and _strike_index % 3 == 1 and state != State.GUARD:
		_set_state(State.GUARD, .63)
		return
	if distance > .02:
		heading = offset / distance
	_strike_index += 1
	var windup := float(choice.windup) * (.86 if phase >= 2 else 1.0)
	_set_state(State.WINDUP, windup)
	var at := global_position if not choice.get("aimed", false) else target.global_position
	pattern = {"serial": _strike_index, "at": at, "heading": heading, "shape": choice.shape,
		"reach": reach, "width": choice.width, "duration": windup, "left": windup, "damage": choice.damage,
		"element": choice.element, "color": COLORS.get(choice.element, COLORS.physical),
		"special": (_strike_index % 2 == 0 or phase > 0), "aimed": choice.get("aimed", false), "charge": choice.get("charge", 0.0), "label": choice.get("label", "Golpe iminente")}
	if choice.has("inner"):
		pattern.inner = float(choice.inner)
	if choice.has("travel"):
		var toward := _flat(at - global_position)
		pattern.slide_from = at - toward.normalized() * minf(float(choice.travel), toward.length())
		pattern.slide_to = at
		pattern.at = pattern.slide_from

func attack_distance(choice: Dictionary) -> float:
	var reach: float = choice.reach
	if choice.get("aimed", false):
		return minf(species.sight, reach * .85 + 1.5)
	return minf(reach, 2.1) if choice.shape in ["ring", "circle", "cross", "rect"] else reach * .86

func _attack() -> Dictionary:
	var count := species.attacks.size()
	var index := _strike_index % count if species.rank != "boss" else (phase + _strike_index % 2) % count
	return species.attacks[index]

func _choose_target(players: Dictionary, peers: Dictionary, delta: float) -> CharacterBody3D:
	for subject: Variant in threat.keys():
		if not is_instance_valid(subject) or subject.health <= 0:
			threat.erase(subject)
	var best: CharacterBody3D
	var score := -INF
	for id: int in peers:
		var actor: CharacterBody3D = players.get(id)
		if actor == null or actor.health <= 0 or absf(actor.global_position.y - global_position.y) > 2.0:
			continue
		var distance := _flat(actor.global_position - global_position).length()
		var alerted := threat.has(actor) and _lure > 0
		if (not alerted and distance > species.sight) or _flat(actor.global_position - (global_position - position + home)).length() > species.leash + 2.0:
			continue
		if species.behavior == "ambush" and not alerted and distance > species.sight * .58:
			continue
		if not sight_clear(actor.global_position):
			continue
		var before: float = threat.get(actor, 0.0)
		var decay := maxf(0.0, before - delta * 2.4)
		if before > 0:
			threat[actor] = decay
		var rating := decay - distance * 1.45 + (1.2 if actor == focus_target else 0.0)
		if rating > score:
			best = actor
			score = rating
	return best

func sight_clear(at: Vector3) -> bool:
	var here := global_position + Vector3.UP * .55
	var query := PhysicsRayQueryParameters3D.create(here, at + Vector3.UP * .55, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _go(to: Vector3, speed: float, delta: float) -> void:
	var travel := _flat(to - position)
	if travel.length_squared() < .014:
		return
	heading = travel.normalized()
	var previous := position
	var pace := speed * (1.0 - slow_strength if slow_left > 0 else 1.0)
	velocity = heading * minf(pace, travel.length() / maxf(delta, .001))
	velocity.y = -.9 if is_on_floor() else -4.2
	move_and_slide()
	_failed_steps = _failed_steps + 1 if _flat(position - previous).length_squared() < .00001 else 0

func _search(delta: float) -> void:
	_search_left = maxf(.0, _search_left - delta)
	var offset := _flat(_last_seen - home).limit_length(species.leash * .84)
	var trail := home + offset
	if _flat(trail - position).length_squared() > .38 and _failed_steps < 12 and species.body not in ["resonator", "chorus"]:
		_set_state(State.CHASE)
		_go(trail, species.speed * .61, delta)
	else:
		_set_state(State.WATCH, .38)
		var scan := sin(_search_left * 3.7) * delta * 2.1
		heading = heading.rotated(Vector3.UP, scan)

func _patrol(delta: float) -> void:
	if species.body in ["resonator", "chorus"] or (species.behavior == "ambush" and _lure <= 0) or (state == State.WATCH and timer > 0):
		if state != State.WATCH:
			_set_state(State.WATCH, .24)
		return
	if state != State.PATROL:
		_set_state(State.PATROL)
	var heading_at := _patrol_index * PI * .5
	var destination := home + Vector3(sin(heading_at), 0, cos(heading_at)) * 1.90
	if _flat(destination - position).length_squared() < .24 or _failed_steps > 14:
		_patrol_index = (_patrol_index + 1) % 4
		_failed_steps = 0
		_set_state(State.WATCH, .68)
	else:
		_go(destination, species.speed * .47, delta)

func _reset_at_home() -> void:
	position = home
	health = species.vitality
	phase = 0
	_release = {}
	_chapter_left = 0.0
	warded = false
	threat.clear()
	damage_by_peer.clear()
	_retreated = false
	_last_seen = Vector3.INF
	_search_left = .0
	_set_state(State.WATCH, .50)
	_refresh_tag()

func _set_state(next: State, hold: float = 0.0) -> void:
	state = next
	timer = hold
	if next != State.WINDUP:
		pattern = {}
	else:
		_release = {}

func _refresh_tag() -> void:
	if _tag != null:
		_tag.text = "%s  %d/%d" % [species.title, health, species.vitality]
		_tag.visible = health > 0

func _visual(delta: float) -> void:
	if _rig == null:
		return
	_chapter_left = maxf(0.0, _chapter_left - delta)
	if _scene != null:
		_scene.phase = phase
		_scene.warded = warded
		_scene.channel = state == State.WINDUP
		_scene.animate(delta)
	var camera := get_viewport().get_camera_3d()
	var distant := camera != null and species.rank == "common" and camera.global_position.distance_squared_to(global_position) > 729.0
	_rig.animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if distant else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	if distant:
		_visual_step += delta
		if _visual_step >= .066:
			_rig.animation.advance(_visual_step)
			_visual_step = 0.0
	else:
		_visual_step = 0.0
	var yaw := atan2(heading.x, heading.z)
	_rig.rotation.y = lerp_angle(_rig.rotation.y, yaw, 1.0 - exp(-22.0 * maxf(delta, 0.012)))
	var pose_name: String = "dano" if _flinch > 0 and state in [State.PATROL, State.WATCH, State.CHASE, State.RECOVER] else POSES[state]
	if state == State.CHASE and _visual_state in [State.PATROL, State.WATCH] and species.behavior != "skittish":
		_roar_left = .38 if species.rank == "common" else .64
	_visual_state = state
	_roar_left = maxf(0.0, _roar_left - delta)
	if state == State.STRIKE:
		pose_name = "distancia" if _release.get("aimed", false) else ("especial" if _release.get("special", false) else "ataque")
	elif state == State.WINDUP and pattern.get("aimed", false):
		pose_name = "mira"
	elif _chapter_left > .0 and state in [State.WATCH, State.PATROL, State.RECOVER]:
		pose_name = _chapter_pose
	elif _roar_left > .0 and state == State.CHASE:
		pose_name = "rugido"
	elif state == State.WATCH and phase == 0 and (species.behavior == "ambush" or species.rank == "boss"):
		pose_name = "respiracao"
	if state == State.WINDUP and _cue != null and not pattern.is_empty() and _cue.get_meta("serial") != pattern.serial:
		_cue.queue_free()
		_cue = null
	if state == State.WINDUP and not pattern.is_empty():
		if _cue == null:
			_cue = Cue.new()
			_cue.set_meta("serial", pattern.serial)
			add_child(_cue)
			_cue.display(pattern, global_position)
		if is_replica:
			_cue_left = maxf(0.0, _cue_left - delta)
		else:
			_cue_left = float(pattern.left)
		_cue.position = Cue.center(pattern, _cue_left) - global_position + Vector3.UP * .041
		_cue.set_remaining(_cue_left, pattern.duration)
	elif _cue != null:
		_cue.queue_free()
		_cue = null
	if warded and _shield == null:
		_shield = Effect.shield(self, species.size)
	elif not warded and _shield != null:
		_shield.queue_free()
		_shield = null
	for key: String in _condition_visuals.keys():
		if not _conditions.has(key):
			_condition_visuals[key].queue_free()
			_condition_visuals.erase(key)
	for key: String in _conditions:
		if not _condition_visuals.has(key):
			var accent := ConditionVisual.new()
			add_child(accent)
			accent.show_condition(key, species.size)
			_condition_visuals[key] = accent
		_condition_visuals[key].animate(delta)
	var frozen := _conditions.has("freeze") and health > 0 and not warded and state != State.RETURN
	if frozen:
		pose_name = "atordoamento"
	_rig.animation.speed_scale = .12 if frozen else .66 if _conditions.has("slow") else 1.0
	if _last_pose != pose_name:
		var duration := float(pattern.get("duration", .0)) if state == State.WINDUP else .0
		var progress := 1.0 - _cue_left / maxf(.01, duration) if state == State.WINDUP else (.29 if state == State.STRIKE else .0)
		_rig.pose(pose_name, duration, progress)
		_last_pose = pose_name
	if delta > 0.0:
		_rig.ground_pose(get_world_3d().direct_space_state, global_position.y, delta, not distant)

static func _flat(offset: Vector3) -> Vector3:
	return Vector3(offset.x, 0, offset.z)
