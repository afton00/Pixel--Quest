extends VBoxContainer

signal track(code: int)

const Curriculum = preload("res://education/academy/curriculum.tres")
const Plan = preload("res://world/academy/layout.gd")
const Record = preload("res://education/learning_record.gd")
const Look = preload("res://ui/components/hud_theme.gd")
const NOTE_PATH := "user://caderno_academia_%s.cfg"
const NOTE_LIMIT := 180

var record := Record.new()
var local: Record
var studies: ItemList
var summary: Label
var forms: Label
var comment: LineEdit
var saved: Label
var notes := ConfigFile.new()
var scope := ""
var selected := 0
var previous: Dictionary
var follow_marks: Button
var brief: Label

func _ready() -> void:
	Curriculum.register(record)
	summary = Look.copy("", 15, Look.MINT)
	add_child(summary)
	brief = Look.copy("", 15, Look.IVORY)
	add_child(brief)
	studies = ItemList.new()
	studies.custom_minimum_size.y = 130
	studies.accessibility_name = "Disciplinas da Academia"
	add_child(studies)
	studies.item_selected.connect(func(index: int) -> void:
		selected = index
		render())
	var scroller := ScrollContainer.new()
	scroller.custom_minimum_size.y = 190
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroller)
	forms = Look.copy("", 15, Look.IVORY)
	forms.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(forms)
	var row := HBoxContainer.new()
	add_child(row)
	comment = LineEdit.new()
	comment.max_length = NOTE_LIMIT
	comment.placeholder_text = "Anotação pessoal desta disciplina"
	comment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(comment)
	var save := Look.button("Salvar anotação")
	save.pressed.connect(save_comment)
	row.add_child(save)
	follow_marks = Look.button("Marcar bancada")
	follow_marks.pressed.connect(func() -> void: track.emit(selected))
	row.add_child(follow_marks)
	saved = Look.copy("", 14, Look.MINT)
	add_child(saved)
	render()

func account(key: String) -> void:
	scope = key if not key.is_empty() else "local"
	notes = ConfigFile.new()
	notes.load(NOTE_PATH % scope)
	if is_visible_in_tree():
		render()

func receive(raw: Dictionary) -> void:
	if previous == raw:
		return
	previous = raw.duplicate(true)
	record.restore(raw)
	if is_visible_in_tree():
		render(false)

func save_comment() -> void:
	if scope.is_empty():
		return
	var activity := Curriculum.find(selected)
	var value := comment.text.strip_edges().left(NOTE_LIMIT)
	notes.set_value("anotacoes", activity.id, value)
	var outcome := notes.save(NOTE_PATH % scope)
	saved.text = "Anotação salva neste dispositivo." if outcome == OK else "O dispositivo não conseguiu salvar a anotação."

func render(reload_note: bool = true) -> void:
	var progress := local if local != null else record
	var mastered := 0
	var total := 0
	studies.clear()
	for activity in Curriculum.activities:
		var key := Curriculum.key(activity)
		var count: int = progress.status(key).evidence.size()
		var done := progress.mastered(key)
		total += count
		mastered += int(done)
		studies.add_item("%s · %d/3%s" % [activity.discipline, count, " · Caderno concluído" if done else ""])
	studies.select(selected)
	var badge := " · Ponte em equipe registrada" if progress.mastered(Curriculum.CREW) else ""
	summary.text = "%d/%d habilidades · %d evidências%s" % [mastered, Curriculum.activities.size(), total, badge]
	var milestone := Curriculum.council_ready(progress)
	brief.text = "Primavera das Águas · %d/5 cadernos do Conselho." % milestone
	brief.text += " O Conselho atestou a preparação da feira." if milestone == 5 else " Calibre a água, atualize a carta e prepare ponte, margem e feira."
	var activity := Curriculum.find(selected)
	var info := progress.status(Curriculum.key(activity))
	var lines := PackedStringArray()
	for index in Curriculum.STAGES.size():
		var done: String = "registrada" if Curriculum.STAGES[index] in info.evidence else "pendente"
		lines.append("%s %s" % [Curriculum.STAGE_NAMES[index], done])
	var header := "%s · %s\n%s\n" % [activity.title, Plan.WINGS[selected], activity.objective]
	var log := "%d testes · %d acertos · %d erros" % [info.attempt_count, info.success_count, info.failure_count]
	forms.text = "\n".join([header, log, " · ".join(lines), "", activity.application,
		"Último resultado · " + String(info.feedback) if not info.feedback.is_empty() else "Nenhum teste registrado.",
		"Fonte · " + activity.source, "Revisão docente · " + activity.review_required])
	if not info.recent.is_empty():
		forms.text += "\n\nExperimentos recentes"
		for item: Dictionary in info.recent.slice(-4):
			var step_index := Curriculum.STAGES.find(item.task)
			var label: String = "Ensaio equivalente" if item.get("practice", false) else Curriculum.STAGE_NAMES[step_index]
			forms.text += "\n%s · %s. %s" % [label, "Aplicação bem-sucedida" if item.passed else "Ajuste necessário", item.feedback]
	if reload_note:
		comment.text = notes.get_value("anotacoes", activity.id, "")
		saved.text = ""
