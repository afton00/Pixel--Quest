extends Node3D

const Geo = preload("res://world/geometry.gd")
const COLORS := {"freeze": "#a0e9f6", "burn": "#f79059", "slow": "#bfafec"}
var _pieces: Array[MeshInstance3D] = []
var _painter := StandardMaterial3D.new()
var _sort := ""
var _age := 0.0
var _radius := 1.0
var _remaining := 0.0

func sustain(key: String, target_size: float, duration: float) -> void:
	show_condition(key, target_size)
	_remaining = maxf(_remaining, duration)
	set_process(true)

func _ready() -> void:
	set_process(false)

func _process(delta: float) -> void:
	_remaining -= delta
	if _remaining <= 0.0 or get_parent().health <= 0:
		queue_free()
		return
	animate(delta)

func show_condition(key: String, target_size: float) -> void:
	visible = not key.is_empty()
	if key == _sort:
		return
	_sort = key
	_radius = target_size
	if key.is_empty():
		return
	_age = 0.0
	_painter.albedo_color = Color(COLORS[key])
	_painter.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if _pieces.is_empty():
		for index in 5:
			var point := Geo.new().box(self, Vector3.ZERO, Vector3(.10,.17,.10), Color.WHITE)
			point.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			point.material_override = _painter
			_pieces.append(point)

func animate(delta: float) -> void:
	if not visible:
		return
	_age += delta
	for index in _pieces.size():
		var fraction := float(index) / _pieces.size()
		var angle := fraction * TAU + (_age * 1.6 if _sort == "slow" else .0)
		var elevation := .70 + fraction * .32
		var radius := .41
		var height := 1.0
		match _sort:
			"freeze":
				elevation = .14 + fraction * .76
				height = 1.7 + fraction
			"burn":
				var flight := fposmod(_age * 1.9 + fraction, 1.0)
				elevation = .39 + flight * .77
				height = .55 + sin(flight * PI) * 1.65
			"slow":
				elevation = .15 + fposmod(_age * .23 + fraction, .24)
				radius = .56
		var shard := _pieces[index]
		shard.position = Vector3(sin(angle) * radius, elevation, cos(angle) * radius) * _radius
		shard.scale = Vector3(.82,height,.82) * _radius
		shard.rotation = Vector3(fraction * .6, angle, .33 + .10 * sin(angle))
