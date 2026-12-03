extends CanvasLayer

const Look = preload("res://ui/components/hud_theme.gd")
const VALLEY = preload("res://assets/ui/chronicle/valley.png")
const FOREST = preload("res://assets/ui/chronicle/forest.png")

signal failed

func travel(tree: SceneTree, path: String, title: String) -> void:
	if DisplayServer.get_name() == "headless":
		if tree.change_scene_to_file(path) != OK:
			failed.emit()
		queue_free()
		return
	layer = 90
	tree.root.add_child(self)
	var cover := ColorRect.new()
	cover.color = Color("#101a20")
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(cover)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(center)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Look.pixel_frame(24))
	center.add_child(card)
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 365
	stack.add_theme_constant_override("separation", 12)
	card.add_child(stack)
	stack.add_child(Look.image(FOREST if path.ends_with("entry.tscn") else VALLEY, 200))
	stack.add_child(Look.title(title, 29, Look.IVORY, HORIZONTAL_ALIGNMENT_CENTER))
	stack.add_child(Look.title("Use E perto de um marco para descobrir o que ele revela.", 14, Look.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var meter := ProgressBar.new()
	meter.show_percentage = false
	meter.custom_minimum_size.y = 10
	stack.add_child(meter)
	var result := ResourceLoader.load_threaded_request(path)
	if result != OK:
		failed.emit()
		queue_free()
		return
	var progress: Array = []
	await tree.process_frame
	var status := ResourceLoader.load_threaded_get_status(path, progress)
	while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		meter.value = float(progress[0]) * 100.0 if not progress.is_empty() else 0.0
		await tree.process_frame
		status = ResourceLoader.load_threaded_get_status(path, progress)
	if status == ResourceLoader.THREAD_LOAD_LOADED:
		var scene := ResourceLoader.load_threaded_get(path) as PackedScene
		if tree.change_scene_to_packed(scene) == OK:
			await tree.scene_changed
			queue_free()
			return
	failed.emit()
	queue_free()
