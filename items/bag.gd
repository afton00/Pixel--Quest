extends RefCounted

const HERB: int = 0
const MAP: int = 1
const CHARM: int = 2
const LABELS: Array[String] = ["Folha de Bruma", "Carta do Vale", "Amuleto das Marés"]
const DESCRIPTIONS: Array[String] = ["Recupera 20 PV ao usar.", "Marca a entrada da Cisterna no mapa.", "Aumenta o dano dentro da Cisterna enquanto equipado."]
const LIMITS: Array[int] = [8, 1, 1]
const MAP_XP: int = 25
const BOSS_XP: int = 80

var quantity := Vector3i.ZERO
var collected: int = 0
var map_stage: int = 0
var cleared: bool = false
var charm: bool = false

func count(id: int) -> int:
	return quantity[id] if id >= 0 and id < LIMITS.size() else 0

func give(id: int) -> bool:
	if id < 0 or id >= LIMITS.size() or quantity[id] >= LIMITS[id]:
		return false
	quantity[id] += 1
	return true

func forage(point: int) -> bool:
	var flag := 1 << point
	if (collected & flag) != 0 or not give(HERB):
		return false
	collected |= flag
	return true

func encode() -> Dictionary:
	return {"items": quantity, "foraged": collected, "cartography": map_stage, "cistern": cleared, "equipped_charm": charm}

func restore(state: Dictionary) -> void:
	var amounts: Variant = state.get("items", Vector3i.ZERO)
	if amounts is Vector3i:
		quantity = Vector3i(clampi(amounts.x, 0, LIMITS[HERB]), 0, 0)
	var stage: Variant = state.get("cartography", 0)
	map_stage = clampi(stage, 0, 5) if stage is int else 0
	cleared = state.get("cistern", false) == true and map_stage == 5
	var gathered: Variant = state.get("foraged", 0)
	collected = gathered & 15 if gathered is int else 0
	quantity[MAP] = int(map_stage == 5)
	quantity[CHARM] = int(cleared)
	charm = cleared and state.get("equipped_charm", false) == true

func xp() -> int:
	return (MAP_XP if map_stage == 5 else 0) + (BOSS_XP if cleared else 0)
