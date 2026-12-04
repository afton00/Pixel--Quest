extends Node3D

const Weather = preload("res://world/regional_weather.gd")
const Geo = preload("res://world/geometry.gd")
const Art = preload("res://art/surfaces.gd")
const CameraRig = preload("res://client/follow_camera.gd")
const PixelRender = preload("res://art/pixel_render.gd")
const STONE := Color("#8c927b")
const INK := Color("#345553")
const MOSS := Color("#78915a")

var weather: Weather
var camera: CameraRig
var renderer: PixelRender
var leaves: Array[Node3D] = []
var _time := 0.0
var _water: ShaderMaterial

func build(showcase: bool = false) -> void:
	var atmosphere := WorldEnvironment.new()
	atmosphere.environment = Environment.new()
	atmosphere.environment.background_mode = Environment.BG_COLOR
	add_child(atmosphere)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -38, 0)
	sun.shadow_enabled = true
	add_child(sun)
	camera = CameraRig.new()
	add_child(camera)
	camera.size = 8.25
	camera.zoom_target = 8.25
	camera.focus(Vector3(-1.15, -.37, 1.35), 1.0)
	renderer = PixelRender.new()
	add_child(renderer)
	weather = Weather.new()
	add_child(weather)
	weather.configure(atmosphere, sun)
	var geo := Geo.new()
	if showcase:
		var floor := geo.box(self, Vector3(0, -.14, 0), Vector3(26, .15, 26), Color("#39484b"))
		floor.material_override = Art.material(Color("#39484b"), "stone", true)
		var plinth := geo.cylinder(self, Vector3(0, -.034, 0), 3.25, .068, Color("#596a67"), 12)
		plinth.material_override = Art.material(Color("#596a67"), "paving", true)
		return
	var foundation := geo.box(self, Vector3(0, -.36, 0), Vector3(20, .67, 17), INK)
	foundation.material_override = Art.material(INK, "stone", true)
	for x in range(-6, 7):
		for z in range(-6, 6):
			var at := Vector3(x * .92, -.06, z * .92)
			var tint := STONE.darkened(float(posmod(x * 13 + z * 76, 5)) * .042)
			if absi(x) == 6 or z in [-6, 5]:
				tint = MOSS.darkened(float(posmod(x * 31 + z * 52, 7)) * .035)
			if z in [3, 4] and x in range(-5, 6):
				continue
			var tile := geo.box(self, at, Vector3(.898, .12, .898), tint)
			tile.material_override = Art.material(tint, "paving", true)
	var stream := geo.box(self, Vector3(0, -.020, 3.22), Vector3(10.11, .045, 1.80), Color("#579f9c"))
	_water = Art.water(0.0, 5.0, Color("#274c51"), Color("#7ec5a5"))
	_water.set_shader_parameter("current", Vector2(.24, .03))
	stream.material_override = _water
	for x: int in [-5, -4, -3, 3, 4, 5]:
		for z: int in [-4, -2]:
			_plant(geo, Vector3(float(x) * .89, 0, float(z) + x * .14))
	for x: float in [-4.8, 4.8]:
		var trunk := geo.box(self, Vector3(x, .68, -2.5), Vector3(.38, 1.49, .39), Color("#9e7856"))
		trunk.material_override = Art.material(Color("#9e7856"), "bark", true)
		var crown := Node3D.new()
		add_child(crown)
		crown.position = Vector3(x, 1.32, -2.5)
		for index in range(6):
			var offset := Vector3(cos(index * TAU / 6.0) * .49, float(index % 3) * .19, sin(index * TAU / 6.0) * .48)
			var block := geo.box(crown, offset, Vector3(.92, .7, .91), MOSS)
			block.material_override = Art.material(MOSS.lightened(index * .031), "leaves", true)
		leaves.append(crown)

func _plant(geo: RefCounted, at: Vector3) -> void:
	var tuft := Node3D.new()
	add_child(tuft)
	tuft.position = at
	for index in 3:
		var blade: MeshInstance3D = geo.box(tuft, Vector3((index - 1) * .12, .21, index * .06),
			Vector3(.075, .38 - .04 * index, .075), MOSS)
		blade.rotation.z = (index - 1) * .35
		blade.material_override = Art.material(MOSS.lightened(index * .07), "leaves", true)
	leaves.append(tuft)

func tick(delta: float, condition: int, hour: float) -> void:
	_time += delta
	var epoch := _time + hour * 30.0
	var weather_set := Weather.sample(epoch)
	weather_set.hour = hour
	weather_set.sky = Color("#7e9b9d")
	weather_set.wind = [.23, .88, .72, .16][condition]
	weather_set.rain = 0.88 if condition == 2 else 0.0
	weather_set.fog = .052 if condition == 3 else .011
	weather.visual_quality = renderer.profile
	weather.update_view(Weather.FOREST, Vector3.ZERO, epoch, delta, weather_set)
	for index in leaves.size():
		leaves[index].rotation.x = sin(_time * 2.2 + index * .75) * .10 * weather.wind_strength
		leaves[index].rotation.z = cos(_time * 2.75 + index * .41) * .13 * weather.wind_strength
