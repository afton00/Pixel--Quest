extends SceneTree

const Explorer = preload("res://characters/explorer.gd")
const Dummy = preload("res://combat/training_dummy.gd")
const Sentinel = preload("res://combat/stone_sentinel.gd")
const Expedition = preload("res://quests/expedition.gd")
const RUNTIME := "res://combat/advanced_combat.gd"

var checks := 0
var failures := 0
var world := Node3D.new()
var dummy := Dummy.new()
var sentinel := Sentinel.new()
var expedition := Expedition.new()
var player := Explorer.new()
var runtime: Node3D
var samples: Array[Array] = []
var event_log: Array[Dictionary] = []

func _initialize() -> void:
	run.call_deferred()

func check(valid: bool, title: String) -> void:
	checks += 1
	if not valid:
		failures += 1
		printerr("FAIL: " + title)

func run() -> void:
	check(ResourceLoader.exists(RUNTIME), "há um simulador autoritativo para o combate avançado")
	if ResourceLoader.exists(RUNTIME):
		root.add_child(world)
		world.add_child(dummy)
		dummy.setup(false)
		world.add_child(sentinel)
		sentinel.position = Vector3(18, 0, 0)
		sentinel.build(false)
		world.add_child(expedition)
		expedition.setup(false)
		world.add_child(player)
		player.setup(false)
		runtime = load(RUNTIME).new()
		world.add_child(runtime)
		runtime.call("setup", dummy, sentinel, expedition)
		runtime.connect("training_sample", func(peer: int, event: String, first: float, second: float) -> void:
			samples.append([peer, event, first, second]))
		runtime.connect("effect", func(event: Dictionary) -> void: event_log.append(event))
		await physics_frame
		practice_projectile()
		defense()
		await physics_frame
		abilities()
		all_class_abilities()
		combo_and_resistance()
		expedition_support()
	world.free()
	print("Combate Etapa 02: %d/%d verificações passaram" % [checks - failures, checks])
	quit(int(failures > 0))

func practice_projectile() -> void:
	player.position = Vector3(0, 0, 6)
	check(runtime.call("practice_projectile", player, 1), "classe legada pode disparar no treino")
	check(dummy.health == Dummy.MAX_HEALTH, "disparo não atinge instantaneamente")
	check(not runtime.call("practice_projectile", player, 1), "treino limita a cadência de disparo")
	runtime.call("tick", {1: player}, 0.6)
	check(dummy.health < Dummy.MAX_HEALTH, "a varredura acerta o alvo mesmo em um passo que o ultrapassa")
	var sample := find_sample("projectile_hit")
	check(sample.size() == 4 and absf(sample[2] - 6) < 1 and sample[3] > 0, "o impacto mede a distância e o tempo de voo")

func defense() -> void:
	runtime.call("set_training", player, true)
	player.position = Vector3(0, 0, 1.5)
	runtime.call("tick", {1: player}, 2.0)
	runtime.call("tick", {1: player}, 1.0)
	check(runtime.call("parry", player), "defesa precisa pode ser iniciada no treino")
	var before := player.health
	runtime.call("tick", {1: player}, 0.07)
	check(player.health == before and not find_sample("parry").is_empty(), "defesa frontal precisa neutraliza ataque anunciado")
	player.heading = Vector3.BACK
	player.guarding = true
	runtime.call("tick", {1: player}, 4.0)
	runtime.call("tick", {1: player}, 2.0)
	check(player.health < before and find_sample("guard").is_empty(), "guarda de costas não mitiga o golpe")
	player.heading = Vector3.FORWARD
	player.health = 2
	runtime.call("_incoming", player, dummy, 20)
	var guard_sample := find_sample("guard")
	check(guard_sample.size() == 4 and guard_sample[3] == 6 and player.health == 0,
		"matemática mede o dano resolvido mesmo quando restam menos PV")
	player.health = player.max_health()
	player.guarding = false

func abilities() -> void:
	player.progression.restore({"class": "guardian"}, player.missions, false)
	check(player.progression.definition.id == "guardian", "personagem usa a nova classe")
	player.reset_vitals()
	dummy.assign_health(Dummy.MAX_HEALTH)
	check(runtime.call("basic", player, 1), "ataque básico em alcance acerta o alvo")
	check(not runtime.call("basic", player, 1), "recuperação impede ataques consecutivos instantâneos")
	player.attack_cooldown = 0
	var before := dummy.health
	check(runtime.call("begin_charge", player, 1) and dummy.health == before, "carga começa sem aplicar dano")
	runtime.call("tick", {1: player}, 0.8)
	check(runtime.call("release_charge", player, 1) and dummy.health < before, "soltar a carga aplica o golpe")
	check(not runtime.call("release_charge", player, 1), "liberação duplicada não aplica outro golpe")

	player.progression.restore({"class": "arcanist"}, player.missions, false)
	player.reset_vitals()
	var mana := player.mana
	check(runtime.call("cast", player, 1, 4), "barreira canaliza mana")
	check(player.mana < mana and runtime.call("cooldown_left", player, "arcanist_barreira") > 0.0, "custo e recarga pertencem à autoridade")
	check(not runtime.call("cast", player, 1, 4) and not runtime.call("cast", player, 1, -1), "recarga e slot inválido são recusados")

