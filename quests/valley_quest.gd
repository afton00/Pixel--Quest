extends RefCounted

const OFFERED: int = 0
const ACCEPTED: int = 1
const RETURN: int = 2
const DONE: int = 3
const EXPERIENCE: int = 70
const TITLE: String = "Água para o Arquivo"
const OBJECTIVES: Array[String] = [
	"Fale com Iara Vidal no Pátio da Vigília.",
	"Ajuste a comporta perto das hortas e conclua as duas calibrações.",
	"Volte a Iara Vidal para registrar o reparo.",
	"Irrigação registrada. A trilha do Arquivo está aberta.",
]
const SPEECH: Array[String] = [
	"Os canais pararam na última cheia. A Horta da Trilha tem o dobro de canteiros da Horta do Rio. Se dividirmos a água em partes iguais, algumas raízes vão ficar com sede. Você pode ajustar a comporta e registrar o que descobrir?",
	"Na comporta, compare a vazão por canteiro. Quando chegar mais água, tente manter a mesma proporção.",
	"Cada canteiro recebe a mesma vazão, mesmo com hortas de tamanhos diferentes. Vou guardar as duas calibrações no Arquivo para que a vila possa repetir o reparo.",
	"Seu registro está no Arquivo. Há marcas antigas na trilha que ligam a água à história da vila.",
]

static func command(stage: int, action: int, repaired: bool) -> int:
	if action == 0 and stage == OFFERED:
		return RETURN if repaired else ACCEPTED
	if action == 1 and stage == RETURN and repaired:
		return DONE
	return stage
