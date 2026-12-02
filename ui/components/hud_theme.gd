extends RefCounted

const FRAME = preload("res://assets/textures/interface/bronze_frame.png")
const GOLD := Color("#e8be88")
const IVORY := Color("#fbebc9")
const MINT := Color("#94e3c6")
const MUTED := Color("#c1b3bd")
const INK := Color("#1b1b28")
const LINE := Color("#82694f")

static func title(content: String, point_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = alignment
	label.add_theme_font_size_override("font_size", point_size)
	label.add_theme_color_override("font_color", color)
	return label

static func button(content: String) -> Button:
	var control := Button.new()
	control.text = content
	control.custom_minimum_size.x = 36
	control.add_theme_font_size_override("font_size", 16)
	control.add_theme_color_override("font_color", IVORY)
	control.add_theme_color_override("font_hover_color", Color.WHITE)
	control.add_theme_stylebox_override("normal", style(Color("#45384f"), LINE, 1.0, 6))
	control.add_theme_stylebox_override("hover", style(Color("#5c4560"), MINT, 1.0, 6))
	control.add_theme_stylebox_override("pressed", style(Color("#362a39"), MINT, 1.0, 6))
	control.add_theme_stylebox_override("disabled", style(Color("#2b2733"), LINE, 0.85, 6))
	return control

static func style(color: Color, line: Color, opacity: float, padding: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(color, opacity)
	box.border_color = line
	box.set_border_width_all(1)
	box.set_corner_radius_all(3 if padding > 0 else 1)
	box.content_margin_left = padding
	box.content_margin_right = padding
	box.content_margin_top = padding
	box.content_margin_bottom = padding
	return box

static func pixel_frame(margin: float) -> StyleBoxTexture:
	var frame := StyleBoxTexture.new()
	frame.texture = FRAME
	frame.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	frame.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		frame.set_texture_margin(side, 10.0)
		frame.set_content_margin(side, margin)
	return frame
