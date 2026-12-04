extends Node3D

signal impact(peer: int, source: Node3D, raw_damage: int)
signal observe(peer: int, key: String)
signal award(peer: int, loot: PackedStringArray, experience: int, achievement: String)
signal studied(peer: int, weights: Vector2i, expected: Vector3i, grounding: bool)

const Plan = preload("res://world/dungeons/layout.gd")
const LayoutScene = preload("res://world/dungeons/gallery.tscn")
const Layout = preload("res://world/dungeons/gallery.gd")
const Catalog = preload("res://combat/creatures/catalog.tres")
const Enemy = preload("res://combat/creatures/enemy.gd")
const Cue = preload("res://combat/creatures/telegraph.gd")
const Effect = preload("res://combat/creatures/effect.gd")
const Balance = preload("res://education/expedition_balance.gd")
const TUNNEL_TRAP := -13.2
const COIL_WINDOW := 22.0

var id: int
var slot: int
var kind: int
var specimen: String
var stage := 0
var members: Dictionary[int, Vector3] = {}
var _players: Dictionary
var enemies: Dictionary[int, Enemy] = {}
var weights := Vector2i.ZERO
var expected := Vector3i(12, 6, 2)
var _authors: Array[int] = [0, 0]
var coils := 0
var _coil_authors: Array[int] = [0, 0]
var _last_armed_at := -999.0
var _contributors: Dictionary[int, int] = {}
var _claimed: Dictionary[int, bool] = {}
var _member_count := 0
var _secret: Dictionary[int, bool] = {}
var _clock := 0.0
var _trap_pulse := -1
var _warn := false
var _draw: bool
var _mini_helpers: Dictionary[int, Enemy] = {}
var _replica: bool
var _serial := 0
var _boss: Enemy
var _adds := PackedInt32Array()
var notice := ""
var geometry: Layout

func setup(key: int, cell: int, mode: int, draw: bool, replica := false, training := "") -> void:
	id = key
	slot = cell
	position = Plan.origin(slot)
	kind = mode
	specimen = training
	_draw = draw
	_replica = replica
	if kind == Plan.CISTERN:
		expected = Vector3i(10, 5, 3)
	geometry = LayoutScene.instantiate() as Layout
	add_child(geometry)
	var focus := Catalog.find(specimen)
	geometry.build(kind, draw, focus.mineral if focus != null else Color.TRANSPARENT)
	if not replica:
		_prepare()

func _prepare() -> void:
	if kind == Plan.TRIAL:
		stage = 1
		_add(specimen, Vector3(0, .03, 3.05))
		notice = "Habitat de referência · %s. Observe os avisos do espécime. A saída fica na chegada." % Catalog.find(specimen).habitat
	else:
		_add("carangola_de_mare" if kind == Plan.CISTERN else "caranguejo_calcita", Vector3(-2.7, .03, 3.2))
		_add("louva_de_lamina" if kind != Plan.CISTERN else "toupeira_galena", Vector3(3.1, .03, 2.45))
		notice = "Afaste os guardas da entrada para abrir o túnel."

func _add(species: String, at: Vector3, summoned := false) -> Enemy:
	_serial += 1
	var unit := Enemy.new()
	unit.name = "Criatura%d" % _serial
	add_child(unit)
	unit.setup(Catalog.find(species), at, _serial, _draw)
	unit.no_loot = summoned
	if summoned:
		unit.announce("invocacao")
		if _draw:
			Effect.burst(self, unit.global_position, "water" if kind == Plan.CISTERN else "arcane")
	unit.strike.connect(_strike)
	unit.defeated.connect(_defeated)
	unit.phase_started.connect(_phase_changed)
	unit.summon_requested.connect(_summon_mini_helper)
	enemies[_serial] = unit
	return unit

func active() -> bool:
	return kind != Plan.RAID or members.size() >= 2

func capacity() -> int:
	return 1 if kind == Plan.TRIAL else 4

func checkpoint() -> Vector3:
	if kind == Plan.TRIAL or stage < 2:
		return global_position + Plan.ARRIVAL
	return global_position + Vector3(0, .04, -36.8 if stage >= 3 else -27.8)

func add_member(peer: int, origin: Vector3) -> void:
	members[peer] = origin
	for unit: Enemy in enemies.values():
		unit.combat_enabled = active()

