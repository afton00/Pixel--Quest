extends "res://persistence/character_repository.gd"

const Profiles = preload("res://characters/profiles.gd")
const Document = preload("res://persistence/progress_document.gd")

const LOCAL_DIRECTORY := "user://progresso_local"

var directory: String

func _init(path: String) -> void:
	directory = path

func load_progress(slot: String) -> Dictionary:
	return inspect(slot).get("progress", {})

func inspect(slot: String) -> Dictionary:
	if not Profiles.valid_credential(slot):
		return {"error": ERR_INVALID_PARAMETER}
	var path := path_for(slot)
	if not FileAccess.file_exists(path):
		return {"error": ERR_FILE_NOT_FOUND}
	var config := ConfigFile.new()
	var loaded := config.load(path)
	if loaded != OK:
		return {"error": loaded}
	if not supported(config):
		return {"error": ERR_FILE_UNRECOGNIZED}
	var stored := validate(config.get_value("personagem", "progresso", {}))
	if stored.is_empty():
		return {"error": ERR_FILE_CORRUPT}
	return {"error": OK, "progress": stored}

func validate(raw: Variant) -> Dictionary:
	return Document.validate(raw)

func save_progress(slot: String, data: Dictionary) -> Error:
	if not Profiles.valid_credential(slot) or validate(data).is_empty():
		return ERR_INVALID_DATA
	var destination := path_for(slot)
	var existing: Error = inspect(slot).error
	if existing != OK and existing != ERR_FILE_NOT_FOUND:
		return existing
	var folder := ProjectSettings.globalize_path(directory)
	var result := DirAccess.make_dir_recursive_absolute(folder)
	if result != OK:
		return result
	var config := ConfigFile.new()
	config.set_value("personagem", "versao", Document.VERSION)
	config.set_value("personagem", "progresso", data)
	var temporary := destination + "." + Crypto.new().generate_random_bytes(8).hex_encode() + ".tmp"
	var staging := FileAccess.open(temporary, FileAccess.WRITE)
	if staging == null:
		return FileAccess.get_open_error()
	staging.close()
	if OS.get_name() in ["Linux", "macOS", "FreeBSD", "NetBSD", "OpenBSD", "BSD"]:
		result = FileAccess.set_unix_permissions(temporary, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
	if result == OK:
		result = config.save(temporary)
	if result == OK:
		result = DirAccess.rename_absolute(temporary, destination)
	if result != OK and FileAccess.file_exists(temporary):
		DirAccess.remove_absolute(temporary)
	return result

static func supported(config: ConfigFile) -> bool:
	var version: Variant = config.get_value("personagem", "versao", 1)
	return version is int and version in [1, Document.VERSION]

func path_for(slot: String) -> String:
	return directory.path_join(slot + ".cfg")
