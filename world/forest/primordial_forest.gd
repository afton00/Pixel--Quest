extends Node3D

const Terrain = preload("res://world/forest/primordial_terrain.gd")
const Flora = preload("res://world/forest/primordial_flora.gd")
const Landmarks = preload("res://world/forest/primordial_landmarks.gd")
const SURFACE := preload("res://world/forest/primordial_surface.gdshader")
const WATER := preload("res://world/forest/primordial_water.gdshader")
const Art = preload("res://art/surfaces.gd")
const DAPPLE := preload("res://world/forest/primordial_dapple.png")
const FIBER := preload("res://world/forest/primordial_fiber.png")

@onready var terrain: Terrain = $Terrain
@onready var flora: Flora = $Flora
@onready var landmarks: Landmarks = $Landmarks

func build(draw: bool) -> void:
	if draw:
		terrain.surface = textured(DAPPLE, Color.WHITE, .0, .75)
		terrain.water = flowing(false)
		flora.foliage = textured(Art.texture("leaves"), Color.WHITE, .16, .78)
		flora.foliage.set_shader_parameter("vary_canopy", true)
		flora.small_foliage = textured(DAPPLE, Color.WHITE, .04, 1.50)
		flora.bark = textured(FIBER, Color("#735d4c"), .0, .83)
		flora.stone = textured(DAPPLE, Color("#808778"), .0, 1.58)
		landmarks.waterfall = flowing(true)
		landmarks.ridge_material = textured(DAPPLE, Color.WHITE, .0, 1.04)
	terrain.build(draw)
	landmarks.build(draw)
	flora.build(draw)

func set_wind(strength: float) -> void:
	if flora.foliage != null:
		flora.foliage.set_shader_parameter("wind", clampf(strength, .0, 1.0))
		flora.small_foliage.set_shader_parameter("wind", clampf(strength, .0, 1.0))

func textured(mask: Texture2D, tint: Color, bend: float, repeat_scale: float) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = SURFACE
	result.set_shader_parameter("marks", mask)
	result.set_shader_parameter("pigment", tint)
	result.set_shader_parameter("bend", bend)
	result.set_shader_parameter("repeat_scale", repeat_scale)
	return result

func flowing(vertical: bool) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = WATER
	result.set_shader_parameter("ripples", Art.texture("water"))
	result.set_shader_parameter("vertical", vertical)
	if vertical:
		result.set_shader_parameter("spring", Color("#3e8781"))
		result.set_shader_parameter("glint", Color("#9fe2ca"))
	return result
