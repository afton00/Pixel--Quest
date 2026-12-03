extends RefCounted

const Art = preload("res://ui/components/hud_theme.gd")
static var _portraits: Dictionary[int, Texture2D] = {}

static func find(person: Dictionary) -> Texture2D:
	var code: int = person.code
	if not _portraits.has(code):
		var path := "res://assets/npcs/%02d.png" % code
		_portraits[code] = load(path) if ResourceLoader.exists(path, "Texture2D") else Art.portrait("explorer")
	return _portraits[code]


static func ranger() -> Texture2D:
	return load("res://assets/npcs/patrulheira.png") if ResourceLoader.exists("res://assets/npcs/patrulheira.png") else Art.portrait("explorer")