func remove_member(peer: int) -> void:
	members.erase(peer)
	for index in 2:
		if _authors[index] == peer:
			_authors[index] = 0
		if _coil_authors[index] == peer:
			_coil_authors[index] = 0
			coils &= ~(1 << index)
	_contributors.erase(peer)
	_claimed.erase(peer)
	_secret.erase(peer)
	for unit: Enemy in enemies.values():
		unit.damage_by_peer.erase(peer)
		unit.combat_enabled = active()

func nearby(at: Vector3) -> Dictionary:
	var local := at - global_position
	if Plan.close(local, Plan.LOBBY_RETURN):
		return {"target": 0, "label": "Sair da expedição"}
	if kind == Plan.TRIAL:
		return {}
	if stage == 1:
		for index in 2:
			if Plan.close(local, Plan.PADS[index]):
				return {"target": 1 + index, "label": "Ajustar apoio %s · %d N" % ["A" if index == 0 else "B", weights[index]]}
		if Plan.close(local, Plan.SUM_LEVER):
			return {"target": 3, "label": "Medir forças e momentos"}
	if _can_ground():
		for index in 2:
			if Plan.close(local, Plan.COILS[index]):
				return {"target": 4 + index, "label": "Aterrar isolador %s" % ("A" if index == 0 else "B")}
	if stage == 4 and Plan.close(local, Plan.CHEST):
		return {"target": 6, "label": "Abrir acervo da expedição"}
	if stage > 0 and Plan.close(local, Plan.SECRET):
		return {"target": 7, "label": "Examinar a margem oculta"}
	return {}

func interact(peer: int, target: int, at: Vector3) -> Dictionary:
	if not members.has(peer) or nearby(at).get("target", -1) != target:
		return {}
	if target != 0 and not active():
		return {"message": "O Concerto precisa de dois exploradores presentes."}
	match target:
		0:
			return {"leave": true}
		1, 2:
			var index := target - 1
			weights[index] = (weights[index] + 2) % 14
			_authors[index] = peer
			return {"message": "Apoio %s ajustado para %d N." % ["A" if index == 0 else "B", weights[index]]}
		3:
			return {"message": _measure(peer)}
		4, 5:
			return {"message": _ground(peer, target - 4)}
		6:
			return {"message": _claim(peer)}
		7:
			if _secret.has(peer):
				return {"message": "O croqui da margem oculta está registrado."}
			_secret[peer] = true
			award.emit(peer, PackedStringArray(["ressonancia_segredo"]), 20, "margem_oculta")
			return {"message": "Você recuperou um fragmento da Margem Oculta."}
	return {}

func update(delta: float, players: Dictionary) -> void:
	_players = players
	_clock += delta
	var has_party := active()
	for unit: Enemy in enemies.values():
		unit.combat_enabled = has_party
		if has_party and unit.health > 0:
			for peer: int in members:
				var actor: CharacterBody3D = players.get(peer)
				if actor != null and actor.global_position.distance_squared_to(unit.global_position) <= 44.0:
					observe.emit(peer, unit.species.id)
		unit.update(delta, players, members)
	if has_party and stage in [1, 2] and kind != Plan.TRIAL:
		_trap()
	else:
		_warn = false
	if coils > 0 and _clock - _last_armed_at > COIL_WINDOW and _can_ground():
		coils = 0
		_coil_authors.assign([0, 0])
	_update_aura()
	geometry.state_changed(stage, weights, expected, coils, _warn)
	_present_arena()

func support(peer: int, actor: CharacterBody3D, ally: CharacterBody3D, credit: int) -> void:
	if _players == null or not members.has(peer) or _players.get(peer) != actor or actor == ally or not active():
		return
	var teammate := false
	for member: int in members:
		if _players.get(member) == ally:
			teammate = true
			break
	if not teammate:
		return
	_contributors[peer] = _contributors.get(peer, 0) + maxi(1, credit)
	for unit: Enemy in enemies.values():
		if unit.health > 0 and actor.global_position.distance_squared_to(unit.global_position) < 64.0:
			unit.alert(actor, 6.0 + credit)

