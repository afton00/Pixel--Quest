extends VBoxContainer

signal tracked(id: String)

const Campaign = preload("res://quests/campaign/runtime.gd")
const Episode = preload("res://quests/campaign/episode.gd")
const Look = preload("res://ui/components/hud_theme.gd")
const Residents = preload("res://characters/npcs/resident_dialogue.gd")
const Catalog = preload("res://quests/catalog.tres")
const LOCATIONS := {"archive_water": "Vale do Despertar · Iara Vidal e a comporta",
	"valley_cartography": "Vale do Despertar · Miro e os três marcos",
	"bell_vigil": "Vale do Despertar · Placas dos sinos",
	"tide_cistern": "Cisterna das Marés · Acesso pelo Arquivo"}
const TYPES := {"narrative": "Narrativa", "educational": "Educacional", "cooperative": "Cooperativa"}
var stages: Dictionary = {}
var _visible_campaign: PackedStringArray
var _choices: Dictionary = {}
var list: ItemList
var sheet: Label
var current := 0
var tracking := "archive_water"
var track_button: Button
var entries: Array[Resource] = []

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
		tracking = entries[current].id
		tracked.emit(tracking)
		render())
	add_child(track_button)
	render()

func receive(next: Dictionary, actor: Node3D, online: bool, enabled: bool) -> void:
	var visible_campaign := PackedStringArray()
	if enabled:
		for definition in Catalog.definitions:
			var mission := definition as Episode
			if mission != null and (Campaign.available(actor, mission) or next.has(mission.id)):
				if mission.category != "cooperative" or online or next.has(mission.id):
					visible_campaign.append(mission.id)
	if next != stages or visible_campaign != _visible_campaign or _choices != actor.campaign_choices:
		_visible_campaign = visible_campaign
		_choices = actor.campaign_choices.duplicate()
		stages = next.duplicate()
		if is_visible_in_tree():
			render()

func render() -> void:
	var selected := "" if entries.is_empty() else String(entries[current].id)
	entries.clear()
	for mission in Catalog.entries():
		if mission.id.begins_with("resident_") and not stages.has(mission.id):
			continue
		if mission is Episode and mission.id not in _visible_campaign:
			continue
		entries.append(mission)
	current = 0
	list.clear()
	for index in entries.size():
		var mission := entries[index]
		var step := int(stages.get(mission.id, 0))
		var category := "Concluída" if step >= mission.objectives.size() - 1 else String(TYPES[mission.category])
		var number: int = mission.chapter if mission is Episode else 0
		list.add_item("%s · %s" % ["%02d · %s" % [number, category] if number > 0 else category, mission.title])
		if mission.id == selected:
			current = index
	list.select(current)
	var mission := entries[current]
	var step := clampi(stages.get(mission.id, 0), 0, mission.objectives.size() - 1)
	var citizen := Residents.Catalog.named(mission.id.trim_prefix("resident_"))
	var location: String = LOCATIONS.get(mission.id, "")
	var prize := "Recompensa de %d XP" % mission.reward_xp
	if mission is Episode:
		location = Campaign.Regions.find(mission.region).title
		if mission.chapter > 0 and not _choices.is_empty():
			var reputation := Campaign.reputation(_choices)
			prize += "\nReputação · Circulação %d · Custódia %d · Margens %d" % [reputation["Circulação"], reputation["Custódia"], reputation["Rede das Margens"]]
			prize += "\nConfiança · Iara %+d · Miro %+d" % [reputation["Iara"], reputation["Miro"]]
	if not citizen.is_empty():
		location = Residents.station_name(citizen)
		prize = "Selo da Comunidade e evidência"
	sheet.text = "%s\n%s\n\n%s\nEtapa %d de %d · %s" % [
		mission.title, location, mission.objectives[step], step + 1, mission.objectives.size(), prize]
	track_button.disabled = tracking == mission.id
	track_button.text = "Acompanhando missão" if track_button.disabled else "Acompanhar na HUD e no mapa"
