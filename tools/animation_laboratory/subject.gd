extends Node3D

const Hero = preload("res://characters/explorer.gd")
const Appearance = preload("res://characters/appearance.gd")
const Motion = preload("res://characters/animation/hero_motion.gd")
const Spell = preload("res://characters/animation/spell_motion.gd")
const Abilities = preload("res://characters/animation/ability_poses.gd")
const ArmedMotion = preload("res://characters/animation/weapon_poses.gd")
const Weapons = preload("res://characters/equipment/weapon_families.gd")
const Creature = preload("res://combat/creatures/rig.gd")
const CreatureCatalog = preload("res://combat/creatures/catalog.tres")
const Resident = preload("res://characters/npcs/resident_rig.gd")
const Residents = preload("res://characters/npcs/residents.tres")
const Routine = preload("res://characters/npcs/resident_routine.gd")
const WildRig = preload("res://world/fauna/ambient_rig.gd")
const Fauna = preload("res://world/forest_ambient_actors.gd")
const Mount = preload("res://characters/trail_mount.gd")
const Warden = preload("res://combat/tide_warden.gd")
const Cue = preload("res://combat/creatures/telegraph.gd")
const Effect = preload("res://combat/creatures/effect.gd")
const VFX = preload("res://art/advanced_combat_fx.gd")
const Ultimate = preload("res://art/hero_ultimate.gd")

const Combat = preload("res://combat/advanced_combat.gd")
const Ability = preload("res://characters/progression/ability.gd")
const Classes = preload("res://characters/progression/catalog.tres")
const MOVES := ["repouso", "caminhada", "corrida", "sprint", "guarda", "recuo", "desequilíbrio"]
const NPC_POSES := {
	"Ofício": Routine.State.WORK, "Caminhada": Routine.State.WALK, "Corrida": Routine.State.RUN,
	"Conversa": Routine.State.TALK, "Saudação": Routine.State.GREET, "Estudo": Routine.State.STUDY,
	"Abrigo": Routine.State.SHELTER, "Repouso": Routine.State.REST, "Dormir": Routine.State.SLEEP,
}
const ANIMALS := {"Cervo-do-musgo": "CervoDoMusgo", "Ave da Clareira": "Ave0",
	"Lume-de-resina": "LumeDeResina", "Cedrilho (montaria)": "mount"}

var hero: Hero
var creature: Creature
var resident: Resident
var warden: Warden
var mount: Mount
var fauna: Fauna
var animal: Node3D
var skeleton: Skeleton3D
var chosen := ""
var age := 0.0
var duration := 0.0
var cue: Cue
var attack_index := 0
var skill: Ability
var target_fraction := .55
var _sample_targets: Node3D
var _fired := false
var _combo := 1

static func catalog(category: int) -> Dictionary:
	var rows := {}
	match category:
		0:
			for id: String in Classes.selectable_classes:
				rows[Classes.find(id).title] = id
		1:
			for citizen: Dictionary in Residents.residents:
				rows[citizen.name] = citizen.code
			for citizen: Dictionary in Residents.campaign_people:
				if citizen.has("design"):
					rows[citizen.name] = citizen.id
		2:
			rows = ANIMALS.duplicate()
			for id: String in WildRig.SPECIES:
				rows[WildRig.SPECIES[id][0]] = id
		_:
			if category == 5:
				rows["Guardião das Marés"] = "tides"
			for species in CreatureCatalog.definitions:
				if species.rank == ["common", "mini", "boss"][category - 3]:
					rows[species.title] = species.id
	return rows

