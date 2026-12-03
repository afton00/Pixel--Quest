extends VBoxContainer

signal selected(target: int)

const Look = preload("res://ui/components/hud_theme.gd")
const Campaign = preload("res://quests/campaign/runtime.gd")
var heading: Label
var line: Label
var feedback: Label
var choices: VBoxContainer
var buttons: Array[Button] = []
var active_code := -1

func _ready() -> void:
	add_theme_constant_override("separation", 8)
	heading = Look.copy("", 18, Look.GOLD)
	add_child(heading)
	line = Look.copy("", 17, Look.IVORY)
	add_child(line)
	feedback = Look.copy("", 15, Look.MINT)
	add_child(feedback)
	choices = VBoxContainer.new()
	add_child(choices)
	for index in 6:
		var button := Look.button("")
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.pressed.connect(func() -> void: selected.emit(active_code + index))
		choices.add_child(button)
		buttons.append(button)

func display(page: Dictionary, font_size: int) -> void:
	active_code = page.code
	line.add_theme_font_size_override("font_size", font_size)
	heading.text = "%s · %s" % [page.speaker, Campaign.KINDS[page.kind]]
	line.text = page.line
	if page.get("advanced", false):
		line.text = ""
	var messages := PackedStringArray()
	for key in ["feedback", "blocked", "hint", "next"]:
		var value: String = page.get(key, "")
		if not value.is_empty():
			messages.append(value)
	if page.get("completed", false):
		messages.append("%s concluída · +%d XP" % [page.title, page.reward])
	feedback.visible = not messages.is_empty()
	feedback.text = "\n\n".join(messages)
	for index in buttons.size():
		var button := buttons[index]
		button.visible = index < page.options.size() and page.blocked.is_empty()
		if button.visible:
			button.text = page.options[index]
