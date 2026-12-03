extends RefCounted

const ATLAS = preload("res://assets/ui/chronicle/combat_atlas.png")
const ROWS := [
	["guardian_corte", "guardian_impacto", "guardian_investida", "guardian_contra_ataque", "guardian_sismico", "guardian_fortaleza"],
	["explorer_disparo", "explorer_perfurante", "explorer_chuva", "explorer_armadilha", "explorer_salto", "explorer_elemental"],
	["arcanist_projetil", "arcanist_explosao", "arcanist_muralha", "arcanist_corrente", "arcanist_barreira", "arcanist_tempestade"],
	["cedar_trail_saddle", "mist_dye", "canopy_amber", "sentinel", "cistern_guard", "warden"],
]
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
	return _tiles.get(id, fallback)
