extends RefCounted

const Appearance = preload("res://characters/appearance.gd")
const Classes = preload("res://characters/progression/catalog.tres")

const MAX_SLOTS: int = 6
const FALLBACK: String = "Explorador"
const DEFAULT_PATH: String = "user://personagens_nexoria.cfg"
static var pattern: RegEx
static var key_pattern: RegEx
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

static func new_credential() -> String:
	return Crypto.new().generate_random_bytes(32).hex_encode()

static func valid_credential(value: String) -> bool:
	if value.length() != 64:
		return false
	if key_pattern == null:
		key_pattern = RegEx.new()
		key_pattern.compile("^[0-9a-f]{64}$")
	return key_pattern.search(value) != null

func load_profiles(path: String = DEFAULT_PATH) -> Error:
	file_path = path
	entries.clear()
	var save := ConfigFile.new()
	if not FileAccess.file_exists(path):
		return OK
	var loaded := save.load(path)
	if loaded != OK:
		return loaded
	var migrated := false
	for index in range(MAX_SLOTS):
		var alias: Variant = save.get_value("personagens", "nome%d" % index, "")
		var kit: Variant = save.get_value("personagens", "kit%d" % index, 0)
		if alias is not String or kit is not int or not valid_name(alias) or not valid_kit(kit):
			continue
		var credential: Variant = save.get_value("personagens", "chave%d" % index, "")
		if credential == "":
			credential = new_credential()
			migrated = true
		if credential is String and valid_credential(credential):
			var profile := {"alias": alias, "kit": kit, "credential": credential}
			var class_id: Variant = save.get_value("personagens", "classe%d" % index, "")
			var look: Variant = save.get_value("personagens", "aparencia%d" % index, PackedInt32Array())
			if valid_origin(class_id, look) and class_id != "":
				profile["class_id"] = class_id
				profile["appearance"] = look
			entries.append(profile)
	if migrated:
		return persist()
	return OK

static func valid_origin(class_id: Variant, look: Variant) -> bool:
	return class_id is String and (class_id == "" or class_id in Classes.selectable_classes) and Appearance.valid(look)

func create(alias: String, kit: int, class_id: String = "", look: PackedInt32Array = PackedInt32Array()) -> bool:
	if not valid_name(alias) or not valid_kit(kit) or not valid_origin(class_id, look):
		return false
	if load_profiles(file_path) != OK or entries.size() >= MAX_SLOTS:
		return false
	for profile in entries:
		if String(profile.alias).nocasecmp_to(alias) == 0:
			return false
	var profile := {"alias": alias, "kit": kit, "credential": new_credential()}
	if not class_id.is_empty():
		profile["class_id"] = class_id
		profile["appearance"] = look.duplicate()
	entries.append(profile)
	if persist() != OK:
		entries.pop_back()
		return false
	return true

func persist() -> Error:
	var save := ConfigFile.new()
	for index in range(entries.size()):
		save.set_value("personagens", "nome%d" % index, entries[index].alias)
		save.set_value("personagens", "kit%d" % index, entries[index].kit)
		save.set_value("personagens", "chave%d" % index, entries[index].credential)
		if entries[index].has("class_id"):
			save.set_value("personagens", "classe%d" % index, entries[index].class_id)
			save.set_value("personagens", "aparencia%d" % index, entries[index].appearance)
	var temporary := file_path + ".tmp"
	var written := save.save(temporary)
	if written != OK:
		return written
	if OS.get_name() in ["Linux", "macOS", "FreeBSD", "NetBSD", "OpenBSD", "BSD"]:
		var restricted := FileAccess.set_unix_permissions(temporary, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
		if restricted != OK:
			DirAccess.remove_absolute(temporary)
			return restricted
	return DirAccess.rename_absolute(temporary, file_path)

func recover(profile: Dictionary) -> int:
	if load_profiles(file_path) != OK:
		return -1
	for index in range(entries.size()):
		if entries[index].credential == profile.credential:
			return index
		if String(entries[index].alias).nocasecmp_to(profile.alias) == 0:
			return -1
	if entries.size() >= MAX_SLOTS:
		return -1
	entries.append(profile)
	if persist() != OK:
		entries.pop_back()
		return -1
	return entries.size() - 1

func remove_profile(credential: String) -> bool:
	if not valid_credential(credential) or load_profiles(file_path) != OK:
		return false
	for index in entries.size():
		if entries[index].credential != credential:
			continue
		var removed := entries[index]
		entries.remove_at(index)
		if persist() == OK:
			return true
		entries.insert(index, removed)
		return false
	return false
