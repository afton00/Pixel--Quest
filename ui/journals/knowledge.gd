extends VBoxContainer

const Balance = preload("res://education/expedition_balance.gd")
const Evidence = preload("res://education/campaign_evidence.gd")
const Episode = preload("res://quests/campaign/episode.gd")
const Missions = preload("res://quests/catalog.tres")
const ResidentLessons = preload("res://education/residents/resident_lessons.gd")
const Civics = preload("res://education/civics/establishments.gd")
const Survey = preload("res://education/field/regional_survey.gd")
const Look = preload("res://ui/components/hud_theme.gd")
const Record = preload("res://education/learning_record.gd")
const OBJECTIVES := [
	preload("res://education/objectives/direct_proportion.tres"),
	preload("res://education/objectives/combat_mitigation.tres"),
	preload("res://education/objectives/combat_flight.tres"),
	preload("res://education/objectives/combat_tactics.tres"),
	preload("res://education/objectives/forest_fieldwork.tres"),
]
const TOPICS := ["Matemática", "Matemática", "Física", "Tática", "Geografia e Biologia"]
const REVIEW := [
	"Na comporta do Vale, compare a vazão de cada horta com o número de canteiros.",
	"No pátio, compare quanto dano um mesmo golpe causa com e sem defesa.",
	"No pátio, teste dois disparos a distâncias diferentes e observe o tempo de voo.",
	"No pátio, observe o aviso antes do golpe para decidir quando aparar.",
	"Na Floresta, examine o córrego, a clareira e a crista. Compare o que muda em cada lugar.",
]
const TASKS := {"flow_12": "Distribuição de 12 L/min", "flow_18": "Distribuição de 18 L/min",
	"guarded_hit": "Mitigação observada", "near_hit": "Disparo próximo", "far_hit": "Disparo distante",
	"timed_parry": "Aparo no instante correto", "stream": "Leito do córrego", "clearing": "Clareira", "ridge": "Crista"}

var record := Record.new()
var campaign_record := Record.new()
var local: Record
var notes: Label
var options: ItemList
var last := {}
var selected := 0
var objectives: Array = []
var review: Array = []

func _ready() -> void:
	add_child(Look.copy("Cadernos de campo, experimentos e evidências reunidas durante a exploração.", 15))
	options = ItemList.new()
	options.custom_minimum_size.y = 138
	objectives.assign(OBJECTIVES)
	review.assign(REVIEW)
	for index in OBJECTIVES.size():
		var objective: Resource = objectives[index]
		record.register(objective)
		options.add_item("%s · %s" % [TOPICS[index], objective.title])
	for id: String in Survey.IDS:
		var area := Survey.layout_for(id)
		var objective := Survey.objective_for(area)
		objectives.append(objective)
		review.append(area.conclusion)
		record.register(objective)
		options.add_item("%s · %s" % [area.topic, area.quest])
	for kind: String in Civics.ACTIVITIES:
		var objective := Civics.objective_for(kind)
		objectives.append(objective)
		review.append(objective.description)
		record.register(objective)
		options.add_item(objective.title)
	for citizen: Dictionary in ResidentLessons.Catalog.residents:
		var objective := ResidentLessons.objective_for(citizen)
		objectives.append(objective)
		review.append(objective.description)
		record.register(objective)
		options.add_item(objective.title)
	var dungeon_lesson := Balance.objective()
	objectives.append(dungeon_lesson)
	review.append(dungeon_lesson.description)
	record.register(dungeon_lesson)
	options.add_item("Engenharia · " + dungeon_lesson.title)
	for mission in Missions.definitions:
		if mission is Episode and not mission.topic.is_empty():
			var objective := Evidence.objective_for(mission)
			objectives.append(objective)
			review.append(mission.note)
			campaign_record.register(objective)
			options.add_item("%02d · %s" % [mission.chapter, objective.title])
	add_child(options)
	options.select(0)
	options.item_selected.connect(select)
	notes = Look.copy("", 16, Look.IVORY)
	add_child(notes)
	show_record()

func use_record(source: Record) -> void:
	local = source

func receive(raw: Dictionary) -> void:
	if last == raw:
		return
	last = raw.duplicate(true)
	record.restore(raw)
	if is_visible_in_tree():
		show_record()

func receive_campaign(raw: Dictionary) -> void:
	campaign_record.restore(raw)
	if is_visible_in_tree():
		show_record()

func select(index: int) -> void:
	selected = index
	show_record()

func show_record() -> void:
	var objective: Resource = objectives[selected]
	var book := local if local != null else (campaign_record if objective.id.begins_with("campaign_") else record)
	var data := book.status(objective.id)
	var evidence := PackedStringArray()
	for task: String in data.evidence:
		var field_index := Survey.TASKS.find(task)
		evidence.append(["Observação inicial", "Medição comparativa", "Conclusão em campo"][field_index]
			if field_index >= 0 else TASKS.get(task, {
				Civics.EVIDENCE: "Decisão no estabelecimento", ResidentLessons.FIELD: "Observação local",
				ResidentLessons.REVIEW: "Interpretação dos dados", Balance.STABILIZED: "Apoios em equilíbrio", Balance.GROUNDED: "Isoladores aterrados"}.get(task, Evidence.TASKS.get(task, task))))
	var text := "%s\n%s · %d/%d evidências · %d tentativas" % [objective.title,
		"Domínio demonstrado" if book.mastered(objective.id) else "Em descoberta",
		evidence.size(), objective.required_evidence.size(), data.attempt_count]
	text += "\n\nEvidências · %s" % ("Nenhuma registrada" if evidence.is_empty() else ", ".join(evidence))
	if not String(data.feedback).is_empty():
		text += "\nÚltima observação · " + String(data.feedback)
	text += "\n\nRevisão · " + review[selected]
	notes.text = text
