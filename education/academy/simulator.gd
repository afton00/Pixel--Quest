extends RefCounted

const Activity = preload("res://education/academy/activity.gd")
const STEPS := [Vector2i.UP * -1, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]

static func caption(activity: Activity, scenario: Dictionary, slot: int, value: int) -> String:
	var fragments: Array = scenario.get("pieces", [])
	if activity.mechanic == "board":
		return fragments[value] if value in range(fragments.size()) else "Espaço vazio"
	if activity.mechanic == "ph":
		return "Ficha %s · pH %d" % [char(65 + value), scenario.params[value]]
	if activity.mechanic == "shadow":
		return "Obs. %d · %d cm" % [value + 1, scenario.params[value]]
	if not activity.tokens.is_empty():
		return activity.tokens[value]
	return str(value)

static func slot_label(activity: Activity, scenario: Dictionary, slot: int) -> String:
	if activity.mechanic == "map":
		var params: Array = scenario.params
		if params[0] == 0:
			return ["Leste (casas)", "Norte (casas)"][slot]
		return ["Latitude °S", "Longitude °E"][slot] if params[1] == 0 else ["Latitude °N", "Longitude °O"][slot]
	if activity.id == "waters":
		return activity.labels[slot] + " (L/min)"
	return activity.labels[slot]

static func evaluate(activity: Activity, case_index: int, values: PackedInt32Array) -> Dictionary:
	var data: Dictionary = activity.cases[case_index]
	var p: Array = data.params
	var a: int = values[0]
	var b: int = values[1] if values.size() > 1 else 0
	var c: int = values[2] if values.size() > 2 else 0
	var passed := false
	var feedback := ""
	match activity.mechanic:
		"water":
			var total := a + b + c
			var shares := Vector3(float(a) / p[1], float(b) / p[2], float(c) / p[3])
			var units := "L/min por canteiro" if activity.id == "waters" else "caixas por unidade de demanda"
			passed = total == p[0] and is_equal_approx(shares.x, shares.y) and is_equal_approx(shares.y, shares.z)
			feedback = "Distribuição: %d de %d. Partes: %.1f / %.1f / %.1f %s. %s" % [
				total, p[0], shares.x, shares.y, shares.z, units,
				"As demandas foram atendidas." if passed else ("Ajuste o total." if total != p[0] else "As partes precisam ser iguais.")]
		"lever":
			var left: int = a * p[0]
			var right: int = b * p[1]
			passed = a == p[2] and left == right
			feedback = "Momentos medidos: %d e %d N·m. %s" % [left, right, "Barra em equilíbrio." if passed else (
				"A carga esquerda deve ficar no encaixe indicado." if a != p[2] else "A barra inclina para o lado com maior momento.")]
		"beam":
			var load: int = p[0]
			var moment: int = p[0] * p[2]
			var right_moment: int = b * p[1]
			passed = a + b == load and right_moment == moment
			feedback = "Apoios: %d de %d N. Momento à direita: %d de %d N·m. %s" % [a + b, load, right_moment,
				moment, "A maquete sustentou a carga." if passed else "As duas condições precisam valer ao mesmo tempo."]
		"trade":
			var spent: int = a * p[2] + b * p[3]
			var balance: int = p[0] - spent
			passed = balance >= p[1] and a == p[4] and b == p[5]
			feedback = "Custo: %d. Saldo: %d. %s" % [spent, balance, "Pedido completo com reserva." if passed else (
				"A compra consome a reserva mínima." if balance < p[1] else "As quantidades ainda não atendem a encomenda.")]
		"restore":
			var cost := 3 * a + 2 * b + c
			var cover := 2 * a + b
			passed = cost <= p[0] and cover >= p[1] and c >= p[2]
			feedback = "Cobertura %d/%d. Gasto %d/%d. Monitoramento %d/%d. %s" % [cover, p[1], cost, p[0], c, p[2],
				"A margem alcançou as metas modeladas." if passed else "Ajuste o indicador que ficou fora da meta."]
		"robot":
			var route := trajectory(data, values)
			passed = route.success
			feedback = route.message
		"map":
			passed = a == data.answer[0] and b == data.answer[1]
			feedback = "Marco colocado em (%d, %d). %s" % [a, b,
				"O ponto coincide com a carta." if passed else "O desvio aparece na grade. Confira a ordem dos eixos e as unidades."]
		"ph":
			var ranked := case_index in [1, 2]
			passed = p[a] < 7 and p[b] == 7 and p[c] > 7 and (not ranked or (a == data.answer[0] and c == data.answer[2]))
			feedback = "Visores: ácido %d, neutro %d e básico %d. %s" % [p[a], p[b], p[c],
				"Classificação confirmada a 25 °C." if passed else "Compare pH 7 com os demais e confira se a ficha pede um extremo."]
		"shadow":
			passed = p[a] == p.min()
			feedback = "Observação %d: sombra de %d cm. %s" % [a + 1, p[a],
				"É a menor sombra medida." if passed else "Ainda há uma observação com sombra mais curta."]
		_:
			var mismatch := -1
			for index in values.size():
				if values[index] != data.answer[index]:
					mismatch = index
					break
			passed = mismatch < 0
			feedback = "A montagem atende às condições do projeto." if passed else (
				"Revise a posição «%s». Compare o trecho com a função pedida nos dados." % slot_label(activity, data, mismatch))
	return {"passed": passed, "text": feedback}

static func trajectory(data: Dictionary, input: PackedInt32Array) -> Dictionary:
	var position := Vector2i.ZERO
	var points: Array[Vector2i] = [position]
	var goal := Vector2i(data.params[0], data.params[1])
	for index in input.size():
		var next: Vector2i = position + STEPS[input[index]]
		points.append(next)
		if not Rect2i(0, 0, 5, 5).has_point(next) or mine(data, next):
			return {"path": points, "success": false,
				"message": "Passo %d interrompido em (%d,%d). Reordene as instruções para evitar a borda ou a caixa." %
				[index + 1, next.x, next.y]}
		position = next
	return {"path": points, "success": position == goal,
		"message": "Fim do percurso em (%d,%d). %s" % [position.x, position.y,
			"O autômato chegou." if position == goal else "Compare a posição final com o destino marcado."]}

static func mine(data: Dictionary, at: Vector2i) -> bool:
	var p: Array = data.params
	for index in range(2, p.size(), 2):
		if at == Vector2i(p[index], p[index + 1]):
			return true
	return false
