extends MeshInstance3D

const LIFE := .13
const SAMPLE_INTERVAL := 1.0 / 75.0
const MAX_SAMPLES := 9

var _weapon: Node3D
var _tip: Vector3
var _duration := 0.0
var _clock := 0.0
var _last_sample := -INF
var _samples: Array[Vector4] = []
var _scratch := ImmediateMesh.new()
var _color: Color

func begin(holder: Node3D, tip: Vector3, tint: Color) -> void:
	_weapon = holder
	_tip = tip
	_color = tint
	_clock = 0.0
	_last_sample = -INF
	_duration = .16
	_samples.clear()
	_scratch.clear_surfaces()
	if mesh == null:
		mesh = _scratch
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material_override = material
	set_process(true)

func _process(delta: float) -> void:
	_clock += delta
	while not _samples.is_empty() and _clock - _samples[0].w > LIFE:
		_samples.pop_front()
	if _clock < _duration and is_instance_valid(_weapon) and _clock - _last_sample >= SAMPLE_INTERVAL:
		var at := _weapon.to_global(_tip)
		var latest := Vector4(at.x, at.y, at.z, _clock)
		var previous := _samples[-1] if not _samples.is_empty() else latest
		var before := Vector3(previous.x, previous.y, previous.z)
		if at.distance_squared_to(before) > 2.25:
			_samples.clear()
		if _samples.is_empty() or not at.is_equal_approx(before):
			_samples.append(latest)
			if _samples.size() > MAX_SAMPLES:
				_samples.pop_front()
		_last_sample = _clock
	_scratch.clear_surfaces()
	if _samples.size() < 2:
		if _clock >= _duration + LIFE:
			set_process(false)
		return
	_scratch.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for sample: Vector4 in _samples:
		var point := to_local(Vector3(sample.x, sample.y, sample.z))
		var age := clampf((_clock - sample.w) / LIFE, 0.0, 1.0)
		_scratch.surface_set_color(Color(_color, .60 * (1.0 - age)))
		_scratch.surface_add_vertex(point + Vector3.UP * .042)
		_scratch.surface_set_color(Color(_color, .26 * (1.0 - age)))
		_scratch.surface_add_vertex(point - Vector3.UP * .042)
	_scratch.surface_end()
