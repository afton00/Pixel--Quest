extends Control

signal selected(id: String)

const Look = preload("res://ui/components/hud_theme.gd")
const Survey = preload("res://education/field/regional_survey.gd")

const POINTS := {
	"valley": [Vector2(.23, .28), "Vale"],
	"vale_mill_basin": [Vector2(.21, .08), "Várzea"],
	"cistern": [Vector2(.64, .10), "Cisterna"],
	"forest": [Vector2(.32, .47), "Floresta"],
	"forest_deep_wood": [Vector2(.52, .55), "Nascentes"],
	"ancestral_marsh": [Vector2(.19, .83), "Pântano"],
	"mountain_kingdom": [Vector2(.69, .83), "Montanhas"],
	"giants_canyon": [Vector2(.84, .58), "Desfiladeiro"],
}
const PATHS := [
	["valley", "vale_mill_basin"], ["valley", "forest"], ["forest", "forest_deep_wood"],
]
const PORTALS := [
	["valley", "cistern"], ["forest_deep_wood", "ancestral_marsh"],
	["forest_deep_wood", "mountain_kingdom"], ["mountain_kingdom", "giants_canyon"],
]
var marks: Dictionary = {}
var buttons: Dictionary[String, Button] = {}

func _ready() -> void:
	custom_minimum_size = Vector2(350, 248)
	for id: String in POINTS:
		var button := Look.button(String(POINTS[id][1]))
		button.add_theme_font_size_override("font_size", 13)
		button.pressed.connect(selected.emit.bind(id))
		add_child(button)
		buttons[id] = button
	resized.connect(place_buttons)
	place_buttons.call_deferred()

func place_buttons() -> void:
	for id: String in buttons:
		var activated := buttons[id]
		var centered := Vector2(POINTS[id][0]) * size
		activated.size = Vector2(104, 30)
		activated.position = centered - activated.size * .5
	queue_redraw()

func receive(discovery: Dictionary) -> void:
	if discovery == marks:
		return
	marks = discovery.duplicate()
	for id: String in Survey.IDS:
		if marks.has(Survey.discovery_key(id)):
			buttons[id].set("theme_override_colors/font_color", Look.MINT)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#12242b"))
	for connection in PATHS:
		draw_line(Vector2(POINTS[connection[0]][0]) * size,
			Vector2(POINTS[connection[1]][0]) * size, Look.MINT.darkened(.3), 2.0, true)
	for connection in PORTALS:
		draw_dashed_line(Vector2(POINTS[connection[0]][0]) * size,
			Vector2(POINTS[connection[1]][0]) * size, Look.GOLD, 2.0, 5.0, true, true)
	if marks.has("visit_mountain_kingdom") and marks.has("visit_ancestral_marsh"):
		draw_dashed_line(Vector2(POINTS.mountain_kingdom[0]) * size, Vector2(POINTS.ancestral_marsh[0]) * size,
			Color("#a7b6eb"), 2.0, 4.0, true, true)
