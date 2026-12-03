extends RefCounted

const HELLO := 192
const FIRST_STYLE := 200
const SLOT_COUNT := 11
const VARIANTS := 3
const END_STYLE := FIRST_STYLE + SLOT_COUNT * VARIANTS
const GESTURE := 240
const CRAFT := 241
const INSPECT := 242

const WORKBENCH := Vector3(-5.65, 0.0, 2.48)
const DYE := "mist_dye"
const CLASS_MODELS := ["guardian", "explorer", "arcanist"]

static func defaults() -> PackedInt32Array:
	var choices := PackedInt32Array()
	choices.resize(SLOT_COUNT)
	return choices

static func valid(raw: Variant) -> bool:
	if raw is not PackedInt32Array:
		return false
	if raw.is_empty():
		return true
	if raw.size() != SLOT_COUNT:
		return false
	for value: int in raw:
		if value < 0 or value >= VARIANTS:
			return false
	return true

static func code(slot: int, value: int) -> int:
	if slot < 0 or slot >= SLOT_COUNT or value < 0 or value >= VARIANTS:
		return -1
	return FIRST_STYLE + slot * VARIANTS + value

static func from_json(raw: Array) -> Variant:
	if raw.size() not in [0, SLOT_COUNT]:
		return null
	var choices := PackedInt32Array()
	for value: Variant in raw:
		if value is not int or value < 0 or value >= VARIANTS:
			return null
		choices.append(value)
	return choices
