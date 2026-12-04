extends Node3D
## Temporary visual form and local lighting, driven by the server's accepted ultimate cue.

const Spell = preload("res://characters/animation/spell_motion.gd")
const Geo = preload("res://world/geometry.gd")

var age := 0.0
var duration := .0
var _pieces: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _mantle: Node3D
var _shape := ""
var _scale := 1.0

func build(id: String, window: float, density: float, form: bool) -> void:
	var spec: Array = Spell.ULTIMATES[id]
	var tint := Color(spec[1])
	duration = clampf(window, .80, 4.0) if form else .68
	_shape = spec[4]
	_scale = 1.0 if form else 2.1
	var amount := maxi(2, ceili(float(spec[2]) * density))
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for index in amount:
		var dims := dimensions()
		var accent := Geo.new().box(self, Vector3.ZERO, dims, tint)
		accent.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		accent.material_override = material
		_pieces.append(accent)
	if form:
		_build_mantle(tint)
	if form and density > .5:
		_light = OmniLight3D.new()
		add_child(_light)
		_light.light_energy = 0.0
		_light.light_color = tint
		_light.omni_range = 3.6
	_animate()

func _build_mantle(tint: Color) -> void:
	_mantle = Node3D.new()
	add_child(_mantle)
	var material := StandardMaterial3D.new()
	material.albedo_color = tint.darkened(.28)
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = .32
	var length := .48 if _shape in ["arrow", "arc", "leaves", "blades", "stars"] else .29
	var breadth := .24 if _shape in ["fortress", "cogs", "spires"] else .13
	for side in [-1, 1]:
		var crest := Geo.new().box(_mantle, Vector3(side * .32, .02, .015), Vector3(breadth, length, .17), tint)
		crest.material_override = material
		crest.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crest.rotation = Vector3(-.22, side * .18, -side * (.63 if length > .4 else .27))
		var tip := Geo.new().box(_mantle, Vector3(side * .47, length * .36, .035), Vector3(breadth * .61, length * .46, .14), tint)
		tip.material_override = material
		tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tip.rotation.z = -side * .64
	var crown := Geo.new().box(_mantle, Vector3(0,.58,0), dimensions() * 1.5, tint)
	crown.material_override = material
	crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crown.rotation.z = PI * .25

func dimensions() -> Vector3:
	match _shape:
		"arrow", "spires", "blades": return Vector3(.08,.36,.075)
		"arc", "clock": return Vector3(.061,.23,.06)
		"fortress", "cogs": return Vector3(.16,.22,.12)
		"leaves": return Vector3(.12,.22,.035)
		"ampoules": return Vector3(.071,.15,.07)
	return Vector3(.10,.10,.10)

func _process(delta: float) -> void:
	age += delta
	if age >= duration:
		queue_free()
	else:
		_animate()

func _animate() -> void:
	var envelope := smoothstep(.0,.16,age) * (1.0 - smoothstep(duration * .64,duration,age))
	var wave := age * (1.80 if _shape == "clock" else 3.9)
	for index in _pieces.size():
		var angle := TAU * index / _pieces.size() + wave
		var point := Vector3(sin(angle), 0, cos(angle))
		var altitude := .91 + .18 * sin(angle * 2.0 + wave) if _scale == 1.0 else maxf(.07, .34 * envelope)
		var radius := (.55 + envelope * .27) if _scale == 1.0 else .54 + age * 3.6
		if _shape in ["arrow", "blades"]:
			altitude += sin(angle) * .39
		elif _shape in ["stars", "arc"]:
			altitude += absf(sin(angle * .5)) * .40
		if _scale > 1.0:
			match _shape:
				"clock", "cogs": radius *= .82 + .18 * (index % 2)
				"fortress", "spires": altitude += envelope * (.22 + .12 * (index % 3))
				"ampoules", "leaves": altitude += envelope * (.20 + sin(angle) * .18)
		var part := _pieces[index]
		part.position = point * radius + Vector3.UP * altitude
		part.rotation = Vector3(.14 * sin(wave + index), angle, angle * .5 if _shape == "stars" else .35 * envelope)
		part.scale = Vector3.ONE * maxf(.001, envelope * (1.0 if _scale == 1.0 else 1.5))
	if is_instance_valid(_light):
		_light.position.y = 1.22
		_light.light_energy = .67 * envelope
	if is_instance_valid(_mantle):
		var hero := get_parent()
		_mantle.rotation.y = hero.visuals.rotation.y
		_mantle.position.y = 1.16 + .028 * sin(wave)
		_mantle.scale = Vector3.ONE * maxf(.001, envelope)
