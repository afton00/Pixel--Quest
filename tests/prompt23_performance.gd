extends SceneTree
## Percurso repetível em Godot. O tempo é de parede e inclui a execução do motor.

const Game = preload("res://client/main.tscn")
const Cue = preload("res://combat/creatures/telegraph.gd")
const Audio = preload("res://art/combat_audio.gd")
const Demo = preload("res://tools/animation_laboratory/demo.gd")

const CASES := [
	["vale-noite", 0, 682.0],
	["floresta-chuva", 4, 503.0],
	["cisterna", 9, 682.0],
	["arena-avisos", 10, 503.0],
]
const PROFILES := ["econômico", "equilibrado", "detalhado"]

var game: Node3D
var overlay: Node3D
var duration := 15
var output := ""
var require_hardware := false
var reduced_motion := false
var only_scenario := ""
var failures := 0
var data: Array[Dictionary] = []

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--segundos="):
			duration = clampi(int(arg.trim_prefix("--segundos=")), 3, 1800)
		elif arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
		elif arg == "--exigir-hardware":
			require_hardware = true
		elif arg == "--reduzir-movimento":
			reduced_motion = true
		elif arg.begins_with("--somente="):
			only_scenario = arg.trim_prefix("--somente=")
	if DisplayServer.get_name() == "headless" or output.is_empty() or DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(2)
		return
	var adapter := RenderingServer.get_video_adapter_name()
	var lower := adapter.to_lower()
	var software := lower.contains("llvmpipe") or lower.contains("softpipe") or lower.contains("swiftshader") or lower.contains("software")
	print("Adaptador: ", adapter, " · método ", RenderingServer.get_current_rendering_method(),
		" · áudio ", AudioServer.get_driver_name(), " · saída ", AudioServer.output_device)
	if require_hardware and (software or adapter.is_empty() or AudioServer.get_driver_name() == "Dummy"):
		printerr("FAIL: o ensaio requer um adaptador gráfico e uma saída de áudio diferentes dos atuais")
		quit(3)
		return
	set_meta("nexoria_animation_demo", true)
	game = Game.instantiate()
	root.add_child(game)
	if reduced_motion:
		game.hud.preferences.motion = false
		game.hud.preferences.combat_motion = false
		game.hud.preferences.combat_fx = false
	var demo: Demo = game.animation_demo
	demo.visible = false
	for profile in 3:
		game.pixel_render.apply_profile(profile, false)
		for row in CASES:
			if only_scenario.is_empty() or row[0] == only_scenario:
				await measure(profile, row)
	if data.is_empty():
		quit(2)
		return
	var file := FileAccess.open(output.path_join("medicoes.json"), FileAccess.WRITE)
	if file == null:
		failures += 1
	else:
		file.store_string(JSON.stringify({"adapter": adapter, "method": RenderingServer.get_current_rendering_method(),
			"software_known": software, "audio_driver": AudioServer.get_driver_name(), "audio_output": AudioServer.output_device,
			"size": [root.size.x, root.size.y], "seconds_per_case": duration, "reduced_motion": reduced_motion, "cases": data}, "\t"))
		file.close()
	print("Amostras sustentadas: %d/%d cenários" % [data.size() - failures, data.size()])
	quit(int(failures > 0))

func measure(profile: int, row: Array) -> void:
	if is_instance_valid(overlay):
		overlay.queue_free()
	var demo: Demo = game.animation_demo
	demo.clock = row[2]
	demo.visit(row[1])
	var actor: CharacterBody3D = game.session.own_player()
	if row[0] == "arena-avisos":
		build_busy_arena(actor.global_position)
	await create_timer(1.0).timeout
	Audio.play(game, "block", actor.global_position)
	var frames: Array[float] = []
	var draws := 0
	var peak_memory := 0.0
	var start := Time.get_ticks_usec()
	var last := start
	while last - start < duration * 1_000_000:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frames.append(float(now - last) / 1000.0)
		last = now
		draws += int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		peak_memory = maxf(peak_memory, Performance.get_monitor(Performance.MEMORY_STATIC))
		if is_instance_valid(overlay) and row[0] == "arena-avisos":
			overlay.global_position = Vector3(actor.global_position.x, maxf(.10, actor.global_position.y), actor.global_position.z)
			for mark: Cue in overlay.get_children():
				mark.set_remaining(3.0 - fposmod(float(now - start) / 1000000.0, 3.0), 3.0)
	frames.sort()
	var fps := frames.size() * 1_000_000.0 / (last - start)
	var info := {"profile": PROFILES[profile], "scenario": row[0], "frames": frames.size(),
		"duration_seconds": (last - start) / 1_000_000.0, "fps": fps,
		"p50_ms": percentile(frames, .50), "p95_ms": percentile(frames, .95), "p99_ms": percentile(frames, .99),
		"max_ms": frames[-1], "draws": float(draws) / frames.size(), "managed_peak_mib": peak_memory / 1048576.0}
	data.append(info)
	print("%s / %s · %.2f FPS · p95 %.2f ms · %d quadros" % [info.profile, info.scenario, fps, info.p95_ms, info.frames])
	var captured := root.get_texture().get_image()
	if frames.size() < 2 or not is_finite(fps) or captured.is_empty() or captured.save_jpg(output.path_join("%d-%s.jpg" % [profile, row[0]]), .93) != OK:
		failures += 1

func build_busy_arena(at: Vector3) -> void:
	overlay = Node3D.new()
	game.add_child(overlay)
	overlay.global_position = Vector3(at.x, maxf(.10, at.y), at.z)
	var forms := Cue.FORMS
	for index in 12:
		var angle := float(index) * TAU / 12.0
		var spot := Vector3(sin(angle), 0, cos(angle)) * (2.0 if index % 2 else 3.3)
		var shape: String = forms[index % forms.size()]
		var cue := Cue.new()
		overlay.add_child(cue)
		var width: float = 1.05 if shape == "ring" else .52
		cue.display({"at": spot + Vector3.UP * index * .003, "heading": Vector3(sin(angle), 0, cos(angle)),
			"shape": shape, "reach": 2.4, "width": width, "color": "#ff9b58", "duration": 3.0}, Vector3.ZERO)

static func percentile(frames: Array[float], p: float) -> float:
	return frames[clampi(ceili(frames.size() * p) - 1, 0, frames.size() - 1)]
