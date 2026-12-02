extends RefCounted

const Item = preload("res://items/item_definition.gd")
const Catalog = preload("res://items/item_catalog.gd")
const DEFAULT_CATALOG = preload("res://items/catalog.tres")
const HERB: int = 0
const MAP: int = 1
const CHARM: int = 2
const LEGACY_IDS: Array[String] = ["mist_leaf", "valley_chart", "tide_charm"]
const CARTOGRAPHY = preload("res://quests/catalog/valley_cartography.tres")
const CISTERN_MISSION = preload("res://quests/catalog/tide_cistern.tres")

var catalog: Catalog
var _stacks: Dictionary[String, int] = {}
var _equipped: Dictionary[String, String] = {}
var collected: int = 0
var map_stage: int = 0
var cleared: bool = false
var charm: bool:
	get:
		return equipped_item("amulet") == LEGACY_IDS[CHARM]

func _init(item_catalog: Catalog = DEFAULT_CATALOG) -> void:
	catalog = item_catalog

static func stable_id(id: Variant) -> String:
	if id is int and id >= 0 and id < LEGACY_IDS.size():
		return LEGACY_IDS[id]
	return String(id) if id is String or id is StringName else ""

func item_definition(id: Variant) -> Item:
	return catalog.find(stable_id(id))

func count(id: Variant) -> int:
	return _stacks.get(stable_id(id), 0)

func give(id: Variant, amount: int = 1) -> bool:
	var item := item_definition(id)
	if item == null or amount <= 0 or amount > item.stack_limit - count(item.id):
		return false
	_stacks[item.id] = count(item.id) + amount
	return true

func take(id: Variant, amount: int = 1) -> bool:
	var key := stable_id(id)
	var available := count(key)
	if amount <= 0 or amount > available:
		return false
	var remaining := available - amount
	if remaining == 0:
		_stacks.erase(key)
		var definition := item_definition(key)
		if definition != null and equipped_item(definition.equipment_slot) == key:
			_equipped.erase(definition.equipment_slot)
	else:
		_stacks[key] = remaining
	return true

func equip(id: Variant) -> bool:
	var item := item_definition(id)
	if item == null or item.equipment_slot.is_empty() or count(item.id) == 0:
		return false
	_equipped[item.equipment_slot] = item.id
	return true

func unequip(slot: String) -> void:
	_equipped.erase(slot)

func equipped_item(slot: String) -> String:
	return _equipped.get(slot, "")

func equipment_attribute(attribute: String) -> int:
	var total := 0
	for id: String in _equipped.values():
		total += item_definition(id).attributes.get(attribute, 0)
	return total

func forage(point: int) -> bool:
	if point < 0 or point >= 4:
		return false
	var flag := 1 << point
	if (collected & flag) != 0 or not give(HERB):
		return false
	collected |= flag
	return true

func encode() -> Dictionary:
	return {"items": Vector3i(count(HERB), count(MAP), count(CHARM)),
		"stacks": _stacks.duplicate(), "equipment": _equipped.duplicate(),
		"foraged": collected, "cartography": map_stage, "cistern": cleared, "equipped_charm": charm}

func restore(state: Dictionary) -> void:
	_stacks.clear()
	_equipped.clear()
	var stage: Variant = state.get("cartography", 0)
	map_stage = clampi(stage, 0, 5) if stage is int else 0
	cleared = state.get("cistern", false) == true and map_stage == 5
	var gathered: Variant = state.get("foraged", 0)
	collected = gathered & 15 if gathered is int else 0
	var amounts: Variant = state.get("items", Vector3i.ZERO)
	var stacks: Variant = state.get("stacks")
	if stacks is Dictionary:
		for id: Variant in stacks:
			if id is String and id not in [LEGACY_IDS[MAP], LEGACY_IDS[CHARM]]:
				_restore_stack(id, stacks[id])
	elif amounts is Vector3i:
		_restore_stack(LEGACY_IDS[HERB], amounts.x)
	if map_stage == 5:
		give(MAP)
	if cleared:
		give(CHARM)
	var equipment: Variant = state.get("equipment")
	if equipment is Dictionary:
		for slot: Variant in equipment:
			var item := item_definition(equipment[slot])
			if item != null and slot == item.equipment_slot:
				equip(item.id)
	elif cleared and state.get("equipped_charm", false) == true:
		equip(CHARM)

func _restore_stack(id: String, amount: Variant) -> void:
	var item := item_definition(id)
	if item != null and amount is int and amount > 0:
		_stacks[id] = mini(amount, item.stack_limit)