func find_sample(id: String) -> Array:
	for sample: Array in samples:
		if sample[1] == id:
			return sample
	return []


func all_class_abilities() -> void:
	var ally := Explorer.new()
	world.add_child(ally)
	ally.setup(false)
	ally.position = Vector3(0.8, 0.0, 1.5)
	for class_id in ["guardian", "explorer", "arcanist"]:
		player.progression.select_class(class_id)
		for slot in range(6):
			var skill := player.progression.active_ability(slot)
			runtime.call("forget", player)
			runtime.call("forget", ally)
			player.reset_vitals()
			player.attack_cooldown = 0.0
			player.dash_left = 0.0
			player.heading = Vector3.FORWARD
			ally.health = 50
			dummy.assign_health(Dummy.MAX_HEALTH)
			player.position = Vector3(0, 0, skill.reach if skill.mechanic in ["trap", "wall", "storm"] else 1.65)
			runtime.call("tick", {1: player, 2: ally}, 0.01)
			event_log.clear()
			var resources := player.mana if skill.resource == "mana" else player.energy
			check(runtime.call("cast", player, 1, slot), skill.title + " aceita lançamento")
			var remaining := player.mana if skill.resource == "mana" else player.energy
			check(is_equal_approx(resources - remaining, player.progression.ability_value(skill.id, "cost"))
				and runtime.call("cooldown_left", player, skill.id) > 0 and not runtime.call("cast", player, 1, slot),
				skill.title + " aplica custo e recarga")
			match skill.mechanic:
				"dash_hit":
					player.position = Vector3(0, 0, 0.40)
				"counter":
					runtime.call("_incoming", player, dummy, 20)
			for frame in 6:
				runtime.call("tick", {1: player, 2: ally}, .075)
			match skill.mechanic:
				"fortress":
					check(ally.health > 50 and has_effect("summon", "fortress"), "Fortaleza invoca e cura aliado")
				"barrier":
					var before := ally.health
					runtime.call("_incoming", ally, dummy, 20)
					check(before - ally.health == 10 and has_effect("buff", "barrier"), "Barreira protege aliado")
				"evade":
					check(player.dash_left > 0.0 and player.dash_direction == Vector3.BACK and has_effect("dash", "evade"), "Salto Evasivo desloca para trás")
				_:
					check(dummy.health < Dummy.MAX_HEALTH, skill.title + " executa mecanismo de dano")
	runtime.call("forget", ally)
	ally.free()

func combo_and_resistance() -> void:
	runtime.call("forget", player)
	player.progression.select_class("guardian")
	player.reset_vitals()
	player.position = Vector3(0, 0, 1.5)
	player.heading = Vector3.FORWARD
	player.dash_left = 0.0
	event_log.clear()
	for step in range(3):
		dummy.assign_health(Dummy.MAX_HEALTH)
		player.attack_cooldown = 0.0
		check(runtime.call("basic", player, 1), "combo acerta passo %d" % (step + 1))
		runtime.call("tick", {1: player}, .4)
	check(has_effect("critical", "basic"), "terceiro golpe do combo produz crítico")
	var fire: float = runtime.call("_element_modifier", sentinel, "fire")
	var physical: float = runtime.call("_element_modifier", sentinel, "physical")
	check(fire > 1.0 and physical < 1.0, "fraqueza e resistência elementais variam o dano")

func has_effect(kind: String, mechanic: String) -> bool:
	for event in event_log:
		if event.kind == kind and event.mechanic == mechanic:
			return true
	return false


func expedition_support() -> void:
	var ally := Explorer.new()
	world.add_child(ally)
	ally.setup(false)
	var threat := expedition.guards[0]
	var near_guard := threat.position + Vector3(0, 0, 1.5)
	player.position = near_guard
	ally.position = near_guard + Vector3.RIGHT
	player.progression.select_class("arcanist")
	player.reset_vitals()
	runtime.call("forget", player)
	runtime.call("tick", {1: player, 2: ally}, 0.03)
	expedition.contributors.clear()
	check(runtime.call("cast", player, 1, 4) and not expedition.contributors.has(1),
		"aplicar barreira sem mitigar um golpe não dá contribuição")
	runtime.call("_incoming", ally, threat, 20)
	check(expedition.contributors.has(1) and ally.health == 90, "barreira que protege aliado conta no encontro")
	player.progression.select_class("guardian")
	player.reset_vitals()
	runtime.call("forget", player)
	expedition.contributors.clear()
	check(runtime.call("cast", player, 1, 5) and not expedition.contributors.has(1) and ally.health == 90,
		"preparação da Fortaleza ainda não cura nem concede contribuição")
	runtime.call("tick", {1: player, 2: ally}, .30)
	check(expedition.contributors.has(1) and ally.health > 90, "cura efetiva de outro jogador conta no encontro")
	runtime.call("forget", ally)
	ally.free()
