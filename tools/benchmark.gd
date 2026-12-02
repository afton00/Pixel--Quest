extends SceneTree

const FRAMES: int = 90
const Cistern = preload("res://world/cistern.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var adapter := RenderingServer.get_video_adapter_name()
	var driver := adapter.to_lower()
	var software := adapter.is_empty() or ["llvmpipe", "softpipe", "swiftshader", "software"].any(
		func(name: String) -> bool: return name in driver)
	print("Adaptador: ", adapter, " | Software: ", software)
	if DisplayServer.get_name() == "headless" or ("--require-hardware" in OS.get_cmdline_user_args() and software):
		printerr("Este teste requer renderização em uma janela e, quando solicitado, GPU física.")
		quit(2)
		return
	var scene: PackedScene = load("res://client/main.tscn")
	var game: Node = scene.instantiate()
	root.add_child(game)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--profile="):
			var profile := arg.trim_prefix("--profile=")
			if not profile.is_valid_int() or not game.pixel_render.apply_profile(profile.to_int(), false):
				printerr("Use --profile=0, --profile=1 ou --profile=2.")
				quit(2)
				return
	print("Perfil: ", game.pixel_render.LABELS[game.pixel_render.profile])
	await create_timer(.65).timeout
	var actor: Node3D = game.session.own_player()
	var cistern := "--cistern" in OS.get_cmdline_user_args()
	actor.position = Cistern.ENTRY + Vector3(0, 0, -3.0) if cistern else Vector3(-1.51, 0.0, 1.0)
	for warmup in range(12):
		await RenderingServer.frame_post_draw
	var durations: Array[float] = []
	var last := Time.get_ticks_usec()
	for sample in range(FRAMES):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		durations.append((now - last) / 1000.0)
		last = now
	durations.sort()
	var sum: float = 0.0
	for duration in durations:
		sum += duration
	print("%s · %d quadros · %.2f FPS · p95 %.2f ms · %d chamadas de desenho" %
		["Cisterna" if cistern else "Pátio", FRAMES, FRAMES * 1000.0 / sum, durations[ceili(FRAMES * .95) - 1],
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			var written := root.get_texture().get_image().save_png(arg.trim_prefix("--capture="))
			if written != OK:
				printerr("Falha ao salvar a captura.")
				quit(1)
				return
	quit()
