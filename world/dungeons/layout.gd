extends RefCounted

const GALLERY := 0
const CISTERN := 1
const RAID := 2
const TRIAL := 3
const TITLES := ["Galerias de Ressonância", "Cisterna das Marés · Arquivo Profundo",
	"Concerto do Abismo", "Campo de Observação"]
const BASE_X := 1490.0
const CELL_STEP := 130.0
const MAX_CELLS := 12
const GALLERY_PORTAL := Vector3(802, -11, -100)
const CISTERN_PORTAL := Vector3(50.30, 0, -10.15)
const VALE_PORTAL := Vector3(12.35, 0, 6.90)
const LOBBY_RETURN := Vector3(0, 0, 12.0)
const ARRIVAL := Vector3(0, .03, 9.55)
const PADS := [Vector3(-4.2, .04, -23.3), Vector3(4.2, .04, -23.3)]
const SUM_LEVER := Vector3(0, 0, -23.55)
const CHEST := Vector3(0, 0, -67.55)
const SECRET := Vector3(12.42, 0, -7.2)
const BOSS_AT := Vector3(0, .02, -62.0)
const COILS := [Vector3(-6.4, .02, -56.1), Vector3(6.4, .02, -56.1)]
const GATES := [0.5, -32.6, -50.8]
const REACH := 1.75

static func origin(slot: int) -> Vector3:
	return Vector3(BASE_X + slot * CELL_STEP, 0, 0)

static func slot_at(at: Vector3) -> int:
	var slot := roundi((at.x - BASE_X) / CELL_STEP)
	if slot not in range(MAX_CELLS) or absf(at.x - origin(slot).x) > 19.0 or at.z > 16.0 or at.z < -77.0:
		return -1
	return slot

static func portal(at: Vector3) -> int:
	for index in [GALLERY, CISTERN, TRIAL]:
		if at.distance_squared_to(entry(index)) <= REACH * REACH:
			return index
	return -1

static func entry(kind: int) -> Vector3:
	match kind:
		CISTERN: return CISTERN_PORTAL
		TRIAL: return VALE_PORTAL
		_: return GALLERY_PORTAL

static func close(to: Vector3, point: Vector3) -> bool:
	return to.distance_squared_to(point) <= REACH * REACH
