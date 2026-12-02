extends "res://persistence/character_repository.gd"

const Profiles = preload("res://characters/profiles.gd")
const Document = preload("res://persistence/progress_document.gd")

const LOCAL_DIRECTORY := "user://progresso_local"

var directory: String

func _init(path: String) -> void:
	directory = path

func load_progress(slot: String) -> Dictionary:
	if not Profiles.valid_credential(slot):
		return {}
	var config := ConfigFile.new()
	if config.load(path_for(slot)) != OK or not supported(config):
		return {}
	return validate(config.get_value("personagem", "progresso", {}))

func validate(raw: Variant) -> Dictionary:
	return Document.validate(raw)

func save_progress(slot: String, data: Dictionary) -> Error:
	if not Profiles.valid_credential(slot) or validate(data).is_empty():
		return ERR_INVALID_DATA
	var destination := path_for(slot)
	if FileAccess.file_exists(destination):
		var existing := ConfigFile.new()
		var loaded := existing.load(destination)
		if loaded != OK:
			return loaded
		if not supported(existing):
			return ERR_FILE_UNRECOGNIZED
	var folder := ProjectSettings.globalize_path(directory)
	var result := DirAccess.make_dir_recursive_absolute(folder)
	if result != OK:
		return result
	var config := ConfigFile.new()
	config.set_value("personagem", "versao", Document.VERSION)
	config.set_value("personagem", "progresso", data)
	var temporary := destination + "." + Crypto.new().generate_random_bytes(8).hex_encode() + ".tmp"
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
