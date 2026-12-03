extends RefCounted

const LearningRecord = preload("res://education/learning_record.gd")
const FLIGHT = preload("res://education/objectives/combat_flight.tres")
const MITIGATION = preload("res://education/objectives/combat_mitigation.tres")
const TACTICS = preload("res://education/objectives/combat_tactics.tres")

const TITLES := ["Física do disparo", "Dano em porcentagem", "Tática do aparo"]
const OBJECTIVE_IDS := ["combat_flight", "combat_mitigation", "combat_tactics"]
const NEAR_LIMIT_M := 3.0
const FAR_LIMIT_M := 5.0

enum Drill { FLIGHT, MITIGATION, TACTICS }

var _active: int = -1
var _near_observed: bool = false
var _far_observed: bool = false

static func register(record: LearningRecord) -> void:
	for objective in [FLIGHT, MITIGATION, TACTICS]:
		record.register(objective)

func active_drill() -> int:
	return _active

func begin(index: int, record: LearningRecord) -> String:
	match index:
		Drill.FLIGHT:
			_active = index
			var evidence: Array = record.status(FLIGHT.id).evidence
			var mastered := record.mastered(FLIGHT.id)
			_near_observed = not mastered and "near_hit" in evidence
			_far_observed = not mastered and "far_hit" in evidence
			return "Aponte para o boneco e use o disparo de treino. Imagine como o tempo de voo muda com a distância. " + _flight_hint()
		Drill.MITIGATION:
			_active = index
			return "Encare o boneco e segure a defesa enquanto ele prepara o golpe. Compare os PV poupados com o dano inteiro para achar a porcentagem de redução."
		Drill.TACTICS:
			_active = index
			return "Encare o boneco de perto e acompanhe o aviso do golpe. Use o aparo no fim do aviso para evitar o dano."
	return ""

func observe(event: String, measure: float, record: LearningRecord, second: float = 0.0) -> String:
	if not is_finite(measure) or not is_finite(second):
		return ""
	match _active:
		Drill.FLIGHT:
			return _observe_flight(event, measure, second, record)
		Drill.MITIGATION:
			return _observe_guard(event, measure, second, record)
		Drill.TACTICS:
			return _observe_parry(event, measure, second, record)
	return ""

func _observe_flight(event: String, distance: float, seconds: float, record: LearningRecord) -> String:
	var pending := "far_hit" if _near_observed else "near_hit"
	var feedback: String
	if event == "projectile_miss":
		feedback = "O disparo não acertou. Mire no boneco de frente e deixe o caminho livre. " + _flight_hint()
		record.attempt(FLIGHT.id, pending, false, feedback)
		return feedback
	if event != "projectile_hit" or distance <= 0.0 or seconds <= 0.0:
		return ""
	feedback = "%s m ÷ %s s ≈ %s m/s. " % [_decimal(distance, 2), _decimal(seconds, 3), _decimal(distance / seconds, 1)]
	if distance <= NEAR_LIMIT_M:
		_near_observed = true
		pending = "near_hit"
	elif distance >= FAR_LIMIT_M:
		_far_observed = true
		pending = "far_hit"
	else:
		feedback += "Distância intermediária. " + _flight_hint()
		record.attempt(FLIGHT.id, pending, false, feedback)
		return feedback
	if _near_observed and _far_observed:
		feedback += "Com a mesma velocidade, o disparo que percorreu mais metros levou mais tempo."
		_active = -1
	else:
		feedback += _flight_hint()
	record.attempt(FLIGHT.id, pending, true, feedback)
	return feedback

func _observe_guard(event: String, raw_damage: float, applied_damage: float, record: LearningRecord) -> String:
	if raw_damage <= 0.0:
		return ""
	var feedback: String
	var passed := false
	match event:
		"guard":
			if applied_damage < 0.0 or applied_damage >= raw_damage:
				return ""
			var prevented := raw_damage - applied_damage
			var percent := roundi(100.0 * prevented / raw_damage)
			feedback = "O dano caiu de %d para %d PV. Você poupou %d PV. %d ÷ %d × 100 ≈ %d%% de redução." % [raw_damage, applied_damage, prevented, prevented, raw_damage, percent]
			passed = true
			_active = -1
		"parry":
			feedback = "O aparo poupou todo o dano. Para medir uma redução parcial, encare o boneco e segure a defesa antes de o aviso terminar."
		"telegraph_hit":
			feedback = "O golpe de %d PV atingiu você. Encare o boneco e mantenha a defesa até o aviso terminar para medir a redução." % raw_damage
		_:
			return ""
	record.attempt(MITIGATION.id, "guarded_hit", passed, feedback)
	return feedback

func _observe_parry(event: String, raw_damage: float, applied_damage: float, record: LearningRecord) -> String:
	if raw_damage <= 0.0:
		return ""
	var feedback: String
	var passed := false
	match event:
		"parry":
			if applied_damage != 0.0:
				return ""
			feedback = "Aparo no fim do aviso. Você evitou %d PV de dano. Use o aviso para escolher a hora de agir." % raw_damage
			passed = true
			_active = -1
		"guard":
			feedback = "Você bloqueou parte do dano. Encare o boneco e acione o aparo quando o aviso estiver terminando."
		"telegraph_hit":
			feedback = "O golpe atingiu você. Encare o boneco e acione o aparo enquanto o aviso estiver terminando."
		_:
			return ""
	record.attempt(TACTICS.id, "timed_parry", passed, feedback)
	return feedback

func _flight_hint() -> String:
	if not _near_observed:
		return "Acerte de perto, com até %d m de trajeto." % NEAR_LIMIT_M
	return "Acerte de mais longe, com pelo menos %d m de trajeto." % FAR_LIMIT_M

static func _decimal(value: float, places: int) -> String:
	return String.num(value, places).pad_decimals(places).replace(".", ",")
