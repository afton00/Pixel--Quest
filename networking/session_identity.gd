extends RefCounted

const Profiles = preload("res://characters/profiles.gd")

var registered: Dictionary[int, bool] = {}
var slots: Dictionary[int, String] = {}
var _active_slots: Dictionary[String, int] = {}
var _admissions: Dictionary[int, int] = {}
var _next_token: int = 0

func begin_admission(id: int, limit: int) -> int:
	if id <= 1 or _admissions.has(id) or registered.has(id) or _admissions.size() + registered.size() >= limit:
		return 0
	_next_token += 1
	_admissions[id] = _next_token
	return _next_token

func is_pending(id: int, token: int = 0) -> bool:
	var pending: int = _admissions.get(id, 0)
	return pending > 0 and (token == 0 or pending == token)

func is_rejected(id: int, token: int) -> bool:
	return _admissions.get(id, 0) == -token

func admission_token(id: int) -> int:
	return _admissions.get(id, 0)

func complete_admission(id: int, alias: String, kit: int, credential: String, requires_key: bool) -> String:
	if not is_pending(id):
		return "A conexão já foi processada."
	var rejection := register(id, alias, kit, credential, requires_key)
	if rejection.is_empty():
		_admissions.erase(id)
	else:
		_admissions[id] = -_admissions[id]
	return rejection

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
	_admissions.erase(id)
	if slots.has(id):
		_active_slots.erase(slots[id])
		slots.erase(id)
	registered.erase(id)
