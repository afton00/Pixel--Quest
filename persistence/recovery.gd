extends RefCounted

const Profiles = preload("res://characters/profiles.gd")
const MAX_FILE_SIZE: int = 96 * 1024

static func export_profile(path: String, profile: Dictionary, progress: Dictionary) -> String:
	var key := Crypto.new().generate_random_bytes(32)
	if key.size() != 32:
		return ""
	var archive := ConfigFile.new()
	archive.set_value("nexoria", "version", 1)
	archive.set_value("nexoria", "profile", profile)
	archive.set_value("nexoria", "solo", progress)
	var temporary := path + ".tmp"
	if archive.save_encrypted(temporary, key) != OK or DirAccess.rename_absolute(temporary, path) != OK:
		return ""
	var hex := key.hex_encode().to_upper()
	var pairs := PackedStringArray()
	for index in range(0, hex.length(), 8):
		pairs.append(hex.substr(index, 8))
	return "-".join(pairs)

static func open_profile(path: String, text: String) -> Dictionary:
	var code := text.strip_edges().replace("-", "").to_lower()
	if not Profiles.valid_credential(code):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > MAX_FILE_SIZE:
		return {}
	file.close()
	var archive := ConfigFile.new()
	if archive.load_encrypted(path, code.hex_decode()) != OK or archive.get_value("nexoria", "version", 0) != 1:
		return {}
	var profile: Variant = archive.get_value("nexoria", "profile", {})
	var progress: Variant = archive.get_value("nexoria", "solo", {})
	if profile is not Dictionary or progress is not Dictionary or not valid_profile(profile):
		return {}
	return {"profile": profile, "solo": progress}

static func valid_profile(profile: Dictionary) -> bool:
	return profile.get("alias") is String and Profiles.valid_name(profile.alias) \
		and profile.get("kit") is int and Profiles.valid_kit(profile.kit) \
		and profile.get("credential") is String and Profiles.valid_credential(profile.credential) \
		and Profiles.valid_origin(profile.get("class_id", ""), profile.get("appearance", PackedInt32Array()))