func _measure(peer: int) -> String:
	var check := Balance.measure(weights.x, weights.y, expected.x, expected.y, expected.z)
	studied.emit(peer, weights, expected, false)
	if not check.passed:
		return "Instrumentos · %d/%d N e %d/%d N·m." % [check.sum, check.target_sum, check.moment, check.target_moment]
	if kind == Plan.RAID and (not members.has(_authors[0]) or not members.has(_authors[1]) or _authors[0] == _authors[1]):
		return "Peçam a duas pessoas diferentes para confirmar seus apoios."
	for author: int in _authors:
		if members.has(author):
			_contributors[author] = _contributors.get(author, 0) + 22
	if _authors[0] != _authors[1]:
		for author: int in _authors:
			if members.has(author) and author != peer:
				studied.emit(author, weights, expected, false)
	stage = 2
	_add("vigia_salmoural" if kind == Plan.CISTERN else "mestre_dente", Vector3(0, .03, -40.9))
	notice = "Viga equilibrada. A guarda da antecâmara está ativa."
	return notice

func _can_ground() -> bool:
	return _boss != null and _boss.health > 0 and _boss.phase >= 1 and _boss.warded

func _ground(peer: int, index: int) -> String:
	if coils == 0:
		_last_armed_at = _clock
	if kind == Plan.RAID and _coil_authors[1 - index] == peer:
		return "Outra pessoa deve acionar o isolador oposto."
	_coil_authors[index] = peer
	coils |= 1 << index
	if coils < 3:
		return "Isolador ligado. Ligue o outro em até 22 segundos."
	for author: int in _coil_authors:
		if members.has(author):
			_contributors[author] = _contributors.get(author, 0) + 12
			studied.emit(author, weights, expected, true)
	_update_aura()
	return "Isoladores ligados. Fragmentos ainda ativos sustentam o escudo." if _boss.warded else "Campo dissipado. Núcleo vulnerável."

func _claim(peer: int) -> String:
	if _claimed.has(peer):
		return "Você já recebeu as recompensas deste acervo."
	if _contributors.get(peer, 0) < 16:
		return "Participe do combate ou dos mecanismos para registrar a recompensa."
	_claimed[peer] = true
	if _draw:
		geometry.show_claim()
	var items := PackedStringArray(["ressonancia_selo"])
	if kind == Plan.RAID:
		items.append("ressonancia_raid")
	award.emit(peer, items, 100 if kind == Plan.RAID else 70, "raid_ressonancia" if kind == Plan.RAID else "arquivo_%d" % kind)
	return "Acervo registrado na sua bolsa."

func _trap() -> void:
	var cycle := int(floor(_clock / 5.4))
	var time := fmod(_clock, 5.4)
	_warn = time > 2.30 and time < 3.44
	if time < 3.44 or _trap_pulse == cycle:
		return
	_trap_pulse = cycle
	for peer: int in members:
		var actor: CharacterBody3D = _players.get(peer)
		if actor != null and actor.health > 0 and absf(actor.position.z - TUNNEL_TRAP) <= .82:
			impact.emit(peer, geometry, 12)

func _strike(unit: CharacterBody3D, pattern: Dictionary) -> void:
	if not active():
		return
	if is_instance_valid(unit.focus_target) and unit.species.behavior == "pack":
		for ally: Enemy in enemies.values():
			if ally != unit and ally.health > 0 and ally.global_position.distance_squared_to(unit.global_position) <= 36.0:
				ally.alert(unit.focus_target, 8.0)
	for peer: int in members:
		var actor: CharacterBody3D = _players.get(peer)
		if actor != null and actor.health > 0 and Cue.contains(pattern, actor.global_position) and unit.sight_clear(actor.global_position):
			impact.emit(peer, unit, int(pattern.damage))

