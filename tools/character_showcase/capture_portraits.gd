extends SceneTree

const Resident = preload("res://characters/npcs/resident_rig.gd")
const Residents = preload("res://characters/npcs/residents.tres")
const IDS := ["iara", "miro", "ayla"]

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var output := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
	if DisplayServer.get_name() == "headless" or output.is_empty() or DirAccess.make_dir_recursive_absolute(output) != OK:
		printerr("Use uma janela e --output=/diretório.")
		quit(2)
		return
	var portrait := SubViewport.new()
	portrait.size = Vector2i(144, 144)
	portrait.own_world_3d = true
	portrait.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(portrait)
	var atmosphere := WorldEnvironment.new()
	atmosphere.environment = Environment.new()
	atmosphere.environment.background_mode = Environment.BG_COLOR
	atmosphere.environment.background_color = Color("#34494b")
	atmosphere.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.environment.ambient_light_color = Color("#e5dfd0")
	atmosphere.environment.ambient_light_energy = .64
	portrait.add_child(atmosphere)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, 32, 0)
	light.light_color = Color("#ffe7d2")
	light.light_energy = .94
	portrait.add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = .64
	portrait.add_child(camera)
	camera.make_current()
	for id in IDS:
		var model := Resident.new()
		portrait.add_child(model)
		model.build(Residents.campaign_member(id))
		model.tool.hide()
		var point := model.head.global_position + Vector3.UP * .14
		camera.position = point + Vector3(.46, .15, 1.52)
		camera.look_at(point)
		await RenderingServer.frame_post_draw
		var result := portrait.get_texture().get_image().save_png(output.path_join(id + ".png"))
		print("Retrato %s · %s" % [id, error_string(result)])
		if result != OK:
			quit(1)
			return
		model.free()
	quit()
