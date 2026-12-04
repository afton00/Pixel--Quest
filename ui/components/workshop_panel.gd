extends PanelContainer

signal command(action: int, index: int)
signal close_requested

const Look = preload("res://ui/components/hud_theme.gd")
const Work = preload("res://world/professions/catalog.gd")
const Weapons = preload("res://characters/equipment/weapon_families.gd")
var _list: OptionButton
var _craft: Button
var _equip: Button
var _refine: Button
var _description: Label
var _tab := 0
var _actor: CharacterBody3D
var _region_id := ""

func _ready() -> void:
	theme = Look.theme()
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	offset_left = -238
	offset_right = 238
	offset_top = -144
	offset_bottom = 144
	add_theme_stylebox_override("panel", Look.pixel_frame(18))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	box.add_child(Look.title("Casa dos Ofícios", 25, Look.IVORY))
	var tabs := HBoxContainer.new()
	box.add_child(tabs)
	for index in 3:
		var button := Look.button(["Ofícios", "Armas", "Armadura"][index])
		button.pressed.connect(_switch.bind(index))
		tabs.add_child(button)
	_list = OptionButton.new()
	box.add_child(_list)
	_list.item_selected.connect(func(_index: int) -> void: refresh())
	_description = Look.copy("", 15, Look.MINT)
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_description)
	var actions := HBoxContainer.new()
	box.add_child(actions)
	_craft = Look.button("Produzir", true)
	_craft.pressed.connect(func() -> void:
		command.emit(Work.BEGIN if _tab == 0 else Work.FORGE, _list.selected)
		close_requested.emit())
	actions.add_child(_craft)
	_equip = Look.button("Equipar")
	_equip.pressed.connect(func() -> void: command.emit(Work.EQUIP, _list.selected))
	actions.add_child(_equip)
	_refine = Look.button("Aperfeiçoar")
	_refine.pressed.connect(func() -> void:
		command.emit(Work.REFINE_ARMOR if _tab == 2 else Work.REFINE_WEAPON, _list.selected)
		close_requested.emit())
	actions.add_child(_refine)
	var close := Look.button("Fechar · Esc")
	close.pressed.connect(close_requested.emit)
	actions.add_child(close)
	_switch(0)

func present(actor: CharacterBody3D, region_id: String = "") -> void:
	_actor = actor
	_region_id = region_id
	refresh()

func _switch(index: int) -> void:
	_tab = index
	_list.clear()
	if index == 0:
		for job: Array in Work.JOBS:
			_list.add_item(job[1])
	elif index == 1:
		for profile: Array in Weapons.ROWS.values():
			_list.add_item(profile[0])
	else:
		_list.add_item("Couraça de Calcita")
	_list.select(0)
	refresh()

func refresh() -> void:
	if not is_instance_valid(_actor) or _list.selected < 0:
		return
	var materials := PackedStringArray()
	var index := _list.selected
	_equip.visible = _tab == 1
	_craft.visible = _tab != 2
	_refine.visible = _tab != 0
	if _tab == 0:
		var job: Array = Work.JOBS[index]
		for id: String in job[3]:
			materials.append("%s %d/%d" % [_actor.bag.item_definition(id).title, _actor.bag.count(id), job[3][id]])
		_description.text = "%s · %s\nProduções concluídas: %d" % [
			_actor.bag.item_definition(job[4]).title, "Coleta livre" if materials.is_empty() else " · ".join(materials),
			int(_actor.exploration.get("work_" + String(job[0]), 0))]
		if Work.specialty_index(_region_id) == index:
			_description.text += "\nEspecialidade do local · rendimento dobrado"
			var regional: String = Work.REGIONAL_MATERIALS.get(_region_id, "")
			if not regional.is_empty():
				_description.text += " + " + _actor.bag.item_definition(regional).title
		_craft.disabled = false
	elif _tab == 1:
		var family: String = Weapons.ROWS.keys()[index]
		var profile: Array = Weapons.ROWS[family]
		var held: String = _actor.bag.equipped_item("weapon")
		var carried: bool = _actor.bag.count(Weapons.item(family)) > 0
		var recipe := Weapons.materials_for(family)
		for id: String in recipe:
			materials.append("%s %d/%d" % [_actor.bag.item_definition(id).title, _actor.bag.count(id), recipe[id]])
		_description.text = "Alcance %.2f m · Cadência %.2f s\n%s" % [profile[3], profile[4], " · ".join(materials)]
		if _actor.exploration.has("recipe_" + Weapons.item(family)):
			_description.text += "\nReceita registrada"
		_craft.disabled = carried
		_equip.disabled = not carried
		_equip.text = "Desequipar" if held == Weapons.item(family) else "Equipar"
		_describe_refinement(Weapons.item(family), false)
	else:
		_description.text = "Couraça de Calcita · proteção em expedições"
		_describe_refinement(Work.ARMOR, true)

func _describe_refinement(item_id: String, armor: bool) -> void:
	var bag = _actor.bag
	var refined: bool = _actor.exploration.has(Work.refinement_key(item_id))
	var available := PackedStringArray()
	var alternatives := PackedStringArray()
	for id: String in Work.refinement_materials(armor):
		var title: String = bag.item_definition(id).title
		alternatives.append(title)
		if bag.count(id) > 0:
			available.append(title)
	_refine.disabled = refined or bag.count(item_id) == 0 or bag.count("work_ingot") < 2 or available.is_empty()
	var bonus := "+%d proteção em expedições" % Work.ARMOR_GUARD if armor else "+%d dano básico" % Work.WEAPON_DAMAGE
	if refined:
		_description.text += "\nAperfeiçoado · " + bonus
	else:
		_description.text += "\nAperfeiçoamento · %s · 2 lingotes e 1 insumo regional" % bonus
		_description.text += "\n" + ("Insumo selecionado · " + available[0] if not available.is_empty() else "Aceita " + " / ".join(alternatives))