func _defeated(unit: CharacterBody3D, damage: Dictionary) -> void:
	if _mini_helpers.has(unit.serial):
		var helper: Enemy = _mini_helpers[unit.serial]
		_mini_helpers.erase(unit.serial)
		if helper.health > 0:
			helper.health = 0
			helper.combat_enabled = false
			helper._set_state(Enemy.State.DEAD)
			helper.announce("derrota")
	if not unit.no_loot:
		for peer: int in damage:
			if not members.has(peer):
				continue
			var participation := int(damage[peer])
			_contributors[peer] = _contributors.get(peer, 0) + participation
			observe.emit(peer, unit.species.id)
			if participation >= mini(7, unit.species.vitality):
				var loot := PackedStringArray([unit.species.material_item])
				if kind != Plan.TRIAL and not unit.species.rare_item.is_empty():
					loot.append(unit.species.rare_item)
				award.emit(peer, loot, mini(unit.species.experience, 18) if kind == Plan.TRIAL else unit.species.experience, "victory_" + unit.species.id)
	if kind == Plan.TRIAL:
		notice = "Espécime vencido. Volte ao ponto de chegada para escolher outro."
	elif stage == 0 and _all_entry_defeated():
		stage = 1
		_add("branquial_de_sal" if kind == Plan.CISTERN else "toupeira_galena", Vector3(-3.6, .03, -18.0))
		notice = "Túnel aberto. Cruze entre os pulsos e equilibre os apoios."
	elif stage == 2 and unit.species.rank == "mini":
		stage = 3
		_boss = _add("coro_das_cisternas" if kind == Plan.CISTERN else "arconte_ressonancia", Plan.BOSS_AT)
		notice = "Câmara aberta. Leia o alcance dos golpes e procure janelas no núcleo."
	elif unit == _boss:
		stage = 4
		notice = "Abra o acervo para receber o registro de conclusão."
	elif unit.serial in _adds:
		_adds.remove_at(_adds.find(unit.serial))
		_update_aura()

func _all_entry_defeated() -> bool:
	for unit: Enemy in enemies.values():
		if unit.health > 0:
			return false
	return true

func _phase_changed(unit: CharacterBody3D, phase: int) -> void:
	if unit != _boss:
		return
	coils = 0
	_coil_authors.assign([0, 0])
	for side: int in [-1, 1]:
		var origin := Plan.BOSS_AT + Vector3(side * 4.2, 0, 2.9 - phase)
		var species := "caranguejo_calcita" if phase == 1 else "louva_de_lamina"
		if kind == Plan.CISTERN:
			species = "carangola_de_mare" if phase == 1 else "peixe_flauta_do_estuario"
		_adds.append(_add(species, origin, true).serial)
	unit.warded = true
	notice = "O campo do núcleo mudou. Derrote os fragmentos e ligue os dois isoladores."

func _summon_mini_helper(unit: Enemy) -> void:
	if stage != 2 or kind == Plan.TRIAL or _mini_helpers.has(unit.serial):
		return
	var helper_id := "carangola_de_mare" if unit.species.id == "vigia_salmoural" else "caranguejo_calcita"
	var at := unit.position + Vector3(2.1 if unit.position.x < 0 else -2.1, 0, 1.1)
	_mini_helpers[unit.serial] = _add(helper_id, at, true)

func _update_aura() -> void:
	if _boss == null or not _boss.warded:
		return
	if coils == 3 and _adds.is_empty():
		_boss.warded = false
		notice = "Campo dissipado. Avance enquanto o núcleo está exposto."

func packet() -> Dictionary:
	var frames: Array[Dictionary] = []
	for unit: Enemy in enemies.values():
		frames.append(unit.snapshot())
	return {"id": id, "slot": slot, "kind": kind, "stage": stage, "weights": weights, "coils": coils, "specimen": specimen,
		"trap": _warn, "notice": notice, "members": members.size(), "enemies": frames, "chest_open": not _claimed.is_empty()}

func receive_frame(frame: Dictionary) -> void:
	stage = frame.stage
	_member_count = frame.members
	weights = frame.weights
	coils = frame.coils
	notice = frame.notice
	for info: Dictionary in frame.enemies:
		var serial: int = info.id
		if not enemies.has(serial):
			var unit := Enemy.new()
			add_child(unit)
			unit.setup(Catalog.find(info.species), info.at - global_position, serial, true, true)
			enemies[serial] = unit
		var existing := enemies[serial]
		existing.receive_frame(info)
		if existing.species.rank == "boss":
			_boss = existing
	geometry.state_changed(stage, weights, expected, coils, frame.trap)
	_present_arena()
	if frame.get("chest_open", false):
		geometry.show_claim()

func _present_arena() -> void:
	if _draw and is_instance_valid(_boss):
		var active := _boss.health > 0
		geometry.show_arena(_boss.phase if active else -1, active and _boss.warded, _boss.state == Enemy.State.WINDUP, _boss.pattern)

func population_count() -> int:
	return _member_count if _replica else members.size()

func unit_near(at: Vector3) -> Enemy:
	var best := 13.0 * 13.0
	var result: Enemy
	for unit: Enemy in enemies.values():
		var distance := unit.global_position.distance_squared_to(at)
		if unit.health > 0 and distance < best:
			best = distance
			result = unit
	return result