func build(category: int, item: Variant) -> Array[String]:
	match category:
		0:
			hero = Hero.new()
			add_child(hero)
			hero.progression.initialize(0)
			hero.progression.select_class(item)
			hero.setup(true)
			hero.set_class_appearance(item)
			hero.set_process(false)
			hero.set_physics_process(false)
			hero.heading = Vector3(.67, 0, .74).normalized()
			hero.visuals.rotation.y = atan2(-hero.heading.x, -hero.heading.z)
			hero.actions.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			skeleton = hero.skeleton
			var options: Array[String] = []
			options.assign(MOVES)
			for label: StringName in Motion.CLIPS:
				options.append(String(label))
			for ability: String in Abilities.BY_MECHANIC:
				options.append(String(Abilities.BY_MECHANIC[ability]))
			for name: StringName in ArmedMotion.MOTION:
				options.append(String(name))
			for name: StringName in Spell.SCHOOLS:
				if String(name) not in options:
					options.append(String(name))
			return options
		1:
			resident = Resident.new()
			add_child(resident)
			resident.build(Residents.campaign_member(item) if item is String else Residents.find(item))
			resident.rotation.y = .64
			var options: Array[String] = []
			options.assign(NPC_POSES.keys())
			for action: String in resident.work_actions():
				options.append(action)
			return options
		2:
			if item == "mount":
				mount = Mount.new()
				add_child(mount)
				mount.rotation.y = PI + .9
				mount.build()
				return ["repouso", "caminhada", "trote", "galope"]
			fauna = Fauna.new()
			add_child(fauna)
			animal = fauna.preview(item)
			attack_index = 0
			var actions: Array[String] = []
			actions.assign(WildRig.POSES if animal is WildRig else ["repouso", "movimento", "abrigo"])
			return actions
		5:
			if item == "tides":
				warden = Warden.new()
				add_child(warden)
				warden.build(true)
				warden.body.set_process(false)
				return ["despertar", "pulso", "canalização", "fase crítica", "derrota"]
	creature = Creature.new()
	add_child(creature)
	creature.rotation.y = .50
	creature.build(CreatureCatalog.find(item))
	creature.animation.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	skeleton = creature.skeleton
	var options: Array[String] = []
	options.assign(Creature.CLIPS.keys())
	return options

func play(label: String, transition: bool = false) -> void:
	chosen = label
	age = 0.0
	_fired = false
	if hero != null:
		hero.motion = float({"caminhada": .61, "corrida": 1.08, "sprint": 1.29, "recuo": .42, "desequilíbrio": .50}.get(label, 0.0))
		hero.guarding = label in ["guarda", "recuo"]
		hero._gait_direction = Vector3.FORWARD if label == "recuo" else Vector3.BACK
		hero._ground_heights = Vector2(-.10, .14) if label == "desequilíbrio" else Vector2.ZERO
		if label in MOVES:
			if not transition:
				hero.actions.stop()
				hero.pose_weight = 0.0
			duration = 0.0
			return
		_combo = _combo % 3 + 1 if label == "golpe" and transition else 1
		var variant := StringName(label) if Abilities.PAIRS.has(StringName(label)) or ArmedMotion.accepts(StringName(label)) else &""
		if label == "golpe" and not hero.weapon_family().is_empty():
			variant = StringName(Weapons.pattern(hero.weapon_family()))
		var base := StringName(label)
		if variant != &"":
			var weapon: Array = Weapons.ROWS.get(hero.weapon_family(), [null, null, null, null, null, null, 0.0])
			base = &"arco" if Weapons.base_family(hero.weapon_family()) in ["bow", "crossbow"] else &"selo" if float(weapon[6]) > 0.0 else &"golpe"
			if variant == &"rolar":
				base = &"esquiva"
		if label == "suprema":
			variant = StringName("suprema_" + hero.visual_class)
		elif Spell.recognizes(StringName(label)):
			base = &"selo"
			variant = StringName(label)
		hero.play_pose(base, 0.0, _combo, false, variant)
		duration = hero.actions.current_animation_length
		if not transition:
			hero.actions.advance(0.0)
	elif creature != null:
		if not transition:
			creature.active_pose = ""
			creature.animation.stop()
		creature.pose(label)
		duration = creature.animation.current_animation_length
	elif warden != null:
		match label:
			"despertar":
				warden.synchronize(false, 150, 0)
				warden.synchronize(true, 150, 0)
			"pulso": warden.synchronize(true, 150, 1)
			"canalização": warden.synchronize(true, 150, 2)
			"fase crítica": warden.synchronize(true, 62, 2)
			"derrota": warden.synchronize(true, 0, 0)
		warden.body.set_process(false)
		duration = 1.12
	else:
		duration = 0.0

