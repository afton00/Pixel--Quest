extends RefCounted

const Profiles = preload("res://characters/profiles.gd")
const Quest = preload("res://quests/valley_quest.gd")
const VERSION := 2

static func validate(raw: Variant) -> Dictionary:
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

# Portable PostgreSQL payload. ConfigFile remains the live store.
static func encode(data: Dictionary) -> Dictionary:
	if validate(data).is_empty():
		return {}
	var state := data.duplicate(true)
	var flow: Vector2i = state.flow
	state.flow = [flow.x, flow.y]
	var expansion: Variant = state.get("expansion")
	if expansion is Dictionary and expansion.get("items") is Vector3i:
		var items: Vector3i = expansion.items
		expansion.items = [items.x, items.y, items.z]
	var progression: Variant = state.get("progression")
	if progression is Dictionary and progression.get("talents") is PackedStringArray:
		progression.talents = Array(progression.talents)
	return {"schema": VERSION, "progress": state}

static func decode(raw: Variant) -> Dictionary:
	if raw is not Dictionary or raw.get("schema") != VERSION or raw.get("progress") is not Dictionary:
		return {}
	var state: Dictionary = _integers(raw.progress)
	if not _integer_fields(state.get("flow"), 2):
		return {}
	state.flow = Vector2i(state.flow[0], state.flow[1])
	var expansion: Variant = state.get("expansion")
	if expansion is Dictionary and _integer_fields(expansion.get("items"), 3):
		expansion.items = Vector3i(expansion.items[0], expansion.items[1], expansion.items[2])
	var progression: Variant = state.get("progression")
	if progression is Dictionary and progression.get("talents") is Array:
		var talents := PackedStringArray()
		for talent: Variant in progression.talents:
			if talent is not String:
				return {}
			talents.append(talent)
		progression.talents = talents
	return validate(state)

static func _integer_fields(raw: Variant, count: int) -> bool:
	if raw is not Array or raw.size() != count:
		return false
	for entry: Variant in raw:
		if entry is not int or entry < -2147483648 or entry > 2147483647:
			return false
	return true

static func _integers(raw: Variant) -> Variant:
	if raw is float and is_finite(raw) and raw == floor(raw) and absf(raw) <= 9007199254740991.0:
		return int(raw)
	if raw is Dictionary:
		var copy: Dictionary = {}
		for key: Variant in raw:
			copy[key] = _integers(raw[key])
		return copy
	if raw is Array:
		var copy: Array = []
		for value: Variant in raw:
			copy.append(_integers(value))
		return copy
	return raw
