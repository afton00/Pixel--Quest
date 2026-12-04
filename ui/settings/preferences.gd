extends RefCounted

const PATH := "user://interface_nexoria.cfg"
const VIDEO_PATH := "user://aparencia.cfg"
const RESOLUTIONS := [Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1920, 1080), Vector2i(2560, 1080)]
const FPS_LIMITS := [0, 30, 60, 120]
const DEFAULTS := {"fullscreen": false, "resolution": -1, "fps": 0, "volume": 100,
	"motion": true, "combat_motion": true, "combat_fx": true, "typing": true, "heading": false, "map_zoom": 100, "text_size": 16,
	"hud_scale": 100, "hud_opacity": 100}

static func load_values() -> Dictionary:
	var file := ConfigFile.new()
	file.load(PATH)
	var values := DEFAULTS.duplicate()
	for key: String in values:
		var value: Variant = file.get_value("interface", key, values[key])
		if typeof(value) == typeof(values[key]):
			values[key] = value
	values.resolution = clampi(values.resolution, -1, RESOLUTIONS.size() - 1)
	values.fps = values.fps if values.fps in FPS_LIMITS else 0
	values.volume = clampi(values.volume, 0, 100)
	values.map_zoom = clampi(values.map_zoom, 100, 180)
	values.text_size = clampi(values.text_size, 16, 22)
	values.hud_scale = clampi(values.hud_scale, 80, 100)
	values.hud_opacity = clampi(values.hud_opacity, 65, 100)
	return values

static func apply(values: Dictionary) -> void:
	if not "--max-fps" in OS.get_cmdline_args():
		Engine.max_fps = values.fps
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, values.volume == 0)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(values.volume / 100.0, 0.001)))
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	if not values.fullscreen and values.resolution >= 0:
		var target: Vector2i = RESOLUTIONS[values.resolution]
		if DisplayServer.window_get_size() != target:
			DisplayServer.window_set_size(target)

static func save(values: Dictionary) -> Error:
	var file := ConfigFile.new()
	for key: String in values:
		file.set_value("interface", key, values[key])
	return file.save(PATH)

static func video() -> Vector2i:
	var file := ConfigFile.new()
	file.load(VIDEO_PATH)
	var profile: Variant = file.get_value("visual", "perfil", 1)
	return Vector2i(clampi(profile, 0, 2) if profile is int else 1, int(file.get_value("visual", "dithering", false) == true))

static func save_video(profile: int, dots: bool) -> Error:
	var file := ConfigFile.new()
	file.set_value("visual", "perfil", profile)
	file.set_value("visual", "dithering", dots)
	return file.save(VIDEO_PATH)


static func configure_navigation() -> void:
	var mapping := {&"ui_up": JOY_BUTTON_DPAD_UP, &"ui_down": JOY_BUTTON_DPAD_DOWN,
			&"ui_left": JOY_BUTTON_DPAD_LEFT, &"ui_right": JOY_BUTTON_DPAD_RIGHT,
			&"ui_accept": JOY_BUTTON_A, &"ui_cancel": JOY_BUTTON_B}
	for action: StringName in mapping:
		bind_button(action, mapping[action])

static func bind_button(action: StringName, index: JoyButton) -> void:
	var button := InputEventJoypadButton.new()
	button.button_index = index
	if not InputMap.action_has_event(action, button):
		InputMap.action_add_event(action, button)
