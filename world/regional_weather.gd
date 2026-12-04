extends Node3D

const AtmosphereBits = preload("res://world/ambience/atmosphere_particles.gd")
const Survey = preload("res://education/field/regional_survey.gd")
const Layout = preload("res://world/frontier/layout.gd")
const AmbientActors = preload("res://world/forest_ambient_actors.gd")
const FOREST := "primordial_forest"
const DAY_SECONDS := 720.0
const WEATHER_SECONDS := 180.0
const WEATHER_TRANSITION := 14.0
const WEATHER := ["clear", "breeze", "rain", "mist"]
const EVENTS := ["wildlife_roams", "wildlife_roams", "shelter", "mist_watch"]
const WATERS := [0.0, 0.0, 1.0, 0.0]
const FOG := [0.009, 0.011, 0.024, 0.051]
const WINDS := [0.20, 0.87, 0.65, 0.14]
const REFUGES := [0.0, 0.0, 1.0, 0.47]
const DROP_COUNT := 134
const MOTE_COUNT := 35

var wind_strength: float = 0.0
var visual_quality := 2
var lightning_allowed := true
var _air: AtmosphereBits
var _original_shadow := true
var _view_epoch := -INF
var _view_region := ""
var _view_blend: Dictionary = {}
var _environment: WorldEnvironment
var _sun: DirectionalLight3D
var _original_atmosphere: Environment
var _original_sun_rotation := Vector3.ZERO
var _original_sun_color := Color.WHITE
var _original_sun_energy: float
var _atmosphere: Environment
var _actors: AmbientActors
var _rain: MultiMeshInstance3D
var _motes: MultiMeshInstance3D
var _drop_offsets := PackedVector3Array()
var _mote_offsets := PackedVector3Array()
var _snow_render := false

func configure(environment: WorldEnvironment, sun: DirectionalLight3D) -> void:
	_deactivate()
	_environment = environment
	_sun = sun

## Each 12 real minutes carry one day. The weather slot rotates by one position each day.
## An epoch comes from the game clock. It never depends on local frame rate or visit order.
static func sample(epoch: float) -> Dictionary:
	if not is_finite(epoch):
		epoch = 0.0
	var day := _weather_day(epoch)
	var slot := _weather_slot(epoch, day)
	var previous := _weather_slot(epoch - WEATHER_SECONDS, _weather_day(epoch - WEATHER_SECONDS))
	var blend := smoothstep(0.0, WEATHER_TRANSITION, fposmod(epoch, WEATHER_SECONDS))
	return {
		"hour": fposmod(epoch, DAY_SECONDS) * 24.0 / DAY_SECONDS,
		"weather": WEATHER[slot], "event": EVENTS[slot],
		"wind": lerpf(WINDS[previous], WINDS[slot], blend),
		"rain": lerpf(WATERS[previous], WATERS[slot], blend),
		"fog": lerpf(FOG[previous], FOG[slot], blend),
		"shelter": lerpf(REFUGES[previous], REFUGES[slot], blend),
	}

static func _weather_day(epoch: float) -> int:
	return floori(epoch / DAY_SECONDS)

static func _weather_slot(epoch: float, day: int) -> int:
	return posmod(floori(fposmod(epoch, DAY_SECONDS) / WEATHER_SECONDS) + day, WEATHER.size())

static func sample_for(region_id: String, epoch: float, elevation: float = 0.0) -> Dictionary:
	if region_id in [FOREST, "awakening_valley", "knowledge_academy"]:
		return sample(epoch)
	if region_id == "tide_cistern" or region_id.begins_with("dungeon"):
		var cellar := sample(epoch)
		cellar.merge({"vault": true, "rain": 0.0, "wind": .08, "fog": .016, "weather": "cave"}, true)
		return cellar
	var field := Survey.layout_for(region_id)
	if field == null:
		return {}
	var state := sample(epoch)
	var clock := epoch if is_finite(epoch) else 0.0
	var phase := _weather_slot(clock, _weather_day(clock))
	var previous_epoch := clock - WEATHER_SECONDS
	var previous_phase := _weather_slot(previous_epoch, _weather_day(previous_epoch))
	var previous := state.duplicate()
	_frontier_weather(previous, field, previous_phase, elevation)
	_frontier_weather(state, field, phase, elevation)
	var blend := smoothstep(0.0, WEATHER_TRANSITION, fposmod(clock, WEATHER_SECONDS))
	for metric: String in ["rain", "wind", "fog", "shelter"]:
		state[metric] = lerpf(float(previous[metric]), float(state[metric]), blend)
	# Preserve the outgoing precipitation type while its intensity fades.
	if blend < .5:
		state.weather = previous.weather
		state.snow = previous.snow
	return state

