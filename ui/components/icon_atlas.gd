extends RefCounted

const Classes = preload("res://characters/progression/catalog.tres")
const ATLAS = preload("res://assets/ui/chronicle/combat_atlas.png")
const ROWS := [
	["guardian_corte", "guardian_impacto", "guardian_investida", "guardian_contra_ataque", "guardian_sismico", "guardian_fortaleza"],
	["explorer_disparo", "explorer_perfurante", "explorer_chuva", "explorer_armadilha", "explorer_salto", "explorer_elemental"],
	["arcanist_projetil", "arcanist_explosao", "arcanist_muralha", "arcanist_corrente", "arcanist_barreira", "arcanist_tempestade"],
	["cedar_trail_saddle", "mist_dye", "canopy_amber", "sentinel", "cistern_guard", "warden"],
]
const MECHANICS := {
	"melee": "guardian_corte", "thrust": "guardian_investida", "pierce": "explorer_perfurante",
	"projectile": "explorer_disparo", "bolt": "arcanist_projetil", "wall": "arcanist_muralha",
	"stasis": "arcanist_muralha", "haste": "explorer_salto", "flurry": "guardian_corte",
	"dash_hit": "guardian_investida", "evade": "explorer_salto", "turret": "guardian_fortaleza",
	"trap": "explorer_armadilha", "barrier": "arcanist_barreira", "heal": "guardian_fortaleza",
	"counter": "guardian_contra_ataque", "quake": "guardian_sismico", "fortress": "guardian_fortaleza",
	"chain": "arcanist_corrente", "burst": "arcanist_explosao", "storm": "arcanist_tempestade",
}
static var _tiles: Dictionary[String, AtlasTexture] = {}

static func icon(id: String, fallback: Texture2D = null) -> Texture2D:
	if _tiles.is_empty():
		for row in ROWS.size():
			for column in ROWS[row].size():
				var tile := AtlasTexture.new()
				tile.atlas = ATLAS
				tile.region = Rect2(column * 64, row * 64, 64, 64)
				tile.filter_clip = true
				_tiles[ROWS[row][column]] = tile
		for definition in Classes.definitions:
			for ability in definition.active_abilities:
				if not _tiles.has(ability.id) and MECHANICS.has(ability.mechanic):
					_tiles[ability.id] = _tiles[MECHANICS[ability.mechanic]]
	return _tiles.get(id, fallback)
