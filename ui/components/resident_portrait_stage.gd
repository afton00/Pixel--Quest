extends SubViewport

const Rig = preload("res://characters/npcs/resident_rig.gd")
const Routine = preload("res://characters/npcs/resident_routine.gd")

var model: Rig
var _identity := -1

func _ready() -> void:
	size = Vector2i(128, 128)
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	var backdrop := WorldEnvironment.new()
	backdrop.environment = Environment.new()
	backdrop.environment.background_mode = Environment.BG_COLOR
	backdrop.environment.background_color = Color("#332b38")
	backdrop.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	backdrop.environment.ambient_light_color = Color("#f4d8b7")
	backdrop.environment.ambient_light_energy = .78
	add_child(backdrop)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, 28, 0)
	light.light_color = Color("#ffe6c2")
	light.light_energy = .94
	add_child(light)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 1.04
	add_child(camera)
	camera.position = Vector3(.30, 1.42, 2.2)
	camera.look_at(Vector3(0, 1.04, .0))
	camera.current = true

func display(citizen: Dictionary, cue: Dictionary) -> void:
	if _identity != int(citizen.code):
		_identity = int(citizen.code)
		if model != null:
			remove_child(model)
			model.queue_free()
		model = Rig.new()
		add_child(model)
		model.build(citizen)
	model.performance = cue
	model.cue_age = 0.0

func read_frame(delta: float, reveal: int, speaking: bool) -> void:
	if model == null:
		return
	model.visible_characters = reveal if speaking else 0
	model.cue_age += delta
	model.move_pose(delta, 0.0, Routine.State.TALK if speaking else Routine.State.WALK, 0.0)
