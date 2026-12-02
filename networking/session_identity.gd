extends RefCounted

const Profiles = preload("res://characters/profiles.gd")

var registered: Dictionary[int, bool] = {}
var slots: Dictionary[int, String] = {}
var _active_slots: Dictionary[String, int] = {}

static func scoped_credential(credential: String, scope: String) -> String:
	if not Profiles.valid_credential(credential):
		return ""
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, credential.hex_decode(),
		("nexoria-sessao:" + scope).to_utf8_buffer()).hex_encode()

func register(id: int, alias: String, kit: int, credential: String, requires_key: bool) -> String:
	var slot := slot_key(credential)
	if not Profiles.valid_name(alias) or not Profiles.valid_kit(kit) or ((requires_key or not credential.is_empty()) and slot.is_empty()):
		return "O perfil não pôde ser validado."
	if _active_slots.has(slot) or registered.has(id):
		return "Este personagem já está conectado."
	registered[id] = true
	if not slot.is_empty():
		slots[id] = slot
		_active_slots[slot] = id
	return ""

static func slot_key(credential: String) -> String:
	return credential.sha256_text() if Profiles.valid_credential(credential) else ""

func release(id: int) -> void:
	if slots.has(id):
		_active_slots.erase(slots[id])
		slots.erase(id)
	registered.erase(id)
