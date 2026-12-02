extends RefCounted

const MAX_SLOTS: int = 6
const FALLBACK: String = "Explorador"
const DEFAULT_PATH: String = "user://personagens_nexoria.cfg"
static var pattern: RegEx
var entries: Array[Dictionary] = []
var file_path: String = DEFAULT_PATH

static func valid_name(text: String) -> bool:
	if text.length() < 2 or text.length() > 18 or text != text.strip_edges():
		return false
	if pattern == null:
		pattern = RegEx.new()
		pattern.compile("^[\\p{L}\\p{N}][\\p{L}\\p{N} _-]{1,17}$")
	return pattern.search(text) != null

static func valid_kit(kit: int) -> bool:
	return kit == 0 or kit == 1

func load_profiles(path: String = DEFAULT_PATH) -> void:
	file_path = path
	entries.clear()
	var save := ConfigFile.new()
	if save.load(path) != OK:
		return
	for index in range(MAX_SLOTS):
		var alias: Variant = save.get_value("personagens", "nome%d" % index, "")
		var kit: Variant = save.get_value("personagens", "kit%d" % index, 0)
		if alias is String and kit is int and valid_name(alias) and valid_kit(kit):
			entries.append({"alias": alias, "kit": kit})

func create(alias: String, kit: int) -> bool:
	if entries.size() >= MAX_SLOTS or not valid_name(alias) or not valid_kit(kit):
		return false
	for profile in entries:
		if String(profile.alias).nocasecmp_to(alias) == 0:
			return false
	entries.append({"alias": alias, "kit": kit})
	var save := ConfigFile.new()
	for index in range(entries.size()):
		save.set_value("personagens", "nome%d" % index, entries[index].alias)
		save.set_value("personagens", "kit%d" % index, entries[index].kit)
	if save.save(file_path) != OK:
		entries.pop_back()
		return false
	return true
