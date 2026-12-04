extends RefCounted

const NEW_PORTRAIT_ATLAS = preload("res://assets/ui/chronicle/expanded_classes.png")
const FRAME = preload("res://assets/textures/interface/bronze_frame.png")
const GOLD := Color("#ebbf80")
const IVORY := Color("#fff0d4")
const MINT := Color("#93ddc8")
const MUTED := Color("#bdc6c4")
const INK := Color("#111a21")
const LINE := Color("#76604a")
const PORTRAITS := {
	"guardian": preload("res://assets/ui/chronicle/guardian.png"),
	"explorer": preload("res://assets/ui/chronicle/explorer.png"),
	"arcanist": preload("res://assets/ui/chronicle/arcanist.png"),
	"iara": preload("res://assets/ui/chronicle/iara.png"),
	"miro": preload("res://assets/ui/chronicle/miro.png"),
	"ayla": preload("res://assets/ui/chronicle/ayla.png"),
}

const NEW_PORTRAITS := ["alchemist", "duelist", "artificer", "druid", "chronomancer", "sentinel", "astral_weaver"]
static var _class_portraits: Dictionary[String, AtlasTexture] = {}

static func portrait(id: String) -> Texture2D:
	var index := NEW_PORTRAITS.find(id)
	if index >= 0:
		if not _class_portraits.has(id):
			var tile := AtlasTexture.new()
			tile.atlas = NEW_PORTRAIT_ATLAS
			tile.region = Rect2((index % 4) * 384 + 2, floori(index / 4.0) * 512 + 46, 380, 380)
			tile.filter_clip = true
			_class_portraits[id] = tile
		return _class_portraits[id]
	if id == "ash_warden":
		return PORTRAITS.guardian
	return PORTRAITS.get(id, PORTRAITS.explorer)

static func title(content: String, point_size: int, color: Color, alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.text = content
	label.horizontal_alignment = alignment
	label.add_theme_font_size_override("font_size", point_size)
	label.add_theme_color_override("font_color", color)
	return label

static func copy(content: String, point_size: int = 16, color: Color = MUTED) -> Label:
	var label := title(content, point_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label

static func image(asset: Texture2D, side: int) -> TextureRect:
	var view := TextureRect.new()
	view.texture = asset
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	view.custom_minimum_size = Vector2(side, side)
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return view

static func button(content: String, primary: bool = false) -> Button:
	var control := Button.new()
	control.text = content
	control.custom_minimum_size = Vector2(36, 34)
	control.add_theme_font_size_override("font_size", 16)
	control.add_theme_color_override("font_color", Color("#181511") if primary else IVORY)
	control.add_theme_color_override("font_focus_color", Color("#181511") if primary else IVORY)
	control.add_theme_color_override("font_hover_color", Color("#150f0b") if primary else Color.WHITE)
	control.add_theme_color_override("font_pressed_color", IVORY)
	control.add_theme_color_override("font_disabled_color", Color("#a1a8aa"))
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		control.add_theme_stylebox_override(state, button_box(state, primary))
	return control

static func button_box(state: String, primary: bool = false) -> StyleBoxFlat:
	match state:
		"hover": return style(Color("#f6cf91") if primary else Color("#37494f"), MINT, 1.0, 6)
		"pressed": return style(Color("#30564f"), MINT, 1.0, 6)
		"disabled": return style(Color("#202831"), LINE.darkened(.3), .95, 6)
		"focus":
			var focus := style(Color.TRANSPARENT, GOLD, 0.0, 6)
			focus.set_border_width_all(2)
			return focus
		_: return style(Color("#dca866") if primary else Color("#263039"), LINE, 1.0, 6)

static func style(color: Color, line: Color, opacity: float, padding: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(color, opacity)
	box.border_color = line
	box.set_border_width_all(1)
	box.set_corner_radius_all(4 if padding > 0 else 1)
	box.set_content_margin_all(padding)
	return box

static func field_surface(padding: float) -> StyleBoxFlat:
	var box := style(Color("#101c22"), Color("#526460"), .94, padding)
	box.set_corner_radius_all(6)
	box.shadow_color = Color(0.02, 0.04, 0.05, .32)
	box.shadow_size = 3
	box.shadow_offset = Vector2(0, 2)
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

static func theme() -> Theme:
	var skin := Theme.new()
	skin.default_font_size = 16
	skin.set_color("font_color", "Label", IVORY)
	for kind in ["LineEdit", "OptionButton", "ItemList", "PopupMenu"]:
		skin.set_color("font_color", kind, IVORY)
		skin.set_stylebox("normal", kind, style(INK, LINE, 1.0, 8))
		skin.set_stylebox("panel", kind, style(INK, LINE, 1.0, 8))
		skin.set_stylebox("focus", kind, style(Color.TRANSPARENT, GOLD, 0.0, 8))
	skin.set_stylebox("selected", "ItemList", style(Color("#30564f"), MINT, 1.0, 6))
	skin.set_stylebox("selected_focus", "ItemList", style(Color("#30564f"), GOLD, 1.0, 6))
	return skin
