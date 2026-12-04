extends RefCounted

const BEGIN := 820
const EQUIP := 821
const FORGE := 822
const REFINE_WEAPON := 823
const REFINE_ARMOR := 824
const ARMOR := "ressonancia_couraca"
const WEAPON_DAMAGE := 2
const ARMOR_GUARD := 2
const REGIONAL_MATERIALS := {
	"primordial_forest": "work_ironbark",
	"vale_mill_basin": "work_alluvial_flax",
	"forest_deep_wood": "work_resinwood",
	"mountain_kingdom": "work_blue_ore",
	"ancestral_marsh": "work_black_scale",
	"giants_canyon": "work_veined_shard",
}
const WEAPON_MATERIALS := ["work_ironbark", "work_resinwood", "work_blue_ore", "work_veined_shard"]
const ARMOR_MATERIALS := ["work_alluvial_flax", "work_blue_ore", "work_black_scale"]
const STATION := Vector3(3.44, 0.0, 8.05)
const REACH := 2.15
const TIME := 1.60
# IDs and positional codes are append-only. Each row lists tool, consumed materials and output.
const JOBS := [
	["mining", "Mineração", "picareta", {}, "work_ore"],
	["farming", "Agricultura", "enxada", {}, "work_crop"],
	["fishing", "Pesca", "vara", {}, "work_fish"],
	["woodwork", "Carpintaria", "serrote", {"work_wood": 1}, "work_frame"],
	["smithing", "Ferraria", "martelo", {"work_ore": 1}, "work_ingot"],
	["manufacture", "Fabricação", "alicate", {"work_frame": 1, "work_ingot": 1}, "work_joint"],
	["alchemy", "Alquimia fictícia", "frasco", {"work_crop": 1}, "work_pigment"],
	["engineering", "Engenharia", "chave", {"work_joint": 1}, "work_gear"],
	["cooking", "Culinária", "colher", {"work_fish": 1, "work_crop": 1}, "work_meal"],
	["archaeology", "Arqueologia", "pincel", {}, "work_relic"],
	["cartography", "Cartografia", "prancheta", {"work_relic": 1}, "work_survey"],
	["research", "Pesquisa científica", "lupa", {"work_survey": 1, "work_pigment": 1}, "work_note"],
	["weaving", "Tecelagem", "lançadeira", {"work_crop": 1}, "work_cloth"],
	["lumber", "Coleta de madeira", "machadinha", {}, "work_wood"],
]
const DISPLAY := [
	["work_ore", "Minério de Bancada"], ["work_crop", "Colheita do Vale"], ["work_fish", "Peixe de Lagoa"],
	["work_wood", "Madeira de Poda"], ["work_frame", "Moldura de Madeira"], ["work_ingot", "Lingote da Vigília"],
	["work_joint", "Encaixe Articulado"], ["work_pigment", "Pigmento Fictício"], ["work_gear", "Engrenagem Calibrada"],
	["work_meal", "Caldeirada do Vale"], ["work_relic", "Fragmento Escovado"], ["work_survey", "Croqui das Camadas"],
	["work_note", "Registro de Observação"], ["work_cloth", "Tecido do Canal"],
]

static func nearby(at: Vector3) -> bool:
	return at.distance_squared_to(STATION) <= REACH * REACH

const SPECIALTIES := {
	"primordial_forest": [13, "Madeira da Floresta"], "vale_mill_basin": [1, "Agricultura da Várzea"],
	"forest_deep_wood": [13, "Madeira do Bosque"], "mountain_kingdom": [0, "Mineração das Montanhas"],
	"ancestral_marsh": [2, "Pesca do Pântano"], "giants_canyon": [9, "Arqueologia do Desfiladeiro"],
	"porto_estuario": [2, "Pesca do Estuário"], "cidade_inventores": [7, "Engenharia"],
	"vila_moinhos": [1, "Cultivo e moagem"], "galeria_cristalina": [0, "Mineração cristalina"],
	"duas_aguas": [9, "Escavação"], "bosque_elementos": [12, "Tecelagem"],
	"knowledge_academy": [11, "Pesquisa científica"],
}

static func station_for(region: Resource) -> Vector3:
	if region == null or region.id == "tide_cistern":
		return Vector3.INF
	if region.id == "awakening_valley":
		return STATION
	if region.city != null:
		return region.city.center + Vector3(-4.14, .03, -2.54)
	var point: Vector3 = region.spawn + Vector3(2.83, 0.0, 2.12)
	if region.landscape != null:
		return region.landscape.world_at(region.landscape.local_at(point), .03)
	return point

static func specialty(id: String) -> String:
	return SPECIALTIES.get(id, [-1, "Oficina comunitária"])[1]

static func specialty_index(id: String) -> int:
	return SPECIALTIES.get(id, [-1, ""])[0]


static func refinement_key(item_id: String) -> String:
	return "refine_" + item_id

static func refinement_materials(armor: bool) -> Array:
	return ARMOR_MATERIALS if armor else WEAPON_MATERIALS
