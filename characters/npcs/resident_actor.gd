extends CharacterBody3D

const Rig = preload("res://characters/npcs/resident_rig.gd")
const Routine = preload("res://characters/npcs/resident_routine.gd")
const Walker = preload("res://world/cities/city_plan.gd")
const Geo = preload("res://world/geometry.gd")

var citizen: Dictionary
var city: Walker
var agent: NavigationAgent3D
var intent := Routine.State.WAKE
var state := Routine.State.WAKE
var indoor_lot := -1
var target_lot := -1
var target_point := Vector3.ZERO
var facing := 0.0
var movement := 0.0
var occupied := false
var initialized := false
var replica := false
var goal_heading := 0.0
var goal_position := Vector3.ZERO
var goal_motion := 0.0
var goal_state := Routine.State.WAKE
var pose: Rig
var marker: Label3D
var _spawn_elapsed := 0.0
var _rendered_last := Vector3.ZERO
var _retry_at := 0.0
var _last_anchor := Vector3.INF
var performance: Dictionary = {}
var cue_age := .0
var cue_serial := 0
var carrying := false

func configure(info: Dictionary, plan: Walker, is_replica: bool) -> void:
	citizen = info
	city = plan
	replica = is_replica
	name = "Morador_%s" % citizen.id
	collision_layer = 0
	collision_mask = 0 if replica else 1
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	if not replica:
		var capsule := CapsuleShape3D.new()
		capsule.radius = .19
		capsule.height = 1.38
		var shape := CollisionShape3D.new()
		shape.position.y = .71
		shape.shape = capsule
		add_child(shape)
		agent = NavigationAgent3D.new()
		agent.radius = capsule.radius
		agent.height = capsule.height
		agent.path_desired_distance = .31
		agent.target_desired_distance = .24
		agent.path_max_distance = 1.23
		add_child(agent)
	visible = false

func decide(next: int, partner_target: Vector3 = Vector3.INF) -> void:
	if replica:
		return
	var lot := Routine.lot_for(city, citizen, next)
	var anchor := Routine.exterior_target(city, lot, citizen, next)
	if next == Routine.State.MEET and partner_target.is_finite():
		anchor = partner_target
	if initialized and next == intent and lot == target_lot and anchor.is_equal_approx(target_point):
		return
	intent = next
	target_lot = lot
	target_point = anchor
	if not initialized:
		_reset_at_destination()
		return
	if indoor_lot >= 0 and indoor_lot == lot and Routine.indoor(city, lot, next):
		# Same room: keep position and settle into the next activity.
		state = intent
		return
	if indoor_lot >= 0:
		_set_position(Routine.exterior_target(city, indoor_lot, citizen, Routine.State.WALK))
		indoor_lot = -1
	_last_anchor = Vector3.INF
	_retry_at = 0.0

func _reset_at_destination() -> void:
	initialized = true
	state = intent
	var at := target_point
	if Routine.indoor(city, target_lot, intent):
		indoor_lot = target_lot
		at = Routine.indoor_target(city, target_lot, citizen, intent)
	_set_position(at)
	facing = (citizen.code % 12) * TAU / 12.0
	if indoor_lot >= 0:
		facing = PI

func _set_position(point: Vector3) -> void:
	global_position = point
	_rendered_last = point
	reset_physics_interpolation()