static func _frontier_weather(state: Dictionary, field: Layout, phase: int, elevation: float) -> void:
	state["snow"] = false
	state["sky"] = field.ground_color.lerp(Color("#879bad"), .45)
	match field.biome:
		Layout.Biome.ALPINE:
			state.sky = Color("#97b6c9")
			if phase in [1, 2] and elevation >= 9.0:
				state.weather = "snow"
				state.snow = true
				state.rain = .79 if phase == 2 else .44
				state.shelter = .78 if phase == 2 else .40
				state.fog = .035
			elif phase == 0 and state.hour < 7.0:
				state.weather = "frost"
		Layout.Biome.WETLAND:
			state.sky = Color("#728c80")
			if phase == 2:
				state.weather = "storm"
				state.wind = .93
				state.fog = .047
				state.shelter = 1.0
			else:
				var hour := float(state.hour)
				var dawn_mist := maxf(smoothstep(22.7, 24.0, hour), 1.0 - smoothstep(7.4, 8.0, hour))
				var mist := 1.0 if phase == 0 else dawn_mist
				if mist > .5:
					state.weather = "mist"
				state.fog = lerpf(float(state.fog), .058, mist)
		Layout.Biome.CANYON:
			state.sky = Color("#b58b7f")
			state.rain = 0.0
			if phase in [1, 2]:
				state.weather = "dust"
				state.fog = .045
				state.wind = .89
				state.shelter = .69
		_:
			if phase == 2 and field.biome == Layout.Biome.WOODLAND:
				state.weather = "storm"
				state.wind = .92
				state.fog = .034
				state.shelter = .94

static func sample_urban(plan: Resource, epoch: float) -> Dictionary:
	var state := sample(epoch)
	state["sky"] = plan.earth.lerp(Color("#859ab2"), .51)
	if plan.style == "cave":
		state.weather = "cave"
		state.rain = 0.0
		state.wind = .0
		state.shelter = 0.0
		state.fog = .017
		state["vault"] = true
	return state

func update_view(region_id: String, focus: Vector3, epoch: float, delta: float, override: Dictionary = {}) -> void:
	var state := override if not override.is_empty() else sample_for(region_id, epoch, focus.y)
	if state.is_empty():
		_deactivate()
		return
	if _atmosphere == null and not _activate():
		return
	if not is_finite(epoch):
		epoch = 0.0
	state = state.duplicate()
	var continuous := region_id == _view_region and absf(epoch - _view_epoch) < 1.5
	_view_epoch = epoch
	_view_region = region_id
	var blend := 1.0 - exp(-3.8 * delta) if continuous else 1.0
	for key: String in ["wind", "rain", "fog"]:
		state[key] = lerpf(float(_view_blend.get(key, state[key])), float(state[key]), blend)
		_view_blend[key] = state[key]
	wind_strength = state.wind
	_update_lighting(state)
	_update_rain(focus, epoch, state)
	_update_motes(focus, epoch, state)
	_air.update(focus, epoch, delta, region_id, state, visual_quality, lightning_allowed)
	_sun.shadow_enabled = _original_shadow and (visual_quality > 0 or not state.get("vault", false))
	_actors.visible = region_id == FOREST
	if _actors.visible:
		_actors.update_nearby(focus, epoch, state.shelter, state.hour)