func tick(delta: float, wind: float, effects: bool) -> void:
	age += delta
	if hero != null:
		hero.stride += delta * hero.motion * 5.4
		hero.visual_wind = wind
		hero.actions.advance(delta)
		hero._process(delta)
	elif creature != null:
		creature.animation.advance(delta)
	elif resident != null:
		resident.cue_age += delta
		var pace := 2.6 if chosen == "Corrida" else 1.2 if chosen == "Caminhada" else 0.0
		resident.work_override = resident.work_actions().find(chosen)
		resident.move_pose(delta, pace * delta, NPC_POSES.get(chosen, Routine.State.WORK), pace)
	elif warden != null:
		warden.body._process(delta)
		if age > .96 and warden.windup:
			warden.synchronize(true, warden.health, 0)
			warden.body.set_process(false)
	elif mount != null:
		mount.animate(delta, float({"caminhada": .51, "trote": .80, "galope": 1.29}.get(chosen, 0.0)), wind)
	elif is_instance_valid(animal):
		fauna.preview_motion(animal, age, chosen, delta)
	if cue != null:
		cue.set_remaining(maxf(0.0, duration - age), maxf(.01, duration))
	if not _fired and duration > 0.0 and age >= duration * .43:
		_fired = true
		if effects and chosen == "suprema" and hero != null:
			var form := Ultimate.new()
			hero.add_child(form)
			form.build(hero.visual_class, .85, .75, true)
			VFX.show(self, {"kind": "suprema", "ultimate": hero.visual_class, "at": hero.global_position, "radius": 1.8}, .75)
		elif effects and chosen in ["ataque", "especial", "golpe", "sismico", "fogo", "gelo", "corrente", "tempestade", "fortaleza"]:
			Effect.strike(self, attack())

func variant(index: int) -> void:
	if hero == null:
		return
	var values := Appearance.defaults()
	values[4] = index
	hero.restore_appearance(values)

func narrative(index: int) -> void:
	if resident == null:
		return
	resident.cue_age = 0.0
	resident.performance = [
		{}, {"gesture": "ponder", "mood": "preocupado"},
		{"gesture": "greet", "mood": "alegre"}, {"gesture": "surprise", "mood": "surpreso"},
	][index]

func skill_pattern() -> Dictionary:
	var origin := hero.global_position
	var direction := hero.heading
	var reach := hero.progression.ability_value(skill.id, "reach")
	var radius := hero.progression.ability_value(skill.id, "radius")
	var pattern := {"at": origin, "heading": direction, "shape": "circle", "reach": radius,
		"width": 0.0, "element": skill.element}
	if skill.id == "basic_attack":
		var path_speed := hero.progression.ability_value(skill.id, "speed")
		var weapon := Weapons.pattern(hero.weapon_family())
		var threshold := .81 if weapon in ["thrust", "pike"] else .40
		pattern.merge({"shape": "line" if path_speed > 0.0 else "cone", "reach": reach,
			"width": Combat.PROJECTILE_RADIUS if path_speed > 0.0 else acos(threshold)}, true)
		return pattern
	match skill.mechanic:
		"melee", "thrust":
			var weapon := "thrust" if skill.mechanic == "thrust" else Weapons.pattern(hero.weapon_family())
			var timing: Vector4 = ArmedMotion.TIMINGS.get(weapon, ArmedMotion.TIMINGS.cut)
			pattern.merge({"shape": "cone", "reach": reach, "width": acos(timing.z)}, true)
		"shield", "chain":
			var threshold := .68 if skill.mechanic == "shield" else .45
			pattern.merge({"shape": "cone", "reach": reach, "width": acos(threshold)}, true)
		"projectile", "pierce", "bolt", "elemental_arrow":
			pattern.merge({"shape": "line", "reach": reach, "width": Combat.PROJECTILE_RADIUS}, true)
		"turret", "stasis", "volley", "trap", "burst", "wall", "storm":
			var aimed := skill.mechanic in ["volley", "burst"]
			pattern.at = origin + direction * reach * (minf(target_fraction, 1.0) if aimed else 1.0)
			if skill.mechanic == "wall":
				pattern.merge({"shape": "rect", "reach": .70, "width": radius}, true)
		"dash_hit":
			var travel := hero.progression.ability_value(skill.id, "speed") * hero.progression.ability_value(skill.id, "duration")
			pattern.merge({"shape": "line", "reach": travel, "width": maxf(.40, radius)}, true)
		"quake", "flurry", "fortress", "barrier", "heal", "haste":
			pass
		_:
			return {}
	return pattern if float(pattern.reach) > 0.0 else {}

