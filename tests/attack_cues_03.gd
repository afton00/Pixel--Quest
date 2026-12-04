extends SceneTree

const Explorer = preload("res://characters/explorer.gd")
const Dummy = preload("res://combat/training_dummy.gd")
const Sentinel = preload("res://combat/stone_sentinel.gd")
const Expedition = preload("res://quests/expedition.gd")
const Combat = preload("res://combat/advanced_combat.gd")
const PEER := 71

var world := Node3D.new()
var dummy := Dummy.new()
var sentinel := Sentinel.new()
var expedition := Expedition.new()
var actor := Explorer.new()
var combat := Combat.new()
var events: Array[Dictionary] = []
var checks: int
var failures: int

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	root.add_child(world)
	world.add_child(dummy)
	dummy.setup(false)
	world.add_child(sentinel)
	sentinel.position = Vector3(18, 0, 0)
	sentinel.build(false)
	world.add_child(expedition)
	expedition.setup(false)
	world.add_child(actor)
	actor.setup(false)
	world.add_child(combat)
	combat.setup(dummy, sentinel, expedition)
	combat.effect.connect(func(event: Dictionary) -> void: events.append(event))
	await physics_frame
	select_class("guardian")
	combos()
	charge()
	defense()
	projectiles_and_fields()
	class_signatures()
	world.free()
	print("Sinais de animação da Etapa 03: %d/%d verificações" % [checks - failures, checks])
	quit(int(failures > 0))

func select_class(class_id: String) -> void:
	combat.forget(actor)
	actor.progression.select_class(class_id)
	actor.reset_vitals()
	actor.attack_cooldown = 0.0
	actor.dash_left = 0.0
	actor.position = Vector3(0, 0, 1.45)
	actor.heading = Vector3.FORWARD
	actor.guarding = false
	dummy.assign_health(Dummy.MAX_HEALTH)
	combat.tick({PEER: actor}, .01)
	events.clear()

func combos() -> void:
	for combo in range(1, 4):
		dummy.assign_health(Dummy.MAX_HEALTH)
		actor.attack_cooldown = 0.0
		events.clear()
		check(combat.basic(actor, PEER), "o golpe %d acerta" % combo)
		check(matches("golpe", .45, combo) and events[0].kind == "actor_pose",
			"o golpe %d recebe uma pose de contato antes dos efeitos" % combo)
		check(not combat.basic(actor, PEER) and cues().size() == 1, "recarga não gera nova pose")
		combat.tick({PEER: actor}, .25)
	events.clear()
	check(not combat.cast(actor, PEER, -1) and cues().is_empty(), "slot inválido não gera pose")

func charge() -> void:
	actor.attack_cooldown = 0.0
	dummy.assign_health(Dummy.MAX_HEALTH)
	events.clear()
	check(combat.begin_charge(actor, PEER) and matches("carga", .0), "começo da carga tem pose preparatória")
	check(dummy.health == Dummy.MAX_HEALTH, "carga não causa dano antes da liberação")
	combat.tick({PEER: actor}, .72)
	events.clear()
	check(combat.release_charge(actor, PEER) and dummy.health < Dummy.MAX_HEALTH and matches("carregado", .45),
		"liberação alinha pose e dano no mesmo passo")
	check(not combat.release_charge(actor, PEER) and cues().size() == 1, "liberação sem carga não gera pose")

func defense() -> void:
	select_class("guardian")
	check(combat.parry(actor) and matches("aparo", .0), "abertura da janela de aparo usa o peer conhecido")
	events.clear()
	var before := actor.health
	combat._incoming(actor, dummy, 20)
	check(actor.health == before and matches("aparo", .45), "aparo confirmado sinaliza contato sem perder PV")
	events.clear()
	check(combat.basic(actor, PEER) and matches("contra", .45), "o golpe de resposta usa pose própria")
	events.clear()
	actor.guarding = true
	combat._incoming(actor, dummy, 20)
	check(actor.health < before and matches("bloqueio", .45), "guarda frontal usa pose própria ao receber dano reduzido")
	events.clear()
	actor.guarding = false
	combat._incoming(actor, dummy, 5)
	check(matches("dano", .0), "golpe comum usa reação de dano")
	events.clear()
	combat._incoming(actor, dummy, 32)
	check(matches("atordoado", .0), "golpe pesado tem reação visual distinta")
	events.clear()
	actor.health = 1
	combat._incoming(actor, dummy, 20)
	check(actor.health == 0 and matches("derrota", .0), "dano letal usa derrota em vez de dano")
	events.clear()
	check(not combat.basic(actor, PEER) and cues().is_empty(), "ator derrotado não sinaliza ataque")

func projectiles_and_fields() -> void:
	select_class("explorer")
	actor.position = Vector3(0, 0, 4)
	check(combat.basic(actor, PEER) and matches("arco", .45) and dummy.health == Dummy.MAX_HEALTH,
		"flecha sinaliza soltura antes de viajar")
	events.clear()
	combat.tick({PEER: actor}, .65)
	check(dummy.health < Dummy.MAX_HEALTH and cues().is_empty(),
		"impacto temporal da flecha não reinicia o arqueiro")
	select_class("explorer")
	check(combat.cast(actor, PEER, 2) and matches("arco", .0), "Chuva de Flechas prepara o disparo inicial")
	events.clear()
	combat.tick({PEER: actor}, .8)
	check(matches("arco", .45), "Chuva de Flechas tem uma única pose de soltura")
	events.clear()
	combat.tick({PEER: actor}, .8)
	check(cues().is_empty(), "salvas de um campo não repetem a animação do ator")
	select_class("explorer")
	check(combat.cast(actor, PEER, 4) and matches("esquiva", .0), "Salto Evasivo tem pose de esquiva")

func class_signatures() -> void:
	select_class("guardian")
	check(combat.cast(actor, PEER, 2) and matches("dash", .0), "Investida tem pose de deslocamento")
	select_class("guardian")
	check(combat.cast(actor, PEER, 3) and matches("bloqueio", .0), "janela de contra-ataque prepara defesa")
	events.clear()
	combat._incoming(actor, dummy, 20)
	check(matches("contra", .45), "contra-ataque confirmado preserva pose sobre dano")
	select_class("arcanist")
	check(combat.cast(actor, PEER, 0) and matches("selo", .0), "projétil arcano prepara a conjuração")
	events.clear()
	combat.tick({PEER: actor}, .15)
	check(matches("selo", .45), "projétil arcano recebe o acento de soltura")
	select_class("arcanist")
	check(combat.cast(actor, PEER, 1) and matches("selo", .0) and dummy.health == Dummy.MAX_HEALTH,
		"explosão prepara o selo antes do dano")
	events.clear()
	combat.tick({PEER: actor}, .16)
	check(matches("selo", .45) and dummy.health < Dummy.MAX_HEALTH, "explosão casa o contato da magia")

func matches(pose: String, phase: float, combo: int = 1) -> bool:
	var rendered := cues()
	if rendered.size() != 1:
		return false
	var cue := rendered[0]
	return cue.get("pose") == pose and is_equal_approx(cue.get("phase", -1.0), phase) \
		and cue.get("combo") == combo and cue.get("peer") == PEER and cue.get("at") == actor.global_position

func cues() -> Array[Dictionary]:
	return events.filter(func(event: Dictionary) -> bool: return event.kind == "actor_pose")

func check(valid: bool, label: String) -> void:
	checks += 1
	if not valid:
		failures += 1
		printerr("FAIL: " + label)
