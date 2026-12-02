extends RefCounted

const Profiles = preload("res://characters/profiles.gd")
const Quest = preload("res://quests/valley_quest.gd")

const LOCAL_DIRECTORY := "user://progresso_local"

var directory: String

func _init(path: String) -> void:
	directory = path

func load_progress(slot: String) -> Dictionary:
	var config := ConfigFile.new()
	if config.load(path_for(slot)) != OK:
		return {}
	return validate(config.get_value("personagem", "progresso", {}))

func validate(raw: Variant) -> Dictionary:
	if raw is not Dictionary:
		return {}
	var kit: Variant = raw.get("kit")
	var stage: Variant = raw.get("quest")
	var step: Variant = raw.get("irrigation_stage")
	var flow: Variant = raw.get("flow")
	var repaired: Variant = raw.get("repaired")
	var talent: Variant = raw.get("talent")
	var bells: Variant = raw.get("bells")
	if kit is not int or not Profiles.valid_kit(kit) or stage is not int or not (stage in [0, 1, 2, 3]):
		return {}
	if step is not int or not (step in [0, 1]) or flow is not Vector2i or repaired is not bool:
		return {}
	if talent is not bool or bells is not bool or flow.x < 0 or flow.y < 0 or flow.x + flow.y > (12 if step == 0 else 18):
		return {}
	if repaired and (step != 1 or flow != Vector2i(6, 12)):
		return {}
	if (stage >= Quest.RETURN and not repaired) or (talent and stage != Quest.DONE):
		return {}
	return raw

func save_progress(slot: String, data: Dictionary) -> Error:
	var folder := ProjectSettings.globalize_path(directory)
	var result := DirAccess.make_dir_recursive_absolute(folder)
	if result != OK:
		return result
	var config := ConfigFile.new()
	config.set_value("personagem", "progresso", data)
	var destination := path_for(slot)
	var temporary := destination + ".tmp"
	result = config.save(temporary)
	if result != OK:
		return result
	return DirAccess.rename_absolute(temporary, destination)

func path_for(slot: String) -> String:
	return directory.path_join(slot + ".cfg")
