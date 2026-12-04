extends SceneTree
## Sinal digital sintetizado e entregue pelo mixer em execução.

const CombatAudio = preload("res://art/combat_audio.gd")

var checks := 0
var failures := 0
var output := ""

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
	if output.is_empty() or DirAccess.make_dir_recursive_absolute(output) != OK:
		quit(2)
		return
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, &"TesteDeCaptura")
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(bus, capture)
	var player := AudioStreamPlayer.new()
	player.bus = &"TesteDeCaptura"
	player.volume_db = -11.0
	root.add_child(player)
	var results: Dictionary = {}
	for cue: String in CombatAudio.CUES:
		var stream := CombatAudio._synthesize(cue, CombatAudio.CUES[cue])
		var saved := stream.save_to_wav(output.path_join(cue + ".wav"))
		check(saved == OK and stream.get_length() > .10 and stream.get_length() < .32, cue + " tem duração prevista e WAV válido")
		capture.clear_buffer()
		player.stream = stream
		player.play()
		await player.finished
		await create_timer(.035).timeout
		var frames := capture.get_buffer(capture.get_frames_available())
		var levels := measure(frames)
		results[cue] = levels
		check(frames.size() >= roundi(stream.get_length() * AudioServer.get_mix_rate() * .70)
			and float(levels.peak) > .015 and float(levels.peak) < .99, cue + " chega ao mixer com sinal e sem saturação")
		print("%s · %d quadros · pico %.2f dBFS · RMS %.2f dBFS" % [
			cue, frames.size(), linear_to_db(levels.peak), linear_to_db(levels.rms)])
	var report := FileAccess.open(output.path_join("mixagem.json"), FileAccess.WRITE)
	if report != null:
		report.store_string(JSON.stringify({"driver": AudioServer.get_driver_name(), "device": AudioServer.output_device, "cues": results}, "\t"))
		report.close()
	else:
		failures += 1
	player.queue_free()
	await process_frame
	AudioServer.remove_bus(bus)
	print("Mixer %s · %d/%d verificações" % [AudioServer.get_driver_name(), checks - failures, checks])
	quit(int(failures > 0))

static func measure(frames: PackedVector2Array) -> Dictionary:
	var square := .0
	var peak := .0
	for frame in frames:
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
		square += frame.length_squared()
	return {"frames": frames.size(), "peak": peak, "rms": sqrt(square / maxf(1.0, 2.0 * frames.size()))}

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ", label)