func tick_authority(delta: float, active: bool, speaker: Vector3) -> void:
	if not initialized:
		return
	_advance_cue(delta)
	carrying = false
	if speaker.is_finite():
		occupied = true
		state = Routine.State.GREET
		movement = 0.0
		var look := speaker - global_position
		if look.length_squared() > .08:
			facing = atan2(look.x, look.z)
		return
	occupied = false
	if performance.get("gesture") == "farewell":
		state = Routine.State.GREET
		movement = 0.0
		return
	if not active:
		movement = 0.0
		return
	if indoor_lot >= 0:
		state = intent
		movement = 0.0
		return
	_spawn_elapsed += delta
	var nav_map := agent.get_navigation_map()
	if not nav_map.is_valid() or NavigationServer3D.map_get_iteration_id(nav_map) == 0:
		return
	var target_delta := target_point - global_position
	target_delta.y = 0
	if target_delta.length_squared() < .095:
		movement = 0.0
		if Routine.indoor(city, target_lot, intent):
			indoor_lot = target_lot
			_set_position(Routine.indoor_target(city, target_lot, citizen, intent))
			facing = PI
		state = Routine.State.SHELTER if intent == Routine.State.RUN else intent
		return
	if not _last_anchor.is_finite() or not _last_anchor.is_equal_approx(target_point) or (_spawn_elapsed >= _retry_at and movement < .10):
		agent.target_position = target_point
		_last_anchor = target_point
		_retry_at = _spawn_elapsed + 3.5 + (citizen.code % 5) * .27
	var next := agent.get_next_path_position()
	var offset := next - global_position
	offset.y = 0
	var speed: float = 3.05 if intent == Routine.State.RUN else 1.55 + (citizen.code % 5) * .091
	state = Routine.State.RUN if intent == Routine.State.RUN else Routine.State.WALK
	carrying = state == Routine.State.WALK and (intent == Routine.State.MARKET or
		(intent == Routine.State.WORK and citizen.motion not in ["guard", "read", "write"]))
	velocity = offset.normalized() * minf(speed, offset.length() / maxf(.001, delta))
	var start := global_position
	move_and_slide()
	var displacement := global_position - start
	movement = displacement.length() / maxf(.001, delta)
	if movement > .10:
		facing = lerp_angle(facing, atan2(displacement.x, displacement.z), minf(1.0, delta * 9.0))

func social_look(delta: float, partner: Vector3) -> void:
	var offset := partner - global_position
	if offset.length_squared() > .02 and offset.length_squared() <= 3.1 * 3.1:
		facing = lerp_angle(facing, atan2(offset.x, offset.z), minf(1.0, delta * 6.0))

func receive(at: Vector3, heading: float, activity: int, speed: float) -> void:
	if not initialized or global_position.distance_squared_to(at) > 81.0:
		_set_position(at)
		facing = heading
		state = activity
		indoor_lot = city.room_at(at)
		initialized = true
	goal_position = at
	goal_heading = heading
	goal_state = activity
	goal_motion = speed

func tick_replica(delta: float) -> void:
	if not initialized:
		return
	_advance_cue(delta)
	global_position = global_position.lerp(goal_position, 1.0 - exp(-10.0 * delta))
	facing = lerp_angle(facing, goal_heading, minf(1.0, delta * 12.0))
	state = goal_state
	indoor_lot = city.room_at(global_position)
	movement = goal_motion if global_position.distance_squared_to(goal_position) > .001 else 0.0

func start_cue(command: Dictionary) -> void:
	cue_serial += 1
	performance = command
	cue_age = 0.0

func cue_frame() -> Dictionary:
	return {"cue": performance, "age": snappedf(cue_age, .05) if not performance.is_empty() else 0.0,
		"seq": cue_serial, "carry": carrying}

func receive_cue(data: Dictionary) -> void:
	carrying = bool(data.get("carry", false))
	var incoming: int = data.get("seq", cue_serial)
	if incoming != cue_serial:
		cue_serial = incoming
		performance = data.get("cue", {})
		cue_age = float(data.get("age", .0))

func _advance_cue(delta: float) -> void:
	if performance.is_empty():
		return
	cue_age += delta
	if cue_age >= float(performance.duration):
		performance = {}

func present(offset: float, observer: Vector3, draw: bool) -> void:
	var seen := initialized and draw and global_position.distance_squared_to(observer) <= 19.0 * 19.0 		and ((indoor_lot < 0 and city.room_at(observer) < 0) or (indoor_lot >= 0 and city.room_at(observer) == indoor_lot))
	visible = seen
	if not seen:
		_rendered_last = global_position
		if pose != null and global_position.distance_squared_to(observer) > 26.0 * 26.0:
			pose.queue_free()
			marker.queue_free()
			pose = null
			marker = null
		return
	if pose == null:
		pose = Rig.new()
		add_child(pose)
		pose.build(citizen)
		marker = Geo.marker(self, Vector3(0, 1.90, 0), citizen.name, Color("#fad89a"))
		marker.pixel_size = .0037
		marker.visibility_range_end = 4.0
	var traveled := global_position.distance_to(_rendered_last)
	pose.rotation.y = facing
	pose.performance = performance
	pose.cue_age = cue_age
	pose.carrying = carrying
	pose.move_pose(offset, traveled if traveled < 1.2 else 0.0, state, movement)
	_rendered_last = global_position
