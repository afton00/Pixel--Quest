extends Control

signal talent_selected(index: int)

const Look = preload("res://ui/components/hud_theme.gd")
const NodeIcon = preload("res://assets/ui/chronicle/crest.png")

var entries: Array[Resource] = []
var tiles: Array[Button] = []
var layers: Dictionary = {}
var by_id: Dictionary = {}

func configure(resources: Array[Resource], learned: Array, locked: Dictionary) -> void:
	entries = resources
	for index in entries.size():
		var talent := entries[index]
		if talent == null:
			tiles.append(null)
			continue
		by_id[talent.id] = index
		var tile := Look.button(String(talent.title))
		tile.icon = NodeIcon
		tile.expand_icon = true
		tile.add_theme_constant_override("icon_max_width", 19)
		tile.add_theme_font_size_override("font_size", 12)
		tile.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var status := "Aprendido" if talent.id in learned else ("Bloqueado" if locked.get(talent.id, true) else "Disponível")
		tile.tooltip_text = "%s · %s" % [talent.title, status]
		tile.accessibility_name = tile.tooltip_text
		if status == "Aprendido":
			tile.add_theme_stylebox_override("normal", Look.style(Color("#244a41"), Look.MINT, 1.0, 6))
		elif status == "Bloqueado":
			tile.add_theme_color_override("font_color", Look.MUTED)
		tile.pressed.connect(talent_selected.emit.bind(index))
		add_child(tile)
		tiles.append(tile)
	for index in entries.size():
		if tiles[index] == null:
			continue
		var depth := tier(entries[index], PackedStringArray())
		if not layers.has(depth):
			layers[depth] = []
		layers[depth].append(index)
	custom_minimum_size.y = maxf(36.0, layers.size() * 58.0)
	resized.connect(arrange)
	arrange.call_deferred()

func tier(talent: Resource, visited: PackedStringArray) -> int:
	if talent.id in visited:
		return 0
	visited.append(talent.id)
	var depth := 0
	for required: String in talent.required_talents:
		if by_id.has(required):
			depth = maxi(depth, 1 + tier(entries[by_id[required]], visited.duplicate()))
	return depth

func arrange() -> void:
	for depth: int in layers:
		var indexes: Array = layers[depth]
		var step := size.x / indexes.size()
		var width := minf(220.0, step - 12.0)
		for column in indexes.size():
			var tile := tiles[indexes[column]]
			tile.position = Vector2((column + .5) * step - width / 2.0, depth * 58.0)
			tile.size = Vector2(width, 34)
	queue_redraw()

func _draw() -> void:
	for index in entries.size():
		var talent := entries[index]
		if talent == null:
			continue
		for required: String in talent.required_talents:
			if not by_id.has(required):
				continue
			var from := tiles[by_id[required]].get_rect()
			var to := tiles[index].get_rect()
			var a := Vector2(from.get_center().x, from.end.y)
			var b := Vector2(to.get_center().x, to.position.y)
			var middle := (a.y + b.y) / 2.0
			draw_polyline(PackedVector2Array([a, Vector2(a.x, middle), Vector2(b.x, middle), b]), Look.GOLD, 1.5, true)
