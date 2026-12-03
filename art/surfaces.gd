extends RefCounted

const CARVED = preload("res://shaders/carved.gdshader")
const WIND = preload("res://shaders/vegetation/wind.gdshader")
const GROUND = preload("res://shaders/vegetation/ground.gdshader")
const RIVER = preload("res://shaders/river.gdshader")
const SOURCES := {
	"moss": preload("res://assets/textures/terrain/moss.png"), "dirt": preload("res://assets/textures/terrain/dirt.png"),
	"sand": preload("res://assets/textures/terrain/sand.png"), "mud": preload("res://assets/textures/terrain/mud.png"),
	"road": preload("res://assets/textures/terrain/road.png"), "paving": preload("res://assets/textures/terrain/paving.png"),
	"cliff": preload("res://assets/textures/environment/cliff.png"), "brick": preload("res://assets/textures/environment/brick.png"),
	"plaster": preload("res://assets/textures/environment/plaster.png"), "roof": preload("res://assets/textures/environment/roof.png"),
	"wood": preload("res://assets/textures/environment/wood.png"), "bark": preload("res://assets/textures/vegetation/bark.png"),
	"leaves": preload("res://assets/textures/vegetation/leaves.png"), "petals": preload("res://assets/textures/vegetation/petals.png"),
	"water": preload("res://assets/textures/environment/water.png"), "ore": preload("res://assets/textures/equipment/ore.png"),
	"calcite": preload("res://assets/textures/equipment/calcite.png"),
	"crystal": preload("res://assets/textures/equipment/crystal.png"), "metal": preload("res://assets/textures/equipment/metal.png"),
	"linen": preload("res://assets/textures/characters/linen.png"), "leather": preload("res://assets/textures/characters/leather.png"),
	"skin": preload("res://assets/textures/characters/skin.png"), "hair": preload("res://assets/textures/characters/hair.png"),
	"scales": preload("res://assets/textures/characters/scales.png"), "veil": preload("res://assets/textures/effects/veil.png"),
}
const FAMILIES := ["moss", "dirt", "sand", "mud", "road", "paving", "cliff", "brick", "plaster", "roof",
	"wood", "bark", "leaves", "petals", "water", "ore", "calcite", "crystal", "metal", "linen", "leather", "skin", "hair", "scales", "veil"]
static var cache: Dictionary = {}

static func texture(family: String) -> Texture2D:
	return SOURCES.get(family, SOURCES["cliff"])

static func material(color: Color, family: String, scenery: bool = false, emission: float = 0.0,
	strength: float = .86, scale: float = .90) -> ShaderMaterial:
	var key := [color, family, scenery, emission, strength, scale]
	if not cache.has(key):
		var surface := ShaderMaterial.new()
		surface.shader = CARVED
		surface.set_shader_parameter("marks", texture(family))
		surface.set_shader_parameter("pigment", color)
		surface.set_shader_parameter("scenery", scenery)
		surface.set_shader_parameter("glow", emission)
		surface.set_shader_parameter("grain", strength)
		surface.set_shader_parameter("tile_scale", scale)
		cache[key] = surface
	return cache[key]

static func foliage(color: Color, flowers: bool = false) -> ShaderMaterial:
	var key := ["vento", color, flowers]
	if not cache.has(key):
		var surface := ShaderMaterial.new()
		surface.shader = WIND
		surface.set_shader_parameter("green", color)
		surface.set_shader_parameter("fibers", texture("petals" if flowers else "leaves"))
		cache[key] = surface
	return cache[key]

static func water(center: float, half_width: float, deep: Color, shallow: Color) -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = RIVER
	surface.set_shader_parameter("ripples", texture("water"))
	surface.set_shader_parameter("center_x", center)
	surface.set_shader_parameter("breadth", half_width)
	surface.set_shader_parameter("abyss", deep)
	surface.set_shader_parameter("surface", shallow)
	return surface

static func part_family(label: String) -> String:
	if label in ["Skin", "SkinLight", "CopperSkin", "White", "Eye"]:
		return "skin"
	if label in ["Hair", "HairLight", "Ivory"]:
		return "hair"
	if label in ["Lantern", "Crystal", "Violet"]:
		return "crystal"
	if label in ["Leather", "Oak", "Ink", "Graphite"]:
		return "leather"
	if label in ["Cloth", "Hem", "IaraCloth", "IaraEdge"]:
		return "linen"
	if label in ["Moss", "MossShade", "Stone"]:
		return "scales"
	return "metal"

static func ground() -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = GROUND
	surface.set_shader_parameter("moss", texture("moss"))
	surface.set_shader_parameter("soil", texture("dirt"))
	surface.set_shader_parameter("wet", texture("mud"))
	return surface
