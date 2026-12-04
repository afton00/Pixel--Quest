extends RefCounted

const SOURCES := {
	"farm": ["agricult", "hortel", "jardin", "viveiro"],
	"forge": ["ferreir"],
	"fish": ["pescad", "pesca"],
	"market": ["comercian", "mercad"],
	"teach": ["professo", "instrutor"],
	"research": ["pesquisad", "química", "astrôno", "biólog"],
	"engineer": ["engenheir", "mecânic", "autômat", "automação", "oficina", "construtor"],
	"patrol": ["vigia", "patrulh"],
}

# The order follows the visible work cycle at the resident's workplace.
const ROUTINES := {
	"farm": ["Plantar", "Regar", "Capinar", "Colher", "Levar ferramentas", "Inspecionar plantação"],
	"forge": ["Martelar", "Trabalhar na bigorna", "Trocar ferramenta", "Examinar arma", "Inspecionar armadura"],
	"fish": ["Preparar vara", "Arremessar a linha", "Esperar", "Recolher", "Levar peixe"],
	"market": ["Organizar produtos", "Conferir mercadoria", "Levar caixa", "Atender cliente", "Contabilizar"],
	"teach": ["Explicar", "Apontar", "Escrever", "Ler", "Usar instrumento"],
	"research": ["Observar", "Registrar", "Examinar amostra", "Ajustar equipamento", "Experimentar"],
	"engineer": ["Ajustar mecanismo", "Montar dispositivo", "Usar ferramenta", "Reparar"],
	"patrol": ["Marchar em formação", "Observar a área", "Examinar passagem", "Reagir à ameaça"],
}

static func work_cycle(activity: String, time: float, requested: int = -1) -> Array:
	var posture := sample(activity, time)
	if posture.is_empty():
		return posture
	var list: Array = ROUTINES[activity]
	var phase := requested if requested in range(list.size()) else int(floor(time / 4.0)) % list.size()
	var name: String = list[phase]
	var tempo := time * (1.3 + phase * .31)
	var shift := Vector3(sin(tempo) * .12, cos(tempo) * .13, sin(tempo * .61) * .09)
	match name:
		"Plantar", "Capinar", "Colher", "Reparar", "Escavar":
			posture[3] = .41 + sin(tempo) * .18
			posture[4] = -.075
		"Regar", "Arremessar a linha", "Apontar":
			posture[0] = Vector3(-1.16 - sin(tempo) * .34, -.20, -.65) + shift
			posture[1] = Vector3(-.53, .19, .13)
			posture[3] = .10
		"Levar caixa", "Levar peixe", "Levar ferramentas":
			posture[0] = Vector3(-.78, .35, -.18)
			posture[1] = Vector3(-.78, -.35, .18)
			posture[2] = shift * .28
		"Escrever", "Registrar", "Contabilizar":
			posture[0] = Vector3(-.88 + sin(time * 10.0) * .13, .29, -.18)
			posture[1] = Vector3(-1.00, -.19, .14)
			posture[2] = Vector3(.33, 0, -.07)
		"Ler", "Inspecionar plantação", "Examinar amostra", "Examinar arma", "Inspecionar armadura", "Esperar":
			posture[0] = Vector3(-.92, .36, -.17) + shift * .3
			posture[1] = Vector3(-.79, -.27, .14)
			posture[2] = Vector3(.21, sin(tempo * .7) * .23, -.12)
		"Atender cliente", "Explicar", "Reagir à ameaça":
			posture[0] = Vector3(-1.17, sin(tempo) * .41, -.49) + shift
			posture[2] = Vector3(-.13, sin(tempo * .8) * .18, .02)
		"Marchar em formação":
			posture[0] = Vector3(-.22 + sin(tempo * 2.0) * .26, .14, -.08)
			posture[1] = Vector3(-.32 - sin(tempo * 2.0) * .25, -.14, .12)
		_:
			posture[0] += shift * 1.47
			posture[1] -= shift
			posture[2] += shift * .79
	return posture

static func for_resident(citizen: Dictionary) -> String:
	var job := String(citizen.job).to_lower()
	for activity: String in SOURCES:
		for prefix: String in SOURCES[activity]:
			if job.contains(prefix):
				return activity
	return String(citizen.motion)

# Right arm, left arm, head, torso pitch and hip height. Arms use the resident's tool side.
static func sample(activity: String, time: float) -> Array:
	var sweep := sin(time * 3.2)
	var slow := sin(time * 1.33)
	var tap := pow(.5 + .5 * sin(time * 6.1), 3.0)
	match activity:
		"farm":
			var reach := smoothstep(-.65, .85, sweep)
			return [Vector3(-.22 - reach * .96, .13, -.13), Vector3(-.65, -.23, .11),
				Vector3(.22 + reach * .19, -.16, 0), .32 + reach * .34, -.12 * reach]
		"forge":
			return [Vector3(-.62 - tap * 1.52, -.12, -.14), Vector3(-.71, .08, .15),
				Vector3(.23, -.18, .05), .47 - tap * .33, -.055 + tap * .032]
		"fish":
			var cast := smoothstep(.50, .97, slow)
			return [Vector3(-.92 - cast * 1.36, -.19, -.24), Vector3(-.69 + sweep * .15, -.16, .15),
				Vector3(.11 - cast * .29, -.22, 0), .11 - cast * .20, -.03]
		"market":
			return [Vector3(-.86 + .33 * sweep, .30, -.17), Vector3(-.72 - .21 * sweep, -.22, .27),
				Vector3(.10, slow * .26, .06), .16 + slow * .12, -.026]
		"teach":
			var point := .5 + .5 * slow
			return [Vector3(-.82 - point * .83, sweep * .39, -.30 - point * .38),
				Vector3(-.67, -.30, .21), Vector3(.10 - point * .20, sweep * .34, -.09), point * -.10, 0.0]
		"research":
			return [Vector3(-1.19 + slow * .28, .37, -.22), Vector3(-.83 - sweep * .11, -.31, .16),
				Vector3(.26, -.27 + slow * .15, .11), .06 + slow * .12, -.035]
		"engineer":
			return [Vector3(-.91 + sweep * .31, .14, -.30), Vector3(-.72 + sweep * .07, -.33, .22),
				Vector3(.29, slow * .14, .05), .28 + absf(sweep) * .13, -.065]
		"patrol":
			return [Vector3(-.28, .22, -.11), Vector3(-.43, -.23, .12),
				Vector3(-.04, slow * .68, .06), -.055 + sweep * .04, 0.0]
	return []
