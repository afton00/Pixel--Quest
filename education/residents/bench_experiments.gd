extends RefCounted

const PROTOCOLS := {
	"livia": ["Vazão constante de 8 L em três minutos. Use o relógio da maquete para comparar os volumes.",
		["Medir em 3 minutos", "Medir em 12 minutos"]],
	"samuel": ["Libere o pêndulo do mesmo ângulo em cada ensaio. Compare um ciclo das duas cordas.",
		["Soltar a corda de 25 cm", "Soltar a corda de 100 cm"]],
	"lara": ["As leituras colorimétricas foram calibradas. Selecione cada amostra no visor do indicador.",
		["Ler o vinagre diluído", "Ler a água destilada"]],
	"nico": ["Execute a primeira iteração para confirmar o incremento. Em seguida, simule o laço completo.",
		["Executar 1 iteração", "Executar 4 iterações"]],
	"amalia": ["Observe o comprimento da sombra de uma haste vertical no modelo da praça.",
		["Registrar no começo da manhã", "Registrar três marcas no intervalo do ensaio"]],
	"iris": ["Distribua o mesmo volume de água pelas parcelas de teste e deixe o contador correr 60 segundos.",
		["Testar amostra A", "Testar amostra B"]],
}

static func read(id: String, choice: int) -> String:
	match id:
		"livia":
			var minutes := [3, 12][choice] as int
			var volume := 8 * minutes / 3
			return "O coletor marca %d L após %d minutos." % [volume, minutes]
		"samuel":
			var length := [.25, 1.0][choice] as float
			var period := TAU * sqrt(length / 9.81)
			return "Corda de %d cm · %.2f s por oscilação no modelo." % [roundi(length * 100.0), period]
		"lara":
			return ["Vinagre diluído · pH 4 · Indicador alaranjado.", "Água destilada · pH 7 · Indicador verde."][choice]
		"nico":
			var iterations := [1, 4][choice] as int
			var total := 2
			for index in iterations:
				total += 3
			return "%d iterações · total = %d." % [iterations, total]
		"amalia":
			return ["Primeira marca · 240 cm de sombra.", "As três marcas da maquete têm 240, 92 e 175 cm."][choice]
		"iris":
			return ["Parcela A · 22 mL infiltrados em 60 segundos.", "Parcela B · 37 mL infiltrados em 60 segundos."][choice]
	return ""

static func progress_key(id: String) -> String:
	return "npc_bench_" + id
