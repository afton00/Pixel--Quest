extends RefCounted

const Profiles = preload("res://characters/profiles.gd")
const Quest = preload("res://quests/valley_quest.gd")
const Appearance = preload("res://characters/appearance.gd")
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
	var xp: Variant = raw.get("experience", 0)
	if xp is not int or xp < 0 or not _valid_id_map(raw.get("missions", {}), false) or not _valid_id_map(raw.get("exploration", {}), false):
		return {}
	if not _valid_expansion(raw.get("expansion", {})) or not _valid_progression(raw.get("progression", {})) or not _valid_learning(raw.get("learning", {})):
		return {}
	if not _valid_id_map(raw.get("campaign_choices", {}), true):
		return {}
	if not Appearance.valid(raw.get("appearance", PackedInt32Array())):
		return {}
	return raw

static func _valid_id_map(raw: Variant, string_values: bool) -> bool:
	if raw is not Dictionary:
		return false
	for id: Variant in raw:
		if id is not String or id.is_empty():
			return false
		var value: Variant = raw[id]
		if string_values:
			if value is not String or value.is_empty():
				return false
		elif value is not int or value < 0:
			return false
	return true

static func _valid_expansion(raw: Variant) -> bool:
	if raw is not Dictionary:
		return false
	var amounts: Variant = raw.get("items", Vector3i.ZERO)
	var gathered: Variant = raw.get("foraged", 0)
	var map_stage: Variant = raw.get("cartography", 0)
	if amounts is not Vector3i or amounts.x < 0 or amounts.y < 0 or amounts.z < 0:
		return false
	if gathered is not int or gathered < 0 or map_stage is not int or map_stage < 0 or map_stage > 5:
		return false
	return raw.get("cistern", false) is bool and raw.get("equipped_charm", false) is bool \
		and _valid_id_map(raw.get("stacks", {}), false) and _valid_id_map(raw.get("equipment", {}), true)

static func _valid_progression(raw: Variant) -> bool:
	return raw is Dictionary and raw.get("class", "") is String and raw.get("specialization", "") is String \
		and raw.get("talents", PackedStringArray()) is PackedStringArray

static func _valid_learning(raw: Variant) -> bool:
	if raw is not Dictionary:
		return false
	for id: Variant in raw:
		var record: Variant = raw[id]
		if id is not String or id.is_empty() or record is not Dictionary:
			return false
		var count: Variant = record.get("attempt_count")
		var recent: Variant = record.get("recent")
		var evidence: Variant = record.get("evidence")
		if count is not int or count < 0 or recent is not Array or recent.size() > count or evidence is not Array or record.get("feedback") is not String:
			return false
		if record.has("success_count") or record.has("failure_count"):
			var wins: Variant = record.get("success_count")
			var errors: Variant = record.get("failure_count")
			if wins is not int or errors is not int or wins < 0 or errors < 0 or wins + errors > count:
				return false
		for entry: Variant in recent:
			if entry is not Dictionary or entry.get("task") is not String or entry.get("passed") is not bool 				or entry.get("feedback") is not String or entry.get("practice", false) is not bool:
				return false
		for task: Variant in evidence:
			if task is not String:
				return false
	return true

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
	if state.has("appearance"):
		state.appearance = Array(state.appearance)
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
	if state.get("appearance") is Array:
		state.appearance = Appearance.from_json(state.appearance)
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