func _activate() -> bool:
	if not is_instance_valid(_environment) or _environment.environment == null or not is_instance_valid(_sun):
		return false
	_original_atmosphere = _environment.environment
	_atmosphere = _original_atmosphere.duplicate() as Environment
	_atmosphere.background_mode = Environment.BG_COLOR
	_atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_atmosphere.fog_enabled = true
	_environment.environment = _atmosphere
	_original_sun_rotation = _sun.rotation_degrees
	_original_sun_color = _sun.light_color
	_original_sun_energy = _sun.light_energy
	_original_shadow = _sun.shadow_enabled
	_air = AtmosphereBits.new()
	add_child(_air)
	_actors = AmbientActors.new()
	_actors.name = "FaunaETurno"
	add_child(_actors)
	_rain = _make_batch("Chuva", DROP_COUNT, Color("#b7dbec76"))
	_motes = _make_batch("FolhasAoVento", MOTE_COUNT, Color("#d6b764aa"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 480117
	_drop_offsets = _offsets(rng, DROP_COUNT)
	_mote_offsets = _offsets(rng, MOTE_COUNT)
	return true

func _deactivate() -> void:
	_view_blend.clear()
	wind_strength = 0.0
	if _atmosphere == null:
		return
	_restore_lighting()
	for effect: Node3D in [_actors, _rain, _motes, _air]:
		remove_child(effect)
		effect.queue_free()
	_actors = null
	_air = null
	_rain = null
	_motes = null
	_drop_offsets.clear()
	_mote_offsets.clear()
	_atmosphere = null
	_original_atmosphere = null
	wind_strength = 0.0
	_snow_render = false

func _exit_tree() -> void:
	if _atmosphere != null:
		_restore_lighting()

func _restore_lighting() -> void:
	if is_instance_valid(_environment):
		_environment.environment = _original_atmosphere
	if is_instance_valid(_sun):
		_sun.rotation_degrees = _original_sun_rotation
		_sun.light_color = _original_sun_color
		_sun.light_energy = _original_sun_energy
		_sun.shadow_enabled = _original_shadow

func _update_lighting(state: Dictionary) -> void:
	if state.get("vault", false):
		_atmosphere.background_color = Color("#202036")
		_atmosphere.ambient_light_color = Color("#969bbb")
		_atmosphere.ambient_light_energy = .60
		_atmosphere.fog_density = state.fog
		_atmosphere.fog_light_color = Color("#342748")
		_sun.light_color = Color("#bec5f4")
		_sun.light_energy = .39
		_sun.rotation_degrees = Vector3(-55.0, -36.0, 0.0)
		return
	var solar_angle := (float(state.hour) - 6.0) * TAU / 24.0
	var altitude := sin(solar_angle)
	var daylight := smoothstep(-0.20, 0.46, altitude)
	var twilight := 1.0 - smoothstep(0.08, 0.43, absf(altitude))
	var precipitation := float(state.rain)
	var obscurance := clampf((float(state.fog) - 0.02) / 0.031, 0.0, 1.0)
	var overcast := maxf(precipitation * 0.64, obscurance * 0.43)
	_atmosphere.background_color = Color("#17243b").lerp(state.get("sky", Color("#698b86")), daylight).lerp(Color("#b87d63"), twilight * 0.46)
	_atmosphere.ambient_light_color = Color("#839dcc").lerp(Color("#b4caaa"), daylight).lerp(Color("#91a9b8"), overcast)
	_atmosphere.ambient_light_energy = lerpf(0.57, 0.84, daylight)
	if state.has("sky"):
		var fog_day: Color = state.sky
		_atmosphere.ambient_light_color = Color("#8597bb").lerp(fog_day.lerp(Color("#adbdb0"), .52), daylight)
		_atmosphere.ambient_light_energy = lerpf(.46, .59, daylight)
	_atmosphere.fog_density = state.fog
	_atmosphere.fog_light_color = Color("#283958").lerp(Color("#8ba991"), daylight).lerp(Color("#7c979c"), overcast)
	_sun.light_color = Color("#9fb8f0").lerp(Color("#ffe1ac"), daylight).lerp(Color("#ffc08d"), twilight * 0.5)
	_sun.light_energy = lerpf(0.26, 0.84 if state.has("sky") else .98, daylight) * (1.0 - overcast * 0.55)
	_sun.rotation_degrees = Vector3(lerpf(-30.0, -63.0, maxf(0.0, altitude)), -42.0 - 24.0 * cos(solar_angle), 0.0)

func _update_rain(focus: Vector3, epoch: float, state: Dictionary) -> void:
	var count := floori(DROP_COUNT * float(state.rain) * _particle_scale())
	_rain.visible = count > 0
	if not _rain.visible:
		return
	_rain.multimesh.visible_instance_count = count
	var anchor := _weather_origin(focus)
	_rain.global_position = anchor
	var snow: bool = state.get("snow", false)
	if snow != _snow_render:
		_snow_render = snow
		var pigment := _rain.material_override as StandardMaterial3D
		pigment.albedo_color = Color("#e8f4fbbb") if snow else Color("#b7dbec76")
	var motion := Vector3(-wind_strength * 1.65, -1.5 if snow else -7.5, 0.45)
	var lean := Basis(Vector3.FORWARD, -wind_strength * 0.24)
	var shapes: Array[Basis] = []
	for index in range(3):
		shapes.append(lean.scaled(Vector3.ONE * (.045 + index * .013) if snow else Vector3(0.021, 0.24 + float(index) * 0.064, 0.020)))
	var hidden := lean.scaled(Vector3.ZERO)
	for index in range(count):
		var start := _drop_offsets[index]
		var at := Vector3(fposmod(start.x + epoch * motion.x, 18.0) - 9.0,
			fposmod(start.y + epoch * motion.y, 6.7), fposmod(start.z + epoch * motion.z, 18.0) - 9.0)
		var world_at := at + anchor
		var under_roof := absf(world_at.x + 3.6) < 1.13 and absf(world_at.z - 84.0) < 0.93 and world_at.y < 2.3
		_rain.multimesh.set_instance_transform(index, Transform3D(hidden if under_roof else shapes[index % 3], at))

func _update_motes(focus: Vector3, epoch: float, state: Dictionary) -> void:
	var count := floori(MOTE_COUNT * wind_strength * (1.0 - float(state.rain)) * _particle_scale())
	_motes.visible = count > 0
	if not _motes.visible:
		return
	_motes.global_position = _weather_origin(focus)
	_motes.multimesh.visible_instance_count = count
	for index in range(count):
		var seed := _mote_offsets[index]
		var at := Vector3(fposmod(seed.x + epoch * 0.68, 18.0) - 9.0,
			0.24 + fposmod(seed.y, 2.4) + sin(epoch * 2.1 + seed.z) * 0.24, fposmod(seed.z + epoch * 0.26, 18.0) - 9.0)
		var size := Vector3(0.080, 0.027, 0.043) if index % 3 == 0 else Vector3(0.045, 0.033, 0.039)
		var turn := Basis(Vector3.BACK, sin(epoch * 3.5 + seed.y) * 1.0)
		_motes.multimesh.set_instance_transform(index, Transform3D(turn.scaled(size), at))

func _particle_scale() -> float:
	return float([.42, .72, 1.0][clampi(visual_quality, 0, 2)])

static func _weather_origin(focus: Vector3) -> Vector3:
	return Vector3(snappedf(focus.x, 2.0), floorf(focus.y) - 0.15, snappedf(focus.z, 2.0))

func _make_batch(id: String, count: int, pigment: Color) -> MultiMeshInstance3D:
	var draw := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = BoxMesh.new()
	batch.instance_count = count
	batch.visible_instance_count = 0
	batch.custom_aabb = AABB(Vector3(-9.5, -0.3, -9.5), Vector3(19.0, 7.4, 19.0))
	var surface := StandardMaterial3D.new()
	surface.albedo_color = pigment
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	draw.name = id
	draw.multimesh = batch
	draw.material_override = surface
	draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(draw)
	return draw

static func _offsets(rng: RandomNumberGenerator, count: int) -> PackedVector3Array:
	var samples := PackedVector3Array()
	for index in range(count):
		samples.append(Vector3(rng.randf_range(0.0, 18.0), rng.randf_range(0.0, 6.7), rng.randf_range(0.0, 18.0)))
	return samples