func attack() -> Dictionary:
	if creature != null and not creature.model.attacks.is_empty():
		var value: Dictionary = creature.model.attacks[attack_index % creature.model.attacks.size()]
		return {"at": global_position, "heading": Vector3(.48, 0, .88).normalized(), "shape": value.shape,
			"reach": value.reach, "width": value.width, "element": value.element, "duration": value.windup}
	if warden != null and chosen in ["canalização", "fase crítica"]:
		return {"at": global_position, "heading": Vector3.BACK, "shape": "cross", "width": Warden.BAND,
			"reach": Warden.CHANNEL, "element": "water"}
	return {"at": global_position, "heading": Vector3(.59, 0, .81).normalized(),
		"shape": "circle" if warden != null else "cone", "reach": Warden.PULSE if warden != null else 2.15,
		"width": .83 if hero != null else .70, "element": "water" if warden != null else "arcane" if hero != null and hero.visual_class == "arcanist" else "physical"}

func show_hitbox(enabled: bool) -> void:
	if cue != null:
		remove_child(cue)
		cue.queue_free()
		cue = null
	if is_instance_valid(_sample_targets):
		remove_child(_sample_targets)
		_sample_targets.queue_free()
		_sample_targets = null
	if enabled:
		var pattern := skill_pattern() if hero != null and skill != null else attack()
		if pattern.is_empty():
			return
		cue = Cue.new()
		add_child(cue)
		cue.display(pattern, global_position)

		if skill != null and skill.mechanic in ["chain", "volley", "burst"]:
			_draw_sample_targets()

func sample_targets() -> PackedVector3Array:
	var points := PackedVector3Array()
	if skill == null or skill.mechanic not in ["chain", "volley", "burst"]:
		return points
	var reach := hero.progression.ability_value(skill.id, "reach")
	var jump := hero.progression.ability_value(skill.id, "radius")
	var count := maxi(1, roundi(hero.progression.ability_value(skill.id, "count")))
	var direction := hero.heading
	var side := direction.cross(Vector3.UP)
	var target := hero.global_position + direction * reach * target_fraction
	points.append(target)
	if skill.mechanic == "chain" and target_fraction <= 1.0:
		for index in range(1, count):
			target += side * jump * .48 + direction * jump * .30 * (-1.0 if index % 2 == 0 else 1.0)
			points.append(target)
	return points

func _draw_sample_targets() -> void:
	_sample_targets = Node3D.new()
	add_child(_sample_targets)
	var points := sample_targets()
	var radius := hero.progression.ability_value(skill.id, "radius")
	for index in points.size():
		var marker := Label3D.new()
		marker.text = "Alvo %d" % (index + 1) if target_fraction <= 1.0 else "Fora do alcance"
		marker.modulate = Color("#cbf2ff") if target_fraction <= 1.0 else Color("#ffc38d")
		marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_sample_targets.add_child(marker)
		marker.global_position = points[index] + Vector3.UP * .33
		if skill.mechanic == "chain" and index < points.size() - 1:
			var bounce := Cue.new()
			_sample_targets.add_child(bounce)
			bounce.display({"at": points[index], "heading": Vector3.FORWARD, "shape": "circle",
				"reach": radius, "width": 0.0, "color": "#59badb"}, global_position)
