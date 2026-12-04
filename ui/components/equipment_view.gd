extends VBoxContainer

signal item_requested

const Work = preload("res://world/professions/catalog.gd")
const Stage = preload("res://ui/main_menu/stage.gd")
const Look = preload("res://ui/components/hud_theme.gd")
const Classes = preload("res://characters/progression/catalog.tres")
const Slots := ["Arma principal", "Mão secundária", "Armadura", "Amuleto"]
var preview: Stage
var gear: Array[Label] = []
var stats: Label
var charm: Button
var signature := []

func _ready() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 122
	row.add_child(left)
	preview = Stage.new()
	preview.custom_minimum_size = Vector2(230, 235)
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.panorama = false
	preview.view_scale = 2.9
	row.add_child(preview)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 122
	row.add_child(right)
	for index in Slots.size():
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Look.style(Look.INK, Look.LINE, 1.0, 8))
		var column := VBoxContainer.new()
		card.add_child(column)
		column.add_child(Look.copy(Slots[index], 13, Look.GOLD))
		var name_label := Look.copy("", 14, Look.IVORY)
		column.add_child(name_label)
		gear.append(name_label)
		(left if index < 2 else right).add_child(card)
	stats = Look.copy("", 15, Look.MINT)
	add_child(stats)
	add_child(Look.copy("Calças, luvas, botas, capacete e acessórios usam as opções de aparência disponíveis."))
	charm = Look.button("Equipar amuleto")
	charm.pressed.connect(item_requested.emit)
	add_child(charm)

func update_actor(actor: CharacterBody3D, motion: bool) -> void:
	var id := String(actor.visual_class)
	if id.is_empty():
		id = actor.progression.definition.id
	var state := [actor.kit, id, actor.appearance, actor.bag.charm]
	preview.animate = motion
	if state != signature:
		signature = state.duplicate(true)
		preview.present(actor.kit, id, actor.appearance, actor.bag.charm)
	var definition := Classes.find(id)
	if definition == null:
		definition = Classes.starter(actor.kit)
	gear[0].text = definition.weapon_style
	gear[1].text = "Escudo" if id in ["guardian", "ash_warden", "moss_scout"] else "Mão livre"
	gear[2].text = definition.title
	for slot: String in ["weapon", "armor"]:
		var key: String = actor.bag.equipped_item(slot)
		var item: Resource = actor.bag.item_definition(key)
		if item != null:
			gear[0 if slot == "weapon" else 2].text = item.title
	gear[3].text = "Marés · Raro" if actor.bag.charm else "Vazio"
	stats.text = "%d PV · %d PM · %d EN%s" % [actor.max_health(), actor.max_mana(), actor.max_energy(),
		" · +%d dano na Cisterna" % actor.bag.equipment_attribute("cistern_damage") if actor.bag.charm else ""]
	var expedition_damage: int = actor.bag.equipment_attribute("expedition_damage")
	var expedition_guard: int = actor.bag.equipment_attribute("expedition_armor")
	if actor.bag.equipped_item("armor") == Work.ARMOR and actor.exploration.has(Work.refinement_key(Work.ARMOR)):
		expedition_guard += Work.ARMOR_GUARD
	var weapon_id: String = actor.bag.equipped_item("weapon")
	if actor.exploration.has(Work.refinement_key(weapon_id)):
		stats.text += "\nArma aperfeiçoada · +%d dano básico" % Work.WEAPON_DAMAGE
	if expedition_damage > 0 or expedition_guard > 0:
		stats.text += "\nExpedição · +%d dano · +%d proteção" % [expedition_damage, expedition_guard]
	charm.visible = actor.bag.count("tide_charm") > 0
	charm.text = "Desequipar Amuleto das Marés" if actor.bag.charm else "Equipar Amuleto das Marés · +8 dano na Cisterna"
