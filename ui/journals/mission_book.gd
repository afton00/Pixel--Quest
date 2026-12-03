extends VBoxContainer

signal tracked(id: String)

const Look = preload("res://ui/components/hud_theme.gd")
const Catalog = preload("res://quests/catalog.tres")
const LOCATIONS := {"archive_water": "Vale do Despertar · Iara Vidal e a comporta",
	"valley_cartography": "Vale do Despertar · Miro e os três marcos",
	"bell_vigil": "Vale do Despertar · Placas dos sinos",
	"tide_cistern": "Cisterna das Marés · Acesso pelo Arquivo"}
const TYPES := {"narrative": "Narrativa", "educational": "Educacional", "cooperative": "Cooperativa"}
var stages: Dictionary = {}
var list: ItemList
var sheet: Label
var current := 0
var tracking := "archive_water"
var track_button: Button

func _ready() -> void:
	list = ItemList.new()
	list.custom_minimum_size.y = 126
	list.item_selected.connect(func(index: int) -> void:
		current = index
		render())
	add_child(list)
	sheet = Look.copy("", 16, Look.IVORY)
	add_child(sheet)
	track_button = Look.button("Acompanhar na HUD e no mapa", true)
	track_button.pressed.connect(func() -> void:
		tracking = Catalog.definitions[current].id
		tracked.emit(tracking)
		render())
	add_child(track_button)
	render()

func receive(next: Dictionary) -> void:
	if next != stages:
		stages = next.duplicate()
		if is_visible_in_tree():
			render()

func render() -> void:
	list.clear()
	for mission in Catalog.definitions:
		var step := int(stages.get(mission.id, 0))
		var category := "Concluída" if step >= mission.objectives.size() - 1 else String(TYPES[mission.category])
		list.add_item("%s · %s" % [category, mission.title])
	list.select(current)
	var mission: Resource = Catalog.definitions[current]
	var step := clampi(stages.get(mission.id, 0), 0, mission.objectives.size() - 1)
	sheet.text = "%s\n%s\n\n%s\nEtapa %d de %d · Recompensa de %d XP" % [mission.title,
		LOCATIONS[mission.id], mission.objectives[step], step + 1, mission.objectives.size(), mission.reward_xp]
	track_button.disabled = tracking == mission.id
	track_button.text = "Acompanhando missão" if track_button.disabled else "Acompanhar na HUD e no mapa"
