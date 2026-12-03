extends SceneTree

const Irrigation = preload("res://education/irrigation.gd")
const Training = preload("res://education/combat_training.gd")

var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	test_flight()
	test_flight_retry_and_restore()
	test_guard()
	test_parry_and_restore()
	print("Treino de combate: %d/%d verificações passaram" % [checks - failures, checks])
	quit(int(failures != 0))

func test_flight() -> void:
	var lesson := Irrigation.new()
	var training := Training.new()
	check(training.observe("projectile_hit", 2.0, lesson.learning, 0.25).is_empty(),
		"amostra anterior à atividade é ignorada")
	check(training.begin(0, lesson.learning).contains("distância"), "atividade de física propõe comparar distâncias")
	check(training.begin(-1, lesson.learning).is_empty(), "atividade desconhecida é recusada")
	var invalid_data: String = training.observe("projectile_hit", 2.0, lesson.learning, 0.0)
	check(invalid_data.is_empty() and lesson.learning.status("combat_flight").attempt_count == 0,
		"amostra inválida de velocidade não cria tentativa")
	var near: String = training.observe("projectile_hit", 2.0, lesson.learning, 0.25)
	check(near.contains("8,0 m/s") and not lesson.learning.mastered("combat_flight"),
		"primeiro disparo calcula a velocidade e deixa uma distância pendente")
	training.observe("projectile_hit", 2.5, lesson.learning, 0.3125)
	check(not lesson.learning.mastered("combat_flight"), "repetir ensaio próximo não substitui ensaio distante")
	var far: String = training.observe("projectile_hit", 6.0, lesson.learning, 0.75)
	check(far.contains("0,750 s") and lesson.learning.mastered("combat_flight"),
		"a segunda distância registra comparação com tempo medido")
	lesson.free()

func test_flight_retry_and_restore() -> void:
	var lesson := Irrigation.new()
	var training := Training.new()
	training.begin(0, lesson.learning)
	var miss: String = training.observe("projectile_miss", 7.0, lesson.learning, 0.5)
	var middle: String = training.observe("projectile_hit", 4.0, lesson.learning, 0.285714)
	var incomplete: Dictionary = lesson.learning.status("combat_flight")
	check(miss.contains("caminho livre") and middle.contains("intermediária") and incomplete.evidence.is_empty(),
		"erro de mira ou distância intermediária orienta nova tentativa sem conceder evidência")
	training.observe("projectile_hit", 6.0, lesson.learning, 0.428571)
	var reloaded := Irrigation.new()
	var resumed := Training.new()
	reloaded.restore_learning(lesson.learning.encode(), 0, false)
	check(resumed.begin(0, reloaded.learning).contains("até 3 m"), "retomar ensaio distante pede disparo próximo")
	resumed.observe("projectile_hit", 2.0, reloaded.learning, 0.142857)
	check(reloaded.learning.mastered("combat_flight"), "distância já registrada continua válida após carregar")
	resumed.begin(0, reloaded.learning)
	var replayed: String = resumed.observe("projectile_hit", 2.0, reloaded.learning, 0.142857)
	check(replayed.contains("pelo menos 5 m"), "repetir atividade completa propõe nova comparação")
	reloaded.free()
	lesson.free()

func test_guard() -> void:
	var lesson := Irrigation.new()
	var training := Training.new()
	var other := Irrigation.new()
	training.begin(1, lesson.learning)
	training.observe("telegraph_hit", 20.0, lesson.learning)
	var missed: Dictionary = lesson.learning.status("combat_mitigation")
	check(missed.attempt_count == 1 and missed.recent[0].passed == false,
		"golpe sem defesa registra nova tentativa de mitigação com feedback")
	var blocked: String = training.observe("guard", 20.0, lesson.learning, 6.0)
	check(blocked.contains("70%") and blocked.contains("14 PV"),
		"defesa explica a redução absoluta e percentual dos danos medidos")
	check(lesson.learning.mastered("combat_mitigation") and not other.learning.mastered("combat_mitigation"),
		"a evidência pertence ao personagem que praticou")
	check(not lesson.learning.mastered("combat_tactics") and lesson.stage == 0 and not lesson.completed,
		"defesa comum tem seu objetivo próprio e preserva a atividade de irrigação")
	lesson.free()
	other.free()

func test_parry_and_restore() -> void:
	var lesson := Irrigation.new()
	var training := Training.new()
	training.begin(2, lesson.learning)
	var early: String = training.observe("guard", 20.0, lesson.learning, 6.0)
	check(not early.is_empty() and not lesson.learning.mastered("combat_tactics"),
		"bloquear cedo dá feedback de tempo sem registrar aparo")
	var success: String = training.observe("parry", 20.0, lesson.learning, 0.0)
	check(not success.is_empty() and lesson.learning.mastered("combat_tactics"),
		"aparo confirmado pelo combate registra a resposta ao aviso")
	var reloaded := Irrigation.new()
	reloaded.restore_learning(lesson.learning.encode(), 2, true)
	check(reloaded.learning.mastered("combat_tactics") and reloaded.learning.status("combat_tactics").attempt_count == 2,
		"restauração mantém a evidência e as tentativas do treino")
	check(reloaded.learning.mastered("direct_proportion"), "reconhecimento de progresso legado continua disponível")
	reloaded.free()
	lesson.free()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: " + label)
