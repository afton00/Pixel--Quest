extends RefCounted

const ID := "knowledge_academy"
const TITLE := "Academia do Conhecimento"
const ORIGIN := Vector3(1250, 0, -100)
const ARRIVAL := ORIGIN + Vector3(0, .08, 30)
const RETURN_POST := ORIGIN + Vector3(0, 0, 34)
const LIBRARY := ORIGIN + Vector3(-5.8, 0, 22.0)
const BOARD := ORIGIN + Vector3(5.8, 0, 22.0)
const PHENOMENA := ORIGIN + Vector3(0, 0, 17.75)
const CREW_NORTH := ORIGIN + Vector3(2.4, 0, -5.4)
const CREW_SOUTH := ORIGIN + Vector3(-2.4, 0, 5.4)
const GATE_ROUTE := 0
const RETURN_ROUTE := 1
const REACH := 2.65
const FIELD := [Vector3(-5.2, .05, -2.50), Vector3(-6.98, .05, 3.90)]
const EXTENT := Rect2(-69, -48, 138, 96)
const PAVILIONS := [
	["BIBLIOTECA CENTRAL", Vector2(0, 29), 0.0, "#b4a182", "#85634d"],
	["SALA DE ESTUDO", Vector2(-25, 30), 0.0, "#c0aa8a", "#7c5965"],
	["COMÉRCIO E CIDADE", Vector2(25, 30), 0.0, "#bd976c", "#8d613a"],
	["GABINETE DE INVESTIGAÇÃO", Vector2(50, 28), 0.0, "#b4aa9a", "#6b6478"],
	["LABORATÓRIO DE FÍSICA", Vector2(-50, -27), PI, "#a1a29e", "#596b86"],
	["LABORATÓRIO DE QUÍMICA", Vector2(-25, -28), PI, "#9daeb0", "#527e74"],
	["CENTRO DE PROGRAMAÇÃO", Vector2(0, -28), PI, "#a9a29a", "#4d6770"],
	["OFICINA DE ENGENHARIA", Vector2(25, -28), PI, "#af9c81", "#96694c"],
	["MUSEU DAS DUAS ÁGUAS", Vector2(50, -28), PI, "#c0a17b", "#74808b"],
]
# Local station coordinates share the navigation floor of each wing.
const STATIONS := [
	Vector2(-35,-11), Vector2(-46,24), Vector2(-32,25), Vector2(-18,25),
	Vector2(-18,32), Vector2(48,-25), Vector2(-50,-24), Vector2(-24,-24),
	Vector2(-49,10), Vector2(41,-9), Vector2(43,24), Vector2(19,25),
	Vector2(-6,-25), Vector2(6,-25), Vector2(25,-24), Vector2(30,24),
	Vector2(-34,11), Vector2(54,24), Vector2(1,-32),
]
const WINGS := ["Canais de ensaio","Jardim cartográfico","Sala de Estudo","Sala de Estudo",
	"Sala de Estudo","Museu das Duas Águas","Laboratório de Física","Laboratório de Química",
	"Jardim Botânico","Observatório Astronômico","Gabinete de Investigação","Comércio e Cidade",
	"Centro de Programação","Centro de Programação","Oficina de Engenharia","Comércio e Cidade",
	"Jardim Botânico","Gabinete de Investigação","Centro de Programação"]

static func station(code: int) -> Vector3:
	var at: Vector2 = STATIONS[code]
	return ORIGIN + Vector3(at.x, .04, at.y)

static func close(at: Vector3, site: Vector3) -> bool:
	return at.distance_squared_to(site) <= REACH * REACH
